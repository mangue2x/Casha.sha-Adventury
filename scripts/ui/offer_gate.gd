class_name OfferGate
extends Node
## Módulo 09 — porteiro da escolha de elixir. A oferta aparece no meio da luta, com
## a pessoa ainda apertando Atacar. Enquanto as cartas chegam, nenhum toque, tecla ou
## botão do controle vale; depois, só um aperto novo, com as mãos já paradas.

const SHOW := 1.2   # segundos até as cartas pararem
const QUIET := 0.4  # segundos sem nenhum aperto antes de liberar
const STEP := 0.2   # uma carta depois da outra
const FADE := 0.5

var cards: Array[Button] = []
var open := false

var _age := 0.0
var _still := 0.0


func _ready() -> void:
	_enter.call_deferred()


## As cartas surgem uma a uma. Só a transparência muda: o lugar é da fileira.
func _enter() -> void:
	for i in cards.size():
		cards[i].self_modulate.a = 0.0
		for child in cards[i].get_children():
			(child as CanvasItem).modulate.a = 0.0
		var t := cards[i].create_tween().set_parallel()
		t.tween_property(cards[i], "self_modulate:a", 1.0, FADE).set_delay(i * STEP)
		for child in cards[i].get_children():
			t.tween_property(child, "modulate:a", 1.0, FADE).set_delay(i * STEP)


func _process(delta: float) -> void:
	if open:
		return
	_age += delta
	_still += delta
	if _age >= SHOW and _still >= QUIET:
		open = true
		if not cards.is_empty():
			cards[0].grab_focus()  # teclado e controle


## Só o aperto é barrado. Soltar passa, senão o jogo acharia que o dedo continua lá.
## Liberadas as cartas, o botão Usar escolhe a que está em foco: o controle não tem
## outro jeito de confirmar.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch
			or event is InputEventJoypadButton) or not event.is_pressed():
		return
	if not open:
		_still = 0.0
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and not focused.disabled and get_parent().is_ancestor_of(focused):
			focused.pressed.emit()
