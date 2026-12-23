class_name BellOmen
extends Node2D
## Módulo 09 — a chegada a Igarasselva: três macacos passam, o sino toca duas
## vezes, eles param e olham a lagoa, e depois vão embora. É só desenho e som:
## quem joga continua andando o tempo todo.

const SOUND := preload("res://assets/audio/sino.wav")
const TOLLS := [0.9, 2.5]
const LEAVE_S := 5.6
const END_S := 7.0
const SPOTS: Array[Vector2] = [Vector2(-54, -14), Vector2(50, -20), Vector2(34, 30)]
const RUN := 60.0
const WALK_ROW := 1  # linhas da folha do macaco

var _time := 0.0
var _rung := 0
var _lagoon := Vector2.ZERO
var _monkeys: Array[PetView] = []
var _homes: Array[Vector2] = []
var _sound := AudioStreamPlayer.new()


## `me` é onde o jogador está; os macacos param em volta, onde dá para pisar.
static func create(objects: Node, map: VillageMap, me: Vector2, lagoon: Vector2) -> BellOmen:
	var o := BellOmen.new()
	o._lagoon = lagoon
	objects.add_child(o)
	o._sound.bus = "Efeitos"
	o._sound.stream = SOUND
	o.add_child(o._sound)
	var open := map.reachable_from(map.spawn)
	for spot in SPOTS:
		var home := me + spot
		if not open.has(Vector2i(home / VillageMap.TILE)):
			var near: Array = open.keys().filter(func(c: Vector2i) -> bool: return VillageMap.center_of(c).distance_to(me) > 28.0)
			near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return VillageMap.center_of(a).distance_squared_to(home) < VillageMap.center_of(b).distance_squared_to(home))
			home = VillageMap.center_of(near[0]) if not near.is_empty() else home
		o._homes.append(home)
		o._monkeys.append(PetView.create("macaco", {}, objects))
	o._process(0.0)
	return o


func _process(delta: float) -> void:
	_time += delta
	if _rung < TOLLS.size() and _time >= TOLLS[_rung]:
		_rung += 1
		_sound.play()
	for i in _monkeys.size():
		var m := _monkeys[i]
		var away := maxf(TOLLS[0] - _time, _time - LEAVE_S)  # segundos de corrida até o lugar, ou depois dele
		var side := -1.0 if i % 2 == 0 else 1.0
		m.position = _homes[i] + Vector2(side * RUN * maxf(away, 0.0), 0)
		m.modulate.a = clampf(1.0 - away, 0.0, 1.0)
		if away > 0.0:
			m.flip_h = side < 0.0 if _time > LEAVE_S else side > 0.0
			m.pose(WALK_ROW, _time)
		else:  # parado de verdade, de frente para a lagoa
			m.flip_h = _lagoon.x < m.position.x
			m.pose(0, 0.0)
	if _time >= END_S:
		for m in _monkeys:
			m.queue_free()
		_monkeys.clear()
		queue_free()
