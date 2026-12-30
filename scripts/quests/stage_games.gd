class_name StageGames
extends RefCounted
## Módulo 08 — as brincadeiras dos palcos (`until` em data/stages.json) que não são
## luta. O host decide; o amigo recebe `state` e desenha igual. Células são contadas
## a partir do centro da sala. Quem erra volta um pouco e tenta de novo: ninguém perde.
##
##   teclas: parar em cima dos `pads` [x, y, rótulo], na `order`. `mirror`: quem pisa é
##     a sombra, do lado contrário. `memory`: a ordem só aparece antes, e cresce a cada
##     rodada. `race`: basta encostar, dentro de `limit` segundos. `wrong`: aviso do erro.
##   escuta: achar os `spots`, que não aparecem; a roda em volta de cada um bate mais
##     depressa quanto mais perto.
##   almas: encostar nas `souls`, que vão atrás em fila, e levar até `zone`. Quem leva
##     golpe assusta a fila, e ela volta.
##   estatua: chegar em `zone` andando só enquanto o bicho ronca. Volta para `start`.
##   balde: encher na `source` e levar a cada um dos `patients`. Golpe ou esquiva derrama.
##   plantao: a barra de cada um dos `patients` cai `drain` por segundo e sobe com
##     alguém ao lado, ou nas runas, durante `seconds`. `noise`: ela só cai com inimigo a
##     menos de tantas células, e aí ninguém ajuda parado do lado.
##   copos: a `prize` some embaixo de um dos copos, que trocam de lugar; parar no certo.
##   furtivo: chegar em `zone` sem passar na luz dos `guards`. Volta para `start`.
##   chuva: pegar `amount` do que cai de bom; o que cai de ruim tira um.
##   ratoeiras: pegar todos os `items` sem estar em cima de uma das `traps` quando fecha.

const KINDS := ["teclas", "escuta", "almas", "estatua", "balde", "plantao", "copos", "furtivo", "chuva", "ratoeiras"]
const TOUCH := 14.0
const DWELL := 0.35
const FLASH := 0.7
const SHOW := 0.62            # cada tecla acesa, na memória
const SOUL_GAP := 13.0
const SOUL_SPEED := 120.0
const SNORE := Vector2(1.8, 3.0)
const WARN := 0.55
const LISTEN := 1.3
const CARE := 30.0
const SIGHT := 5.2 * VillageMap.TILE
const CONE := 0.5             # meio ângulo da luz, em radianos
const FALL := 1.15
const LIE := 1.4              # o que caiu de bom ainda espera um pouco
const TRAP_S := 2.4
const SNAP_S := 0.9           # parte do ciclo em que a ratoeira está fechada

var state := {}               # o que os dois aparelhos sabem

var _stage: StoryStage
var _combat: GameModule
var _now := {}
var _on := {}                 # jogador -> tecla em que está
var _held := {}               # jogador -> segundos parado nela
var _was := {}                # jogador -> [posição, vida mais escudo]
var _next := 0.0


func _init(stage: StoryStage, combat: GameModule) -> void:
	_stage = stage
	_combat = combat


static func is_game(until: String) -> bool:
	return until in KINDS


func clear() -> void:
	state = {}
	_now = {}
	_on.clear()
	_held.clear()
	_was.clear()


func begin(now: Dictionary) -> void:
	clear()
	_now = now
	match now.get("until", ""):
		"teclas":
			state = {"n": 0, "round": mini(3, now.order.size()) if now.get("memory", false) else now.order.size(), "show": 0.0, "left": float(now.get("limit", 0.0)), "bad": 0.0, "hold": 0.0, "at": -1}
			if not now.get("memory", false):
				state.show = -1.0
		"escuta":
			state = {"found": []}
		"almas":
			state = {"pos": now.souls.map(func(c: Array) -> Vector2: return _stage.spot_of(c)), "who": now.souls.map(func(_c: Array) -> String: return "")}
		"estatua":
			state = {"mode": "ronca", "left": SNORE.y, "bad": 0.0}
		"balde":
			state = {"full": [], "done": [], "bad": 0.0}
		"plantao":
			state = {"bars": now.patients.map(func(_c: Array) -> float: return 1.0), "left": float(now.seconds), "bad": 0.0}
		"copos":
			state = {"mode": "mostra", "left": 1.6, "seat": range(now.cups.size()), "a": 0, "b": 0, "round": 0, "bad": 0.0}
			_prize()
		"furtivo":
			state = {"t": 0.0, "bad": 0.0}
		"chuva":
			state = {"got": 0, "drops": [], "bad": 0.0}
			_next = 0.6
		"ratoeiras":
			state = {"got": [], "t": 0.0, "bad": 0.0}


## Anda um quadro. true quando a brincadeira acabou.
func tick(dt: float) -> bool:
	if state.is_empty():
		return false
	if state.has("bad"):
		state.bad = maxf(0.0, state.bad - dt)
	var out: bool = call("_" + str(_now.until), dt)
	for pid: String in _people():
		_was[pid] = [_at(pid), _health(pid)]
	return out


# --- Contas que o desenho também usa


## Onde está o copo de número `cup`, no meio de uma troca ou parado.
func cup_spot(now: Dictionary, cup: int) -> Vector2:
	var seat: int = state.seat[cup]
	var here := _stage.spot_of(now.cups[seat])
	if state.mode != "troca" or seat not in [state.a, state.b]:
		return here
	var there := _stage.spot_of(now.cups[state.b if seat == state.a else state.a])
	var k := smoothstep(0.0, 1.0, 1.0 - float(state.left) / swap_time(now))
	return here.lerp(there, k) + Vector2(0, sin(k * PI) * (22.0 if seat == state.a else -22.0))


func swap_time(now: Dictionary) -> float:
	return maxf(0.24, float(now.get("pace", 0.6)) - 0.12 * int(state.round))


## {pos, dir} de um vigia: ele vai e volta entre as pontas de `path`, e para um pouco nelas.
func guard(g: Dictionary) -> Dictionary:
	var a := _stage.spot_of(g.path[0])
	var b := _stage.spot_of(g.path[1])
	var walk := a.distance_to(b) / float(g.get("speed", 34.0))
	var wait := 0.7
	var t := fposmod(float(state.get("t", 0.0)) + float(g.get("from", 0.0)), 2.0 * (walk + wait))
	var going := t < walk + wait
	var k := clampf((t if going else t - walk - wait) / walk, 0.0, 1.0)
	var way := (b - a).normalized() * (1.0 if going else -1.0)
	return {"pos": a.lerp(b, k) if going else b.lerp(a, k), "dir": way, "still": k >= 1.0}


## A sombra da missão do Taroba: o jogador, do outro lado do centro.
func shade(pos: Vector2) -> Vector2:
	return _stage.spot_of([0, 0]) * 2.0 - pos


## Quanto falta para a ratoeira fechar, de 1 a 0, ou -1 com ela fechada.
func trap(index: int) -> float:
	var t := fposmod(float(state.get("t", 0.0)) + index * 0.8, TRAP_S)
	return -1.0 if t > TRAP_S - SNAP_S else 1.0 - t / (TRAP_S - SNAP_S)


## Qual tecla a memória está mostrando, ou -1.
func shown() -> int:
	if float(state.get("show", -1.0)) < 0.0:
		return -1
	var i := int(float(state.show) / SHOW) - 1
	return -1 if i < 0 or i >= int(state.round) or fmod(state.show, SHOW) > SHOW * 0.8 else int(_order()[i])


# --- Só o host


func _order() -> Array:
	return _stage.beat().get("order", [])


func _people() -> Array:
	return Array(_world().player_ids()).filter(func(pid: String) -> bool: return not _world().actor(pid).frozen)


func _at(pid: String) -> Vector2:
	return _world().actor(pid).position


func _health(pid: String) -> float:
	var p: Dictionary = _combat.player(pid)
	return float(p.get("hp", 0.0)) + float(p.get("shield", 0.0))


func _hit(pid: String) -> bool:
	return _was.has(pid) and _health(pid) < float(_was[pid][1]) - 0.01


func _note(pos: Vector2, text: String) -> void:
	_combat.notice(pos, text)


func _good(pos: Vector2) -> void:
	_combat.events.append({"type": "pulse", "pos": pos, "radius": 20.0})


func _oops(pos: Vector2, text: String) -> void:
	if float(state.bad) <= 0.0 and text != "":
		_note(pos, text)
	state.bad = FLASH


func _in_zone(pid: String) -> bool:
	return _stage.zone_of(_now).has_point(_at(pid))


func _send_back(pid: String) -> void:
	_world().actor(pid).position = _stage.spot_of(_now.start)
	_was.erase(pid)


## Quem está parado em cima de um ponto, pelo tempo certo. Retorna o índice, ou -1.
func _pressed(points: Array, dt: float, wait: float, half := TOUCH, mirror := false) -> int:
	state.at = -1
	state.hold = 0.0
	for pid: String in _people():
		var foot := shade(_at(pid)) if mirror else _at(pid)
		var here := -1
		for i in points.size():
			var away: Vector2 = (foot - points[i]).abs()
			if maxf(away.x, away.y) <= half:
				here = i
		if here != _on.get(pid, -1):
			_on[pid] = here
			_held[pid] = 0.0
		if here < 0 or float(_held[pid]) < 0.0:
			continue
		_held[pid] += dt
		state.at = here
		state.hold = clampf(float(_held[pid]) / maxf(0.01, wait), 0.0, 1.0)
		if _held[pid] >= wait:
			_held[pid] = -1.0  # só vale de novo depois de sair
			return here
	return -1


func _teclas(dt: float) -> bool:
	var memory: bool = _now.get("memory", false)
	if memory and state.show >= 0.0:
		state.show += dt
		if state.show >= SHOW * (int(state.round) + 1.3):
			state.show = -1.0
			_on.clear()
		return false
	if _now.has("limit"):
		if state.n > 0 or _now.get("clock", false):
			state.left = maxf(0.0, state.left - dt)
		if state.left <= 0.0:
			state.merge({"n": 0, "left": float(_now.limit)}, true)
			_oops(_at(_people()[0]) if not _people().is_empty() else Vector2.ZERO, "Acabou o tempo!")
	var race: bool = _now.get("race", false)
	var points: Array = _now.pads.map(func(p: Array) -> Vector2: return _stage.spot_of(p))
	var key := _pressed(points, dt, 0.0 if race else DWELL, TOUCH + 2.0, _now.get("mirror", false))
	if key < 0:
		return false
	if key == int(_now.order[state.n]):
		state.n += 1
		_good(points[key])
		if state.n < int(state.round):
			return false
		if state.round >= _now.order.size():
			return true
		state.merge({"n": 0, "round": state.round + 1, "show": 0.0}, true)
		_note(points[key], "Isso! Agora com mais uma")
	elif not race:
		_oops(points[key], _now.get("wrong", "Essa não"))
		if not _now.get("keep", false):
			state.n = 0
		if memory:
			state.show = 0.0
	return false


func _escuta(dt: float) -> bool:
	var points: Array = _now.spots.map(func(c: Array) -> Vector2: return _stage.spot_of(c))
	var i := _pressed(points, dt, 0.5, TOUCH)
	if i >= 0 and i not in state.found:
		state.found.append(i)
		_note(points[i], _now.get("tell", ["Achou!"])[i % _now.get("tell", ["Achou!"]).size()])
	return state.found.size() >= points.size()


func _almas(dt: float) -> bool:
	for pid: String in _people():
		if _hit(pid) and pid in state.who:
			_note(_at(pid), "As almas se assustaram!")
			for i in state.who.size():
				if state.who[i] == pid:
					state.who[i] = ""
	var ahead := {}  # jogador -> quem vai na frente da próxima alma
	for i in state.who.size():
		var who: String = state.who[i]
		var home := _stage.spot_of(_now.souls[i])
		if who == "-":
			continue
		if who == "" or not _people().has(who):
			state.who[i] = ""
			state.pos[i] = state.pos[i].move_toward(home, SOUL_SPEED * dt)
			for pid: String in _people():
				if _at(pid).distance_to(state.pos[i]) <= TOUCH and state.pos[i].distance_to(home) < 40.0:
					state.who[i] = pid
			continue
		var lead: Vector2 = ahead.get(who, _at(who))
		if state.pos[i].distance_to(lead) > SOUL_GAP:
			state.pos[i] = state.pos[i].move_toward(lead, minf(SOUL_SPEED * dt, state.pos[i].distance_to(lead) - SOUL_GAP))
		ahead[who] = state.pos[i]
		if _in_zone(who) and state.pos[i].distance_to(_at(who)) < 60.0:
			state.who[i] = "-"
			_good(state.pos[i])
	return state.who.all(func(who: String) -> bool: return who == "-")


func _estatua(dt: float) -> bool:
	state.left -= dt
	if state.left <= 0.0:
		match state.mode:
			"ronca":
				state.merge({"mode": "aviso", "left": WARN}, true)
			"aviso":
				state.merge({"mode": "ouve", "left": LISTEN}, true)
			_:
				state.merge({"mode": "ronca", "left": _combat.rng.randf_range(SNORE.x, SNORE.y)}, true)
	for pid: String in _people():
		if state.mode == "ouve" and _was.has(pid) and _at(pid).distance_to(_was[pid][0]) > 0.3:
			_oops(_at(pid), _now.get("wrong", "Ele ouviu!"))
			_send_back(pid)
		elif _in_zone(pid):
			return true
	return false


func _balde(_dt: float) -> bool:
	for pid: String in _people():
		if pid in state.full:
			if _hit(pid) or _world().is_dodging(pid):
				state.full.erase(pid)
				_oops(_at(pid), "Derramou!")
				continue
			for i in _now.patients.size():
				if i not in state.done and _at(pid).distance_to(_stage.spot_of(_now.patients[i])) <= CARE - 6.0:
					state.done.append(i)
					state.full.erase(pid)
					_good(_stage.spot_of(_now.patients[i]))
					break
		elif _at(pid).distance_to(_stage.spot_of(_now.source)) <= CARE:
			state.full.append(pid)
			_note(_at(pid), "Balde cheio")
	return state.done.size() >= _now.patients.size()


func _plantao(dt: float) -> bool:
	state.left = maxf(0.0, state.left - dt)
	var noise := float(_now.get("noise", 0.0)) * VillageMap.TILE
	for i in state.bars.size():
		var bed := _stage.spot_of(_now.patients[i])
		var up := false
		if noise > 0.0:
			up = not _stage._live().any(func(e: Dictionary) -> bool: return e.pos.distance_to(bed) < noise)
		else:
			up = _people().any(func(pid: String) -> bool: return _at(pid).distance_to(bed) <= CARE or _in_runes(pid, bed))
		state.bars[i] = clampf(state.bars[i] + (float(_now.get("fill", 0.6)) if up else -float(_now.drain)) * dt, 0.0, 1.0)
		if state.bars[i] <= 0.0:
			_oops(bed, _now.get("wrong", "Calma! De novo"))
			state.bars = state.bars.map(func(_b: float) -> float: return 1.0)
			state.left = float(_now.seconds)
			for pid: String in _people():  # runas abertas no lugar errado não prendem ninguém aqui
				if _combat.player(pid).get("power", "") == "invocacao":
					_combat.player(pid).zone = _at(pid)
			return false
	return state.left <= 0.0


func _in_runes(pid: String, spot: Vector2) -> bool:
	var p: Dictionary = _combat.player(pid)
	return p.get("power", "") == "invocacao" and RacePowers._inside(p, spot)


func _prize() -> void:
	state.prize = _combat.rng.randi_range(0, _now.cups.size() - 1)
	state.swaps = int(_now.get("swaps", 4)) + 2 * int(state.round)


func _copos(dt: float) -> bool:
	if state.mode != "escolhe":
		state.left -= dt
		if state.left > 0.0:
			return false
		if state.mode == "troca":
			for i in state.seat.size():
				if state.seat[i] == state.a:
					state.seat[i] = state.b
				elif state.seat[i] == state.b:
					state.seat[i] = state.a
		if state.mode == "abre":
			if state.round >= int(_now.rounds):
				return true
			_prize()
			state.merge({"mode": "mostra", "left": 1.4}, true)
		elif state.swaps > 0:
			state.swaps -= 1
			state.a = _combat.rng.randi_range(0, _now.cups.size() - 1)
			state.b = (state.a + _combat.rng.randi_range(1, _now.cups.size() - 1)) % _now.cups.size()
			state.merge({"mode": "troca", "left": swap_time(_now)}, true)
		else:
			state.mode = "escolhe"
			_on.clear()
		return false
	var points: Array = range(_now.cups.size()).map(func(cup: int) -> Vector2: return cup_spot(_now, cup))
	var picked := _pressed(points, dt, 0.45, TOUCH + 2.0)
	if picked < 0:
		return false
	if picked == state.prize:
		state.round += 1
		_note(points[picked], "Achou!")
	else:
		_oops(points[picked], _now.get("wrong", "Vazio!"))
	state.merge({"mode": "abre", "left": 1.2}, true)
	return false


func _furtivo(dt: float) -> bool:
	state.t += dt
	for pid: String in _people():
		for g: Dictionary in _now.guards:
			if sees(guard(g), _at(pid)):
				_oops(_at(pid), _now.get("wrong", "Ei! Quem está aí?"))
				_send_back(pid)
				break
		if _in_zone(pid):
			return true
	return false


func sees(who: Dictionary, pos: Vector2) -> bool:
	var way: Vector2 = pos - who.pos
	return way.length() < 10.0 or (way.length() <= SIGHT and absf(way.angle_to(who.dir)) <= CONE and _world().map.has_sight(who.pos, pos))


func _chuva(dt: float) -> bool:
	_next -= dt
	if _next <= 0.0:
		_next = float(_now.get("every", 0.55))
		var room: Rect2i = (_world().map as DungeonMap).rooms[0].rect
		var near: Vector2 = _stage.spot_of([0, 0])
		var people := _people()
		if not people.is_empty() and _combat.rng.randf() < 0.6:
			near = _at(people[_combat.rng.randi_range(0, people.size() - 1)])
		for tries in 12:
			var spot: Vector2 = near + Vector2.from_angle(_combat.rng.randf() * TAU) * _combat.rng.randf_range(0.0, 90.0)
			var cell := VillageMap.cell_of(spot)
			if room.has_point(cell) and _world().map.is_free(cell):
				state.drops.append([spot, FALL, _combat.rng.randf() * 100.0 < float(_now.get("bad_pct", 50))])
				break
	for drop: Array in state.drops.duplicate():
		var before: float = drop[1]
		drop[1] -= dt
		if drop[1] > 0.0:
			continue
		if before > 0.0 and drop[2]:
			for pid: String in _people():
				if _at(pid).distance_to(drop[0]) <= TOUCH and not _world().is_dodging(pid):
					state.got = maxi(0, state.got - 1)
					_oops(_at(pid), "Ai! Menos um")
		if not drop[2]:
			for pid: String in _people():
				if _at(pid).distance_to(drop[0]) <= TOUCH + 2.0:
					state.got += 1
					_good(drop[0])
					drop[1] = -LIE
					break
		if drop[1] <= (-0.3 if drop[2] else -LIE):
			state.drops.erase(drop)
	return state.got >= int(_now.amount)


func _ratoeiras(dt: float) -> bool:
	var shut: Array = _now.traps.map(func(_c: Array) -> bool: return true)
	for i in shut.size():
		shut[i] = trap(i) < 0.0
	state.t += dt
	for pid: String in _people():
		for i in _now.items.size():
			if i not in state.got and _at(pid).distance_to(_stage.spot_of(_now.items[i])) <= TOUCH:
				state.got.append(i)
				_good(_at(pid))
		for i in shut.size():
			if trap(i) < 0.0 and not shut[i] and _at(pid).distance_to(_stage.spot_of(_now.traps[i])) <= TOUCH and not _world().is_dodging(pid):
				_oops(_at(pid), "Ai! O queijo pulou fora" if not state.got.is_empty() else "Ai!")
				state.got.pop_back()
	return state.got.size() >= _now.items.size()


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
