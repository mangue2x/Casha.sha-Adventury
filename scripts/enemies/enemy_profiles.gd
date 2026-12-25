class_name EnemyProfiles
extends RefCounted
## Módulo 06 — jeito de cada inimigo (data/enemy_profiles.json, campo `profile` de
## data/enemies.json). Só o host decide. `mood` diz o que ele está fazendo agora e
## vai pela rede para o desenho:
##   fuga, roubo, furia, emboscada, ordem, area, busca ou caixa ("" = nada de especial).
##
## O protetor escolhe o lugar em EnemyCoordinator e o curandeiro cura em
## EnemyStateMachine; aqui ficam os outros.

const POOLS_MAX := 4        # áreas de controlador ao mesmo tempo
const COVER_TRIES := 16
const WAIT := 0.6           # tempo entre duas procuras de esconderijo

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func blank() -> Dictionary:
	return {"mood": "", "mood_left": 0.0, "mood_rest": 0.0, "bag": 0, "bag_of": "", "goal": Vector2.INF, "route": [], "detour": 0.0}


static func of(e: Dictionary) -> Dictionary:
	return DataRegistry.get_def("enemy_profiles", e.def.profile) if e.def.has("profile") else {}


static func is_hidden(e: Dictionary) -> bool:
	return e.get("mood", "") in ["caixa", "fora"]  # "fora": escondido no domínio do chefe


## Um mímico pode começar a sala fingindo que é uma caixa.
func disguise(e: Dictionary) -> void:
	var rules := of(e)
	if rules.get("id", "") == "mimico" and e.elite.is_empty() and _module.rng.randf() * 100.0 < float(rules.chance_pct):
		e.mood = "caixa"


## true quando o perfil já decidiu o que a criatura faz neste passo.
func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	var rules := of(e)
	if rules.is_empty():
		return false
	var S: Dictionary = _module.State
	if e.mood == "caixa":
		if _discovered(e, foe, float(rules.wake)):
			_reveal(e)
		return true
	e.mood_rest = maxf(0.0, e.mood_rest - dt)
	e.mood_left = maxf(0.0, e.mood_left - dt)
	if rules.id == "berserker" and e.mood == "" and e.hp <= e.max_hp * float(rules.at):
		e.mood = "furia"
		_module.notice(e.pos, "Ficou furioso!")
	if e.mood == "furia":
		e.cooldown = maxf(0.0, e.cooldown - dt * float(rules.haste))
		return false
	if foe.is_empty() or foe.has("decoy") or e.state not in [S.CHASE, S.POSITIONING]:
		if e.state in [S.STUNNED, S.IDLE]:
			_calm(e, rules)
		return false
	match rules.id:
		"covarde":
			if e.mood == "" and e.mood_rest <= 0.0 and e.hp <= e.max_hp * float(rules.at):
				_start(e, "fuga", float(rules.seconds), "Ai, minha mãe!")
			return _flee(e, foe, rules, dt)
		"ladrao":
			return _flee(e, foe, rules, dt)
		"estrategista":
			return _command(e, foe, sees, rules)
		"emboscador":
			return _ambush(e, foe, rules, dt)
		"controlador":
			return _control(e, foe, sees, rules)
		"cacador":
			return _hunt(e, foe, sees, rules, dt)
	return false


## Velocidade a mais do que está fazendo agora.
func speed_mult(e: Dictionary) -> float:
	return float(of(e).get("speed", 1.0)) if e.mood in ["furia", "fuga", "roubo", "emboscada"] else 1.0


# --- Ladrão


## Um golpe de contato acertou: o ladrão leva algumas moedas e foge. Elas ficam
## presas em `robbed`, sem sair da ficha, e voltam quando ele cai ou o mapa muda.
func landed(e: Dictionary, pid: String, before: float) -> void:
	var rules := of(e)
	var p: Dictionary = _module.player(pid)
	if rules.get("id", "") != "ladrao" or e.bag > 0 or e.fades > 0.0 or p.hp + p.shield >= before:
		return
	var coins: int = ModuleRegistry.get_module("shops").coins(pid)
	var taken := mini(int(rules.coins), ceili(coins * float(rules.part)))
	if taken <= 0:
		return
	p.robbed += taken
	e.bag = taken
	e.bag_of = pid
	_start(e, "roubo", float(rules.seconds), "Levou %d moedas!" % taken)


## A criatura caiu: devolve o que carregava.
func fell(e: Dictionary) -> void:
	var p: Dictionary = _module.player(e.bag_of) if e.bag > 0 else {}
	if not p.is_empty():
		p.robbed = maxi(0, p.robbed - e.bag)
		_module.notice(e.pos + Vector2(0, -10), "Recuperou %d moedas!" % e.bag)
	e.merge(blank(), true)


# --- Passos


func _start(e: Dictionary, mood: String, seconds: float, text := "") -> void:
	e.mood = mood
	e.mood_left = seconds
	_module.brain.coordinator.release(e)
	if text != "":
		_module.notice(e.pos, text)


func _calm(e: Dictionary, rules: Dictionary) -> void:
	if e.mood != "":
		e.mood = ""
		e.mood_rest = float(rules.get("rest", 6.0))
		e.goal = Vector2.INF


## Foge do alvo; encurralado ou passado o tempo, volta a lutar.
func _flee(e: Dictionary, foe: Dictionary, rules: Dictionary, dt: float) -> bool:
	if e.mood not in ["fuga", "roubo"]:
		return false
	var from: Vector2 = e.pos
	e.dir = foe.pos.direction_to(e.pos)
	_module._walk(e, _module.brain.coordinator.steer(e, e.dir), dt)
	var stuck: bool = e.held <= 0.0 and from.distance_to(e.pos) < _module._speed(e) * dt * 0.2
	if e.mood_left <= 0.0 or (stuck and foe.distance < 60.0):
		_calm(e, rules)
	return true


## Aponta o alvo e, no fim do gesto, libera a espera de até `allies` aliados. O
## limite de quem ataca junto e o aviso de cada golpe continuam valendo.
func _command(e: Dictionary, foe: Dictionary, sees: bool, rules: Dictionary) -> bool:
	if e.mood == "ordem":
		e.dir = e.pos.direction_to(foe.pos)
		if e.mood_left <= 0.0:
			_calm(e, rules)
			_module.events.append({"type": "pulse", "pos": e.pos, "radius": float(rules.radius) * 0.4, "element": "luz"})
			var side := 1.0
			for ally: Dictionary in _allies(e, float(rules.radius)).slice(0, int(rules.allies)):
				ally.cooldown = 0.0
				ally.orbit = side
				side = -side
		return true
	if e.mood_rest <= 0.0 and sees and e.cooldown > 0.0 and not _allies(e, float(rules.radius)).is_empty():
		_start(e, "ordem", float(rules.seconds), "Cerca aí!")
		return true
	return false


## Aliados na luta, do que esperaria mais para o que esperaria menos.
func _allies(e: Dictionary, reach: float) -> Array:
	var S: Dictionary = _module.State
	var out: Array = _module.enemies.values().filter(func(o: Dictionary) -> bool:
		return o.id != e.id and o.def.behavior != "chefe" and o.state in [S.CHASE, S.POSITIONING] and not is_hidden(o) \
			and o.pos.distance_to(e.pos) <= reach)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cooldown > b.cooldown)
	return out


## Chega por trás de um obstáculo quando há um perto do alvo.
func _ambush(e: Dictionary, foe: Dictionary, rules: Dictionary, dt: float) -> bool:
	var dungeon := _module._map as DungeonMap
	if e.mood != "emboscada":
		if e.mood_rest > 0.0 or foe.distance < float(rules.near) or dungeon == null:
			return false
		e.goal = _cover(e, foe)
		e.mood_rest = WAIT
		if e.goal == Vector2.INF:
			return false
		_start(e, "emboscada", float(rules.seconds))
		e.route = []
	if e.mood_left <= 0.0 or foe.distance < float(rules.near) * 0.6 or e.pos.distance_to(e.goal) < 8.0:
		_calm(e, rules)
		return false
	if e.detour <= 0.0 or e.route.is_empty():
		e.route = dungeon.route(VillageMap.cell_of(e.pos), VillageMap.cell_of(e.goal))
		e.detour = WAIT
		if e.route.is_empty():
			_calm(e, rules)
			return false
	e.dir = e.pos.direction_to(VillageMap.center_of(e.route[0]))
	_module._walk(e, e.dir, dt)
	return true


## Ponto livre em volta do alvo que ele não enxerga, o mais perto daqui.
func _cover(e: Dictionary, foe: Dictionary) -> Vector2:
	var best := Vector2.INF
	for i in COVER_TRIES:
		var cell := VillageMap.cell_of(foe.pos + Vector2.from_angle(TAU * i / COVER_TRIES) * (52.0 + 22.0 * (i % 2)))
		var spot := VillageMap.center_of(cell)
		if _module._map.is_free(cell) and not _module._map.has_sight(foe.pos, spot) \
				and (best == Vector2.INF or e.pos.distance_to(spot) < e.pos.distance_to(best)):
			best = spot
	return best


## Deixa no chão uma área que avisa, dura pouco e atrapalha.
func _control(e: Dictionary, foe: Dictionary, sees: bool, rules: Dictionary) -> bool:
	var brain: EnemyCombat = _module.brain.combat
	if e.mood == "area":
		if e.mood_left <= 0.0:
			_calm(e, rules)
			brain.hazards.append(brain._hazard(rules.hazard, foe.pos, float(rules.radius),
				float(rules.delay), float(rules.lasts), _module._enemy_damage(e) * float(rules.mult), e))
		return true
	var pools := brain.hazards.filter(func(h: Dictionary) -> bool: return h.kind in EnemyCombat.LASTING).size()
	if e.mood_rest <= 0.0 and sees and foe.distance <= float(rules.reach) and pools < POOLS_MAX and _module._map.has_sight(e.pos, foe.pos):
		_start(e, "area", float(rules.seconds))
		e.dir = e.pos.direction_to(foe.pos)
		return true
	return false


## Na rua, vai até onde viu o alvo pela última vez e olha em volta. Os humanoides
## já investigam; o caçador só insiste mais (EnemyStateMachine).
func _hunt(e: Dictionary, foe: Dictionary, sees: bool, rules: Dictionary, dt: float) -> bool:
	if EnemyBase.is_one(e):
		return false
	if sees:
		e.seen_at = foe.pos
		e.lost = 0.0
		_calm(e, rules)
		return false
	e.lost += dt
	if e.lost < float(rules.memory):
		return false
	if e.mood == "":
		_start(e, "busca", float(rules.seconds))
	if e.mood_left <= 0.0:
		_calm(e, rules)
		e.target = ""
		_module._set_state(e, _module.State.RETREAT, 6.0)
	elif e.pos.distance_to(e.seen_at) > 12.0:
		e.dir = e.pos.direction_to(e.seen_at)
		_module._walk(e, e.dir, dt * 0.8)
	else:
		e.dir = e.dir.rotated(dt * 2.5)
	return true


# --- Mímico


## Sozinho na sala ele se entrega: ninguém precisa procurar o último inimigo.
func _discovered(e: Dictionary, foe: Dictionary, wake: float) -> bool:
	if e.hp < e.max_hp or e.state != _module.State.IDLE or foe.get("distance", INF) <= wake:
		return true
	return _module.room_of(e.id).get("enemies", []).all(func(eid: String) -> bool:
		var other: Dictionary = _module.enemies[eid]
		return other.state == _module.State.DEFEATED or is_hidden(other))


func _reveal(e: Dictionary) -> void:
	e.mood = ""
	e.cooldown = maxf(e.cooldown, 1.0)  # o susto não vem junto com um golpe
	_module.events.append({"type": "puff", "pos": e.pos})
	_module.notice(e.pos, "Era um bicho!")
	_module._set_state(e, _module.State.DETECT, 0.6)


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("enemies"):
		if def.has("profile") and not DataRegistry.has_def("enemy_profiles", def.profile):
			errs.append("criatura %s com perfil inexistente %s" % [def.id, def.profile])
	return errs
