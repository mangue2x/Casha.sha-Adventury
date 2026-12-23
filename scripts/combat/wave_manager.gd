class_name WaveManager
extends RefCounted
## Módulo 06 — ondas das salas de luta (data/wave_templates.json e
## data/dungeon_scaling.json). O orçamento da sala é calculado uma vez, quando a
## porta fecha, e só então repartido. Só o host decide; `view` é o que a tela
## mostra e o que vai para o amigo. Sala de chefe não tem ondas.

enum Step {IDLE, ENTERING, PREPARING, WAVE_START, WAVE_ACTIVE, WAVE_CLEAR, INTERMISSION, NEXT_WAVE, ROOM_CLEAR, REWARD, EXIT_UNLOCKED, FAILED}

## Objetivos que acabam sem ninguém de pé, e por isso combinam com ondas. Os
## outros já têm o próprio ritmo.
const GOALS := ["", "invasao", "resgate", "mecanismos", "escuridao", "instavel"]
const LIKE_ROLE := {"perseguidor": "frente", "investida": "flanco", "atirador": "distancia"}
const REDRAWS := 6

## Só no host, da porta fechada até a sala abrir: {room, party, waved, ...}, ou {}.
var now := {}
## {step, wave, total, left, timer, spots, warns}, ou {}.
var view := {}

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


func reset() -> void:
	now = {}
	view = {}


static func rules() -> Dictionary:
	return DataRegistry.get_def("wave_templates", "regras")


# --- Começo da sala


## A porta fechou: o tamanho do grupo fica registrado para a sala toda.
func enter(room: Dictionary) -> void:
	reset()
	now = {"room": room, "party": DungeonScaling.size_of(_module._players.size()), "waved": false, "step": Step.ENTERING}


## Tamanho do grupo que vale para quem nasce agora.
func party() -> int:
	return now.party if not now.is_empty() else DungeonScaling.size_of(_module._players.size())


## Esta sala tem ondas? Só com dificuldade escolhida.
func fits(room: Dictionary) -> bool:
	return _module.difficulty().id != "" and (room.kind == "elite" or (room.kind == "combate" and room.goal in GOALS))


static func size_group(room: Dictionary) -> String:
	return "elite" if room.kind == "elite" else DataRegistry.get_def("room_shapes", room.shape).group


## Reparte o orçamento e solta a primeira onda. `leader` é o elite da sala de
## elite ({type, level}), que chega na última.
func start(level: int, types: Array, leader := {}) -> void:
	var room: Dictionary = now.room
	now.step = Step.PREPARING
	var group := size_group(room)
	var span := DungeonScaling.waves(group, now.party)
	var total := mini(_module.rng.randi_range(span.x, span.y), _most_waves())
	if room.goal == "invasao":
		total = int(DataRegistry.get_def("room_goals", "invasao").params.waves)
	var amount: float = DungeonScaling.solo(group) * _module.difficulty().enemy_count * DungeonScaling.mult("enemies", now.party)
	var budget := maxi(total, _module.goals.crowd(room, roundi(amount)))
	now.merge({"waved": true, "level": level, "types": types, "wave": 0, "total": total, "budget": budget,
		"sizes": split(budget, kinds(total)), "scale": now.party, "queue": [], "coming": [], "left": 0.0, "waited": 0.0,
		"leader": leader, "last_mix": {}, "crowned": 0, "back": Step.IDLE, "check": 1.0, "lost": {}, "time": 0.0, "arrived": 0, "formation": ""}, true)
	_draw_wave()
	for entry: Dictionary in _take(_limit()):
		_arrive(entry, _module._spot_in(room))
	_begin()


static func kinds(total: int) -> Array:
	return rules().order[total - 1]


func _most_waves() -> int:
	var dungeon := _module._map as DungeonMap
	var def := DataRegistry.get_def("expeditions", dungeon.expedition if dungeon.expedition != "" else "ruinas_antigas")
	return int(def.get("waves_max", 4))


## Divide sem perder nem criar ninguém, e nenhuma onda fica vazia.
static func split(budget: int, templates: Array) -> Array:
	var weights: Array = templates.map(func(id: String) -> float: return float(DataRegistry.get_def("wave_templates", id).weight))
	var whole := 0.0
	for weight: float in weights:
		whole += weight
	var out: Array = []
	var given := 0
	var sum := 0.0
	for i in weights.size():
		sum += weights[i]
		var after := weights.size() - 1 - i  # uma vaga guardada para cada onda que falta
		var upto := clampi(roundi(budget * sum / whole), given + 1, maxi(given + 1, budget - after))
		out.append(upto - given)
		given = upto
	return out


## A sala vira uma luta só: a sobrevivência traz os próprios reforços.
func stop() -> void:
	if now.get("waved", false):
		now.merge({"waved": false, "queue": [], "coming": []}, true)
	view = {}


# --- Consultas


## true enquanto ainda vem gente, mesmo sem ninguém de pé.
func pending() -> bool:
	return now.get("waved", false) and now.step not in [Step.ROOM_CLEAR, Step.REWARD, Step.EXIT_UNLOCKED]


func holds(room: Dictionary) -> bool:
	return pending() and now.room == room


func alive() -> int:
	return now.room.enemies.filter(func(eid: String) -> bool: return _module.enemies[eid].state != _module.State.DEFEATED).size()


func share(rank: String) -> float:
	if now.is_empty() or _module.difficulty().id == "":
		return 1.0
	return DungeonScaling.share(rank, now.party, now.waved)


# --- Passagem do tempo


func tick(dt: float) -> void:
	if now.is_empty():
		return
	# Quem sai alivia só as próximas ondas; quem volta conta a partir da sala seguinte.
	now.party = mini(now.party, DungeonScaling.size_of(_module._players.size()))
	if not now.waved:
		return
	_check_fall()
	match now.step:
		Step.WAVE_ACTIVE:
			_come(dt)
			_call_queue()
			_find_lost(dt)
			now.time += dt
			if now.queue.is_empty() and now.coming.is_empty():
				var left := alive()
				if left == 0 or (now.wave < now.total - 1 and _module.director.may_hurry(left)):
					_clear_wave()
		Step.INTERMISSION:
			_rest(dt)
	_show()


## Os últimos passos da sala, depois que ninguém mais vem.
func settle(room: Dictionary, step: Step) -> void:
	if not now.is_empty() and now.room == room:
		now.step = step


func ended(room: Dictionary) -> void:
	if not now.is_empty() and now.room == room:
		reset()


func _begin() -> void:
	now.step = Step.WAVE_START
	_tell("wave_last" if now.wave == now.total - 1 and now.total > 1 else "wave_start")
	if now.formation != "":
		_module.notice(VillageMap.center_of(now.room.rect.get_center()), now.formation + "!")
	now.step = Step.WAVE_ACTIVE
	_show()


func _clear_wave() -> void:
	now.step = Step.WAVE_CLEAR
	if now.wave >= now.total - 1:
		now.step = Step.ROOM_CLEAR
		_tell("room_clear")
		return
	_tell("wave_clear")
	now.wave += 1
	_draw_wave()
	now.step = Step.INTERMISSION
	now.left = _module.director.rest(float(rules().rest_s))
	now.waited = 0.0
	now.time = 0.0
	now.arrived = alive()
	# Os lugares da próxima onda aparecem durante a pausa inteira.
	for entry: Dictionary in _take(_limit() - alive()):
		_announce(entry, now.left)


## Com alguém sendo levantado, a próxima onda espera um pouco.
func _rest(dt: float) -> void:
	if now.left <= 1.0 and now.waited < float(rules().revive_wait_s) \
			and _module._players.values().any(func(p: Dictionary) -> bool: return p.helping):
		now.waited += dt
		return
	now.left -= dt
	for entry: Dictionary in now.coming:
		entry.left = now.left
	if now.left <= 0.0:
		now.step = Step.NEXT_WAVE
		_come(0.0)
		_begin()


func _check_fall() -> void:
	var fallen: bool = not _module._players.is_empty() and _module._players.values().all(func(p: Dictionary) -> bool: return p.down)
	if fallen and now.step != Step.FAILED:
		now.back = now.step
		now.step = Step.FAILED
	elif not fallen and now.step == Step.FAILED:
		now.step = now.back


# --- Chegada das criaturas


func _limit() -> int:
	return DungeonScaling.limit("active_enemies", now.party)


func _take(count: int) -> Array:
	var out: Array = now.queue.slice(0, count)
	now.queue = now.queue.slice(count)
	return out


func _announce(entry: Dictionary, seconds: float) -> void:
	entry["pos"] = _module._spot_in(now.room, now.coming.map(func(c: Dictionary) -> Vector2: return c.pos))
	entry["left"] = seconds
	entry["span"] = seconds
	now.coming.append(entry)


## Quem espera na fila ocupa o lugar de quem caiu, sempre com aviso.
func _call_queue() -> void:
	var places: int = _limit() - alive() - now.coming.size()
	if places <= 0 or now.queue.is_empty():
		return
	var wait := float(rules().warn_s)
	for entry: Dictionary in _take(places):
		_announce(entry, wait)
		wait += float(rules().gap_s)


func _come(dt: float) -> void:
	for entry: Dictionary in now.coming.duplicate():
		entry.left -= dt
		if entry.left <= 0.0:
			now.coming.erase(entry)
			_arrive(entry, entry.pos)


func _arrive(entry: Dictionary, pos: Vector2) -> void:
	now.arrived += 1
	var leads: bool = entry.get("rank", "") == "elite"
	var e: Dictionary = _module.arrive(now.room, entry.type, pos, entry.level, entry.get("rank", ""))
	_module._set_state(e, _module.State.SPAWN, EnemyBase.APPEAR_TIME)
	e.cooldown = maxf(e.cooldown, float(rules().grace_s))
	if leads or entry.elite:
		_module.elites.crown(e, _module.elites.roll(), not leads)
		_tell("elite")
	elif now.wave == 0:
		_module.profiles.disguise(e)  # só finge ser caixa quem já estava na sala
	if leads:
		e.rank = "elite"
		_module.notice(pos, "Elite: %s!" % e.def.name)
	if now.wave > 0:
		_module.events.append({"type": "puff", "pos": pos})


## Monta a onda atual inteira na fila.
func _draw_wave() -> void:
	var size: int = now.sizes[now.wave]
	if now.party < now.scale:
		size = maxi(1, roundi(size * DungeonScaling.mult("enemies", now.party) / DungeonScaling.mult("enemies", now.scale)))
	var template := DataRegistry.get_def("wave_templates", kinds(now.total)[now.wave])
	var picked: Array = []
	var mix := {}
	for i in REDRAWS:
		picked = _draw_types(size, template)
		mix = {}
		for type: String in picked:
			mix[type] = int(mix.get(type, 0)) + 1
		if mix != now.last_mix:  # nenhuma onda repete a anterior
			break
	var special: Dictionary = _module.quirks.formation(now.types) if now.wave == now.total - 1 and now.total > 1 else {}
	if not special.is_empty():
		picked = DungeonQuirks.fill(special.types, size, DungeonScaling.limit("healers", now.party))
	now.formation = special.get("name", "")
	now.last_mix = mix
	var places := mini(DungeonScaling.limit("elites", now.party), _module.difficulty().elite_max - now.crowned)
	now.queue = []
	for type: String in picked:
		var crowned: bool = places > 0 and _module.rng.randf() * 100.0 < _module.difficulty().elite_pct * float(template.elite)
		if crowned:
			places -= 1
			now.crowned += 1
		now.queue.append({"type": type, "level": now.level, "elite": crowned})
	if not now.leader.is_empty() and now.wave == now.total - 1:
		now.queue.push_front({"type": now.leader.type, "level": now.leader.level, "elite": false, "rank": "elite"})


static func role_of(type: String) -> String:
	var def := DataRegistry.get_def("enemies", type)
	return def.get("role", LIKE_ROLE.get(def.behavior, "frente"))


func _draw_types(size: int, template: Dictionary) -> Array:
	var out: Array = []
	var far := 0
	var healers := 0
	var far_most := maxi(1, floori(size * float(template.far_pct) / 100.0))
	for i in size:
		var total := 0.0
		var weights: Array = []
		for type: String in now.types:
			var role := role_of(type)
			var weight := float(template.roles.get(role, 1.0))
			if (role in EnemyBase.RANGED and far >= far_most) or (role == "apoio" and healers >= DungeonScaling.limit("healers", now.party)):
				weight = 0.0
			weights.append(weight)
			total += weight
		var pick: float = _module.rng.randf() * total
		var chosen: String = now.types[0]
		for k in weights.size():
			pick -= weights[k]
			if weights[k] > 0.0 and pick <= 0.0:
				chosen = now.types[k]
				break
		out.append(chosen)
		far += int(role_of(chosen) in EnemyBase.RANGED)
		healers += int(role_of(chosen) == "apoio")
	return out


## Uma vez por segundo: quem saiu da sala ou ficou preso volta para um lugar livre.
func _find_lost(dt: float) -> void:
	now.check -= dt
	if now.check > 0.0:
		return
	now.check = 1.0
	var dungeon := _module._map as DungeonMap
	for eid: String in now.room.enemies:
		var e: Dictionary = _module.enemies[eid]
		if e.state == _module.State.DEFEATED or EnemyProfiles.is_hidden(e):
			continue
		var cell := VillageMap.cell_of(e.pos)
		var lost: bool = not now.room.rect.has_point(cell) or not dungeon.is_free(cell)
		if not lost and e.hp == e.max_hp:  # intocada: pode ser que ninguém chegue até ela
			var foe: Dictionary = _module._nearest_player(e.pos)
			var goal := VillageMap.cell_of(foe.pos) if not foe.is_empty() else cell
			lost = goal != cell and dungeon.is_free(goal) and dungeon.route(cell, goal).is_empty()
		now.lost[eid] = int(now.lost.get(eid, 0)) + 1 if lost else 0
		if now.lost[eid] >= int(rules().lost_s):
			now.lost[eid] = 0
			_module.events.append({"type": "puff", "pos": e.pos})
			e.pos = _module._spot_in(now.room)
			_module.events.append({"type": "puff", "pos": e.pos})


# --- Tela e rede


func _tell(what: String) -> void:
	_module.events.append({"type": what, "pos": VillageMap.center_of(now.room.rect.get_center()), "amount": 0, "crit": false, "element": ""})


func _show() -> void:
	view = {"step": now.step, "wave": now.wave + 1, "total": now.total, "left": alive() + now.queue.size() + now.coming.size(),
		"timer": maxf(0.0, now.left) if now.step == Step.INTERMISSION else 0.0,
		"spots": PackedVector2Array(now.coming.map(func(c: Dictionary) -> Vector2: return c.pos)),
		"warns": PackedFloat32Array(now.coming.map(func(c: Dictionary) -> float: return clampf(1.0 - c.left / maxf(0.01, c.span), 0.0, 1.0)))}


func snapshot() -> Array:
	return [] if view.is_empty() else [view.step, view.wave, view.total, view.left, view.timer, view.spots, view.warns]


func apply(data: Array) -> void:
	view = {} if data.is_empty() else {"step": data[0], "wave": data[1], "total": data[2], "left": data[3], "timer": data[4],
		"spots": data[5], "warns": data[6]}


func advance(delta: float) -> void:
	if not view.is_empty():
		view.timer = maxf(0.0, view.timer - delta)
