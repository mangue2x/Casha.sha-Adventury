class_name RoomGoalBar
extends Control

## Módulo 09 — símbolo, nome e andamento do objetivo da sala. Uma sala com
## objetivo nunca tem chefe.

const HEIGHT := 26.0
const WIDTH := 144.0  # cabe entre as barras do jogador e o botão Domínio
const SYMBOL := "res://assets/masmorras/objetivos/simbolo_%s.png"

var _icon := TextureRect.new()
var _name: Label
var _state: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, HEIGHT)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.position = Vector2(4, 1)
	add_child(_icon)
	_name = MenuKit.text("", Rect2(32, 2, WIDTH - 34, 10), self, 8, Color("ffcb54"))
	_state = MenuKit.text("", Rect2(32, 13, WIDTH - 34, 10), self, 8, Color.WHITE)
	hide()


func refresh(view: Dictionary) -> void:
	visible = not view.is_empty()
	if not visible:
		return
	_icon.texture = load(SYMBOL % view.id)
	_name.text = DataRegistry.get_def("room_goals", view.id).name
	_state.text = state_text(view)


static func state_text(view: Dictionary) -> String:
	match view.id:
		"invasao":
			return "Aguente até o fim"  # a contagem das ondas é de WaveHud
		"mecanismos", "escuridao":
			return "%d de %d" % [view.count, view.total] if view.count < view.total else "Derrote quem sobrou"
		"memoria":
			return "Passo %d de %d" % [view.count, view.total]
		"cristal":
			return "Faltam %d s" % ceili(view.left) if view.left > 0.0 else "Derrote quem sobrou"
		"fuga":
			return "Faltam %d s" % ceili(view.left) if view.left > 0.0 else "Corra até o portal"
		"resgate":
			return "Derrote quem sobrou" if view.marks[0].on else "Abra a jaula"
		"cacada":
			return "Derrote o alvo"
	return "Não fique parado"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("191326e0"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("6d5a86"), false, 1.0)
