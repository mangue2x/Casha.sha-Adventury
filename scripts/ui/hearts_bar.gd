class_name HeartsBar
extends Control
## Módulo 09 — fileira de corações ou de escudos. Cada símbolo vale 2 pontos e
## pode aparecer pela metade.

const HEART := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
const SHIELD := ["1111111", "1111111", "1111111", "0111110", "0111110", "0011100"]
const STAR := ["0001000", "1111111", "0111110", "0011100", "0111110", "1100011"]
const PIXEL := 1.5
const PITCH := 13.0
const MAX_WIDTH := 220.0  # com muita vida, os símbolos se sobrepõem
const EMPTY := Color("3a2f49")
const OUTLINE := Color("1b1424")

var shape: Array = HEART
var fill := Color("e2405a")
var value := 0
var maximum := 0
var _nudge := 0.0
var _lost := 0  # até onde ia antes do último golpe: aparece em branco por um instante


func setup(new_shape: Array, color: Color) -> HeartsBar:
	shape = new_shape
	fill = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


## Cor do que está cheio: o veneno deixa os corações verdes.
func paint(color: Color) -> void:
	if fill != color:
		fill = color
		queue_redraw()


## Onde a fileira acaba.
func width() -> float:
	return minf(PITCH * ceilf(maximum / 2.0), MAX_WIDTH + PITCH)


## `points` pode ser quebrado; qualquer resto de vida aparece como meio coração.
func show_points(points: float, limit: int) -> void:
	var rounded := ceili(points - 0.001)
	if rounded != value or limit != maximum:
		if rounded < value and limit == maximum and is_inside_tree():
			_lost = maxi(_lost, value)
			_shake()
		value = rounded
		maximum = limit
		queue_redraw()


func _shake() -> void:
	var t := create_tween()
	for x: float in [3.0, -3.0, 2.0, 0.0]:
		t.tween_method(func(at: float) -> void:
			_nudge = at
			queue_redraw(), _nudge, x, 0.05)
	t.tween_interval(0.2)
	t.tween_callback(func() -> void:
		_lost = 0
		queue_redraw())


func _draw() -> void:
	var count := ceili(maximum / 2.0)
	for i in count:
		var corner := Vector2(i * minf(PITCH, MAX_WIDTH / count) + _nudge, 0)
		_stamp(corner, OUTLINE, 7, true)
		_stamp(corner, EMPTY, 7)
		_stamp(corner, Color.WHITE, 7 if _lost >= i * 2 + 2 else (4 if _lost == i * 2 + 1 else 0))
		_stamp(corner, fill, 7 if value >= i * 2 + 2 else (4 if value == i * 2 + 1 else 0))


func _stamp(corner: Vector2, color: Color, columns: int, border := false) -> void:
	for y in shape.size():
		for x in columns:
			if shape[y][x] == "1":
				var cell := Rect2(corner + Vector2(x, y) * PIXEL, Vector2.ONE * PIXEL)
				draw_rect(cell.grow(PIXEL) if border else cell, color)
