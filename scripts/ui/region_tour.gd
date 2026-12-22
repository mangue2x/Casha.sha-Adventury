class_name RegionTour
extends Control
## Módulo 09 — apresentação de uma região na primeira chegada: a câmera passeia
## pelos lugares principais, com faixas de cinema, e volta ao personagem. O mundo
## não para, e um toque pula.

signal finished

const MOVE := 0.7
const LOOK := 0.6
const BAR := 34.0
const LAST := 2.4      # recado final, já de volta ao personagem

var camera := Vector2.ZERO

var _points: Array = []   # [{position, label}]
var _home := Vector2.ZERO
var _stop := {}
var _time := 0.0
var _name: Label
var _note: Label
var _hint: Label
var _stars: HeartsBar


static func create(stop: Dictionary, points: Array, home: Vector2) -> RegionTour:
	var t := RegionTour.new()
	t._stop = stop
	t._points = points
	t._home = home
	t.camera = home
	return t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_name = MenuKit.text(_stop.name, Rect2(0, 0, 400, 20), self, 16, MenuKit.GOLD)
	_note = MenuKit.text("", Rect2(0, 0, 400, 20), self, 16)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = MenuKit.text("Toque para pular", Rect2(0, 0, 140, 10), self, 8, MenuKit.SOFT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if int(_stop.stars) > 0:
		_stars = HeartsBar.new().setup(HeartsBar.STAR, MenuKit.GOLD)
		add_child(_stars)
		_stars.show_points(int(_stop.stars) * 2, 10)
	resized.connect(_place)
	_place()


func _place() -> void:
	_name.position = Vector2(16, 9)
	if _stars != null:
		_stars.position = Vector2(24 + _name.get_theme_font("font").get_string_size(_stop.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 13)
	_hint.position = Vector2(size.x - 156, 13)
	_note.size = Vector2(size.x - 32, 20)
	_note.position = Vector2(16, size.y - BAR + 9)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	var step := MOVE + LOOK
	var i := floori(_time / step)
	if i < _points.size():
		var from: Vector2 = _home if i == 0 else _points[i - 1].position
		camera = from.lerp(_points[i].position, _ease((_time - i * step) / MOVE))
		_note.text = _points[i].label
	else:
		var left := _time - _points.size() * step
		var from: Vector2 = _home if _points.is_empty() else _points[-1].position
		camera = from.lerp(_home, _ease(left / MOVE))
		_note.text = "Anotado no diário. O Terminal traz você de volta."
		if left >= LAST:
			skip()
	queue_redraw()


func skip() -> void:
	if not is_queued_for_deletion():
		queue_free()
		finished.emit()


static func _ease(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		accept_event()
		skip()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event.is_action("ui_accept") or event.is_action("interact")):
		get_viewport().set_input_as_handled()
		skip()


func _draw() -> void:
	var bar := roundf(BAR * _ease(_time / 0.4))
	draw_rect(Rect2(0, 0, size.x, bar), MapArt.OUTLINE)
	draw_rect(Rect2(0, size.y - bar, size.x, bar), MapArt.OUTLINE)
