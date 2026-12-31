class_name BossSpeech
extends Label
## Módulo 09 — a caixa em que os chefes falam: roxa, com dois chifres e o nome
## deles. O chefe fala quando aparece e quando a vida está no fim
## (data/boss_lines.json). Fica embaixo, para não cobrir o chefe, e não para a
## luta nem segura toques. É só do tamanho do texto, para tampar pouco a tela.

const WIDTH := 252.0  # o máximo; a caixa encolhe até caber só o texto
const HORN_OUT := 4.0  # quanto o chifre passa da borda
const SPEAK_S := 4.5
const LOW_LIFE := 0.35
const HORN := preload("res://assets/ui/fala_chifre.png")
const PLAQUE := preload("res://assets/ui/fala_placa_chefe.tres")

## O roubo da revanche é uma conversa: [quem fala, qual fala] em cada passo.
const SCENE := {"promessa": ["olorff", "back"], "oi": ["entrosa", "ask"], "nega": ["olorff", "no"], "show": ["entrosa", "go"], "minha": ["olorff", "mine"]}

static var style := SpeechStyle.new(preload("res://assets/ui/fala_chefe.tres"),
	[Color("1c1130"), Color("2f1a50"), Color("431f6e"), Color("5b2a94"), Color("8a45c9")] as Array[Color])
static var guest_style := _guest()  # a caixa da turma, com a folga da caixa dos chefes

var base := Vector2.ZERO  # canto de baixo, à esquerda, da caixa mais larga
var _name := Label.new()
var _right_horn: Sprite2D
var _horns: Array[Sprite2D] = []
var _step := ""
var _typed := 99.0
var _box := Vector2.ZERO
var _left := 0.0
var _said := {}  # id do chefe -> falas já ditas


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter(self, MenuKit.MEDIUM)
	add_theme_constant_override("line_spacing", 1)
	add_theme_stylebox_override("normal", style)
	for right in [false, true]:
		var horn := Sprite2D.new()
		horn.texture = HORN
		horn.centered = false
		horn.flip_h = right
		horn.position = Vector2(-HORN_OUT, 4.0 - HORN.get_height())
		add_child(horn)
		_right_horn = horn
		_horns.append(horn)
	_letter(_name, MenuKit.SMALL)
	_name.add_theme_stylebox_override("normal", PLAQUE)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	hide()


static func _letter(label: Label, font_size: int) -> void:
	label.add_theme_font_override("font", MenuKit.FONT)
	label.add_theme_font_size_override("font_size", font_size)
	SpeechBox.white(label)


static func _guest() -> SpeechStyle:
	var box := SpeechStyle.new()
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, style.get_content_margin(side))
	return box


## Outro mapa: os chefes de lá ainda não disseram nada.
func reset() -> void:
	_said.clear()
	_step = ""
	_left = 0.0
	hide()


## `e` é o chefe à vista, ou {} quando não há nenhum ou outra tela está aberta.
func refresh(e: Dictionary, delta: float) -> void:
	_left -= delta
	_typed += delta
	if not e.is_empty() and Olorff.at_rematch() and (e.pose in Olorff.COMEBACK or Olorff.theft(e) != ""):
		_act_out(e)
	elif not e.is_empty():
		var stage := "low" if float(e.hp) <= float(e.max_hp) * LOW_LIFE else "open"
		var said: Array = _said.get_or_add(e.id, [])
		if Olorff.liquid(e) and "orlof" not in said:  # o cavaleiro se foi, e a fala dele também
			said.append_array(["open", "orlof"])
			_left = 0.0
		if Olorff.at_rematch() and "open" not in said:
			said.append("open")  # aqui os dois já se apresentaram na cena
		if stage not in said and not (stage == "low" and Olorff.twin(e)):
			said.append_array(["open", stage])  # quem já está no fim não se apresenta
			say(e.type, stage)
			if Olorff.liquid(e):
				_name.text = "Orlof"
				_name.size = _name.get_minimum_size()
				_name.position.x = floorf((size.x - _name.size.x) / 2.0)
	visible = _left > 0.0 and not e.is_empty()
	visible_characters = int(_typed * 30.0) if _typed < 6.0 else -1
	if visible:
		size = _box  # a quebra da fala anterior pode ter segurado a altura
		position = (base + Vector2((WIDTH - size.x) / 2.0, -size.y)).round()


func _act_out(e: Dictionary) -> void:
	if _step == e.pose:
		return
	_step = e.pose
	_left = 0.0
	if SCENE.has(e.pose):
		say(SCENE[e.pose][0], SCENE[e.pose][1])
		_left = e.span - 0.15
		_typed = 0.0


func say(boss: String, stage: String) -> void:
	var lines := DataRegistry.get_def("boss_lines", boss)
	if lines.is_empty():
		return
	text = lines[stage]
	_name.text = DataRegistry.get_def("enemies", boss).name
	if boss == Olorff.TYPE:  # nome e título não cabem na placa
		_name.text = _name.text.get_slice(", ", 0)
	var guest := boss == Entrosa.TYPE  # ele fala na caixa de quem é da turma, sem chifre
	add_theme_stylebox_override("normal", guest_style if guest else style)
	_name.add_theme_stylebox_override("normal", SpeechBox.PLAQUE if guest else PLAQUE)
	if guest:
		_name.text = "Entrosa"
	for horn in _horns:
		horn.visible = not guest
	_typed = 99.0
	_name.size = _name.get_minimum_size()
	_fit()
	_name.position = Vector2((size.x - _name.size.x) / 2.0, 6.0 - _name.size.y).floor()
	_right_horn.position.x = size.x - HORN.get_width() + HORN_OUT
	_left = SPEAK_S


## A caixa mais estreita que não ganha outra linha, sem o nome encostar nos chifres.
func _fit() -> void:
	var edge := style.get_minimum_size()
	var least := _name.size.x + 2.0 * HORN.get_width() - edge.x
	var room := WIDTH - edge.x
	var tall := _measure(room).y
	while room - 4.0 >= least and _measure(room - 4.0).y <= tall and _measure(room - 4.0).x <= room - 4.0:
		room -= 4.0
	var lines := roundf(tall / MenuKit.FONT.get_height(MenuKit.MEDIUM))
	_box = Vector2(room, tall + (lines - 1.0) * get_theme_constant("line_spacing")) + edge
	size = _box


func _measure(room: float) -> Vector2:
	return MenuKit.FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room, MenuKit.MEDIUM)
