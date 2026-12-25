class_name WeaponSkills
extends RefCounted
## Módulo 06 — habilidades das armas fundidas (data/weapon_skills.json).
## A ativa sai pelo botão da arma e a recarga fica guardada na própria arma
## (`rest`): só anda com ela na mão. As passivas valem enquanto a arma está na
## mão. Roda só no host; a cena lê `zones` e os fatos do combate.

const AIM := 130.0        # até onde a habilidade procura um alvo
const AHEAD := 36.0       # sem alvo, ela sai à frente do jogador
const POOL_GAP := 26.0
const FACING := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}

## Efeitos que ficam no mapa: {skill, owner, pos, left, next, beat, raw, element, category, instance}.
var zones: Array = []

var _combat: GameModule
var _queue: Array = []  # [jogador, habilidade] que sai no próximo tick, junto dos outros fatos


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"attacking": false, "tap_left": 0.0, "swings": 0, "barrier_left": 0.0, "weapon_kills": 0, "skill_rest": 0.0}


func reset() -> void:
	zones.clear()
	_queue.clear()


## Habilidade ativa da arma na mão, ou vazio.
func active(pid: String) -> Dictionary:
	for id: String in _combat.weapon(pid).get("skills", []):
		var s := Fusion.skill(id)
		if s.get("active", false):
			return s
	return {}


## Números de uma passiva da arma na mão, ou vazio se ela não tiver.
func passive(pid: String, id: String) -> Dictionary:
	return Fusion.skill(id).params if id in _combat.weapon(pid).get("skills", []) else {}


## Potência da arma fundida: a maestria dela reforça só as habilidades.
func potency(w: Dictionary) -> float:
	return 1.0 + _combat._mastery_for(int(w.get("mastery", 0))) \
		* float(DataRegistry.get_def("balance", "ferraria").mastery_skill_pct) / 100.0


## Quanto a zona do Eclipse Total soma ao dano de quem a abriu, em %.
func ally_pct(pid: String) -> float:
	var best := 0.0
	for z: Dictionary in zones:
		var params: Dictionary = Fusion.skill(z.skill).params
		if z.owner == pid and params.has("ally_damage_pct") \
				and _world().actor(pid).position.distance_to(z.pos) <= float(params.radius):
			best = maxf(best, float(params.ally_damage_pct))
	return best


func tick(pid: String, p: Dictionary, dt: float) -> void:
	p.barrier_left = maxf(0.0, p.barrier_left - dt)
	p.tap_left = maxf(0.0, p.tap_left - dt)
	var w: Dictionary = _combat.held(pid)
	if w.has("rest"):
		w.rest = float(w.rest) - dt
		if w.rest <= 0.0:
			w.erase("rest")
	p.skill_rest = float(w.get("rest", 0.0))


# --- Ativa


func use(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if p.down:
		return Intent.fail("down")
	var s := active(pid)
	if s.is_empty():
		return Intent.fail("no_skill")
	var w: Dictionary = _combat.held(pid)
	if float(w.get("rest", 0.0)) > 0.0:
		return Intent.fail("cooldown")
	w["rest"] = float(s.recharge)
	p.skill_rest = w.rest
	_queue.append([pid, s])
	return Intent.ok({"player_id": pid, "skill": s.id})


func _cast(pid: String, s: Dictionary) -> void:
	var a: Dictionary = _world().actor(pid)
	var pos: Vector2 = a.position
	var target := _aim(pid, pos)
	var dir: Vector2 = FACING[a.facing] if target.is_empty() else pos.direction_to(target.pos)
	var spot: Vector2 = _world().slide(pos, dir * AHEAD) if target.is_empty() else target.pos
	var params: Dictionary = s.params
	var w: Dictionary = _combat.weapon(pid)
	var hit := {"skill": s.id, "owner": pid, "category": w.category, "instance": w.instance_id,
		"element": _combat._weapon_element(pid, w), "raw": _raw(pid, w) * float(params.power)}
	_combat.notice(pos, s.name)
	match str(params.shape):
		"zona", "aliados":
			var pools := int(params.get("pools", 1))
			for i in pools:
				var at: Vector2 = pos if params.get("follow", false) else spot
				if pools > 1:
					at += Vector2.from_angle(TAU * i / pools) * POOL_GAP
				zones.append(hit.merged({"pos": at, "left": float(params.duration), "next": 0.2, "beat": 0}))
		"linha":
			_line(hit, s, pos, dir)
		"explosao":
			_fact("burst", spot, {"radius": float(params.radius), "skill": s.id})
			_combat.crates.blast(spot, float(params.radius))
			for e in _near(spot, float(params.radius)):
				_strike(e, hit, s, 0, spot)
		"cadeia":
			if target.is_empty():
				_fact("chain", pos, {"points": [pos, spot], "skill": s.id})
			else:
				_chain(pos, target, hit, s, int(params.jumps), float(params.radius))


## Alvo escolhido, se estiver perto, ou a criatura mais próxima.
func _aim(pid: String, pos: Vector2) -> Dictionary:
	var chosen: Dictionary = _combat.enemies.get(_combat.player(pid).target, _combat.enemies.get(_combat.player(pid).aim, {}))
	if not chosen.is_empty() and chosen.state != _combat.State.DEFEATED and pos.distance_to(chosen.pos) <= AIM \
			and _combat._map.has_sight(pos, chosen.pos):
		return chosen
	return _combat.enemies.get(_combat.nearest_enemy(pos, AIM), {})


func _raw(pid: String, w: Dictionary) -> float:
	var stats: Dictionary = _combat._stats(pid)
	return (float(w.damage) * int(w.pellets) + stats.damage_bonus * float(w.strength)) \
		* _combat.damage_mult(pid, w.stat == "magico") * potency(w)


func _near(pos: Vector2, radius: float) -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool:
		return e.state != _combat.State.DEFEATED and pos.distance_to(e.pos) <= radius + _combat._radius(e) \
			and _combat._map.has_sight(pos, e.pos))


func _line(hit: Dictionary, s: Dictionary, pos: Vector2, dir: Vector2) -> void:
	var end := pos
	while end.distance_to(pos) < float(s.params.length) and _combat._map.has_sight(pos, end + dir * 4.0):
		end += dir * 4.0
	_combat.crates.shot(end + dir * 4.0)
	_fact("beam", pos, {"to": end, "width": float(s.params.width), "skill": s.id})
	for e: Dictionary in _combat.enemies.values():
		var closest := Geometry2D.get_closest_point_to_segment(e.pos, pos, end)
		if e.state != _combat.State.DEFEATED and closest.distance_to(e.pos) <= float(s.params.width) / 2.0 + _combat._radius(e):
			_strike(e, hit, s, 0, pos)


## Salta de criatura em criatura, sem repetir.
func _chain(from: Vector2, first: Dictionary, hit: Dictionary, s: Dictionary, jumps: int, reach: float) -> void:
	var points := [from]
	var done := {}
	var e := first
	for i in jumps:
		points.append(e.pos)
		done[e.id] = true
		var at: Vector2 = e.pos
		_strike(e, hit, s, i, at)
		var options := _near(at, reach).filter(func(o: Dictionary) -> bool: return not done.has(o.id))
		if options.is_empty():
			break
		options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.distance_to(a.pos) < at.distance_to(b.pos))
		e = options[0]
	_fact("chain", from, {"points": points, "skill": s.id})


## Dano e efeitos de um pulso. Chefes resistem ao controle como já resistem ao
## atordoamento.
func _strike(e: Dictionary, hit: Dictionary, s: Dictionary, beat: int, center: Vector2) -> void:
	var params: Dictionary = s.params
	var kinds: Array = params.get("alternate_elements", s.elements)
	var control := float(e.def.get("stun_pct", 100)) / 100.0
	var time := float(params.get("tick", 1.0)) * 1.3 * control
	if params.get("hold", false):
		e.held = maxf(e.held, time)
	if params.get("blind", false):
		e.blind = maxf(e.blind, time)
	if params.has("weaken_pct"):
		e.weak = maxf(e.weak, time)
		e.weak_pct = float(params.weaken_pct)
	e.slow = maxf(e.slow, float(params.get("slow", 0.0)))
	var pull := minf(float(params.get("pull", 0.0)), maxf(0.0, center.distance_to(e.pos) - 12.0))
	_combat.strike(e, hit.owner, {"raw": hit.raw, "crit": false, "element": hit.element if kinds.is_empty() else kinds[beat % kinds.size()],
		"push": e.pos.direction_to(center) * pull, "stun": float(params.get("stun", 0.0)), "category": hit.category, "instance": hit.instance})


func tick_zones(dt: float) -> void:
	for cast: Array in _queue:
		if not _combat.player(cast[0]).is_empty():
			_cast(cast[0], cast[1])
	_queue.clear()
	for z: Dictionary in zones:
		var s := Fusion.skill(z.skill)
		z.left -= dt
		z.next -= dt
		if s.params.get("follow", false):
			var a: Dictionary = _world().actor(z.owner)
			if a.is_empty() or _combat.player(z.owner).get("down", true):
				z.left = 0.0
				continue
			z.pos = a.position
		if z.next > 0.0:
			continue
		z.next += float(s.params.tick)
		var near := _near(z.pos, float(s.params.radius))
		if s.params.shape == "aliados":  # cada aliado bate em um
			near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return z.pos.distance_to(a.pos) < z.pos.distance_to(b.pos))
			near.resize(mini(near.size(), int(s.params.amount)))
		for e: Dictionary in near:
			_strike(e, z, s, z.beat, z.pos)
		z.beat += 1
	zones = zones.filter(func(z: Dictionary) -> bool: return z.left > 0.0)


# --- Passivas


## Um ataque saiu: Impacto Brutal e Raio Encadeado contam os golpes.
func on_attack(pid: String, target: Dictionary, pos: Vector2, dir: Vector2) -> void:
	var p: Dictionary = _combat.player(pid)
	p.swings += 1
	for id: String in ["impacto_brutal", "raio_encadeado"]:
		var params := passive(pid, id)
		if params.is_empty() or p.swings % int(params.every) != 0:
			continue
		var s := Fusion.skill(id)
		var hit := _passive_hit(pid, params)
		var spot: Vector2 = pos + dir * 20.0 if target.is_empty() else target.pos
		if id == "impacto_brutal":
			_fact("burst", spot, {"radius": float(params.radius), "skill": id})
			for e in _near(spot, float(params.radius)):
				_strike(e, hit, s, 0, e.pos)
		elif not target.is_empty() and target.state != _combat.State.DEFEATED:
			_chain(pos, target, hit, s, int(params.jumps), float(params.radius))


func _passive_hit(pid: String, params: Dictionary) -> Dictionary:
	var w: Dictionary = _combat.weapon(pid)
	return {"owner": pid, "category": w.category, "instance": w.instance_id, "element": _combat._weapon_element(pid, w),
		"raw": _raw(pid, w) * float(params.power)}


## Multiplicador da Execução Arcana neste golpe.
func hit_mult(w: Dictionary, e: Dictionary) -> float:
	if "execucao_arcana" not in w.get("skills", []):
		return 1.0
	var params: Dictionary = Fusion.skill("execucao_arcana").params
	return 1.0 + float(params.damage_pct) / 100.0 if e.hp < e.max_hp * float(params.below_pct) / 100.0 else 1.0


## Marca Flamejante: o terceiro golpe no mesmo alvo explode.
func on_hit(pid: String, w: Dictionary, e: Dictionary) -> void:
	if "marca_flamejante" not in w.get("skills", []):
		return
	var s := Fusion.skill("marca_flamejante")
	e.marks[pid] = int(e.marks.get(pid, 0)) + 1
	if e.marks[pid] < int(s.params.hits):
		return
	e.marks.erase(pid)
	_fact("burst", e.pos, {"radius": float(s.params.radius), "skill": s.id})
	var hit := {"owner": pid, "category": w.category, "instance": w.instance_id, "element": "fogo", "raw": _raw(pid, w) * float(s.params.power)}
	for other in _near(e.pos, float(s.params.radius)):
		_strike(other, hit, s, 0, other.pos)


## Vitória com uma arma fundida: maestria dela e Absorção.
func on_defeat(pid: String, instance_id: String) -> void:
	var w: Dictionary = _forge().find(pid, instance_id)
	if not w.get("fused", false):
		return
	w.mastery = int(w.mastery) + 1
	if "absorcao" not in w.skills or not _combat._players.has(pid):
		return
	var params: Dictionary = Fusion.skill("absorcao").params
	var p: Dictionary = _combat.player(pid)
	p.weapon_kills += 1
	if p.weapon_kills % int(params.kills) == 0 and not p.down:
		p.shield = minf(p.max_shield, p.shield + float(params.shield))
		_combat.notice(_world().actor(pid).position, "Absorção!")


## Barreira Espiritual: true se ela engoliu este golpe.
func absorbs(pid: String) -> bool:
	var params := passive(pid, "barreira_espiritual")
	var p: Dictionary = _combat.player(pid)
	if params.is_empty() or p.barrier_left > 0.0:
		return false
	p.barrier_left = float(params.every_s)
	return true


## Lâmina Guardiã: durante o ataque, pode desviar um projétil.
func deflects(pid: String) -> bool:
	var params := passive(pid, "lamina_guardia")
	return not params.is_empty() and _combat.player(pid).attack_left > 0.0 and _combat.rng.randf() * 100.0 < float(params.chance)


func _fact(type: String, pos: Vector2, extra: Dictionary) -> void:
	_combat.events.append({"type": type, "pos": pos, "amount": 0, "crit": false, "element": ""}.merged(extra))


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")
