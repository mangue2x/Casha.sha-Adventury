extends Node2D
## Atalho e gesto que abrem o painel de teste, e a marca que mostra onde o mob vai
## nascer. Ctrl+Shift+D no teclado; cinco toques rápidos no canto de cima, sobre os
## corações, no celular.

const DEV_PANEL := preload("res://scripts/dev/dev_panel.gd")
const CORNER := Vector2(130, 72)
const TAPS := 5
const TAPS_MS := 2500
const OK := Color("7ee08a")
const BAD := Color("e2405a")
const ERRORS := {"host_only": "Só o anfitrião usa o painel de teste.", "bad_spot": "Aqui não dá: parede ou fora do campo.",
	"on_player": "Muito perto de um jogador.", "too_many": "Já há mobs demais. Limpe alguns.", "not_testing": "A sessão de teste acabou."}

var scene: Node
## Mob que espera um lugar: {type, level}, ou vazio.
var placing := {}
var spot := Vector2.INF

var _taps: Array[int] = []
var _bar: Control
var _note: Label
var _confirm: Button
var _combat: GameModule = ModuleRegistry.get_module("combat")


func _ready() -> void:
	name = "PainelDev"
	z_index = 100
	z_as_relative = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D and event.ctrl_pressed and event.shift_pressed:
		get_viewport().set_input_as_handled()
		toggle()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_count_tap(event.position)


func _count_tap(point: Vector2) -> void:
	var margin := SafeArea.margins(get_viewport_rect().size)
	if scene._is_busy() or not Rect2(Vector2.ZERO, CORNER + Vector2(margin.x, margin.y)).has_point(point):
		_taps.clear()
		return
	var now := Time.get_ticks_msec()
	_taps = _taps.filter(func(at: int) -> bool: return now - at <= TAPS_MS)
	_taps.append(now)
	if _taps.size() >= TAPS:
		_taps.clear()
		toggle()


func toggle() -> void:
	if not GameSession.is_authority():
		scene.toast(ERRORS.host_only)
		return
	if scene.inventory != null and scene.inventory.get_script() == DEV_PANEL:
		scene.inventory.close()
		return
	stop_placing()
	if scene._is_busy() or Transitions.busy:
		return
	var panel := DEV_PANEL.new()
	panel.overlay = self
	scene._open_page(panel)


# --- Marca no chão


func place(type: String, level: int) -> void:
	placing = {"type": type, "level": level}
	spot = Vector2.INF
	scene._touch.hide()
	if _bar == null:
		_build_bar()
	_bar.show()
	_write()


func stop_placing() -> void:
	if placing.is_empty():
		return
	placing = {}
	spot = Vector2.INF
	_bar.hide()
	scene._refresh_touch()
	queue_redraw()


## Vem antes da cena, que está acima na árvore: o toque marca em vez de atacar.
func _unhandled_input(event: InputEvent) -> void:
	if placing.is_empty() or scene._is_busy():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if event.pressed:
			mark(get_canvas_transform().affine_inverse() * event.position)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop_placing()


func mark(point: Vector2) -> void:
	spot = point.round()
	_write()


func confirm() -> void:
	if placing.is_empty() or not spot.is_finite():
		return
	GameSession.request("dev.command", {"do": "spawn", "type": placing.type, "level": placing.level, "x": spot.x, "y": spot.y},
		func(r: Dictionary) -> void:
			if r.ok:
				spot = Vector2.INF
				_write()
			else:
				_note.text = ERRORS.get(r.error, "Não deu certo."))


func _write() -> void:
	var error: String = _combat.dev.spot_error(spot) if spot.is_finite() else ""
	_confirm.disabled = not spot.is_finite() or error != ""
	_note.text = ERRORS.get(error, "") if error != "" else "%s Nv %d: %s" % [DataRegistry.get_def("enemies", placing.type).name, placing.level,
		"toque no chão." if not spot.is_finite() else "confirme ou toque em outro ponto."]
	queue_redraw()


func _process(_delta: float) -> void:
	if placing.is_empty():
		return
	if not _combat.dev.active():
		stop_placing()
	elif spot.is_finite():
		_write()  # um jogador pode ter andado para cima da marca
	else:
		queue_redraw()


func _draw() -> void:
	if placing.is_empty() or not spot.is_finite():
		return
	var tint: Color = BAD if _combat.dev.spot_error(spot) != "" else OK
	draw_circle(spot, 9.0, Color(tint, 0.3))
	draw_arc(spot, 9.0, 0.0, TAU, 24, tint, 1.5)
	draw_line(spot - Vector2(4, 0), spot + Vector2(4, 0), tint, 1.0)
	draw_line(spot - Vector2(0, 4), spot + Vector2(0, 4), tint, 1.0)


func _build_bar() -> void:
	_bar = Control.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene._hud.add_child(_bar)
	var view := get_viewport_rect().size
	var middle := roundf(view.x / 2.0)
	_note = SpeechBox.dress(scene._label("", _bar))
	_note.add_theme_font_size_override("font_size", 8)
	_note.position = Vector2(middle - 150, view.y - 82)
	_confirm = _add_button("Confirmar", Rect2(middle - 150, view.y - 52, 144, 44), confirm)
	_add_button("Parar", Rect2(middle + 6, view.y - 52, 144, 44), stop_placing)


func _add_button(text: String, rect: Rect2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", PagePanel.FONT)
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.add_theme_stylebox_override("disabled", load("res://assets/ui/botao_desativado.tres"))
	b.pressed.connect(action)
	_bar.add_child(b)
	return b
