class_name EliteModifier
extends RefCounted
## Módulo 06 — inimigos de elite e os seus modificadores (data/elites.json). Só o
## host decide; `elite` (lista de ids) e `fades` vão pela rede para o desenho.

## Segundos entre a cópia cair e sair da lista de criaturas.
const GONE_TIME := 1.5

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func blank() -> Dictionary:
	return {"elite": [], "fades": 0.0, "pulse": 0.0, "unhurt": 0.0, "copied": false}


## Sorteia os modificadores: um ou, no Destilado, até dois que combinem.
func roll() -> Array:
	var all := Array(DataRegistry.list_ids("elites"))
	var first: String = all[_module.rng.randi_range(0, all.size() - 1)]
	var out: Array = [first]
	if _module.difficulty().elite_mods > 1 and _module.rng.randf() < 0.5:
		var fits := all.filter(func(id: String) -> bool: return id != first and compatible(first, id))
		out.append(fits[_module.rng.randi_range(0, fits.size() - 1)])
	return out


static func compatible(a: String, b: String) -> bool:
	return b not in DataRegistry.get_def("elites", a).clash and a not in DataRegistry.get_def("elites", b).clash


## Transforma uma criatura comum em elite. `stronger` aumenta vida e dano; o elite
## de uma sala própria já vem com níveis a mais.
func crown(e: Dictionary, ids: Array, stronger := true) -> void:
	var rules := DataRegistry.get_def("balance", "inimigos")
	e.def = e.def.duplicate(true)
	e.def.elite = true
	e.elite = ids.duplicate()
	if stronger:
		var party: int = _module.waves.party() if _module.difficulty().id != "" else 1
		e.max_hp = roundi(e.max_hp * float(rules.elite_hp) * DungeonScaling.hp("elite", party) / DungeonScaling.hp("enemy", party))
		e.hp = e.max_hp
		e.def.damage = float(e.def.damage) * float(rules.elite_damage)
	for id: String in ids:
		var mod := DataRegistry.get_def("elites", id)
		for key: String in ["speed", "cooldown"]:
			e.def[key] = float(e.def[key]) * float(mod.get(key, 1.0))
		_hurry(e.def, float(mod.get("windup", 1.0)))
		if mod.has("taken"):
			e.def.push_pct = 0
		e.pulse = float(mod.get("every", 0.0)) * _module.rng.randf_range(0.5, 1.0)


func _hurry(def: Dictionary, factor: float) -> void:
	for part: Dictionary in [def] + def.get("moves", []):
		if part.has("windup"):
			part.windup = maxf(minf(DungeonDifficulty.MIN_WINDUP, part.windup), float(part.windup) * factor)


static func has(e: Dictionary, id: String) -> bool:
	return id in e.elite


func tick(dt: float) -> void:
	for e: Dictionary in _module.enemies.values():
		if e.state == _module.State.DEFEATED and e.fades > 0.0:
			e.fades = minf(e.fades, GONE_TIME) - dt
			if e.fades <= 0.0:
				_forget(e.id)
			continue
		if e.state in [_module.State.DEFEATED, _module.State.SPAWN]:
			continue
		if e.fades > 0.0:
			e.fades -= dt
			if e.fades <= 0.0:
				vanish(e)
			continue
		if e.elite.is_empty() or e.hen > 0.0:
			continue
		e.unhurt += dt
		e.pulse -= dt
		for id: String in e.elite:
			_act(e, DataRegistry.get_def("elites", id), dt)


func _act(e: Dictionary, mod: Dictionary, dt: float) -> void:
	match mod.id:
		"eletrico":
			if e.pulse <= 0.0 and e.state != _module.State.STUNNED and _someone_near(e.pos, 150.0):
				e.pulse = float(mod.every)
				var damage: float = float(mod.pulse_damage) * _module.difficulty().enemy_damage
				var h: Dictionary = _module.brain.combat._hazard("impacto", e.pos, float(mod.radius), float(mod.warn), 0.25, damage, e)
				h.element = "eletricidade"
				h.ailment = "queimadura"
				_module.brain.combat.hazards.append(h)
		"congelante":
			for pid: String in _world().player_ids():
				var p: Dictionary = _module.player(pid)
				if not p.is_empty() and _world().actor(pid).position.distance_to(e.pos) <= float(mod.radius) and _world().map.has_sight(e.pos, _world().actor(pid).position):
					p.snare = maxf(p.snare, 0.2)
		"regenerador":
			if e.unhurt >= float(mod.calm) and e.hp < e.max_hp and not _module.domain.dry(e):
				# Vida é inteira: junta a fração em `heal_left`.
				e["heal_left"] = e.get("heal_left", 0.0) + e.max_hp * float(mod.pct) / 100.0 * dt
				var points := int(e.heal_left)
				e.heal_left -= points
				e.hp = mini(e.max_hp, e.hp + points)
		"sombrio":
			if e.pulse <= 0.0 and e.state in [_module.State.CHASE, _module.State.POSITIONING, _module.State.RECOVERY] and e.held <= 0.0 \
					and _someone_near(e.pos, 160.0):
				e.pulse = float(mod.every)
				_module.events.append({"type": "puff", "pos": e.pos})
				e.pos = _shadow_spot(e, float(mod.jump))
				_module.events.append({"type": "puff", "pos": e.pos})


## Um lado do alvo, a uma distância de quem ainda dá tempo de reagir.
func _shadow_spot(e: Dictionary, jump: float) -> Vector2:
	var foe: Dictionary = _module._foe_of(e)
	if foe.is_empty():
		return e.pos
	for i in 6:  # uma caixa no caminho pode parar o salto em cima do alvo
		var side: Vector2 = foe.pos.direction_to(e.pos).rotated(_module.rng.randf_range(1.2, 2.4) * (1.0 if _module.rng.randf() < 0.5 else -1.0))
		var spot: Vector2 = _world().slide(e.pos, (foe.pos + side * 40.0 - e.pos).limit_length(jump))
		if spot.distance_to(foe.pos) >= 26.0:
			return spot
	return e.pos


func _someone_near(pos: Vector2, reach: float) -> bool:
	return _module._nearest_player(pos).get("distance", INF) <= reach


## Quanto do golpe passa: a própria couraça e a proteção de um Guardião por perto.
func taken_mult(e: Dictionary) -> float:
	var out := 1.0
	for id: String in e.elite:
		out *= float(DataRegistry.get_def("elites", id).get("taken", 1.0))
	var guard := DataRegistry.get_def("elites", "guardiao")
	for other: Dictionary in _module.enemies.values():
		if other.id != e.id and has(other, "guardiao") and other.state != _module.State.DEFEATED \
				and other.pos.distance_to(e.pos) <= float(guard.radius):
			return out * float(guard.ally_taken)
	return out


## Depois de cada golpe recebido.
func struck(e: Dictionary) -> void:
	e.unhurt = 0.0
	var mod := DataRegistry.get_def("elites", "duplicador")
	if not has(e, "duplicador") or e.copied or e.hp <= 0 or e.hp > e.max_hp * float(mod.at):
		return
	e.copied = true
	var side := Vector2.from_angle(_module.rng.randf() * TAU) * 26.0
	var copy: Dictionary = _module.enemies[_module.spawn_enemy(e.type, _world().slide(e.pos, side), e.level)]
	copy.max_hp = maxi(1, roundi(copy.max_hp * float(mod.hp)))
	copy.hp = copy.max_hp
	copy.fades = float(mod.seconds)
	_module.join_room(copy.id, e.id)
	_module._set_state(copy, _module.State.CHASE)
	_module.events.append({"type": "puff", "pos": copy.pos})


## A cópia some sem deixar nada.
func vanish(e: Dictionary) -> void:
	_module.profiles.fell(e)
	e.fades = GONE_TIME  # continua marcada como cópia até sair da lista
	e.hp = 0
	e.claim = false
	_module._set_state(e, _module.State.DEFEATED)
	_module.events.append({"type": "puff", "pos": e.pos})


func _forget(eid: String) -> void:
	var room: Dictionary = _module.room_of(eid)
	if not room.is_empty():
		room.enemies.erase(eid)
	_module.enemies.erase(eid)


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
