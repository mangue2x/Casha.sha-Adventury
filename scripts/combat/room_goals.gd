class_name RoomGoals
extends RefCounted
## Módulo 06 — objetivos das salas de luta comuns (data/room_goals.json). Quem
## sorteia o de cada sala é DungeonMap; aqui, só no host, ele começa, anda e
## termina. O que a tela mostra está em `view`, que também vai para o amigo.

const TOUCH := 24.0        # distância para mexer numa jaula, alavanca ou tocha
const PLATE := 12.0
const SIEGE := 26.0        # distância em que uma criatura fere o cristal
const SIEGE_BREAK := 46.0  # mais perto que isto, ela prefere o jogador
const APART := 56.0

## Só no host: {room, def, level, types, ...}, ou {}.
var now := {}
## {id, left, count, total, marks}, ou {}. Cada marca é {kind, pos, part, on}:
## `part` vai de 0 a 1: o quanto já abriu, ou a vida do cristal e do alvo.
var view := {}

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


func reset() -> void:
	now = {}
	view = {}


## Definição do objetivo desta sala, ou vazio. Só vale com dificuldade escolhida.
func goal_of(room: Dictionary) -> Dictionary:
	if room.kind != "combate" or room.goal == "" or _module.difficulty().id == "":
		return {}
	return DataRegistry.get_def("room_goals", room.goal)


## Quantas das `amount` criaturas nascem quando a porta fecha.
func crowd(room: Dictionary, amount: int) -> int:
	var def := goal_of(room)
	return amount if def.is_empty() else ceili(amount * float(def.crowd))


func start(room: Dictionary, level: int, types: Array, entry: Vector2) -> void:
	reset()
	var def := goal_of(room)
	if def.is_empty():
		return
	var p: Dictionary = def.params
	now = {"room": room, "def": def, "level": level, "types": types, "done": false, "lost": false, "next": 0.0,
		"crowd": maxi(1, room.enemies.size()), "prey": "", "order": [], "beat": 0.0, "show": -1, "standing": {}}
	view = {"id": def.id, "left": float(p.get("time_s", 0.0)), "count": 0, "total": 0, "marks": []}
	var center := _center()
	match def.id:
		"cacada":
			_choose_prey(float(p.hp_mult))
		"invasao":
			view.count = 1
			view.total = int(p.waves)
		"resgate":
			_marks("jaula", [center])
		"cristal":
			_marks("cristal", [center])
			view.marks[0].part = 1.0
			now.hp = float(p.hp)
			now.next = float(p.wave_s)
		"mecanismos":
			_marks("alavanca", _spots(int(p.marks)))
			for spot: Vector2 in _spots(int(p.spikes)):
				var h: Dictionary = _module.challenge.spike(spot, 2.6)
				h.delay = h.warn * _module.rng.randf_range(0.5, 1.0)
		"memoria":
			_marks("placa", _spots(int(p.marks)))
			for i in int(p.steps):
				# Nunca a mesma placa duas vezes seguidas: seria preciso sair e voltar.
				var plate: int = _module.rng.randi_range(0, view.marks.size() - 1)
				if i > 0 and plate == now.order[-1]:
					plate = (plate + 1) % view.marks.size()
				now.order.append(plate)
			view.total = now.order.size()
			_show_order()
		"escuridao":
			_marks("tocha", _spots(int(p.marks)))
		"fuga":
			var far := _spots(12, 20.0)
			far.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(entry) > b.distance_to(entry))
			_marks("portal", far.slice(0, 1))
	if def.id in ["mecanismos", "escuridao"]:
		view.total = view.marks.size()
	_module.notice(center, def.text)


## true enquanto a sala não pode abrir, mesmo sem ninguém de pé.
func holds(room: Dictionary) -> bool:
	return not now.is_empty() and now.room == room and not now.done


func ended(room: Dictionary) -> void:
	if not now.is_empty() and now.room == room:
		reset()


func tick(dt: float) -> void:
	if now.is_empty() or now.done:
		return
	var p: Dictionary = now.def.params
	match now.def.id:
		"cacada":
			var prey: Dictionary = _module.enemies.get(now.prey, {})
			if prey.is_empty() or prey.state == _module.State.DEFEATED:
				_finish(true)
			else:
				view.marks[0].pos = prey.pos
				view.marks[0].part = clampf(float(prey.hp) / float(prey.max_hp), 0.0, 1.0)
		"invasao":
			if _alive().is_empty():
				if view.count >= view.total:
					_finish()
				else:
					view.count += 1
					_module.notice(_center(), "Onda %d de %d!" % [view.count, view.total])
					_module._fill_room(now.room, now.crowd, now.level, now.types)
		"resgate":
			if not view.marks[0].on and _hold(view.marks[0], float(p.hold_s), dt):
				_module.notice(view.marks[0].pos, "Valeu, meu rei! Tô livre!")
			if view.marks[0].on and _alive().is_empty():
				_finish()
		"cristal":
			_defend(p, dt)
		"mecanismos", "escuridao":
			_work_marks(float(p.hold_s), dt)
			if view.count == view.total:
				if now.def.id == "mecanismos":
					_module.challenge.clear_spikes()
				if _alive().is_empty():
					_finish()
		"memoria":
			_remember(float(p.beat_s), dt)
		"fuga":
			_flee(p, dt)
		"instavel":
			_crack_floor(float(p.every_s), float(p.warn_s), dt)
			if _alive().is_empty():
				_finish()


## Leva até o cristal metade das criaturas da sala. Retorna true se decidiu por ela.
func steer(e: Dictionary, foe: Dictionary, dt: float) -> bool:
	if now.is_empty() or now.done or now.lost or now.def.id != "cristal":
		return false
	var S: Dictionary = _module.State
	if e.state not in [S.IDLE, S.PATROL, S.CHASE, S.POSITIONING, S.INVESTIGATE] or foe.get("distance", INF) < SIEGE_BREAK \
			or now.room.enemies.find(e.id) % 2 != 0:
		return false
	var to: Vector2 = view.marks[0].pos
	e.dir = e.pos.direction_to(to)
	if e.pos.distance_to(to) > SIEGE - 4.0:
		_module._walk(e, _module.brain.coordinator.steer(e, e.dir), dt)
	return true


func _defend(p: Dictionary, dt: float) -> void:
	if now.lost:
		if _alive().is_empty():
			_finish()
		return
	var crystal: Dictionary = view.marks[0]
	for e: Dictionary in _alive():
		if e.pos.distance_to(crystal.pos) <= SIEGE and e.held <= 0.0 and e.state not in [_module.State.STUNNED, _module.State.SPAWN]:
			now.hp -= float(p.drain) * dt
	crystal.part = clampf(now.hp / float(p.hp), 0.0, 1.0)
	view.left = maxf(0.0, view.left - dt)
	if now.hp <= 0.0:
		now.lost = true
		view.left = 0.0
		_module.notice(crystal.pos, "O cristal quebrou! Derrote quem sobrou.")
		return
	if view.left <= 0.0:
		crystal.on = true
		_finish(true)
		return
	now.next -= dt
	var alive := _alive().size()
	if alive == 0:
		now.next = minf(now.next, 1.0)  # quem limpa a sala ganha um respiro, não uma onda por quadro
	if now.next <= 0.0:
		now.next = float(p.wave_s)
		var missing := mini(2, _module.room_amount(int(p.alive)) - alive)
		if missing > 0:
			_module._fill_room(now.room, missing, now.level, now.types)


## Mostra a ordem, placa por placa, e depois espera os passos.
func _remember(beat: float, dt: float) -> void:
	if now.show >= 0:
		now.beat -= dt
		if now.beat <= 0.0:
			now.show += 1
			now.beat = beat if now.show % 2 == 1 else beat * 0.4
			if now.show >= now.order.size() * 2:
				now.show = -1
		for i in view.marks.size():
			# Entre um passo e outro tudo apaga, para o olho separar os dois.
			view.marks[i].part = 1.0 if now.show >= 0 and now.show % 2 == 1 and now.order[now.show / 2] == i else 0.0
	for pid: String in _standing():
		var on := -1
		for i in view.marks.size():
			if _at(pid).distance_to(view.marks[i].pos) <= PLATE:
				on = i
		if on == now.standing.get(pid, -1):
			continue
		now.standing[pid] = on
		if on < 0 or now.show >= 0:
			continue
		if on == now.order[view.count]:
			view.count += 1
			for m: Dictionary in view.marks:
				m.on = false
			view.marks[on].on = true
			if view.count == view.total:
				_finish(true)
				return
		else:
			_module.notice(view.marks[on].pos, "Errou! Olhe de novo.")
			if _alive().size() < 3:
				_module._fill_room(now.room, 1, now.level, now.types)
			_show_order()


func _show_order() -> void:
	view.count = 0
	now.show = 0
	now.beat = 0.8
	for m: Dictionary in view.marks:
		m.on = false


func _flee(p: Dictionary, dt: float) -> void:
	if view.left > 0.0:
		view.left = maxf(0.0, view.left - dt)
		if view.left <= 0.0:
			now.lost = true
			_module.notice(_center(), "Demorou! O portal ainda está aberto.")
	_crack_floor(float(p.every_s), 0.9, dt)
	if _hold(view.marks[0], float(p.hold_s), dt):
		_finish(true)


## De tempos em tempos, o chão embaixo de cada um cede, com aviso.
func _crack_floor(every: float, warn: float, dt: float) -> void:
	now.next -= dt
	if now.next <= 0.0:
		now.next = every
		for pid: String in _standing():
			_module.challenge.crack(_at(pid), warn)


func _work_marks(hold: float, dt: float) -> void:
	for m: Dictionary in view.marks:
		if not m.on and _hold(m, hold, dt):
			view.count += 1
			_module.events.append({"type": "puff", "pos": m.pos})


## Enche a marca com alguém de pé perto dela, e esvazia devagar sem ninguém.
## Retorna true quando completa.
func _hold(m: Dictionary, seconds: float, dt: float) -> bool:
	var near := _standing().any(func(pid: String) -> bool: return _at(pid).distance_to(m.pos) <= TOUCH)
	m.part = clampf(m.part + (dt / seconds if near else -dt / seconds * 0.5), 0.0, 1.0)
	m.on = m.part >= 1.0
	return m.on


func _choose_prey(hp_mult: float) -> void:
	var fits: Array = now.room.enemies.filter(func(eid: String) -> bool:
		return _module.enemies[eid].elite.is_empty() and not EnemyProfiles.is_hidden(_module.enemies[eid]))
	now.prey = (now.room.enemies if fits.is_empty() else fits)[0]
	var prey: Dictionary = _module.enemies[now.prey]
	prey.max_hp = roundi(prey.max_hp * hp_mult)
	prey.hp = prey.max_hp
	_marks("alvo", [prey.pos])
	view.marks[0].part = 1.0


## Uma vez só por sala. Com `scatter`, quem sobrou vai embora.
func _finish(scatter := false) -> void:
	now.done = true
	if scatter:
		for e: Dictionary in _alive():
			_module.elites.vanish(e)
	if now.lost:
		return
	_module.notice(_center() + Vector2(0, -24), "Objetivo cumprido!")
	for pid: String in _module._players:
		_module.perks.give_coins(pid, float(now.def.coins) * _module.difficulty().coins, false)


func _marks(kind: String, spots: Array) -> void:
	view.marks = spots.map(func(at: Vector2) -> Dictionary: return {"kind": kind, "pos": at, "part": 0.0, "on": false})


func _alive() -> Array:
	return now.room.enemies.map(func(eid: String) -> Dictionary: return _module.enemies[eid]).filter(
		func(e: Dictionary) -> bool: return e.state != _module.State.DEFEATED)


func _standing() -> Array:
	return _module._players.keys().filter(func(pid: String) -> bool: return not _module.player(pid).down)


func _at(pid: String) -> Vector2:
	return ModuleRegistry.get_module("world").actor(pid).position


func _center() -> Vector2:
	return VillageMap.center_of(now.room.rect.get_center())


## Lugares livres da sala, longe das portas, das marcas, dos perigos e uns dos outros.
func _spots(count: int, apart := APART) -> Array:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var inner: Rect2i = now.room.rect.grow(-1)
	var cells: Array = []
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var cell := Vector2i(x, y)
			if map.is_free(cell) and now.room.doors.all(func(d: Vector2i) -> bool: return Vector2(d - cell).length() >= 3.0):
				cells.append(VillageMap.center_of(cell))
	var taken: Array = view.marks.map(func(m: Dictionary) -> Vector2: return m.pos)
	for h: Dictionary in _module.brain.combat.hazards:
		taken.append(h.pos)
	var out: Array = []
	# Sala apertada: aceita lugares mais juntos em vez de ficar sem marca.
	while out.size() < count and apart >= 14.0:
		for i in count * 20:
			var spot: Vector2 = cells[_module.rng.randi_range(0, cells.size() - 1)]
			if out.size() < count and (taken + out).all(func(o: Vector2) -> bool: return o.distance_to(spot) >= apart):
				out.append(spot)
		apart *= 0.75
	return out


# --- Rede


func snapshot() -> Array:
	if view.is_empty():
		return []
	return [view.id, view.left, view.count, view.total,
		view.marks.map(func(m: Dictionary) -> Array: return [m.kind, m.pos, m.part, m.on])]


func apply(data: Array) -> void:
	view = {} if data.is_empty() else {"id": data[0], "left": data[1], "count": data[2], "total": data[3],
		"marks": data[4].map(func(m: Array) -> Dictionary: return {"kind": m[0], "pos": m[1], "part": m[2], "on": m[3]})}
