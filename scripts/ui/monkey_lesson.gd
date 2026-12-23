class_name MonkeyLesson
extends RefCounted
## Módulo 09 — os macacos das passarelas de Igarasselva ensinam o sinal do pulo.
## Só desenho e legenda: ninguém se machuca, e cada aparelho mostra a sua aula. O
## círculo funciona como o da masmorra: marca o chão, enche e só então o macaco cai.

const PERCHES: Array[Vector2] = [Vector2(1146, 124), Vector2(1262, 146), Vector2(1408, 124)]
const PLANKS := Rect2(1122, 242, 318, 26)   # ponte onde a aula acontece
const REST_S := 1.6
const WARN_S := 1.2
const LEAP_S := 0.45
const STAY_S := 1.0
const HIT := 15.0
const LESSONS := 3
const CELL := 24
const FRAMES := {"sentar": 8, "preparar": 25, "voar": 26, "cair": 27}

enum { REST, WARN, LEAP, STAY, BACK }

var phase := REST
var streak := 0      # quantas marcas o jogador já evitou seguidas

var _left := REST_S
var _still := 0.0    # o sino tocou: ninguém pula, todos olham para um lado
var _who := 0
var _target := Vector2.ZERO
var _aimed := false  # a marca caiu no jogador
var _monkeys: Array[Sprite2D] = []
var _mark := Node2D.new()
var _say: Callable
var _taught := false


static func create(floor_node: Node, objects: Node, say: Callable) -> MonkeyLesson:
	var l := MonkeyLesson.new()
	l._say = say
	l._mark.draw.connect(l._draw_mark)
	l._mark.hide()
	floor_node.add_child(l._mark)
	floor_node.move_child(l._mark, objects.get_index())
	for at in PERCHES:
		var s := Sprite2D.new()
		s.texture = load("res://assets/pets/macaco.png")
		s.hframes = 8
		s.vframes = 8
		s.frame = FRAMES.sentar
		s.position = at
		s.offset = Vector2(0, -CELL / 2.0)
		s.flip_h = at.x > PLANKS.get_center().x
		objects.add_child(s)
		l._monkeys.append(s)
	return l


## Todos param e olham para `at` por alguns segundos.
func hold(seconds: float, at: Vector2) -> void:
	_still = seconds
	phase = REST
	_left = REST_S
	_mark.hide()
	for i in _monkeys.size():
		_monkeys[i].position = PERCHES[i]
		_monkeys[i].offset.y = -CELL / 2.0
		_monkeys[i].frame = FRAMES.sentar
		_monkeys[i].flip_h = at.x < PERCHES[i].x


func update(delta: float, player: Vector2) -> void:
	if _still > 0.0:
		_still -= delta
		if _still <= 0.0:
			for i in _monkeys.size():
				_monkeys[i].flip_h = PERCHES[i].x > PLANKS.get_center().x
		return
	# Longe da ponte não há aula, e os macacos só descansam.
	if phase == REST and not PLANKS.grow(150.0).has_point(player):
		return
	_left -= delta
	var monkey := _monkeys[_who]
	match phase:
		WARN:
			_mark.queue_redraw()
		LEAP, BACK:
			var t := clampf(1.0 - _left / LEAP_S, 0.0, 1.0)
			var from := PERCHES[_who] if phase == LEAP else _target
			var to := _target if phase == LEAP else PERCHES[_who]
			monkey.position = from.lerp(to, t)
			monkey.offset.y = -CELL / 2.0 - sin(t * PI) * 26.0
	if _left <= 0.0:
		_next(monkey, player)


## O mesmo desenho da pancada na masmorra: contorno fixo e um círculo que enche.
func _draw_mark() -> void:
	var full := 1.0 if phase != WARN else clampf(1.0 - _left / WARN_S, 0.0, 1.0)
	_mark.draw_circle(Vector2.ZERO, HIT * full, Color(1.0, 0.8, 0.33, 0.45))
	_mark.draw_arc(Vector2.ZERO, HIT, 0.0, TAU, 24, Color("ffcb54"), 2.0)


func _next(monkey: Sprite2D, player: Vector2) -> void:
	match phase:
		REST:
			phase = WARN
			_left = WARN_S
			_who = (_who + 1) % PERCHES.size()
			_aimed = PLANKS.grow(8.0).has_point(player)
			_target = player.clamp(PLANKS.position, PLANKS.end) if _aimed \
				else Vector2(randf_range(PLANKS.position.x, PLANKS.end.x), PLANKS.get_center().y)
			_mark.position = _target
			_mark.show()
			_monkeys[_who].frame = FRAMES.preparar
		WARN:
			phase = LEAP
			_left = LEAP_S
			monkey.frame = FRAMES.voar
		LEAP:
			phase = STAY
			_left = STAY_S
			monkey.frame = FRAMES.cair
			_mark.hide()
			_judge(player)
		STAY:
			phase = BACK
			_left = LEAP_S
			monkey.frame = FRAMES.voar
		BACK:
			phase = REST
			_left = REST_S
			monkey.position = PERCHES[_who]
			monkey.offset.y = -CELL / 2.0
			monkey.frame = FRAMES.sentar


func _judge(player: Vector2) -> void:
	if player.distance_to(_target) <= HIT:
		streak = 0
		_say.call("Ele caiu em você! Saia antes.")
	elif _aimed and not _taught:
		streak += 1
		_taught = streak >= LESSONS
		_say.call("Você pegou o ritmo: viu a marca, saiu." if _taught else "Escapou! %d de %d" % [streak, LESSONS])
