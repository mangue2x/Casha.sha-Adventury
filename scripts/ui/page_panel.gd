class_name PagePanel
extends ColorRect
## Módulo 09 — base dos painéis de tela cheia (bolsa e balcões da vila): uma
## página de 640x360 no centro e as peças para montar botões, ícones e textos.

signal closed

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const SCREEN := Vector2(640, 360)
const GOLD := Color("ffcb54")

var message := ""

var _pid: String = GameSession.local_player_id
var _page := Control.new()


func _ready() -> void:
	color = Color(0.08, 0.05, 0.12, 0.94)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	resized.connect(_center)
	_center()
	refresh()


## Um painel recusado é apagado antes de entrar na tela, e a página ainda não é
## filha dele.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		drop(_page)


## Apaga uma peça que ficou fora da árvore.
static func drop(node: Node) -> void:
	if is_instance_valid(node) and node.get_parent() == null:
		node.free()


## A página tem 640x360; em telas mais largas ela fica no centro.
func _center() -> void:
	_page.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


## Cada painel limpa a página e desenha a sua.
func refresh() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()


func close() -> void:
	closed.emit()
	queue_free()


func _checkpoint() -> void:
	ModuleRegistry.get_module("save").checkpoint()


# --- Peças


func _button(text: String, rect: Rect2, action: Callable, selected := false, parent: Control = _page) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", MenuKit.button_size(text, rect.size.x))
	b.add_theme_color_override("font_color", GOLD if selected else Color("f4e7c9"))
	var look := "botao_pressionado" if selected else "botao"
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/%s.tres" % look))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.add_theme_stylebox_override("disabled", load("res://assets/ui/botao_desativado.tres"))
	if selected:
		var frame := ReferenceRect.new()
		frame.border_color = GOLD
		frame.border_width = 2.0
		frame.editor_only = false
		frame.size = rect.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(frame)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


## Saldo do jogador. Sem `tail`, o ganho ou gasto só muda a cor do número.
func _purse(at: Vector2, tail := true) -> void:
	_page.add_child(CoinPurse.create(at, tail))


func _icon(texture: Texture2D, rect: Rect2, parent: Control = _page) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _text(text: String, rect: Rect2, parent: Control, font_size := 16, tint := Color("f4e7c9")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", MenuKit.readable(text, rect.size, font_size))
	l.add_theme_color_override("font_color", tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
