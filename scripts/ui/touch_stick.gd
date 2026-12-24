class_name TouchStick
extends Control
## Módulo 09 — o analógico de toque, o mesmo em todo lugar em que se anda.
## Parado, ele aparece no canto de baixo. Encoste o dedo em qualquer lugar livre
## do lado dele e arraste: a direção sai do ponto onde o dedo encostou. Botões da
## interface consomem o próprio toque e não movem o personagem.

const RADIUS := 40.0
const DEADZONE := 0.12
const HOME := Vector2(76, 84)  # do canto de baixo até o centro, parado
const REST := 0.45             # opacidade parado e em uso
const HELD := 0.8
const SENSES := [1.35, 1.0, 0.7]  # arrasto até correr, por "stick_sense"
const GRIP := 1.7                 # no modo fixo, até onde o dedo pega, em raios

## Direção atual, com comprimento entre 0 e 1.
var direction := Vector2.ZERO

## Fração da largura da tela, a partir da esquerda, que aceita o toque inicial.
var width_ratio := 1.0

## Desligado, solta o dedo e não aceita outro: há uma tela aberta por cima.
var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			release()
		queue_redraw()

var _finger := -1
var _origin := Vector2.ZERO
var _current := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(queue_redraw)
	Settings.changed.connect(func(_key: String) -> void: release())
	AppLife.left.connect(release)


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION and Shortcuts.visible():
		return  # no computador, o mouse ataca em vez de andar
	if enabled and event is InputEventScreenTouch and event.pressed and not event.canceled \
			and _finger == -1 and _accepts(event.position):
		_finger = event.index
		_origin = home() if Settings.value("stick_fixed") else event.position
		_current = event.position
		direction = direction_for(_origin, _current, _reach())
		queue_redraw()


## Arrastar e soltar são tratados aqui para valer mesmo em cima de um botão.
func _input(event: InputEvent) -> void:
	if _finger == -1:
		return
	if event is InputEventScreenTouch and event.index == _finger:
		release()  # soltou, ou encostou de novo sem que a soltura chegasse
	elif event is InputEventScreenDrag and event.index == _finger:
		_current = event.position
		direction = direction_for(_origin, _current, _reach())
		queue_redraw()


func _draw() -> void:
	var held := _finger != -1
	if not held and (Shortcuts.visible() or not enabled):
		return
	var center := _origin if held else home()
	var size := radius()
	var knob := center + ((_current - _origin) * size / _reach()).limit_length(size) if held else center
	var alpha: float = (HELD if held else REST) * Settings.value("stick_opacity")
	draw_circle(center, size, Color(0.106, 0.078, 0.141, alpha * 0.45))
	draw_arc(center, size, 0.0, TAU, 32, Color(0.957, 0.906, 0.788, alpha * 0.6), 2.0)
	draw_circle(knob, 15.0 * size / RADIUS, Color(0.957, 0.906, 0.788, alpha * 0.75))


## Onde ele descansa, igual em todas as telas.
func home() -> Vector2:
	var view := get_viewport_rect().size
	var margin := SafeArea.margins(view)
	var x: float = view.x - margin.z - HOME.x if Settings.value("left_handed") else margin.x + HOME.x
	return Vector2(x, view.y - margin.w - HOME.y)


static func radius() -> float:
	return RADIUS * Settings.value("stick_size")


## Quanto arrastar para chegar à velocidade cheia.
static func _reach() -> float:
	return radius() * SENSES[Settings.value("stick_sense")]


func _accepts(point: Vector2) -> bool:
	return on_side(point) and (not Settings.value("stick_fixed") or point.distance_to(home()) <= radius() * GRIP)


## O ponto está no lado da tela que é do analógico?
func on_side(point: Vector2) -> bool:
	if width_ratio >= 1.0:
		return true
	var wide := get_viewport_rect().size.x
	return point.x >= wide * (1.0 - width_ratio) if Settings.value("left_handed") else point.x <= wide * width_ratio


func release() -> void:
	_finger = -1
	direction = Vector2.ZERO
	queue_redraw()


static func direction_for(origin: Vector2, current: Vector2, reach := RADIUS) -> Vector2:
	var v := ((current - origin) / reach).limit_length(1.0)
	return Vector2.ZERO if v.length() < DEADZONE else v
