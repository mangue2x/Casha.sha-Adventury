class_name PulsePanel
extends PagePanel
## Módulo 09 — a água da lagoa: os pulsos aparecem um por um, com forma, som e
## legenda. Dá para rever quantas vezes quiser. Avisa `seen` quando a primeira
## volta termina.

signal seen

const SHAPES := ["Círculo", "Traço"]
const NUMBERS := ["zero", "um"]
const SOUNDS := [preload("res://assets/audio/pulso_zero.wav"), preload("res://assets/audio/pulso_um.wav")]
const LEAD_S := 0.6
const WATER := Rect2(120, 54, 400, 200)

var _order: Array = []
var _beat := 1.0
var _clock := 0.0
var _step := -1
var _done := false
var _told := false
var _caption: Label
var _pool: Control
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	var bell := ModuleRegistry.get_module("bell")
	_order = bell.sequence()
	_beat = float(bell.rules().pulse_s)
	_sound.bus = "Efeitos"
	add_child(_sound)
	super()


func refresh() -> void:
	super()
	_text("A água da lagoa", Rect2(16, 14, 400, 20), _page, 16, GOLD)
	_pool = Control.new()
	_pool.size = SCREEN
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.draw.connect(_draw_pool)
	_page.add_child(_pool)
	_caption = _text("Olhe o reflexo.", Rect2(40, 268, 560, 40), _page, 16)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button("Rever", Rect2(180, 316, 130, 32), replay)
	_button("Fechar", Rect2(330, 316, 130, 32), close)


func replay() -> void:
	_clock = 0.0
	_step = -1
	_done = false
	_caption.text = "Olhe o reflexo."


func _process(delta: float) -> void:
	_clock += delta
	_pool.queue_redraw()
	if _done:
		return
	var step := floori((_clock - LEAD_S) / _beat) if _clock >= LEAD_S else -1
	if step == _step:
		return
	_step = step
	if step < _order.size():
		_caption.text = "Pulso %d de %d. %s: %s." % [step + 1, _order.size(), SHAPES[_order[step]], NUMBERS[_order[step]]]
		_sound.stream = SOUNDS[_order[step]]
		_sound.play()
		return
	_done = true
	_caption.text = "A ordem da água: " + ", ".join(_order.map(func(n: int) -> String: return SHAPES[n].to_lower())) + "."
	if not _told:
		_told = true
		seen.emit()


func _draw_pool() -> void:
	var middle := WATER.get_center()
	for i in 4:
		_oval(middle, WATER.size / 2.0 - Vector2(16, 8) * i, Color("1f5f8c").lerp(Color("2f8fae"), i / 3.0))
	for i in 3:  # ondas que abrem devagar
		var k := fposmod(_clock * 0.25 + i / 3.0, 1.0)
		_ring(middle, WATER.size / 2.0 * k, Color(0.75, 0.95, 1.0, 0.35 * (1.0 - k)), 2.0)
	if _done:
		for i in _order.size():  # todos juntos no fim, para conferir
			_shape(_order[i], middle + Vector2((i - (_order.size() - 1) / 2.0) * 90.0, 0), 0.6, 1.0)
	elif _step >= 0 and _step < _order.size():
		var part := fposmod(_clock - LEAD_S, _beat) / _beat
		var light := sin(clampf(part / 0.85, 0.0, 1.0) * PI)
		_shape(_order[_step], middle, 1.0 + 0.1 * light, light)


## Círculo é zero, traço é um. O brilho nunca some de uma vez, para não piscar forte.
func _shape(kind: int, at: Vector2, grow: float, light: float) -> void:
	var tint := Color(0.85, 1.0, 1.0, light)
	if kind == 0:
		_ring(at, Vector2(46, 40) * grow, Color(0.4, 0.9, 1.0, light * 0.5), 14.0 * grow)
		_ring(at, Vector2(46, 40) * grow, tint, 6.0 * grow)
	else:
		_pool.draw_line(at + Vector2(0, -44) * grow, at + Vector2(0, 44) * grow, Color(0.4, 0.9, 1.0, light * 0.5), 20.0 * grow)
		_pool.draw_line(at + Vector2(0, -42) * grow, at + Vector2(0, 42) * grow, tint, 9.0 * grow)


static func _around(at: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 33:
		points.append(at + Vector2.from_angle(TAU * i / 32.0) * half)
	return points


func _oval(at: Vector2, half: Vector2, tint: Color) -> void:
	_pool.draw_colored_polygon(_around(at, half).slice(0, 32), tint)


func _ring(at: Vector2, half: Vector2, tint: Color, width: float) -> void:
	_pool.draw_polyline(_around(at, half), tint, width)
