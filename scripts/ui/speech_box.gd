class_name SpeechBox
extends RefCounted
## Módulo 09 — a caixa das falas: fundo pixelado escuro, letra branca e moldura de
## cordel com tampinhas nos cantos. Vale para toda fala de NPC. A arte sai de
## tools/sprites/caixa_fala.gd. Os avisos durante o jogo usam `note`, uma faixa
## escura e fina, para não tampar o mundo.

static var style := SpeechStyle.new()
static var note := _note()
const PLAQUE := preload("res://assets/ui/fala_placa.tres")
const FLAGS := preload("res://assets/ui/fala_bandeirinhas.png")
const CRAB := preload("res://assets/ui/fala_caranguejo.png")
const INK := Color.WHITE


## Põe um texto solto dentro da caixa.
static func dress(label: Label) -> Label:
	label.add_theme_stylebox_override("normal", style)
	white(label)
	return label


## Aviso por cima do jogo: letra média numa faixa escura, sem moldura.
static func dress_note(label: Label) -> Label:
	label.add_theme_stylebox_override("normal", note)
	label.add_theme_font_size_override("font_size", MenuKit.MEDIUM)
	return white(label)


static func _note() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("191326d9")
	s.border_color = Color("6d5a86")
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


## Só a letra branca, para o texto que já está dentro de uma caixa.
static func white(label: Label) -> Label:
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_shadow_color", Color("1c1317"))
	return label


## Ajusta a caixa ao texto, centrada em `x` e com a base em `bottom`.
static func fit(label: Label, x: float, bottom: float) -> void:
	label.size = label.get_minimum_size()
	label.position = Vector2(x - label.size.x / 2.0, bottom - label.size.y).floor()


## Enfeites da conversa: o nome na placa de bar, as bandeirinhas e o caranguejo
## sentado na borda. Ficam num Node2D para não mexer na arrumação da caixa.
static func adorn(panel: PanelContainer, title: Label) -> void:
	var extras := Node2D.new()
	extras.name = "Enfeites"
	panel.add_child(extras)
	var flags := TextureRect.new()
	flags.texture = FLAGS
	flags.stretch_mode = TextureRect.STRETCH_TILE
	flags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extras.add_child(flags)
	var crab := Sprite2D.new()
	crab.texture = CRAB
	crab.centered = false
	crab.scale = Vector2(2, 2)  # o mesmo tamanho de pixel do cenário
	extras.add_child(crab)
	title.add_theme_stylebox_override("normal", PLAQUE)
	white(title)
	extras.add_child(title)
	var arrange := func() -> void:
		flags.position = Vector2(9, 7)
		flags.size = Vector2(panel.size.x - 18.0, FLAGS.get_height())
		crab.position = Vector2(panel.size.x - 78.0, 6.0 - 2.0 * CRAB.get_height())
		title.size = title.get_minimum_size()
		title.position = Vector2(16, 6.0 - title.size.y)
	panel.resized.connect(arrange)
	arrange.call()
