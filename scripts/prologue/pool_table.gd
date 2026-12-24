class_name PoolTable
extends Node2D
## Módulo 09 — a sinuca do Bora Bora contra Nicolas Sousa. Cada bola colorida vale
## um ponto para quem encaçapa, e uma tacada passa a vez. A branca que cai volta
## à mesa. Desenhada em 320x180; toque e mouse puxam para mirar e soltam para bater.

## Sai uma vez só, ao voltar, com a partida completa ou não.
signal returned(player_score: int, nicolas_score: int, completed: bool)

const TABLE := preload("res://assets/abertura/sinuca/mesa.png")
const FACE := preload("res://assets/abertura/nicolas_sentado.png")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const CLOTH := Rect2(46, 50, 228, 80)
const POCKETS := [Vector2(46, 50), Vector2(160, 49), Vector2(274, 50),
	Vector2(46, 130), Vector2(160, 131), Vector2(274, 130)]
const RACK := [Vector2(160, 106), Vector2(160, 69), Vector2(217, 69),
	Vector2(235, 79), Vector2(209, 92), Vector2(232, 104), Vector2(252, 86)]
const TINTS := [Color("f3e6c9"), Color("e8a73c"), Color("d65a55"), Color("6994cd"),
	Color("b277c7"), Color("8eca6c"), Color("eb8750")]
const RADIUS := 3.0
const LEAVE := Rect2(249, 148, 60, 24)


class Ball:
	var pos: Vector2
	var vel := Vector2.ZERO
	var gone := false

	func _init(start: Vector2) -> void:
		pos = start


var balls: Array[Ball] = []
var points: Array[int] = [0, 0]
var turn := 0
var rolling := false
var over := false
var left := false  # já pediu para voltar
var wait := 0.0
var pull := Vector2.ZERO
var grab := Vector2.ZERO
var pointer := -2 # -2 nenhum, -1 mouse, demais índices de toque


func _ready() -> void:
	for pos: Vector2 in RACK:
		balls.append(Ball.new(pos))


func _input(event: InputEvent) -> void:
	if left:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		leave()
		return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	if event is InputEventScreenTouch:
		touch(inverse * event.position, event.index, event.pressed)
	elif event is InputEventScreenDrag and event.index == pointer:
		pull = grab - inverse * event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		touch(inverse * event.position, -1, event.pressed)
	elif event is InputEventMouseMotion and event.device != -1 and pointer == -1:
		pull = grab - inverse * event.position


func touch(local: Vector2, id: int, pressed: bool) -> void:
	if pressed and LEAVE.has_point(local):
		leave()
		return
	if rolling or over or turn == 1:
		return
	if pressed and pointer == -2 and CLOTH.has_point(local):
		pointer = id
		grab = local
		pull = Vector2.ZERO
	elif not pressed and pointer == id:
		pointer = -2
		var shot := grab - local
		if shot.length() >= 4.0:
			strike(shot.normalized(), clampf(shot.length() * 4.0, 65.0, 230.0))


func leave() -> void:
	if left:
		return
	left = true
	returned.emit(points[0], points[1], over)


func strike(way: Vector2, power: float) -> void:
	balls[0].vel = way * power
	rolling = true
	pull = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if not left and not over:
		if rolling:
			for i in range(3):
				_simulate(delta / 3.0)
			if not balls.any(func(b: Ball) -> bool: return not b.gone and b.vel.length_squared() > 0.0):
				_end_shot()
		elif turn == 1:
			wait -= delta
			if wait <= 0.0:
				_nicolas_shot()
	queue_redraw()


func _simulate(delta: float) -> void:
	for i in range(balls.size()):
		var b := balls[i]
		if b.gone:
			continue
		b.pos += b.vel * delta
		if POCKETS.any(func(p: Vector2) -> bool: return p.distance_squared_to(b.pos) <= 37.0):
			b.gone = true
			b.vel = Vector2.ZERO
			if i != 0:
				points[turn] += 1
			continue
		var limit := b.pos.clamp(CLOTH.position + Vector2.ONE * RADIUS, CLOTH.end - Vector2.ONE * RADIUS)
		if limit.x != b.pos.x:
			b.vel.x *= -0.83
		if limit.y != b.pos.y:
			b.vel.y *= -0.83
		b.pos = limit
		b.vel = b.vel.move_toward(Vector2.ZERO, 60.0 * delta)
	for i in range(balls.size()):
		for j in range(i + 1, balls.size()):
			_bounce(balls[i], balls[j])


func _bounce(a: Ball, b: Ball) -> void:
	if a.gone or b.gone:
		return
	var distance := a.pos.distance_to(b.pos)
	if distance >= 2.0 * RADIUS:
		return
	var normal := a.pos.direction_to(b.pos) if distance > 0.001 else Vector2.RIGHT
	var apart := normal * (RADIUS - distance * 0.5 + 0.01)
	a.pos -= apart
	b.pos += apart
	var push := (a.vel - b.vel).dot(normal)
	if push > 0.0:
		a.vel -= normal * push * 0.96
		b.vel += normal * push * 0.96


func _end_shot() -> void:
	rolling = false
	if points[0] + points[1] == balls.size() - 1:
		over = true
		return
	if balls[0].gone:
		for y in range(66, 126, 8):
			var free_spot := Vector2(112, y)
			if not balls.slice(1).any(func(b: Ball) -> bool: return not b.gone and b.pos.distance_to(free_spot) < 8.0):
				balls[0].pos = free_spot
				break
		balls[0].gone = false
	turn = 1 - turn
	wait = 0.7


func _nicolas_shot() -> void:
	var white := balls[0].pos
	var targets := balls.slice(1).filter(func(b: Ball) -> bool: return not b.gone)
	var aim: Vector2 = targets[0].pos
	var best := INF
	for b: Ball in targets:
		for pocket: Vector2 in POCKETS:
			var normal := b.pos.direction_to(pocket)
			var point := b.pos - normal * (2.0 * RADIUS - 0.15)
			if not CLOTH.grow(-RADIUS).has_point(point) or white.direction_to(point).dot(normal) < 0.35:
				continue
			var cost := white.distance_to(point) + b.pos.distance_to(pocket)
			if cost < best:
				best = cost
				aim = point
	strike(white.direction_to(aim), 199.0)


func _draw() -> void:
	draw_texture(TABLE, Vector2.ZERO)
	draw_rect(Rect2(11, 8, 298, 28), Color("191524"))
	draw_rect(Rect2(11, 8, 298, 28), Color("62465d"), false)
	draw_texture_rect(FACE, Rect2(286, 13, 16, 16), false)
	_label("VOCÊ  %d" % points[0], Vector2(24, 24), "fce0ae")
	_label("SINUCA", Vector2(142, 24), "fce0ae")
	_label("%d  NICOLAS" % points[1], Vector2(221, 24), "fce0ae")
	if over:
		var result := "Empate!" if points[0] == points[1] else ("Você venceu!" if points[0] > points[1] else "Nicolas venceu!")
		_label(result, Vector2(18, 164), "ffd16d")
	elif turn == 1:
		_label("Vez do Nicolas", Vector2(18, 164), "ffd16d")
	elif rolling:
		_label("Aguarde a jogada", Vector2(18, 164), "ffd16d")
	else:
		_label("Puxe pra mirar. Solte pra tacar.", Vector2(18, 164), "ffd16d")
	draw_rect(LEAVE, Color("292032"))
	draw_rect(LEAVE, Color("76556b"), false)
	_label("VOLTAR", Vector2(261, 163), "fce0ae")
	if pointer != -2 and pull.length() >= 4.0:
		var start := balls[0].pos
		var way := pull.normalized()
		for i in range(1, 7):
			draw_circle(start + way * i * 5, 0.9, Color("f4e2af"))
		var cue := start - way * (7.0 + minf(pull.length(), 44.0) * 0.34)
		draw_line(cue, cue - way * 31.0, Color("e5ac60"), 2.0)
	for i in range(balls.size()):
		var ball := balls[i]
		if not ball.gone:
			var center := ball.pos.round()
			draw_circle(center, RADIUS + 1.0, Color("1b1424"))
			draw_circle(center, RADIUS, TINTS[i])
			draw_rect(Rect2(center - Vector2(1, 2), Vector2(2, 1)), Color("fff1d6"))


func _label(text: String, pos: Vector2, tint: String) -> void:
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, Color(tint))
