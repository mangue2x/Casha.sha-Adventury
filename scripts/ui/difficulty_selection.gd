class_name DifficultySelection
extends ColorRect
## Módulo 09 — escolha da dificuldade antes de qualquer masmorra. Tocar numa
## carta só mostra os detalhes; quem abre a masmorra é o módulo do mundo, depois
## de `confirmed`.

signal confirmed(mode: String)
signal closed

const SCENE := "res://scenes/menus/DifficultySelection.tscn"
const ART := "res://assets/ui/difficulty/%s_%s.png"
const SCREEN := Vector2(640, 360)
const CARD := Vector2(104, 144)
const CARDS_AT := Vector2(16, 56)
const STEP := 116.0

var expedition := ""
var selected := ""
var consulting := false

var _manager: DifficultyManager = ModuleRegistry.get_module("world").difficulty
var _pid: String = GameSession.local_player_id
var _page := Control.new()
var _cards: Dictionary = {}     # dificuldade -> botão
var _glow: Panel
var _dust: CPUParticles2D
var _details: Panel
var _consult: Button
var _time := 0.0
var _done := false


static func open(expedition_id: String) -> DifficultySelection:
	var panel: DifficultySelection = (load(SCENE) as PackedScene).instantiate()
	panel.expedition = expedition_id
	return panel


func _ready() -> void:
	add_child(_page)
	resized.connect(_center)
	_center()
	MenuKit.text("Escolha sua dificuldade", Rect2(16, 12, 440, 20), _page, 16, MenuKit.GOLD)
	MenuKit.text(DataRegistry.get_def("expeditions", expedition).name, Rect2(16, 36, 340, 12), _page, 8, MenuKit.SOFT)
	_glow = Panel.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = CARD + Vector2(8, 8)
	_page.add_child(_glow)
	for i in DungeonDifficulty.ORDER.size():
		_add_card(DungeonDifficulty.ORDER[i], i)
	_dust = _make_dust()
	_details = Panel.new()
	_details.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	_details.position = Vector2(372, 48)
	_details.size = Vector2(252, 248)
	_page.add_child(_details)
	MenuKit.button("Voltar", Rect2(16, 308, 112, 40), func() -> void: closed.emit(), _page)
	_consult = MenuKit.button("", Rect2(136, 308, 224, 40), _toggle, _page)
	MenuKit.button("Confirmar expedição", Rect2(372, 308, 252, 40), confirm, _page)
	select(DungeonDifficulty.ORDER[0])
	(_cards[selected] as Button).grab_focus()


## A página tem 640x360; em telas mais largas ela fica no centro.
func _center() -> void:
	_page.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


func _add_card(mode: String, at: int) -> void:
	var b := Button.new()
	b.position = CARDS_AT + Vector2(at * STEP, 8)
	b.size = CARD
	for state: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pivot_offset = CARD / 2.0
	b.tooltip_text = DungeonDifficulty.of(mode).title
	b.pressed.connect(select.bind(mode))
	b.focus_entered.connect(select.bind(mode))
	_page.add_child(b)
	MenuKit.picture(null, Rect2(Vector2.ZERO, CARD), b).name = "Arte"
	_cards[mode] = b
	var record := _manager.record(_pid, expedition, mode)
	var times := int(record.get("times", 0))
	var best := MenuKit.text("Rank " + record.rank if times > 0 else "Sem rank", Rect2(0, CARD.y + 12, CARD.x, 10), b, 8,
		MenuKit.GOLD if times > 0 else MenuKit.SOFT)
	var count := MenuKit.text("%d conclus%s" % [times, "ão" if times == 1 else "ões"], Rect2(0, CARD.y + 26, CARD.x, 10), b, 8, MenuKit.SOFT)
	for l: Label in [best, count]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# As cartas chegam uma depois da outra.
	b.modulate.a = 0.0
	var t := b.create_tween()
	t.tween_interval(at * 0.07)
	t.tween_property(b, "modulate:a", 1.0, 0.16)


func _make_dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 14
	p.lifetime = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(CARD.x / 2.0, 4)
	p.direction = Vector2.UP
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 52.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	_page.add_child(p)
	return p


func select(mode: String) -> void:
	if selected == mode:
		return
	selected = mode
	var info := DungeonDifficulty.of(mode)
	for id: String in _cards:
		var picked := id == mode
		(_cards[id].get_node("Arte") as TextureRect).texture = load(ART % [id, "selecionada" if picked else "normal"])
		_cards[id].position.y = CARDS_AT.y + (0.0 if picked else 8.0)
		_cards[id].self_modulate = Color.WHITE
		(_cards[id].get_node("Arte") as TextureRect).modulate = Color.WHITE if picked else Color(0.72, 0.7, 0.78)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(info.color, 0.16)
	frame.border_color = info.color
	frame.set_border_width_all(2)
	frame.shadow_color = Color(info.color, 0.35)
	frame.shadow_size = 8
	_glow.add_theme_stylebox_override("panel", frame)
	_glow.position = _cards[mode].position - Vector2(4, 4)
	_dust.position = _cards[mode].position + Vector2(CARD.x / 2.0, CARD.y - 6)
	_dust.color = Color(info.color, 0.8)
	_dust.restart()
	var pop: Tween = _cards[mode].create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cards[mode].scale = Vector2(0.94, 0.94)
	pop.tween_property(_cards[mode], "scale", Vector2.ONE, 0.2)
	_draw_details()


func _toggle() -> void:
	consulting = not consulting
	_draw_details()


func _draw_details() -> void:
	_consult.text = "Ver recompensas" if consulting else "Consultar modificadores"
	_consult.add_theme_font_size_override("font_size", MenuKit.button_size(_consult.text, 224))
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	var info := DungeonDifficulty.of(selected)
	MenuKit.text(info.title, Rect2(16, 14, 220, 20), _details, 16, info.color)
	MenuKit.text(info.grade, Rect2(16, 36, 220, 12), _details, 8, MenuKit.SOFT)
	if consulting:
		_rows("Inimigos", info.modifiers(), 58, 20)
		return
	MenuKit.text(info.text, Rect2(16, 53, 220, 58), _details, 8)
	_rows("Recompensas", info.rewards(), 118, 16)
	var record := _manager.record(_pid, expedition, selected)
	var best := "Você ainda não venceu esta dificuldade." if record.is_empty() \
		else "Melhor: rank %s em %s" % [record.rank, MenuKit.clock(record.time)]
	MenuKit.text(best, Rect2(16, 196, 220, 30), _details, 8, MenuKit.SOFT if record.is_empty() else MenuKit.GOLD)


func _rows(title: String, rows: Array, y: int, step: int) -> void:
	MenuKit.text(title, Rect2(16, y, 220, 12), _details, 8, MenuKit.GOLD)
	y += step
	for row: Array in rows:
		MenuKit.text(row[0], Rect2(16, y, 160, 12), _details, 8)
		MenuKit.text(row[1], Rect2(160, y, 76, 12), _details, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += step


## O brilho respira e a carta escolhida flutua.
func _process(delta: float) -> void:
	_time += delta
	var beat := 0.5 + 0.5 * sin(_time * 3.2)
	_glow.modulate.a = 0.55 + 0.45 * beat
	var art := _cards[selected].get_node("Arte") as TextureRect
	art.position.y = roundf(-1.0 + 2.0 * sin(_time * 2.2))
	art.modulate = Color.WHITE.lerp(Color(1.18, 1.18, 1.18), beat)


func confirm() -> void:
	if _done:
		return
	_done = true
	confirmed.emit(selected)
