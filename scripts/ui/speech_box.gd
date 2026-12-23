class_name SpeechBox
extends RefCounted
## Módulo 09 — a caixa das falas: fundo preto, letra branca e moldura de
## cordel com tampinhas nos cantos. Vale para toda fala de NPC e para os avisos
## escritos por cima do jogo. A arte sai de tools/sprites/caixa_fala.gd.

const STYLE := preload("res://assets/ui/fala.tres")
const PLAQUE := preload("res://assets/ui/fala_placa.tres")
const FLAGS := preload("res://assets/ui/fala_bandeirinhas.png")
const CRAB := preload("res://assets/ui/fala_caranguejo.png")
## A fonte já vem tingida de creme (f4e7c9). Este tom compensa e dá branco na tela.
const INK := Color(255.0 / 244.0, 255.0 / 231.0, 255.0 / 201.0)


## Põe um texto solto dentro da caixa.
static func dress(label: Label) -> Label:
	label.add_theme_stylebox_override("normal", STYLE)
	white(label)
	return label


## Só a letra branca, para o texto que já está dentro de uma caixa preta.
static func white(label: Label) -> Label:
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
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
