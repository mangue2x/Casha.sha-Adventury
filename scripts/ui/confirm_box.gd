class_name ConfirmBox
extends ColorRect
## Módulo 09 — caixa de confirmação para ações importantes. Uma caixa é um
## dicionário:
##   icon     textura ao lado do título (opcional)
##   title    a ação
##   text     o que acontece se confirmar
##   confirm  texto do botão (padrão: Confirmar)
##   cancel   texto do botão (padrão: Cancelar)
##   other    terceiro botão (opcional)
## O foco começa em Cancelar, para um toque a mais não confirmar nada.

signal confirmed
signal cancelled
signal other_chosen

const WIDTH := 460.0

var _done := false


static func create(info: Dictionary) -> ConfirmBox:
	var box := ConfirmBox.new()
	box.color = MenuKit.SHADE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := PanelContainer.new()
	window.name = "Janela"
	var frame: StyleBox = load("res://assets/ui/janela.tres").duplicate()
	frame.set_content_margin_all(14)
	window.add_theme_stylebox_override("panel", frame)
	window.custom_minimum_size.x = WIDTH
	box.add_child(window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	window.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	column.add_child(head)
	if info.get("icon") != null:
		MenuKit.picture(info.icon, Rect2(), head).custom_minimum_size = Vector2(32, 32)
	var title := MenuKit.text(info.title, Rect2(0, 0, WIDTH - 70, 20), head, 16, MenuKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var body := MenuKit.text(info.text, Rect2(0, 0, WIDTH - 28, 20), column, 8)
	body.name = "Texto"
	body.custom_minimum_size.x = WIDTH - 28
	body.add_theme_constant_override("line_spacing", 5)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var extent := Rect2(0, 0, 138 if info.has("other") else 200, 40)
	MenuKit.button(info.get("cancel", "Cancelar"), extent, box.cancel, row).name = "Cancelar"
	if info.has("other"):
		MenuKit.button(info.other, extent, box._answer.bind(box.other_chosen), row).name = "Outro"
	MenuKit.button(info.get("confirm", "Confirmar"), extent, box.confirm, row).name = "Confirmar"
	return box


## Liga as respostas de uma vez e devolve a própria caixa.
func on(yes: Callable, no: Callable, third := Callable()) -> ConfirmBox:
	confirmed.connect(yes)
	cancelled.connect(no)
	if third.is_valid():
		other_chosen.connect(third)
	return self


func _ready() -> void:
	var window: Control = $Janela
	window.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	window.grow_vertical = Control.GROW_DIRECTION_BOTH
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, MenuKit.OPEN_TIME)
	(find_child("Cancelar", true, false) as Button).grab_focus()


## Uma resposta só: um toque duplo não repete a ação.
func _answer(what: Signal) -> void:
	if _done:
		return
	_done = true
	queue_free()
	what.emit()


func cancel() -> void:
	_answer(cancelled)


func confirm() -> void:
	_answer(confirmed)


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return  # já respondeu; o comando é de quem está por baixo
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		cancel()
