class_name BossDifficultyController
extends RefCounted
## Módulo 06 — o que cada dificuldade acrescenta aos chefes (data/boss_moves.json):
## golpes extras, estilos que se alternam e a fase final. Sem dificuldade, o chefe
## usa só a pancada e os tiros de sempre.

const CHECKER_MAX := 40  # casas acesas por golpe; todas vão pela rede
const KINDS := ["deixar", "clones", "salto", "chicote", "quebra", "onda", "investida", "invocar", "chuva", "arena", "rajada", "cruz", "falha", "marca", "cacada", "runas"]
const WARD_MULT := 0.1    # dano que passa pelo escudo de runas
const SPECIAL_CHANCE := 0.7
const REACH := 210.0

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func blank() -> Dictionary:
	return {"rests": {}, "stance": "", "stance_left": 0.0, "last_phase": false, "open_left": 0.0, "heat": 0.0, "ward": {}, "warded": false}


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "chefes")


func skills(e: Dictionary) -> Array:
	var plan := DataRegistry.get_def("boss_moves", e.type)
	var out: Array = plan.get(_module.difficulty().id, [])
	return out + plan.get("dupla", []) if not out.is_empty() and standing().size() > 1 else out


## Jogadores de pé, que os golpes de dupla repartem.
func standing() -> Array:
	return _module._players.keys().filter(func(pid: String) -> bool:
		return not _module._players[pid].down and not _world().actor(pid).is_empty())


## Dano que chega ao chefe aberto ou protegido.
func taken_mult(e: Dictionary) -> float:
	return WARD_MULT if not e.ward.is_empty() else (float(rules().open_mult) if e.open_left > 0.0 else 1.0)


func skill(e: Dictionary, id: String) -> Dictionary:
	var plan := DataRegistry.get_def("boss_moves", e.type)
	for s: Dictionary in plan.get(_module.difficulty().id, []) + plan.get("dupla", []):  # a tela também pergunta, com alguém caído
		if s.id == id:
			return s
	return {}


## Recargas, troca de estilo e fase final. Cópias não têm nada disso.
func tick(e: Dictionary, dt: float) -> void:
	if e.def.behavior != "chefe" or e.fades > 0.0:
		return
	_tick_open(e, dt)
	e.heat = maxf(0.0, e.heat - e.max_hp * float(rules().heat_cool_pct) / 100.0 * dt)
	if skills(e).is_empty():
		return
	for id: String in e.rests:
		e.rests[id] = maxf(0.0, e.rests[id] - dt)
	if e.state in [_module.State.IDLE, _module.State.PATROL, _module.State.DETECT]:
		return
	var plan := DataRegistry.get_def("boss_moves", e.type)
	for s: Dictionary in skills(e):
		if s.kind == "runas" and not e.warded and e.hp <= e.max_hp * float(s.at):
			_raise_ward(e, s)
	if _module.difficulty().id != "destilado":
		return
	if plan.has("final") and not e.last_phase and e.hp <= e.max_hp * float(plan.final.at):
		e.last_phase = true
		e.rests.clear()
		_module.notice(e.pos, plan.final.text)
		_module.events.append({"type": "slam", "pos": e.pos, "radius": 40.0, "element": e.def.element})
	if plan.has("stances"):
		e.stance_left -= dt
		if e.stance_left <= 0.0:
			var names: Array = plan.stances.keys()
			e.stance = names[(names.find(e.stance) + 1) % names.size()]
			e.stance_left = float(plan.stance_s)
			_module.notice(e.pos, plan.stances[e.stance])


## Escolhe um golpe extra que caiba agora, ou "".
func choose(e: Dictionary, foe: Dictionary) -> String:
	if e.fades > 0.0 or _module.domain.boss.rules_over(e.id) or _module.pulse_ready(e) or foe.distance > REACH or _module.rng.randf() > SPECIAL_CHANCE:
		return ""
	var phase := 3 if e.last_phase else (2 if e.raged else 1)
	var fits := skills(e).filter(func(s: Dictionary) -> bool:
		return float(s.weight) > 0.0 and e.rests.get(s.id, 0.0) <= 0.0 and int(s.get("phase", 1)) <= phase \
			and (e.stance == "" or s.get("stance", "") in ["", e.stance]) \
			and (s.kind not in ["invocar", "cacada"] or helpers(e) < int(s.limit)) \
			and (s.kind != "clones" or copies(e) == 0))
	var total := 0.0
	for s: Dictionary in fits:
		total += float(s.weight)
	var roll: float = _module.rng.randf() * total
	for s: Dictionary in fits:
		roll -= float(s.weight)
		if roll <= 0.0:
			return s.id
	return ""


func windup(e: Dictionary, id: String) -> float:
	return _warning(float(skill(e, id).windup))


func _warning(seconds: float) -> float:
	return maxf(DungeonDifficulty.MIN_WINDUP, seconds * _module.difficulty().windup)


## Ajudantes vivos na mesma sala, sem contar o chefe e as cópias.
func helpers(e: Dictionary) -> int:
	return _module.enemies.values().filter(func(o: Dictionary) -> bool:
		return o.id != e.id and o.fades <= 0.0 and o.state != _module.State.DEFEATED and o.pos.distance_to(e.pos) < 320.0).size()


func copies(e: Dictionary) -> int:
	return _module.enemies.values().filter(func(o: Dictionary) -> bool:
		return o.type == e.type and o.fades > 0.0 and o.state != _module.State.DEFEATED).size()


## O chefe caiu: as cópias dele somem juntas.
func fell(e: Dictionary) -> void:
	for other: Dictionary in _module.enemies.values():
		if other.type == e.type and other.fades > 0.0 and other.state != _module.State.DEFEATED:
			_module.elites.vanish(other)


## Solta o golpe em `e.attack`.
func perform(e: Dictionary, foe: Dictionary) -> void:
	var s := skill(e, e.attack)
	e.rests[s.id] = float(s.rest)
	var target: Vector2 = foe.get("pos", e.pos + e.dir * 60.0)
	var damage: float = _module._enemy_damage(e) * float(s.get("mult", 1.0))
	match s.kind:
		"deixar":
			for i in int(s.count):
				var center := _share(target, i)
				var spot: Vector2 = center if center != target or i == 0 else _around(target, float(s.spread))
				_leave(e, s, s.hazard, spot, _warning(float(s.delay)), float(s.seconds), damage)
		"arena":
			for spot: Vector2 in _spots(e, int(s.count), float(s.radius) * 2.0):
				_leave(e, s, s.hazard, spot, _warning(float(s.delay)), float(s.seconds), damage)
		"clones":
			_split(e, s, target)
		"salto":
			_module.events.append({"type": "puff", "pos": e.pos})
			var side := Vector2.from_angle(_module.rng.randf() * TAU) * 62.0
			e.pos = _world().slide(e.pos, (target + side - e.pos).limit_length(float(s.jump)))
			_module.events.append({"type": "puff", "pos": e.pos})
			e.cooldown = 0.7  # aparece e já emenda outro golpe, mas não na hora
		"chicote":
			for lash in int(s.lashes):
				var angle := 0.0 if lash == 0 else float(s.turn) * (1.0 if lash % 2 == 1 else -1.0)
				var dir: Vector2 = e.pos.direction_to(target).rotated(angle)
				_row(e, s, dir, ceili(float(s.reach) / (float(s.radius) * 1.7)), float(s.radius) * 1.7, _warning(float(s.delay)) + lash * float(s.gap), 0.02, damage)
		"quebra":
			_row(e, s, e.pos.direction_to(target), int(s.count), float(s.step), _warning(float(s.delay)), float(s.gap), damage)
		"onda":
			for i in int(s.count):
				var span := float(s.radius) / EnemyCombat.WAVE_SPEED * (1.0 + 0.8 * i)
				var wave: Dictionary = _module.brain.combat._hazard("onda", e.pos, float(s.radius), 0.0, span, damage, e)
				wave["by"] = s
				_module.brain.combat.hazards.append(wave)
			_module.events.append({"type": "slam", "pos": e.pos, "radius": 20.0, "element": e.def.element})
		"investida":
			e.dir = e.pos.direction_to(target)
			e.struck = {}
			_module._set_state(e, _module.State.ATTACK, float(s.time))
		"invocar":
			for i in mini(int(s.count), int(s.limit) - helpers(e)):
				var type: String = s.types[_module.rng.randi_range(0, s.types.size() - 1)]
				var eid: String = _module.spawn_enemy(type, _world().slide(e.pos, Vector2.from_angle(TAU * i / int(s.count)) * 34.0), e.level)
				_module.join_room(eid, e.id)
				_module.events.append({"type": "puff", "pos": _module.enemies[eid].pos})
		"chuva":
			var spots := _spots(e, int(s.count), 0.0) if float(s.spread) <= 0.0 else []
			for i in int(s.count):
				var spot: Vector2 = _around(_share(target, i), float(s.spread)) if spots.is_empty() else (target if i % 4 == 0 else spots[i])
				_leave(e, s, s.get("hazard", "banana"), target if i == 0 else spot, _warning(float(s.delay)) + i * float(s.gap), 0.25, damage)
		"rajada":
			for i in int(s.shots):
				var angle := deg_to_rad(float(s.fan)) * (float(i) / (int(s.shots) - 1) - 0.5)
				_module._enemy_shot(e, e.dir.rotated(angle), float(s.mult))
		"marca":
			var mark: Dictionary = _module.brain.combat._hazard("marca", target, float(s.radius), _warning(float(s.delay)), 0.25, damage, e)
			mark["follow"] = foe.get("id", "")
			mark["stop"] = float(s.stop)
			mark["by"] = s
			_module.brain.combat.hazards.append(mark)
		"cacada":
			var hunted := standing()
			for i in mini(hunted.size(), int(s.limit) - helpers(e)):
				var side := Vector2.from_angle(TAU * i / hunted.size()) * 34.0
				var small: Dictionary = _module.enemies[_module.spawn_enemy(s.type, _world().slide(e.pos, side), e.level)]
				_module.quirks.shrink(small, roundi(small.max_hp * float(s.hp)))
				_module.join_room(small.id, e.id)
				small.picked = hunted[i]
				small.pick_left = float(s.rest)
				_module.events.append({"type": "puff", "pos": small.pos})
		"cruz":
			e.struck = []
			_module._set_state(e, _module.State.ATTACK, float(e.def.beam.time))
		"falha":
			for tile: Array in _checker(e, int(s.step)):
				_leave(e, s, s.hazard, tile[0], _warning(float(s.delay)) + tile[1] * float(s.gap), 0.35, damage)
	if s.has("open_s"):
		_open(e, float(s.open_s) + float(s.get("time", 0.0)))


## Quantos feixes o golpe abre em volta do chefe, ou 0 se não for uma cruz.
func cross(e: Dictionary) -> int:
	if e.def.has("herald"):
		return int(e.def.herald.get("beams", 0))
	return int(skill(e, e.attack).get("beams", 0)) if e.def.has("beam") else 0


## Macacos do pulso nesta dificuldade: {count, elite}.
func pulse(e: Dictionary) -> Dictionary:
	return DataRegistry.get_def("boss_moves", e.type).get("pulse", {}).get(_module.difficulty().id, {"count": int(e.def.summon_count), "elite": 0})


## O chão da sala em xadrez: [ponto, vez]. Quem sai de uma casa acesa para a
## vizinha está salvo até a segunda vez.
func _checker(e: Dictionary, step: int) -> Array:
	var room: Dictionary = _module.room_of(e.id)
	var inner: Rect2i = room.rect.grow(-1) if not room.is_empty() else Rect2i(VillageMap.cell_of(e.pos) - Vector2i(5, 4), Vector2i(11, 9))
	var out: Array = []
	for y in range(inner.position.y + step / 2, inner.end.y, step):
		for x in range(inner.position.x + step / 2, inner.end.x, step):
			if _world().map.is_free(Vector2i(x, y)):
				out.append([VillageMap.center_of(Vector2i(x, y)), ((x - inner.position.x) / step + (y - inner.position.y) / step) % 2])
	if out.size() > CHECKER_MAX:  # arena grande: acendem as casas mais perto de quem luta
		var near := {}
		for tile: Array in out:
			near[tile[0]] = _away_from_fighters(tile[0])
		out.sort_custom(func(a: Array, b: Array) -> bool: return near[a[0]] < near[b[0]])
		out.resize(CHECKER_MAX)
	return out


func _away_from_fighters(pos: Vector2) -> float:
	var best := INF
	for pid: String in _module._players:
		var a: Dictionary = _world().actor(pid)
		if not a.is_empty() and not _module._players[pid].down:
			best = minf(best, pos.distance_to(a.position))
	return best


## A investida anda enquanto dura o ataque.
func advance(e: Dictionary, dt: float) -> void:
	var s := skill(e, e.attack)
	if s.get("kind", "") != "investida" or e.held > 0.0:
		return
	e.pos = _world().slide(e.pos, e.dir * float(s.speed) * dt)
	for pid: String in _module._players:
		if not e.struck.has(pid) and _module.brain.combat._can_hit(pid) and _module.touches(pid, e.pos, _module.strike_radius(e)):
			e.struck[pid] = true
			_module._hurt_player(pid, e.level, _module._enemy_damage(e) * float(s.mult), "", Ailments.blow(e, s))


## Em grupo, os golpes de área passam de um jogador para outro, começando pelo alvo.
func _share(target: Vector2, i: int) -> Vector2:
	var spots: Array = [target]
	for pid: String in standing():
		var pos: Vector2 = _world().actor(pid).position
		if pos.distance_to(target) > 40.0:
			spots.append(pos)
	return spots[i % spots.size()]


# --- Chefe aberto e escudo de runas


## Golpes de perto esquentam o chefe; os de longe, metade. Aberto, ele não revida.
func struck(e: Dictionary, pid: String, amount: int) -> void:
	if e.def.behavior != "chefe" or e.fades > 0.0 or e.open_left > 0.0 or not e.ward.is_empty():
		return
	var close: bool = _world().actor(pid).get("position", Vector2.INF).distance_to(e.pos) <= maxf(50.0, float(e.def.slam_radius))
	e.heat += minf(amount, e.max_hp * 0.04) * (1.0 if close else 0.5)


## Apanhou demais de uma vez: revida na hora, sem esperar a recarga. O aviso
## continua, então quem bate e sai não leva nada.
func provoked(e: Dictionary, foe: Dictionary) -> bool:
	return e.def.behavior == "chefe" and e.fades <= 0.0 and e.heat >= e.max_hp * float(rules().heat_pct) / 100.0 \
		and foe.distance <= maxf(50.0, float(e.def.slam_radius))


func answer(e: Dictionary) -> String:
	e.heat = 0.0
	return "bracos" if e.def.get("guardian", false) else "pancada"


## Abre a guarda por um instante depois de um golpe pesado.
func tire(e: Dictionary, seconds: float) -> void:
	if e.fades <= 0.0:
		_open(e, seconds)


## Cansado por alguns segundos: não ataca e leva mais dano.
func _open(e: Dictionary, seconds: float) -> void:
	e.open_left = seconds
	e.mood = "aberto"
	e.cooldown = maxf(e.cooldown, seconds)


func _raise_ward(e: Dictionary, s: Dictionary) -> void:
	e.warded = true
	var spots := _spots(e, int(s.count), 70.0)
	if spots.size() < int(s.count):
		return  # sala sem espaço: a luta segue sem escudo
	e.ward = {"spots": spots, "next": 0, "hold": 0.0, "left": float(s.seconds), "rule": s}
	e.mood = "escudo"
	_module.notice(e.pos, "%s Pisem na ordem!" % (s.name + ":"))
	_light(e)


## Runas no chão, com a da vez acesa. Vão pela rede junto com os perigos.
func _light(e: Dictionary) -> void:
	_clear_runes()
	for i in range(e.ward.next, e.ward.spots.size()):
		var kind := "runa_%d%s" % [i + 1, "_on" if i == e.ward.next else ""]
		_module.brain.combat.hazards.append(_module.brain.combat._hazard(kind, e.ward.spots[i], float(e.ward.rule.radius), 0.0, e.ward.left, 0.0, e))


func _clear_runes() -> void:
	_module.brain.combat.hazards = _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return not h.kind.begins_with("runa_"))


## Basta um jogador de pé para apagar todas, e o tempo sempre acaba com o escudo.
func _tick_open(e: Dictionary, dt: float) -> void:
	if e.open_left > 0.0:
		e.open_left -= dt
		if e.open_left <= 0.0 and e.mood == "aberto":
			e.mood = ""
	if e.ward.is_empty():
		return
	e.ward.left -= dt
	if e.state == _module.State.DEFEATED or e.ward.left <= 0.0:
		_drop_ward(e)
		return
	var spot: Vector2 = e.ward.spots[e.ward.next]
	var here := standing().any(func(pid: String) -> bool:
		return _world().actor(pid).position.distance_to(spot) <= float(e.ward.rule.radius) + 4.0)
	e.ward.hold = e.ward.hold + dt if here else 0.0
	if e.ward.hold < float(e.ward.rule.hold_s):
		return
	e.ward.hold = 0.0
	e.ward.next += 1
	_module.events.append({"type": "pulse", "pos": spot, "radius": 26.0, "element": "luz"})
	if e.ward.next < e.ward.spots.size():
		_light(e)
		return
	var seconds := float(e.ward.rule.open_s)
	_drop_ward(e)
	_module.notice(e.pos, "O escudo caiu!")
	_open(e, seconds)


func _drop_ward(e: Dictionary) -> void:
	e.ward = {}
	if e.mood == "escudo":
		e.mood = ""
	_clear_runes()


## Cópias fracas que atiram como o chefe e somem sozinhas.
func _split(e: Dictionary, s: Dictionary, target: Vector2) -> void:
	var turn: float = _module.rng.randf() * TAU
	var each: Array = standing() if s.get("each", false) else []
	var count := each.size() if not each.is_empty() else int(s.get("count", 1))
	for i in count:
		var center: Vector2 = target if each.is_empty() else _world().actor(each[i]).position
		var goal := center + Vector2.from_angle(turn + TAU * i / count) * 78.0
		var copy: Dictionary = _module.enemies[_module.spawn_enemy(e.type, _world().slide(e.pos, goal - e.pos), e.level)]
		copy.def = copy.def.duplicate(true)
		copy.def.damage = float(copy.def.damage) * float(s.mult)
		copy.def.erase("pulse")  # cópia não chama ajuda
		copy.max_hp = maxi(1, roundi(e.max_hp * float(s.hp)))
		copy.hp = copy.max_hp
		copy.fades = float(s.seconds)
		if not each.is_empty():
			copy.picked = each[i]
			copy.pick_left = float(s.seconds)
		copy.cooldown = 1.0 if s.together else 0.8 + 0.7 * i
		_module._set_state(copy, _module.State.CHASE)
		_module.join_room(copy.id, e.id)
		_module.events.append({"type": "puff", "pos": copy.pos})
	if s.together:
		e.cooldown = 1.0  # o chefe ataca junto com as cópias


func _row(e: Dictionary, s: Dictionary, dir: Vector2, count: int, step: float, delay: float, gap: float, damage: float) -> void:
	for i in count:
		var spot: Vector2 = e.pos + dir * step * (i + 1)
		if not _world().map.has_sight(e.pos, spot):
			return
		_leave(e, s, "trancas" if s.kind == "chicote" else "impacto", spot, delay + i * gap, 0.25, damage)


func _leave(e: Dictionary, s: Dictionary, kind: String, pos: Vector2, delay: float, left: float, damage: float) -> void:
	var h: Dictionary = _module.brain.combat._hazard(kind, pos, float(s.radius), delay, left, damage, e)
	h["by"] = s
	_module.brain.combat.hazards.append(h)


func _around(center: Vector2, spread: float) -> Vector2:
	return _world().slide(center, Vector2.from_angle(_module.rng.randf() * TAU) * spread * _module.rng.randf_range(0.5, 1.0))


## Pontos espalhados pela sala, com distância mínima entre si quando dá.
func _spots(e: Dictionary, count: int, apart: float) -> Array:
	var inner := Rect2i(VillageMap.cell_of(e.pos) - Vector2i(5, 4), Vector2i(11, 9))
	var room: Dictionary = _module.room_of(e.id)
	if not room.is_empty():
		inner = room.rect.grow(-1)
	var out: Array = []
	for i in count * 12:
		var cell := inner.position + Vector2i(_module.rng.randi_range(0, inner.size.x - 1), _module.rng.randi_range(0, inner.size.y - 1))
		var spot := VillageMap.center_of(cell)
		if out.size() < count and _world().map.is_free(cell) and out.all(func(o: Vector2) -> bool: return o.distance_to(spot) >= apart):
			out.append(spot)
	while out.size() < count and apart <= 0.0:
		out.append(e.pos)
	return out


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for enemy in DataRegistry.list_defs("enemies"):
		if (enemy.behavior == "chefe") != DataRegistry.has_def("boss_lines", enemy.id):
			errs.append("falas de chefe não batem com %s" % enemy.id)
	for plan in DataRegistry.list_defs("boss_moves"):
		if DataRegistry.get_def("enemies", plan.id).get("behavior", "") != "chefe":
			errs.append("golpes de %s, que não é chefe" % plan.id)
		for mode: String in DungeonDifficulty.ORDER + (["dupla"] if plan.has("dupla") else []):
			for s: Dictionary in plan[mode]:
				if s.kind not in KINDS:
					errs.append("%s: golpe %s de tipo desconhecido" % [plan.id, s.id])
				for type: String in s.get("types", [s.type] if s.has("type") else []):
					if not DataRegistry.has_def("enemies", type):
						errs.append("%s chama %s, que não existe" % [plan.id, type])
	return errs
