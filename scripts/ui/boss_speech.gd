class_name BossSpeech
extends Label
## Módulo 09 — a caixa em que os chefes falam: roxa, com dois chifres e o nome
## deles. O chefe fala quando aparece e quando a vida está no fim
## (data/boss_lines.json). Fica embaixo, para não cobrir o chefe, e não para a
## luta nem segura toques.

const WIDTH := 300.0
const NAME_WIDTH := 240.0  # nome maior que isto usa a letra pequena
const SPEAK_S := 4.5
const LOW_LIFE := 0.35
const HORN := preload("res://assets/ui/fala_chifre.png")
const PLAQUE := preload("res://assets/ui/fala_placa_chefe.tres")

static var style := SpeechStyle.new(preload("res://assets/ui/fala_chefe.tres"),
	[Color("1c1130"), Color("2f1a50"), Color("431f6e"), Color("5b2a94"), Color("8a45c9")] as Array[Color])

var base := Vector2.ZERO  # canto de baixo, à esquerda
var _name := Label.new()
var _left := 0.0
var _said := {}  # id do chefe -> falas já ditas


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size.x = WIDTH
	size.x = WIDTH
	_letter(self, 16)
	add_theme_stylebox_override("normal", style)
	for right in [false, true]:
		var horn := Sprite2D.new()
		horn.texture = HORN
		horn.centered = false
		horn.flip_h = right
		horn.scale = Vector2(2, 2)
		horn.position = Vector2(WIDTH - 2.0 * HORN.get_width() + 6.0 if right else -6.0, 8.0 - 2.0 * HORN.get_height())
		add_child(horn)
	_letter(_name, 16)
	_name.add_theme_stylebox_override("normal", PLAQUE)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	hide()


static func _letter(label: Label, font_size: int) -> void:
	label.add_theme_font_override("font", MenuKit.FONT)
	label.add_theme_font_size_override("font_size", font_size)
	SpeechBox.white(label)


## Outro mapa: os chefes de lá ainda não disseram nada.
func reset() -> void:
	_said.clear()
	_left = 0.0
	hide()


## `e` é o chefe à vista, ou {} quando não há nenhum ou outra tela está aberta.
func refresh(e: Dictionary, delta: float) -> void:
	_left -= delta
	if not e.is_empty():
		var stage := "low" if float(e.hp) <= float(e.max_hp) * LOW_LIFE else "open"
		var said: Array = _said.get_or_add(e.id, [])
		if stage not in said:
			said.append_array(["open", stage])  # quem já está no fim não se apresenta
			say(e.type, stage)
	visible = _left > 0.0 and not e.is_empty()
	if visible:
		size = Vector2(WIDTH, 0)  # a altura sai do texto, e a caixa cresce para cima
		position = base - Vector2(0, size.y)


func say(boss: String, stage: String) -> void:
	var lines := DataRegistry.get_def("boss_lines", boss)
	if lines.is_empty():
		return
	text = lines[stage]
	_name.text = DataRegistry.get_def("enemies", boss).name
	_name.add_theme_font_size_override("font_size", 16)
	if _name.get_minimum_size().x > NAME_WIDTH:
		_name.add_theme_font_size_override("font_size", 8)
	_name.size = _name.get_minimum_size()
	_name.position = Vector2((WIDTH - _name.size.x) / 2.0, 9.0 - _name.size.y).floor()
	_left = SPEAK_S
