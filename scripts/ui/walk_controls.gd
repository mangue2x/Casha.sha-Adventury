class_name WalkControls
extends Control
## Módulo 09 — analógico e botão de usar dos lugares sem luta: o salão e os
## interiores. Ficam onde estão na exploração, para a mão não procurar nada ao
## trocar de lugar.

const SIDE := 0.5  # metade da tela que é do analógico
const MAIN := Vector2(76, 88)     # botão principal, a partir do canto de baixo
const REACH := Vector2(309, 168)  # o botão mais longe do canto na exploração
const SCALE := 1.75
const IDLE := 0.4

var stick := TouchStick.new()

var _use := TouchScreenButton.new()
var _verb: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.width_ratio = SIDE
	add_child(stick)
	_use.texture_normal = load("res://assets/ui/toque_interagir.png")
	_use.action = "interact"
	_use.visible = not Shortcuts.visible()
	add_child(_use)
	_verb = MenuKit.text("Usar", Rect2(-12, 32, 56, 10), _use, 8)
	_verb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_viewport().size_changed.connect(_layout)
	Settings.changed.connect(func(_key: String) -> void: _layout())
	_layout()
	offer(false)


## Há algo para usar aqui? Sem nada, o botão fica apagado.
func offer(something: bool, verb := "Usar") -> void:
	verb = "Falar" if verb == "Conversar" else verb  # cabe na largura do botão
	if _verb.text != verb:
		_verb.text = verb
	_use.modulate.a = float(Settings.value("button_opacity")) * (1.0 if something else IDLE)


## Uma tela por cima esconde tudo e solta o dedo.
func show_controls(on: bool) -> void:
	if visible != on:
		visible = on
		stick.enabled = on


func _layout() -> void:
	var fit := fit_buttons(get_viewport_rect().size, REACH)
	_use.scale = Vector2.ONE * SCALE * fit.scale
	_use.position = place(_use, fit.corner - MAIN * fit.scale - fit.shift)


## Para canhotos, o mesmo lugar visto no espelho.
static func place(b: TouchScreenButton, at: Vector2) -> Vector2:
	if Settings.value("left_handed"):
		at.x = b.get_viewport_rect().size.x - at.x - b.texture_normal.get_width() * b.scale.x
	return at


## Tamanho e lugar dos botões da direita, com as preferências da pessoa. `reach` é
## a distância do canto até o botão mais longe: o grupo não entra no analógico nem
## sobe até o minimapa. Devolve {corner, scale, shift}.
static func fit_buttons(view: Vector2, reach: Vector2) -> Dictionary:
	var margin := SafeArea.margins(view)
	var corner := view - Vector2(margin.x if Settings.value("left_handed") else margin.z, margin.w)
	var k := minf(Settings.value("button_size"), (corner.x - view.x * SIDE) / reach.x)
	reach *= k
	var roof := Minimap.BELOW_POTIONS + (Minimap.SIZE.y if Settings.value("minimap") else 50.0)
	return {"corner": corner, "scale": k,
		"shift": Vector2(minf(Settings.value("button_side"), maxf(0.0, corner.x - reach.x - view.x * SIDE)),
			minf(Settings.value("button_height"), maxf(0.0, corner.y - reach.y - margin.y - roof)))}
