extends TestCase
## Módulo 09: a escolha de elixir abre no meio da luta. Quem ainda aperta Atacar não
## pode escolher sem querer: só vale um aperto novo, com as cartas paradas.

var _picked := -1
var _panel: Control


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _open() -> OfferGate:
	_picked = -1
	_panel = Control.new()
	_panel.size = Vector2(640, 360)
	var gate := OfferGate.new()
	_panel.add_child(gate)
	for i in 3:
		var b := Button.new()
		b.position = Vector2(20 + i * 210, 50)
		b.size = Vector2(200, 270)
		b.pressed.connect(func() -> void: _picked = i)
		_panel.add_child(b)
		gate.cards.append(b)
	_root().get_child(-1).add_child(_panel)
	return gate


func _click(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	_root().push_input(e, true)


func _key(code: Key, down: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.echo = echo
	_root().push_input(e, true)


func _pad(down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = down
	_root().push_input(e, true)


func test_mashing_attack_never_picks_a_card() -> void:
	var gate := _open()
	var spot := Vector2(540, 200)
	for i in 30:  # quatro toques por segundo, bem em cima da terceira carta
		_click(spot, true)
		_click(spot, false)
		_key(KEY_ENTER, true)
		_key(KEY_ENTER, false)
		_pad(true)
		_pad(false)
		gate._process(0.25)
	check_eq([_picked, gate.open], [-1, false], "escolheu sozinho")
	gate._process(0.25)
	check(gate.open, "não liberou depois de soltar")
	_click(spot, true)
	_click(spot, false)
	check_eq(_picked, 2, "o toque novo não valeu")
	_panel.free()


func test_held_button_does_not_pick() -> void:
	_click(Vector2(540, 200), true)
	_key(KEY_ENTER, true)
	var gate := _open()
	for i in 20:
		gate._process(0.1)
		_key(KEY_ENTER, true, true)
	gate._process(OfferGate.QUIET)
	check(gate.open, "não abriu")
	_key(KEY_ENTER, true, true)
	_click(Vector2(540, 200), false)
	_key(KEY_ENTER, false)
	check_eq(_picked, -1, "o aperto antigo escolheu")
	_panel.free()


func test_controller_and_keyboard_pick_after_the_wait() -> void:
	for pad: bool in [true, false]:
		var gate := _open()
		gate._process(OfferGate.SHOW)
		check(gate.cards[0].has_focus(), "sem foco para o controle")
		if pad:
			_pad(true)
			_pad(false)
		else:
			_key(KEY_ENTER, true)
			_key(KEY_ENTER, false)
		check_eq(_picked, 0, "controle" if pad else "teclado")
		_panel.free()
