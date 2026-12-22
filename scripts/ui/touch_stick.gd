class_name TouchStick
extends Control
## Direcional de toque da demo (Módulo 09). Encoste o dedo em qualquer lugar
## livre da tela e arraste: a direção sai do ponto onde o dedo encostou.
## Botões da interface consomem o próprio toque e não movem o personagem.

const RADIUS := 40.0
const DEADZONE := 0.2

## Direção atual, com comprimento entre 0 e 1.
var direction := Vector2.ZERO

## Fração da largura da tela, a partir da esquerda, que aceita o toque inicial.
var width_ratio := 1.0

var _finger := -1
var _origin := Vector2.ZERO
var _current := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION and Shortcuts.visible():
		return  # no computador, o mouse ataca em vez de andar
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and _finger == -1 and _accepts(event.position):
			_finger = event.index
			_origin = event.position
			_current = event.position
			direction = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger:
		_current = event.position
		direction = direction_for(_origin, _current)
		queue_redraw()


## Soltar o dedo é tratado aqui para valer mesmo em cima de um botão.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == _finger and (event.canceled or not event.pressed):
		_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release()


func _draw() -> void:
	if _finger == -1:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.15))
	draw_circle(_origin + (_current - _origin).limit_length(RADIUS), 14.0, Color(1, 1, 1, 0.45))


func _accepts(point: Vector2) -> bool:
	return width_ratio >= 1.0 or point.x <= get_viewport_rect().size.x * width_ratio


func _release() -> void:
	_finger = -1
	direction = Vector2.ZERO
	queue_redraw()


static func direction_for(origin: Vector2, current: Vector2) -> Vector2:
	var v := ((current - origin) / RADIUS).limit_length(1.0)
	return Vector2.ZERO if v.length() < DEADZONE else v
