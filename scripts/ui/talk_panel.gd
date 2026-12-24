class_name TalkPanel
extends PagePanel
## Módulo 09 — conversa dentro de um cômodo: retrato, fala e respostas na caixa
## preta (SpeechBox), por cima da sala, que continua à vista. O host guarda em
## que ponto a conversa está.

const LINE := 20.0
const WIDE := 456.0

var npc := ""
var _view := {}
var _buttons: Array[Button] = []
var _waiting := false
var _over := false


static func create(view: Dictionary) -> TalkPanel:
	var p := TalkPanel.new()
	p._view = view
	p.npc = view.npc
	return p


func _ready() -> void:
	super()
	color = Color(0.05, 0.03, 0.08, 0.2)
	z_index = 10  # as luzes da sala ficam por baixo


func refresh() -> void:
	super()
	_buttons.clear()
	var options: Array = _view.options
	var rows := roundf(FONT.get_multiline_string_size(_view.text, HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16).y / FONT.get_height(16))
	var tall := maxf(124.0, 24.0 + LINE * maxf(rows, 2.0) + 28.0 * options.size() + 16.0)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", SpeechBox.style)
	frame.position = Vector2(16, SCREEN.y - 6.0 - tall)
	frame.size = Vector2(608, tall)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(frame)
	var title := _text(DataRegistry.get_def("npcs", npc).name, Rect2(), _page, 16)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_page.remove_child(title)
	SpeechBox.adorn(frame, title)
	var top := frame.position.y + 20.0
	var face := CharacterComposer.npc_portrait(npc)
	_icon(face if face != null else Patrons.portrait(npc), Rect2(32, top + 2, 88, 88)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var said := SpeechBox.white(_text(_view.text, Rect2(136, top, WIDE, 40), _page, 16))
	for i: int in options.size():
		var b := _button(options[i], Rect2(136, SCREEN.y - 16.0 - 28.0 * (options.size() - i), WIDE, 25), _choose.bind(i))
		b.focus_mode = Control.FOCUS_ALL
		_buttons.append(b)
	_buttons[0].grab_focus()
	TypedText.start(said, _buttons)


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
			_over = true
			_checkpoint()
			close()
			return
		_view = r.changes
		refresh())


## Sair no meio da conversa libera quem estava falando.
func close() -> void:
	if not _over:
		_over = true
		GameSession.request("quests.leave", {})
	super()
