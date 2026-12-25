extends RefCounted
## Guardião das Rachaduras, o chefe da missão do Taroba. Três golpes em rodízio,
## todos com aviso: chifrada em linha, braços que saem do chão e anel de fogo com
## uma abertura. O anfitrião simula; a cena lê `cracks` e `rings`.
const MOVES := ["chifrada", "bracos", "anel"]
const CHARGE_SPEED := 240.0
const CHARGE_TIME := 0.9
const CAST_TIME := 0.8
const WALL_STUN := 2.4       # bater na parede deixa o chefe tonto e aberto
const CRACK_WARNING := 1.0
const CRACK_LINGER := 0.6
const CRACK_REACH := 13.0
const RING_START := 22.0
const RING_END := 176.0
const RING_SPEED := 68.0
const RING_BAND := 7.0
const GAP := 80.0            # abertura do anel, em graus
const GAP_RAGED := 60.0

var cracks: Array = []  # {pos, left, level, damage}
var rings: Array = []   # {pos, radius, gap, wide, level, damage, struck}
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func reset() -> void:
	cracks.clear()
	rings.clear()


func choice(e: Dictionary) -> String:
	return MOVES[int(e.casts) % MOVES.size()]


func attack(e: Dictionary) -> void:
	e.casts += 1
	e.struck = []
	e.timer = CHARGE_TIME if e.attack == "chifrada" else CAST_TIME
	var damage: float = _combat._enemy_damage(e)
	match e.attack:
		"bracos":
			for pid: String in _standing():
				cracks.append(_crack(e, _pos(pid), damage))
			for i in 5 if e.raged else 3:
				var spot: Vector2 = e.pos + Vector2.from_angle(_combat.rng.randf() * TAU) * _combat.rng.randf_range(30.0, 90.0)
				if _combat._map.is_free(VillageMap.cell_of(spot)):
					cracks.append(_crack(e, spot, damage))
		"anel":
			var side: float = _combat.rng.randf_range(0.8, 2.0) * (1.0 if _combat.rng.randf() < 0.5 else -1.0)
			rings.append({"pos": e.pos, "radius": RING_START, "gap": e.dir.angle() + side,
				"wide": GAP_RAGED if e.raged else GAP, "level": e.level, "damage": damage, "struck": []})


## Anel pequeno do Cadeado Zangado, com a mesma abertura de lado.
func ring(e: Dictionary, wide: float, end: float, damage: float) -> void:
	var side: float = _combat.rng.randf_range(0.8, 2.0) * (1.0 if _combat.rng.randf() < 0.5 else -1.0)
	rings.append({"pos": e.pos, "radius": 12.0, "gap": e.dir.angle() + side, "wide": wide, "end": end,
		"level": e.level, "damage": damage, "struck": []})


func _crack(e: Dictionary, pos: Vector2, damage: float) -> Dictionary:
	return {"pos": pos, "left": CRACK_WARNING, "level": e.level, "damage": damage}


## Corrida da chifrada: quebra caixas, fere uma vez cada jogador e para na parede.
func charge(e: Dictionary, dt: float) -> void:
	if e.held > 0.0:
		return
	_combat.crates.blast(e.pos + e.dir * 12.0, 12.0)
	var step := CHARGE_SPEED * dt
	var next: Vector2 = _combat._world().slide(e.pos, e.dir * step)
	var stopped: bool = next.distance_to(e.pos) < step * 0.3
	e.pos = next
	for pid: String in _standing():
		if pid not in e.struck and _combat.touches(pid, e.pos, _combat._radius(e)):
			e.struck.append(pid)
			_combat._hurt_player(pid, e.level, _combat._enemy_damage(e), "", Ailments.blow(e))
	if stopped:
		_combat.events.append({"type": "slam", "pos": e.pos, "amount": 0, "crit": false, "element": "terra", "radius": 24.0})
		_combat._set_state(e, _combat.State.STUNNED, WALL_STUN)
		_combat.bosses.tire(e, WALL_STUN)


## Fim do corredor da chifrada. As caixas não o encurtam, porque ela as quebra.
func lane_end(e: Dictionary) -> Vector2:
	var map := _combat._map if _combat._map != null else _combat._world().map as VillageMap
	var crates: Dictionary = (map as DungeonMap).crates if map is DungeonMap else {}
	var length := 0.0
	while length < CHARGE_SPEED * CHARGE_TIME:
		var cell := VillageMap.cell_of(e.pos + e.dir * (length + 8.0))
		if not map.is_free(cell) and not crates.has(cell):
			break
		length += 4.0
	return e.pos + e.dir * length


func tick(dt: float) -> void:
	if cracks.is_empty() and rings.is_empty():
		return
	if not _combat.enemies.values().any(func(e: Dictionary) -> bool:
			return (e.def.get("guardian", false) or e.def.get("herald", {}).get("kind", "") == "anel") and e.state != _combat.State.DEFEATED):
		reset()  # o chefe caiu: nada dele fere mais
		return
	for crack: Dictionary in cracks:
		var before: float = crack.left
		crack.left -= dt
		if before > 0.0 and crack.left <= 0.0:
			for pid: String in _standing():
				if _combat.touches(pid, crack.pos, CRACK_REACH):
					_combat._hurt_player(pid, crack.level, crack.damage, "sombra")
	cracks = cracks.filter(func(c: Dictionary) -> bool: return c.left > -CRACK_LINGER)
	for ring: Dictionary in rings:
		var before: float = ring.radius
		ring.radius += RING_SPEED * dt
		for pid: String in _standing():
			var away: Vector2 = _pos(pid) - ring.pos
			if pid in ring.struck or away.length() < before - RING_BAND or away.length() > ring.radius + RING_BAND:
				continue
			if rad_to_deg(absf(angle_difference(away.angle(), ring.gap))) > ring.wide / 2.0:
				ring.struck.append(pid)
				_combat._hurt_player(pid, ring.level, ring.damage, "fogo", {"ailment": "queimadura"})
	rings = rings.filter(func(r: Dictionary) -> bool: return r.radius < r.get("end", RING_END))


func _standing() -> Array:
	return _combat._players.keys().filter(func(pid: String) -> bool:
		return not _combat._players[pid].down and not _combat._world().actor(pid).is_empty())


func _pos(pid: String) -> Vector2:
	return _combat._world().actor(pid).position


func snapshot() -> Array:
	return [cracks.map(func(c: Dictionary) -> Array: return [c.pos, c.left]),
		rings.map(func(r: Dictionary) -> Array: return [r.pos, r.radius, r.gap, r.wide])]


func apply(data: Array) -> void:
	cracks = data[0].map(func(c: Array) -> Dictionary: return {"pos": c[0], "left": c[1]})
	rings = data[1].map(func(r: Array) -> Dictionary: return {"pos": r[0], "radius": r[1], "gap": r[2], "wide": r[3]})


## Entre dois estados do anfitrião, o cliente continua o movimento.
func advance(dt: float) -> void:
	for crack: Dictionary in cracks:
		crack.left -= dt
	for ring: Dictionary in rings:
		ring.radius += RING_SPEED * dt
