class_name TypedText
extends Node
## Escreve a fala letra por letra. O primeiro toque completa o texto, e só depois
## dele as respostas aparecem e aceitam toque. Fala já lida aparece inteira.

## Letras por segundo de cada opção de "text_speed"; 0 é na hora.
const SPEEDS := [0.0, 90.0, 45.0, 25.0]
## Depois de completar, segura os toques um instante: o mesmo dedo não responde.
const GUARD := 0.15

static var _read := {}

var typing := false
var _label: Label
var _answers: Array
var _shown := 0.0
var _guard := 0.0


static func start(label: Label, answers: Array) -> TypedText:
	var t := TypedText.new()
	t._label = label
	t._answers = answers
	label.add_child(t)
	return t


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	if SPEEDS[Settings.value("text_speed")] == 0.0 or _read.has(_label.text):
		_read[_label.text] = true
		return
	typing = true
	_label.visible_characters = 0
	_show_answers(false)
	set_process(true)
	set_process_input(true)


func _process(delta: float) -> void:
	if not typing:
		_guard -= delta
		if _guard <= 0.0:
			set_process(false)
			set_process_input(false)
		return
	_shown += delta * maxf(SPEEDS[Settings.value("text_speed")], 1.0)
	_label.visible_characters = int(_shown)
	if _shown >= _label.text.length():
		finish()
		_guard = 0.0


func finish() -> void:
	if not typing:
		return
	typing = false
	_guard = GUARD
	_read[_label.text] = true
	_label.visible_characters = -1
	_show_answers(true)


func _input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed()
	if tap or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		finish()


func _show_answers(on: bool) -> void:
	for b: Control in _answers:
		if is_instance_valid(b):
			b.modulate.a = 1.0 if on else 0.0
