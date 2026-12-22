class_name TalkPanel
extends PagePanel
## Módulo 09 — conversa dentro de uma sala: retrato, fala e respostas por cima
## do cômodo, que continua à vista. O host guarda em que ponto a conversa está.

signal ended

const LINE := 18.0
const WIDE := 456.0

var npc := ""
var _view := {}
var _buttons: Array[Button] = []
var _waiting := false


static func create(view: Dictionary) -> TalkPanel:
	var p := TalkPanel.new()
	p._view = view
	p.npc = view.npc
	return p


func _ready() -> void:
	super()
	color = Color(0.05, 0.03, 0.08, 0.35)
	z_index = 10  # as luzes da sala ficam por baixo


func refresh() -> void:
	super()
	_buttons.clear()
	var options: Array = _view.options
	var said := FONT.get_multiline_string_size(_view.text, HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16).y
	var top := SCREEN.y - 8.0 - maxf(118.0, 40.0 + maxf(said, LINE * 2.0) + 28.0 * options.size() + 12.0)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	frame.position = Vector2(16, top)
	frame.size = Vector2(608, SCREEN.y - 8.0 - top)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(frame)
	var def := DataRegistry.get_def("npcs", npc)
	var face := CharacterComposer.npc_portrait(npc)
	var left := 30.0
	if face != null:
		_icon(face, Rect2(28, top + 10, 96, 96)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		left = 136.0
	_text(def.name, Rect2(left, top + 8, 460, 20), _page, 16, GOLD)
	_text(_view.text, Rect2(left, top + 30, WIDE, 40), _page, 16)
	for i: int in options.size():
		var b := _button(options[i], Rect2(left, SCREEN.y - 18.0 - 28.0 * (options.size() - i), WIDE, 25), _choose.bind(i))
		b.focus_mode = Control.FOCUS_ALL
		_buttons.append(b)
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## A tecla de usar escolhe a resposta marcada, como nas conversas da rua.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		for b in _buttons:
			if b.has_focus():
				get_viewport().set_input_as_handled()
				b.pressed.emit()
				return


func _choose(option: int) -> void:
	if _waiting:
		return
	_waiting = true
	GameSession.request("quests.choose", {"option": option}, func(r: Dictionary) -> void:
		_waiting = false
		if not is_inside_tree():
			return
		if not r.ok or r.changes.ended:
			_checkpoint()
			ended.emit()
			close()
			return
		_view = r.changes
		refresh())
