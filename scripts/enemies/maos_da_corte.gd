class_name MaosDaCorte
extends RefCounted
## Módulo 06 — os três subchefes da Corte do Jokenpô, um por andar:
##   pedregao  Rolamento (vira bola e atravessa a sala) e Racha-Chão (três fileiras de rocha).
##   tesourao  Duas Metades (se parte, corta em diagonais que se cruzam e se junta de novo)
##             e Tesourada (cortes curtos na direção do jogador).
##   papelao   Bola de Papel (amassa e solta aviõezinhos em volta, com vãos) e Origami
##             (joga um leque e se refaz em outro lugar).
## Todo golpe avisa antes e cansa depois. Só o host decide; os números ficam em
## balance.json, em `maos_da_corte`. Os golpes no chão são os do Rei (ReiJokenpo).

const SKILLS := {"pedregao": ["rolamento", "racha"], "tesourao": ["metades", "tesourada"], "papelao": ["bola", "origami"]}
const NAMES := {"rolamento": "Rolamento!", "racha": "Racha-Chão!", "metades": "Duas Metades!", "tesourada": "Tesourada!",
	"bola": "Bola de Papel!", "origami": "Origami!"}

var _module: GameModule
var _king: ReiJokenpo


func _init(module: GameModule, king: ReiJokenpo) -> void:
	_module = module
	_king = king


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "maos_da_corte")


static func is_one(e: Dictionary) -> bool:
	return SKILLS.has(e.type)


## A luta deles passa por aqui. false enquanto ainda não viu ninguém.
func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	if not is_one(e):
		return false
	if not e.has("court"):
		if not sees:
			return false
		e["court"] = {"act": "", "time": 0.0, "end": 0.0, "queue": [], "turn": 0, "roll": 0.0, "hit": {}}
		e.cooldown = 1.0
		_module._set_state(e, _module.State.CHASE)
	if e.state == _module.State.STUNNED:
		if e.timer <= 0.0:
			_module._set_state(e, _module.State.CHASE)
		return true
	if foe.is_empty() or foe.has("decoy"):
		foe = _module._nearest_player(e.pos)
	if foe.is_empty():
		return true
	var c: Dictionary = e.court
	if c.act != "":
		c.time += dt
		while not c.queue.is_empty() and float(c.queue[0][0]) <= c.time:
			_step(e, foe, c.queue.pop_front())
		if c.roll > 0.0:
			_roll(e, dt)
		if c.time >= c.end:
			_rest(e)
		return true
	if e.open_left > 0.0:
		e.pose = "cansado"
		return true
	e.pose = ""
	e.dir = e.pos.direction_to(foe.pos)
	e.target = foe.id
	if foe.distance > float(rules().keep) and e.held <= 0.0:
		e.pos = _world().slide(e.pos, e.dir * float(e.def.speed) * (0.6 if e.slow > 0.0 else 1.0) * dt)
	if e.cooldown <= 0.0 and _module.director.allows_special():
		c.turn += 1
		_begin(e, SKILLS[e.type][c.turn % 2])
	return true


func _begin(e: Dictionary, act: String) -> void:
	var s: Dictionary = rules()[act]
	var pace: float = _module.difficulty().windup
	var times := int(_king._num(s.times))
	var every := float(s.every) * pace
	var queue: Array = []
	for i in times:
		queue.append([0.4 + i * every, act, i])
	var end := 0.4 + (times - 1) * every + float(s.tail) * pace
	match act:
		"rolamento":
			for i in times:
				queue.append([0.4 + i * every + float(s.warn) * pace, "rola", i])
		"metades":
			queue.append([end - float(s.join) * pace, "junta", 0])
	queue.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	e.court.merge({"act": act, "time": 0.0, "end": end, "queue": queue, "roll": 0.0, "hit": {}}, true)
	e.pose = "prepara"
	_module.notice(e.pos + Vector2(0, -20), NAMES[act])
	_module._set_state(e, _module.State.PREPARE, end)
	e.attack = act


func _step(e: Dictionary, foe: Dictionary, step: Array) -> void:
	var s: Dictionary = rules()[e.court.act]
	var warn: float = float(s.get("warn", 0.0)) * float(_module.difficulty().windup)
	e.dir = e.pos.direction_to(foe.pos) if step[1] != "rola" else e.dir
	match step[1]:
		"rolamento":
			e.pose = "prepara"
			var reach := _until_wall(e.pos, e.dir, float(s.reach))
			_king._drop(e, "fila", e.pos + e.dir * reach / 2.0, 9.0, warn, 0.0, 0.05, e.dir * reach / 2.0)
		"rola":
			e.pose = "bola"
			e.court.roll = _until_wall(e.pos, e.dir, float(s.reach)) - 8.0
			e.court.hit = {}
		"racha":
			e.pose = "golpe"
			for side: float in [-0.5, 0.0, 0.5]:
				var way: Vector2 = e.dir.rotated(side)
				for i in int(s.length):
					var spot: Vector2 = e.pos + way * (24.0 + float(s.step) * i)
					if not _world().map.has_sight(e.pos, spot):
						break
					_king._drop(e, "rocha", spot, float(s.radius), warn + i * 0.07, float(s.mult))
		"metades":
			_split(e, foe, s, warn, step[2])
		"junta":
			e.mood = ""
			e.pose = "golpe"
			_king._drop(e, "retalho", e.pos, float(s.radius), float(s.join) * 0.6, float(s.mult))
			_module.events.append({"type": "jo", "fx": "junta", "hand": "tesoura", "pos": e.pos, "player": ""})
		"tesourada":
			e.pose = "golpe"
			var ends := _until_wall(e.pos, e.dir, float(s.reach))
			_king._drop(e, "corte", e.pos + e.dir * ends / 2.0, float(s.width), warn, float(s.mult), 0.4, e.dir * ends / 2.0)
		"bola":
			e.pose = "bola"
			var amount := int(s.planes)
			for i in amount:
				if i % int(s.gap) != 0:
					_king._plane(e, e.pos, Vector2.from_angle(TAU * (i + 0.5 * int(step[2])) / amount), float(s.mult), 170.0)
		"origami":
			e.pose = "golpe"
			var fan := int(s.planes)
			for i in fan:
				_king._plane(e, e.pos, e.dir.rotated((i - (fan - 1) / 2.0) * float(s.spread)), float(s.mult))
			_module.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": e.pos, "player": ""})
			e.pos = _module.brain.combat._blink_spot(e, float(s.jump))
			_module.events.append({"type": "jo", "fx": "refaz", "hand": "papel", "pos": e.pos, "player": ""})


## As duas metades cortam em X por cima do jogador. Enquanto voam, não dá para acertar
## o corpo; ele volta onde as linhas se cruzaram.
func _split(e: Dictionary, foe: Dictionary, s: Dictionary, warn: float, turn: int) -> void:
	if turn == 0:
		_module.events.append({"type": "jo", "fx": "parte", "hand": "tesoura", "pos": e.pos, "player": ""})
	e.pose = "partido"
	e.mood = "fora"
	e.pos = _world().slide(e.pos, foe.pos - e.pos)
	var tilt := 0.0 if turn % 2 == 0 else PI / 4.0  # a segunda vez vem em cruz
	for angle: float in [PI / 4.0 + tilt, -PI / 4.0 + tilt]:
		var way := Vector2.from_angle(angle) * (1.0 if turn % 2 == 0 else -1.0)
		var half := minf(_until_wall(e.pos, way, float(s.reach)), float(s.reach))
		var back := minf(_until_wall(e.pos, -way, float(s.reach)), float(s.reach))
		_king._drop(e, "lamina", e.pos + way * (half - back) / 2.0, float(s.width), warn, float(s.mult), 0.45, way * (half + back) / 2.0)


func _roll(e: Dictionary, dt: float) -> void:
	var s: Dictionary = rules().rolamento
	var from: Vector2 = e.pos
	e.pos = _world().slide(e.pos, e.dir * float(s.speed) * dt)
	e.court.roll -= float(s.speed) * dt
	for pid: String in _module.bosses.standing():
		if not e.court.hit.has(pid) and _module.brain.combat._can_hit(pid) and _module.touches(pid, e.pos, float(s.radius)):
			e.court.hit[pid] = true
			_module.brain.combat._hurt(pid, e.level, _module._enemy_damage(e) * float(s.mult), e.def.element)
	if e.court.roll <= 0.0 or from.distance_to(e.pos) < float(s.speed) * dt * 0.3:  # bateu na parede
		e.court.roll = 0.0
		e.pose = "prepara"
		_module.events.append({"type": "slam", "pos": e.pos, "radius": 22.0, "element": e.def.element})


func _until_wall(from: Vector2, dir: Vector2, most: float) -> float:
	var length := 8.0
	while length < most and _world().map.has_sight(from, from + dir * (length + 8.0)):
		length += 8.0
	return length


func _rest(e: Dictionary) -> void:
	var tired := float(rules()[e.court.act].tired)
	e.court.act = ""
	e.court.roll = 0.0
	e.pose = ""
	e.mood = ""
	_module._set_state(e, _module.State.CHASE)
	e.cooldown = _king._num(rules().pause_s)
	_module.bosses.tire(e, tired)


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
