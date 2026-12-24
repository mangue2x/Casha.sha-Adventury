class_name RoomSky
extends Node2D
## Módulo 09 — a hora e o clima dentro de um cômodo que tem `windows` em
## data/rooms.json: a luz e a chuva nas janelas, e a sala mais escura de
## madrugada. Os lampiões ficam por cima da sombra. Só lê o módulo sky.

const SIZE := Vector2(304, 140)
const CHANGE := 4.0   # segundos até uma luz virar a outra
const EVENING := 0.4  # quanto da cor da madrugada já se vê à noite
const FALL := Vector2(-6, 44)

var _panes: Array[Rect2] = []
var _late := Color.WHITE
var _shade := Node2D.new()  # multiplica o que está embaixo
var _room := Color.WHITE
var _glass := Color.WHITE
var _rain := 0.0
var _fog := 0.0
var _time := 0.0
var _fresh := true  # o primeiro quadro já nasce com a luz certa
var _sky: GameModule = ModuleRegistry.get_module("sky")
var _patrons: GameModule = ModuleRegistry.get_module("patrons")


static func create(room: Dictionary) -> RoomSky:
	var s := RoomSky.new()
	for w: Array in room.windows:
		s._panes.append(Rect2(w[0], w[1], w[2], w[3]))
	s._late = Color(str(room.get("late", "ffffff")))
	return s


func _init() -> void:
	z_index = 1
	var mix := CanvasItemMaterial.new()
	mix.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_shade.material = mix
	_shade.show_behind_parent = true
	_shade.draw.connect(_draw_shade)
	add_child(_shade)


## A cor da sala a esta hora: um pouco mais escura à noite e bem mais de madrugada.
func room_light() -> Color:
	if not Settings.value("lights"):
		return Color.WHITE
	return Color.WHITE.lerp(_late, 1.0 if _patrons.is_late() else _sky.darkness(_sky.hour()) * EVENING)


func _process(delta: float) -> void:
	_time += delta
	var def: Dictionary = _sky.weather_def()
	var step := 1.0 if _fresh else delta / CHANGE
	_fresh = false
	_room = _toward(_room, room_light(), step)
	_glass = _toward(_glass, _sky.light(_sky.hour(), Color(str(def.tint))) if Settings.value("lights") else Color.WHITE, step)
	_rain = move_toward(_rain, float(def.rain), step)
	_fog = move_toward(_fog, float(def.fog), step)
	_shade.queue_redraw()
	queue_redraw()


static func _toward(from: Color, to: Color, step: float) -> Color:
	return Color(move_toward(from.r, to.r, step), move_toward(from.g, to.g, step), move_toward(from.b, to.b, step))


func _draw_shade() -> void:
	_shade.draw_rect(Rect2(Vector2.ZERO, SIZE), _room)
	for pane in _panes:
		_shade.draw_rect(pane, _glass)


func _draw() -> void:
	for pane in _panes:
		if _fog > 0.0:
			draw_rect(pane, Color(0.88, 0.92, 0.95, 0.45 * _fog))
		if _rain > 0.0 and Settings.value("particles"):
			_draw_rain(pane)
		if SkyView.bolt > 0.0:
			draw_rect(pane, Color(0.86, 0.92, 1.0, SkyView.bolt))


func _draw_rain(pane: Rect2) -> void:
	for i in int(pane.get_area() / 28.0 * _rain):
		var start := Vector2(hash([i, pane.position.x]) % 997, hash([pane.position.x, i, 3]) % 991)
		var at := (start + FALL * _time * (0.85 + (i % 4) * 0.1)).posmodv(pane.size - Vector2(1, 3)).floor()
		draw_rect(Rect2(pane.position + at, Vector2(1, 3)), Color(0.78, 0.88, 1.0, 0.7))
