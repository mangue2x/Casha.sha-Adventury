class_name SpeechBox
extends RefCounted
## Módulo 09 — a caixa das falas: fundo preto e letra branca. Vale para toda
## fala de NPC e para os avisos escritos por cima do jogo.

const STYLE := preload("res://assets/ui/fala.tres")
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
