extends Node
## Autoload ButtonFeel (Módulo 09) — todo botão do jogo clareia sob o mouse e
## muda ao ser apertado, com um som curto e, se a pessoa quiser, vibração. Vale para qualquer botão que entre na árvore, sem
## ligação em cada tela. No celular não há mouse: só o toque responde.

const HOVER := Color(1.0, 0.8, 0.33, 0.2)
const EDGE := Color(1.0, 0.92, 0.7, 0.9)
const DOWN := Color(0.05, 0.02, 0.1, 0.35)
## Multiplicam a própria imagem, para o brilho seguir o contorno dela.
const GLOW := Color(5.0, 4.2, 2.6, 0.3)
const SQUEEZE := 0.95
const BUZZ_MS := 15
const FLASH := Color(5.0, 4.2, 2.6, 0.5)

var mouse := not OS.has_feature("mobile")
## Botão de toque sob o mouse.
var over: TouchScreenButton = null

var clicks := 0  # sons tocados, para os testes
var buzzes := 0

var _pads: Array[TouchScreenButton] = []
var _click := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	_click.stream = load("res://assets/audio/interacoes/botao.wav")
	_click.bus = "Efeitos"
	_click.volume_db = -12.0
	add_child(_click)


func _on_node_added(node: Node) -> void:
	if node is TouchScreenButton:
		_pads.append(node)
	if not (node is BaseButton or node is TouchScreenButton) or node.has_meta("feel"):
		return
	node.set_meta("feel", true)
	if node is BaseButton:
		node.draw.connect(_draw_button.bind(node))
		node.button_down.connect(_squeeze.bind(node))
		node.button_up.connect(_release.bind(node))
		node.pressed.connect(_answer)
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return
	node.draw.connect(_draw_pad.bind(node))
	node.pressed.connect(node.queue_redraw)
	node.pressed.connect(buzz)
	node.released.connect(node.queue_redraw)
	node.tree_exiting.connect(_forget.bind(node))


func _forget(pad: TouchScreenButton) -> void:
	_pads.erase(pad)
	if over == pad:
		over = null


## Encolhe um pouco a partir do meio. Quem já tem escala própria fica como está.
func _squeeze(b: BaseButton) -> void:
	if b.scale != Vector2.ONE:
		return
	b.set_meta("pivot", b.pivot_offset)
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2.ONE * SQUEEZE


func _release(b: BaseButton) -> void:
	if b.has_meta("pivot"):
		b.scale = Vector2.ONE
		b.pivot_offset = b.get_meta("pivot")
		b.remove_meta("pivot")


func _answer() -> void:
	if Settings.value("button_sound"):
		clicks += 1
		_click.play()
	buzz()


func buzz() -> void:
	if Settings.value("vibration") and Shortcuts.touch:
		buzzes += 1
		Input.vibrate_handheld(BUZZ_MS)


## "", "hover" ou "down".
func state_of(b: BaseButton) -> String:
	if b.disabled:
		return ""
	if not b.toggle_mode and b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
		return "down"
	return "hover" if mouse and b.is_hovered() else ""


func _draw_button(b: BaseButton) -> void:
	var state := state_of(b)
	# As cartas são desenhadas pelos filhos: a cor passa para eles.
	if b is Button and b.get_theme_stylebox("normal") is StyleBoxEmpty:
		var tint: Color = {"hover": Color(1.18, 1.15, 1.05), "down": Color(0.8, 0.8, 0.85)}.get(state, Color.WHITE)
		b.modulate = Color(tint, b.modulate.a)
		return
	if state == "":
		return
	if b is TextureButton and b.texture_normal != null:
		b.draw_texture(b.texture_normal, Vector2.ZERO, GLOW if state == "hover" else DOWN)
		return
	var area := Rect2(Vector2.ONE * 2, b.size - Vector2.ONE * 4)
	b.draw_rect(area, HOVER if state == "hover" else DOWN)
	if state == "hover":
		b.draw_rect(area.grow(-0.5), EDGE, false, 1.0)


func _draw_pad(pad: TouchScreenButton) -> void:
	if pad.texture_normal == null:
		return
	if pad.is_pressed():
		pad.draw_texture(pad.texture_normal, Vector2.ZERO, FLASH)
	elif pad == over:
		pad.draw_texture(pad.texture_normal, Vector2.ZERO, GLOW)


## Os botões de toque não são Control: o mouse sobre eles é conferido aqui.
func _input(event: InputEvent) -> void:
	if mouse and event is InputEventMouseMotion:
		hover_at(event.position)


func hover_at(point: Vector2) -> void:
	var found: TouchScreenButton = null
	for pad in _pads:
		if pad.is_visible_in_tree() and pad.texture_normal != null:
			var at := pad.get_global_transform_with_canvas().affine_inverse() * point
			if Rect2(Vector2.ZERO, pad.texture_normal.get_size()).has_point(at):
				found = pad
	if found == over:
		return
	for pad: TouchScreenButton in [over, found]:
		if pad != null:
			pad.queue_redraw()
	over = found
