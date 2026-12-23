class_name BlackFlash
extends Node2D
## Módulo 09 — Tapa da Mulesta: raios pretos de borda vermelha que estalam no ponto
## do impacto e somem. A versão parada, `cling`, envolve a criatura enfraquecida.

const RED := Color("ff2238")
const BLACK := Color("0b0508")
const CORE := Color("ffd9d2")
const TIME := 0.45
const STEP := 0.045  # os raios mudam de forma a cada passo, como desenho animado
const BOLTS := 11

var _left := TIME
var _seed := randi()
var _dir := Vector2.RIGHT


static func burst(parent: Node, at: Vector2, dir: Vector2) -> BlackFlash:
	var flash := BlackFlash.new()
	flash.position = at.round()
	flash._dir = dir if dir != Vector2.ZERO else Vector2.RIGHT
	flash.z_index = 5
	parent.add_child(flash)
	return flash


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var gone := 1.0 - clampf(_left / TIME, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + int((TIME - _left) / STEP)
	# No primeiro instante, um clarão vermelho com o miolo preto.
	if gone < 0.3 and Settings.value("flashes"):
		var size := 20.0 - gone * 30.0
		draw_circle(Vector2.ZERO, size, Color(RED, 0.9))
		draw_circle(Vector2.ZERO, size * 0.72, BLACK)
		draw_circle(Vector2.ZERO, size * 0.22, CORE)
	var reach := lerpf(30.0, 58.0, sqrt(gone))
	for i in BOLTS:
		if rng.randf() < gone * 0.8:
			continue  # vão se apagando um a um
		# Metade acompanha o golpe; a outra metade se espalha em volta.
		var angle := _dir.angle() + rng.randf_range(-0.7, 0.7) if i % 2 == 0 else rng.randf() * TAU
		bolt(self, rng, Vector2.from_angle(angle) * reach * gone * 0.45, angle, reach * rng.randf_range(0.6, 1.1), 1.0 - gone * 0.5)
	for i in 14:
		var at := Vector2.from_angle(rng.randf() * TAU) * reach * rng.randf_range(0.3, 1.2)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), RED if i % 2 == 0 else BLACK)


## Um raio em ziguezague: borda vermelha, corpo preto.
static func bolt(on: CanvasItem, rng: RandomNumberGenerator, from: Vector2, angle: float, length: float, thick: float) -> void:
	var points := PackedVector2Array([from.round()])
	var ahead := Vector2.from_angle(angle)
	for k in range(1, 6):
		var side := ahead.orthogonal() * rng.randf_range(-6.0, 6.0) * (1.0 if k < 5 else 0.0)
		points.append((from + ahead * length * k / 5.0 + side).round())
	on.draw_polyline(points, RED, 5.0 * thick)
	on.draw_polyline(points, BLACK, 2.5 * thick)


## Faíscas em volta de quem está enfraquecido.
static func cling(on: CanvasItem, at: Vector2, time: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(time / 0.09) * 7919 + int(at.x)
	for i in 3:
		var angle := rng.randf() * TAU
		bolt(on, rng, at + Vector2.from_angle(angle) * 7.0, angle + rng.randf_range(-1.2, 1.2), 10.0, 0.5)
