class_name StoryTalk
extends PagePanel
## Módulo 09 — uma conversa da abertura, na mesma caixa das conversas de NPC. As
## falas passam uma por vez, sob comando, e a última pode pedir uma resposta.
## `closed` sai uma vez só, quando a conversa termina.

signal turned(page: int)

const WIDE := 456.0
const LINE := 20.0

## Resposta escolhida, ou -1.
var answer := -1
var page := 0

var _pages: Array = []  # {name, face, text, next?}
var _options: Array = []
var _must := false
var _buttons: Array[Button] = []
var _typed: TypedText
var _over := false


## `must` impede fechar sem responder.
static func create(pages: Array, options: Array = ["Fechar"], must := false) -> StoryTalk:
	var t := StoryTalk.new()
	t._pages = pages
	t._options = options
	t._must = must
	return t


## Fala de um amigo do salão: o nome e a cara vêm do elenco.
static func said(friend: String, text: String) -> Dictionary:
	return {"name": DataRegistry.get_def("friends", friend).name, "face": face_of(friend), "text": text}


static func face_of(friend: String) -> Texture2D:
	return first_frame(FriendBody.sheet(friend))


## Parado, de frente.
static func first_frame(sheet: Texture2D) -> Texture2D:
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = Rect2(0, 0, 16, 16)
	return t


func _ready() -> void:
	super()
	color = Color(0.05, 0.03, 0.08, 0.2)
	z_index = 10


func refresh() -> void:
	super()
	_buttons.clear()
	var now: Dictionary = _pages[page]
	var last := page == _pages.size() - 1
	var options: Array = _options if last else [now.get("next", "Continuar")]
	var rows := roundf(FONT.get_multiline_string_size(now.text, HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16).y / FONT.get_height(16))
	var tall := maxf(124.0, 24.0 + LINE * maxf(rows, 2.0) + 28.0 * options.size() + 16.0)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", SpeechBox.style)
	frame.position = Vector2(16, SCREEN.y - 6.0 - tall)
	frame.size = Vector2(608, tall)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(frame)
	if now.get("name", "") != "":
		var title := _text(now.name, Rect2(), _page, 16)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		_page.remove_child(title)
		SpeechBox.adorn(frame, title)
	var top := frame.position.y + 20.0
	if now.get("face") != null:
		_icon(now.face, Rect2(32, top + 2, 88, 88)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var words := SpeechBox.white(_text(now.text, Rect2(136, top, WIDE, 40), _page, 16))
	for i: int in options.size():
		var b := _button(options[i], Rect2(124, SCREEN.y - 16.0 - 28.0 * (options.size() - i), 488, 25), _choose.bind(i))
		b.focus_mode = Control.FOCUS_ALL
		_buttons.append(b)
	_buttons[0].grab_focus()
	_typed = TypedText.start(words, _buttons)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		for b in _buttons:
			if b.has_focus():
				get_viewport().set_input_as_handled()
				b.pressed.emit()
				return


func _choose(option: int) -> void:
	if _over:
		return
	if page < _pages.size() - 1:
		page += 1
		turned.emit(page)
		refresh()
		return
	answer = option
	_finish()


## Voltar encerra a conversa, menos quando ela espera uma escolha.
func close() -> void:
	if not _must:
		_finish()


func _finish() -> void:
	if _over:
		return
	_over = true
	super.close()
