class_name MenuKit
extends RefCounted
## Módulo 09 — peças do menu: botões que aceitam foco, para jogar também com
## teclado e controle, e as animações de abrir e de trocar de aba.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const GOLD := Color("ffcb54")
const CREAM := Color("f4e7c9")
const SOFT := Color("b8a9c9")
const SHADE := Color(0.08, 0.05, 0.12, 0.4)  # o jogo continua visível atrás
const SMALL := 8
const MEDIUM := 12
const LINE_GAP := 3
const OPEN_TIME := 0.16
const TAB_TIME := 0.12
## Desenhos de icones_menu.png, na ordem de tools/sprites/gen_menu.py.
const ICONS := ["language", "fullscreen", "pause_on_leave", "master_volume", "music_volume", "sfx_volume", "muted",
	"particles", "lights", "fps_limit", "screen_shake", "button_size", "button_side", "button_height", "button_opacity",
	"compact_hud", "toast_size", "controles", "interface", "graficos", "jogo", "memorias", "lugar", "primordial"]


## Letra pequena só onde a média não cabe. A média (12) lê bem no celular; a pequena
## (8) sobra para linhas apertadas. Os outros tamanhos ficam como foram pedidos.
static func readable(content: String, room: Vector2, asked: int) -> int:
	if asked != SMALL or content == "" or room.x <= 0.0:
		return asked
	var used := FONT.get_multiline_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, room.x, MEDIUM)
	var lines := roundf(used.y / FONT.get_height(MEDIUM))
	return MEDIUM if used.x <= room.x and lines * (MEDIUM + LINE_GAP) - LINE_GAP <= room.y + 1.0 else SMALL


## A maior letra em que o texto de um botão cabe em uma linha.
static func button_size(content: String, room: float) -> int:
	for wanted: int in [16, MEDIUM]:
		if content.length() * wanted * 0.75 + 16.0 <= room:
			return wanted
	return SMALL


static func button(content: String, rect: Rect2, action: Callable, parent: Node, art: Texture2D = null, selected := false) -> Button:
	var b := Button.new()
	b.text = content
	b.position = rect.position
	b.custom_minimum_size = rect.size
	b.size = rect.size
	b.add_theme_font_override("font", FONT)
	var room := rect.size.x - (24.0 if art != null else 0.0)
	b.add_theme_font_size_override("font_size", button_size(content, room))
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, GOLD if selected else CREAM)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var look: String = {"pressed": "botao_pressionado", "disabled": "botao_desativado"}.get(state,
			"botao_pressionado" if selected else "botao")
		b.add_theme_stylebox_override(state, load("res://assets/ui/%s.tres" % look))
	b.add_theme_stylebox_override("focus", _focus())
	if art != null:
		b.icon = art
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 8)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


static func _focus() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = GOLD
	s.set_border_width_all(2)
	return s


## Dá o foco no fim do quadro, se o botão ainda estiver na tela.
static func focus_later(control: Control) -> void:
	var id := control.get_instance_id()
	(func() -> void:
		var target := instance_from_id(id) as Control
		if target != null and target.is_inside_tree():
			target.grab_focus()).call_deferred()


static func text(content: String, rect: Rect2, parent: Node, font_size := 16, tint := CREAM) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", readable(content, rect.size, font_size))
	l.add_theme_color_override("font_color", tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.size = rect.size  # a largura vem antes do texto, que decide a quebra de linha
	l.text = content
	return l


static func picture(texture: Texture2D, rect: Rect2, parent: Node) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


static func icon(id: String) -> Texture2D:
	if id in ICONS:
		var a := AtlasTexture.new()
		a.atlas = load("res://assets/ui/icones_menu.png")
		a.region = Rect2(ICONS.find(id) * 16, 0, 16, 16)
		return a
	return load("res://assets/ui/icone_%s.png" % id)


## Um dos desenhos de icones_estatisticas.png, na ordem de pecas_resultados.json.
static func stat_icon(at: int) -> Texture2D:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/ui/resultados/icones_estatisticas.png")
	a.region = Rect2(at * 16, 0, 16, 16)
	return a


static func portal() -> Texture2D:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/lobby/portal.png")
	a.region = Rect2(0, 0, 48, 48)
	return a


## Clareia o painel enquanto ele desliza até o lugar.
static func slide_in(node: Control, from: Vector2, time: float) -> void:
	var home := node.position
	node.position = home + from
	node.modulate.a = 0.0
	var t := node.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(node, "position", home, time)
	t.tween_property(node, "modulate:a", 1.0, time)


## "2:05" ou "1:02:05".
static func clock(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [int(s / 3600.0), int(s / 60.0) % 60, s % 60]
	return "%d:%02d" % [int(s / 60.0), s % 60]
