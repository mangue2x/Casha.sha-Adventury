extends GameModule
## Módulo 06 — Combate e inimigos.
## Tudo roda no host, em tick(): ataque automático, projéteis e a máquina de
## estados das criaturas. A cena lê player(), enemies, shots e events.

enum State { IDLE, PATROL, DETECT, CHASE, PREPARE, ATTACK, RETREAT, STUNNED, DEFEATED }

const MAX_DT := 0.1
const SHOT_STEP := 6.0          # avanço máximo do projétil por checagem
const PLAYER_RADIUS := 7.0
const ENEMY_RADIUS := 8.0
const ACTIVE_DISTANCE := 300.0  # criaturas mais longe que isso não são processadas
const LEASH := 200.0            # distância máxima de casa durante a perseguição
const DETECT_TIME := 0.35
const ATTACK_ANIM := 0.3

var enemies: Dictionary = {}  # entity_id -> estado
var shots: Array = []
## Fatos do último tick, para efeitos visuais: {type, pos, amount, crit, element}.
var events: Array = []
var rng := RandomNumberGenerator.new()

var _players: Dictionary = {}
var _impacts: Array = []  # explosões de poção à espera do próximo tick
var _map: VillageMap = null


func _init() -> void:
	id = "combat"
	agent = 6
	title = "Combate e inimigos"
	version = "0.3.0"
	status = Status.WIP
	dependencies = ["core", "character", "alchemy", "world"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("combat.swap", _on_swap)
	GameSession.register_handler("combat.equip", _on_equip)
	GameSession.register_handler("combat.target", _on_target)
	GameSession.register_handler("combat.recover", _on_recover)
	EventBus.player_leveled_up.connect(_on_level_up)


## Estado de combate do jogador (somente leitura para a interface).
func player(player_id: String) -> Dictionary:
	return _players.get(player_id, {})


## As duas armas equipadas e qual está na mão: {weapons: [a, b], active: 0}.
func loadout(player_id: String) -> Dictionary:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty():
		return {}
	var equipment: Dictionary = sheet.equipment
	if not equipment.has("weapons"):
		var first := "espada"
		for w in DataRegistry.list_defs("weapons"):
			if sheet.identity.get("weapon_specialty", "") in w.specialties:
				first = w.id
		equipment["weapons"] = [first, "espada" if first != "espada" else "pistola"]
		equipment["active"] = 0
	return equipment


func weapon(player_id: String) -> Dictionary:
	var l := loadout(player_id)
	return {} if l.is_empty() else DataRegistry.get_def("weapons", l.weapons[int(l.active)])


func tick(delta: float) -> void:
	events.clear()
	var world := _world()
	if world.map == null or not GameSession.is_authority():
		_map = null
		return
	if world.map != _map:
		_enter_map(world.map)
	var dt := clampf(delta, 0.0, MAX_DT)
	for pid: String in world.player_ids():
		if not _players.has(pid):
			_players[pid] = _new_player(pid)
		_tick_player(pid, dt)
	for impact: Dictionary in _impacts:
		_resolve_impact(impact)
	_impacts.clear()
	for e: Dictionary in enemies.values():
		_tick_enemy(e, dt)
	_tick_shots(dt)


func _enter_map(map: VillageMap) -> void:
	_map = map
	enemies.clear()
	shots.clear()
	_impacts.clear()
	_players.clear()
	var types := DataRegistry.list_ids("enemies")
	for i in map.enemy_cells.size():
		var cell: Vector2i = map.enemy_cells[i]
		var level := 1 + int((WildMap.ENTRY_CELL.x - cell.x) / 16.0)
		spawn_enemy(types[i % types.size()], VillageMap.center_of(cell), level)


func spawn_enemy(type: String, pos: Vector2, level := 1) -> String:
	var def := DataRegistry.get_def("enemies", type)
	var eid := Ids.new_id(Ids.PREFIX_ENTITY)
	var hp := roundi(float(def.hp) * (100 + int(_rules().level_hp_pct) * (level - 1)) / 100.0)
	enemies[eid] = {
		"id": eid, "type": type, "def": def, "level": level, "home": pos, "pos": pos,
		"hp": hp, "max_hp": hp, "state": State.IDLE, "timer": rng.randf_range(0.5, 2.0),
		"dir": Vector2.RIGHT, "cooldown": 0.0, "target": "", "landed": false, "hitters": {}, "slow": 0.0,
	}
	return eid


# --- Jogadores


func _new_player(pid: String) -> Dictionary:
	var s := _stats(pid)
	return {
		"hp": float(s.max_hp), "max_hp": int(s.max_hp), "down": false, "cooldown": 0.0,
		"grace": 0.0, "calm": 0.0, "attack_left": 0.0, "since_attack": 10.0, "attack_dir": Vector2.DOWN, "target": "",
	}


func _stats(pid: String) -> Dictionary:
	var sheet: Dictionary = _character().sheet(pid)
	var w := weapon(pid)
	var damage := float(w.get("damage", 0))
	var stats := CharacterRules.derived(sheet.get("progression", {}).get("attributes", {}), damage, damage)
	var mods: Dictionary = _alchemy().mods(pid)
	stats.defense += float(mods.get("defense", 0.0))
	stats.crit_pct += float(mods.get("crit_pct", 0.0))
	return stats


func max_hp(pid: String) -> int:
	return int(_stats(pid).max_hp)


## Efeito imediato de uma poção: cura na hora; a explosão sai no próximo tick.
func potion_impact(pid: String, info: Dictionary) -> void:
	if not _players.has(pid):
		return
	var p: Dictionary = _players[pid]
	p.hp = minf(p.max_hp, p.hp + p.max_hp * float(info.heal_pct) / 100.0)
	_impacts.append({"player": pid, "info": info})


## Ataque mágico = potência do elixir + INT x 2, como nas armas mágicas.
func _resolve_impact(impact: Dictionary) -> void:
	var pid: String = impact.player
	var actor: Dictionary = _world().actor(pid)
	if actor.is_empty():
		return
	var pos: Vector2 = actor.position
	var info: Dictionary = impact.info
	var burst: Dictionary = info.burst
	events.append({"type": "drink", "pos": pos, "amount": 0, "crit": false, "element": info.element,
		"radius": float(burst.get("radius", 0))})
	if burst.is_empty():
		return
	var attributes: Dictionary = _character().sheet(pid).progression.attributes
	var raw: float = CharacterRules.derived(attributes, 0.0, float(burst.power)).magic_attack * float(info.power)
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or pos.distance_to(e.pos) > float(burst.radius) or not _map.has_sight(pos, e.pos):
			continue
		e.slow = maxf(e.slow, float(burst.slow))
		var push: Vector2 = pos.direction_to(e.pos) * float(burst.push)
		if float(burst.push) < 0.0:
			push = push.limit_length(maxf(0.0, pos.distance_to(e.pos) - 14.0))
		_strike(e, pid, {"raw": raw, "crit": false, "element": info.element, "push": push,
			"stun": float(burst.stun), "category": "elixires"})


func _tick_player(pid: String, dt: float) -> void:
	var p: Dictionary = _players[pid]
	p.cooldown = maxf(0.0, p.cooldown - dt)
	p.grace = maxf(0.0, p.grace - dt)
	p.attack_left = maxf(0.0, p.attack_left - dt)
	p.calm += dt
	p.since_attack += dt
	if p.down:
		return
	p.max_hp = max_hp(pid)
	p.hp = minf(p.max_hp, p.hp + p.max_hp * float(_alchemy().mods(pid).get("regen_pct", 0.0)) / 100.0 * dt)
	if p.calm >= float(_rules().regen_delay_s):
		p.hp = minf(p.max_hp, p.hp + p.max_hp * float(_rules().regen_pct_per_s) / 100.0 * dt)
	if p.cooldown > 0.0 or _world().is_dodging(pid):
		return
	var target := _pick_target(pid)
	if not target.is_empty():
		_attack(pid, target)


## Prioridade: alvo escolhido, ameaça imediata, mais próximo.
func _pick_target(pid: String) -> Dictionary:
	var pos: Vector2 = _world().actor(pid).position
	var reach := float(weapon(pid).range) + ENEMY_RADIUS
	var best := {}
	var best_score := INF
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED:
			continue
		var distance := pos.distance_to(e.pos)
		if distance > reach or not _map.has_sight(pos, e.pos):
			continue
		var score := distance
		if e.id == _players[pid].target:
			score -= 20000.0
		elif e.target == pid and e.state in [State.PREPARE, State.ATTACK]:
			score -= 10000.0
		if score < best_score:
			best_score = score
			best = e
	return best


func _attack(pid: String, target: Dictionary) -> void:
	var p: Dictionary = _players[pid]
	var w := weapon(pid)
	var pos: Vector2 = _world().actor(pid).position
	var dir := pos.direction_to(target.pos)
	p.cooldown = float(w.interval) / (1.0 + float(_alchemy().mods(pid).get("haste_pct", 0.0)) / 100.0)
	p.attack_left = ATTACK_ANIM
	p.since_attack = 0.0
	p.attack_dir = dir
	if w.kind == "projetil":
		var element := _weapon_element(pid, w)
		var pellets := int(w.pellets)
		var spread := deg_to_rad(float(w.spread))
		for i in pellets:
			# Um disparo só oscila dentro da abertura; vários formam um leque.
			var angle := rng.randf_range(-0.5, 0.5) * spread if pellets == 1 else (float(i) / (pellets - 1) - 0.5) * spread
			shots.append({"pos": pos, "vel": dir.rotated(angle) * float(w.speed), "left": float(w.range) + 20.0, "flown": 0.0,
				"owner": pid, "weapon": w, "damage": 0.0, "element": element})
		return
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or pos.distance_to(e.pos) > float(w.range) + ENEMY_RADIUS:
			continue
		var angle := absf(dir.angle_to(pos.direction_to(e.pos)))
		if e.id == target.id or (rad_to_deg(angle) <= float(w.arc) / 2.0 and _map.has_sight(pos, e.pos)):
			_hit_enemy(e, pid, w, dir)


func _weapon_element(pid: String, w: Dictionary) -> String:
	var infused: String = _alchemy().infusion(pid)
	if infused != "":
		return infused
	if w.element == "afinidade":
		return str(_character().sheet(pid).identity.affinity)
	return w.element


func _hit_enemy(e: Dictionary, pid: String, w: Dictionary, dir: Vector2) -> void:
	var rules := _rules()
	var stats := _stats(pid)
	var sheet: Dictionary = _character().sheet(pid)
	var raw: float = stats.magic_attack if w.stat == "magico" else stats.physical_attack
	var bonus := mini(int(rules.mastery_max_pct),
		int(int(sheet.progression.mastery.get(w.category, 0)) / float(rules.mastery_kills_per_pct)))
	if sheet.identity.weapon_specialty in w.specialties:
		bonus += int(rules.specialty_pct)
	var mods: Dictionary = _alchemy().mods(pid)
	raw *= float(w.mult) * (100 + bonus) / 100.0 * (1.0 + float(mods.get("damage_pct", 0.0)) / 100.0)
	var crit := rng.randf() * 100.0 < float(stats.crit_pct)
	if crit:
		raw *= float(rules.crit_mult)
	e.slow = maxf(e.slow, float(mods.get("slow_s", 0.0)))
	_strike(e, pid, {"raw": raw, "crit": crit, "element": _weapon_element(pid, w), "push": dir * float(w.knockback),
		"stun": float(w.crit_stun) if crit else 0.0, "category": w.category})


## Aplica um golpe já calculado: {raw, crit, element, push, stun, category}.
func _strike(e: Dictionary, pid: String, hit: Dictionary) -> void:
	var rules := _rules()
	var raw: float = hit.raw
	var element: String = hit.element
	if element != "" and element == e.def.weakness:
		raw *= float(rules.weakness_mult)
	elif element != "" and element == e.def.element:
		raw *= float(rules.resist_mult)
	var amount := CharacterRules.damage_taken(raw, float(e.def.defense))
	e.hp = maxi(0, int(e.hp) - amount)
	e.hitters[pid] = true
	e.target = pid
	# Quem já armou o golpe não é empurrado; só o atordoamento interrompe.
	if e.state not in [State.PREPARE, State.ATTACK]:
		e.pos = _world().slide(e.pos, hit.push)
	events.append({"type": "hit", "pos": e.pos, "amount": amount, "crit": hit.crit, "element": element})
	EventBus.entity_damaged.emit(e.id, amount, element)
	if e.hp == 0:
		_defeat_enemy(e, pid, hit.category)
	elif hit.stun > 0.0:
		_set_state(e, State.STUNNED, hit.stun)
	elif e.state in [State.IDLE, State.PATROL, State.RETREAT]:
		_set_state(e, State.CHASE)


func _defeat_enemy(e: Dictionary, pid: String, category: String) -> void:
	_set_state(e, State.DEFEATED, float(_rules().respawn_s))
	events.append({"type": "defeat", "pos": e.pos, "amount": 0, "crit": false, "element": ""})
	var mastery: Dictionary = _character().sheet(pid).progression.mastery
	mastery[category] = int(mastery.get(category, 0)) + 1
	for hitter: String in e.hitters:
		_character().grant_xp(hitter, int(e.def.xp) * int(e.level))
		var item: String = _alchemy().drop_from(hitter, e.def.element)
		if item != "":
			events.append({"type": "loot", "pos": e.pos, "player": hitter, "item": item, "amount": 1, "crit": false, "element": ""})
	EventBus.entity_defeated.emit(e.id, pid)


func _hurt_player(pid: String, e_level: int, base_damage: float, element: String) -> void:
	var p: Dictionary = _players.get(pid, {})
	if p.is_empty() or p.down or p.grace > 0.0:
		return
	var pos: Vector2 = _world().actor(pid).position
	if _world().is_dodging(pid):
		events.append({"type": "dodge", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	var raw := base_damage * (100 + int(_rules().level_damage_pct) * (e_level - 1)) / 100.0
	if element != "":
		raw *= (100 - int(_character().sheet(pid).identity.bonus.resistance_pct)) / 100.0
	var amount := CharacterRules.damage_taken(raw, float(_stats(pid).defense))
	p.hp = maxf(0.0, p.hp - _alchemy().absorb(pid, amount))
	p.grace = float(_rules().hurt_grace_s)
	p.calm = 0.0
	events.append({"type": "hurt", "pos": pos, "amount": amount, "crit": false, "element": element})
	EventBus.entity_damaged.emit(pid, amount, element)
	if p.hp <= 0.0:
		p.down = true
		_world().set_frozen(pid, true)
		EventBus.player_defeated.emit(pid)


# --- Criaturas


func _set_state(e: Dictionary, state: State, time := 0.0) -> void:
	e.state = state
	e.timer = time


## Jogador de pé mais próximo: {id, pos, distance}. Vazio se não houver.
func _nearest_player(pos: Vector2) -> Dictionary:
	var best := {}
	for pid: String in _players:
		var a: Dictionary = _world().actor(pid)
		if _players[pid].down or a.is_empty():
			continue
		var distance := pos.distance_to(a.position)
		if best.is_empty() or distance < best.distance:
			best = {"id": pid, "pos": a.position, "distance": distance}
	return best


func _tick_enemy(e: Dictionary, dt: float) -> void:
	e.timer -= dt
	e.cooldown = maxf(0.0, e.cooldown - dt)
	e.slow = maxf(0.0, e.slow - dt)
	var foe := _nearest_player(e.pos)
	var distance: float = foe.get("distance", INF)
	if e.state == State.DEFEATED:
		if e.timer <= 0.0 and _nearest_player(e.home).get("distance", INF) > 160.0:
			e.pos = e.home
			e.hp = e.max_hp
			e.hitters = {}
			e.slow = 0.0
			e.target = ""
			_set_state(e, State.IDLE, 1.0)
		return
	if distance > ACTIVE_DISTANCE and e.state in [State.IDLE, State.PATROL]:
		return
	var sees: bool = not foe.is_empty() and distance <= _sight(e, foe.id) and _map.has_sight(e.pos, foe.pos)
	match e.state:
		State.IDLE, State.PATROL:
			if sees:
				_set_state(e, State.DETECT, DETECT_TIME)
				events.append({"type": "alert", "pos": e.pos, "amount": 0, "crit": false, "element": ""})
			elif e.state == State.IDLE and e.timer <= 0.0:
				var away: bool = e.pos.distance_to(e.home) > 40.0
				e.dir = e.pos.direction_to(e.home) if away else Vector2.from_angle(rng.randf() * TAU)
				_set_state(e, State.PATROL, rng.randf_range(0.6, 1.4))
			elif e.state == State.PATROL:
				e.pos = _world().slide(e.pos, e.dir * _speed(e) * 0.4 * dt)
				if e.timer <= 0.0:
					_set_state(e, State.IDLE, rng.randf_range(0.8, 2.2))
		State.DETECT, State.STUNNED:
			if e.timer <= 0.0:
				_set_state(e, State.CHASE)
		State.CHASE:
			if foe.is_empty() or distance > _sight(e, foe.id) * 1.8 or e.pos.distance_to(e.home) > LEASH:
				e.target = ""
				_set_state(e, State.RETREAT, 6.0)
			else:
				_chase(e, foe, dt)
		State.PREPARE:
			if e.timer <= 0.0:
				_start_attack(e, foe)
		State.ATTACK:
			if e.def.behavior == "investida":
				e.pos = _world().slide(e.pos, e.dir * float(e.def.dash_speed) * dt)
				if not e.landed and distance <= ENEMY_RADIUS + PLAYER_RADIUS:
					e.landed = true
					_hurt_player(foe.id, e.level, float(e.def.damage), "")
			if e.timer <= 0.0:
				_set_state(e, State.CHASE)
		State.RETREAT:
			_walk(e, e.pos.direction_to(e.home), dt)
			if e.timer <= 0.0:
				e.home = e.pos  # preso num obstáculo: passa a morar aqui
			if e.pos.distance_to(e.home) < 10.0:
				e.hp = e.max_hp
				e.hitters = {}
				_set_state(e, State.IDLE, 1.0)


func _speed(e: Dictionary) -> float:
	return float(e.def.speed) * (float(_alchemy_rules().slow_factor) if e.slow > 0.0 else 1.0)


## Distância em que a criatura enxerga este jogador.
func _sight(e: Dictionary, pid: String) -> float:
	return float(e.def.sight) * maxf(0.2, 1.0 + float(_alchemy().mods(pid).get("sight_pct", 0.0)) / 100.0)


func _chase(e: Dictionary, foe: Dictionary, dt: float) -> void:
	e.target = foe.id
	var to: Vector2 = e.pos.direction_to(foe.pos)
	e.dir = to
	var sight := _map.has_sight(e.pos, foe.pos)
	if foe.distance <= float(e.def.reach) and e.cooldown <= 0.0 and sight:
		_set_state(e, State.PREPARE, float(e.def.windup))
		return
	if e.def.behavior == "atirador" and sight:
		if foe.distance < float(e.def.keep):
			_walk(e, -to, dt)
		elif foe.distance > float(e.def.reach) * 0.85:
			_walk(e, to, dt)
	elif foe.distance > ENEMY_RADIUS + 5.0:
		_walk(e, to, dt)


## Anda e, se bater de frente em algo, tenta contornar pelo lado.
func _walk(e: Dictionary, dir: Vector2, dt: float) -> void:
	var step := _speed(e) * dt
	var next: Vector2 = _world().slide(e.pos, dir * step)
	if next.distance_to(e.pos) < step * 0.3:
		var side := dir.orthogonal() * (1.0 if hash(e.id) % 2 == 0 else -1.0)
		next = _world().slide(e.pos, side * step)
	e.pos = next


## A direção é travada aqui: quem se moveu durante o aviso escapa da investida.
func _start_attack(e: Dictionary, foe: Dictionary) -> void:
	e.cooldown = float(e.def.cooldown)
	e.landed = false
	_set_state(e, State.ATTACK, float(e.def.get("dash_time", ATTACK_ANIM)))
	if foe.is_empty():
		return
	match e.def.behavior:
		"perseguidor":
			if foe.distance <= float(e.def.reach) + 6.0:
				_hurt_player(foe.id, e.level, float(e.def.damage), "")
		"atirador":
			shots.append({"pos": e.pos, "vel": e.dir * float(e.def.shot_speed), "left": 170.0, "flown": 0.0,
				"owner": "", "weapon": {}, "damage": float(e.def.damage), "element": e.def.element,
				"level": e.level})


# --- Projéteis


func _tick_shots(dt: float) -> void:
	var alive: Array = []
	for s: Dictionary in shots:
		var motion: Vector2 = s.vel * dt
		var steps := maxi(1, ceili(motion.length() / SHOT_STEP))
		var flying := true
		for i in steps:
			s.pos += motion / steps
			s.left -= motion.length() / steps
			s.flown += motion.length() / steps
			if s.left <= 0.0 or not _map.has_sight(s.pos, s.pos) or _shot_landed(s):
				flying = false
				break
		if flying:
			alive.append(s)
	shots = alive


func _shot_landed(s: Dictionary) -> bool:
	if s.owner == "":
		var foe := _nearest_player(s.pos)
		if foe.get("distance", INF) > PLAYER_RADIUS:
			return false
		_hurt_player(foe.id, s.level, s.damage, s.element)
		return not _world().is_dodging(foe.id)
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or s.pos.distance_to(e.pos) > ENEMY_RADIUS + 2.0:
			continue
		var dir: Vector2 = s.vel.normalized()
		var area := float(s.weapon.area)
		var center: Vector2 = e.pos
		_hit_enemy(e, s.owner, s.weapon, dir)
		if area > 0.0:
			for other: Dictionary in enemies.values():
				if other.id != e.id and other.state != State.DEFEATED and center.distance_to(other.pos) <= area:
					_hit_enemy(other, s.owner, s.weapon, dir)
		return true
	return false


# --- Intenções


func _on_swap(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var l := loadout(intent.player_id)
	l.active = 1 - int(l.active)
	return Intent.ok({"player_id": intent.player_id, "equipment": l.duplicate(true)})


## Coloca uma arma em um dos dois espaços. Se ela já estiver no outro, troca.
func _on_equip(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var weapon_id := str(intent.payload.get("weapon", ""))
	if not DataRegistry.has_def("weapons", weapon_id):
		return Intent.fail("unknown_weapon")
	if int(_character().sheet(intent.player_id).progression.level) < int(DataRegistry.get_def("weapons", weapon_id).min_level):
		return Intent.fail("level_too_low")
	var raw: Variant = intent.payload.get("slot")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) not in [0, 1]:
		return Intent.fail("bad_slot")
	var slot := int(raw)
	var l := loadout(intent.player_id)
	if l.weapons[1 - slot] == weapon_id:
		l.weapons[1 - slot] = l.weapons[slot]
	l.weapons[slot] = weapon_id
	return Intent.ok({"player_id": intent.player_id, "equipment": l.duplicate(true)})


func _on_target(intent: Dictionary) -> Dictionary:
	if not _players.has(intent.player_id):
		return Intent.fail("not_in_world")
	var target := str(intent.payload.get("id", ""))
	if target != "" and not enemies.has(target):
		return Intent.fail("unknown_target")
	_players[intent.player_id].target = target
	return Intent.ok()


## Depois de cair, volta à vila com a vida cheia. Nada permanente se perde.
func _on_recover(intent: Dictionary) -> Dictionary:
	if not player(intent.player_id).get("down", false):
		return Intent.fail("not_down")
	_world().set_frozen(intent.player_id, false)
	_players.erase(intent.player_id)
	_world().travel_to("vila")
	return Intent.ok({"player_id": intent.player_id})


func _on_level_up(player_id: String, _level: int) -> void:
	if _players.has(player_id) and not _players[player_id].down:
		var p: Dictionary = _players[player_id]
		p.hp = minf(p.max_hp, p.hp + p.max_hp * float(CharacterRules.balance().level_up_heal_pct) / 100.0)
		events.append({"type": "level", "pos": _world().actor(player_id).position, "amount": 0, "crit": false, "element": ""})


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "combate")


func _alchemy_rules() -> Dictionary:
	return DataRegistry.get_def("balance", "alquimia")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for w in DataRegistry.list_defs("weapons"):
		if not ResourceLoader.exists("res://assets/weapons/mao/%s.png" % w.sprite):
			errs.append("arma %s sem sprite" % w.id)
		if not ResourceLoader.exists("res://assets/weapons/ataque/%s.png" % w.sprite):
			errs.append("arma %s sem animação de ataque" % w.id)
		if w.kind == "projetil" and not ResourceLoader.exists("res://assets/weapons/projeteis/%s.png" % w.sprite):
			errs.append("arma %s sem projétil" % w.id)
	for e in DataRegistry.list_defs("enemies"):
		if not ResourceLoader.exists("res://assets/creatures/%s.png" % e.sprite):
			errs.append("criatura %s sem sprite" % e.id)
		for element: String in [e.element, e.weakness]:
			if not DataRegistry.has_def("elements", element):
				errs.append("criatura %s com elemento inexistente %s" % [e.id, element])
	for s: String in Ritual.CLASS_WEAPON.values():
		if not DataRegistry.list_defs("weapons").any(func(w: Dictionary) -> bool: return s in w.specialties):
			errs.append("especialidade %s sem arma" % s)
	return errs
