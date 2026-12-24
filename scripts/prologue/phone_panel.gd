class_name PhonePanel
extends PagePanel
## Módulo 09 — o grupo Os daocu no celular. As mensagens chegam uma a uma na
## primeira leitura; a resposta fica gravada, e reler mostra a conversa inteira.

signal replied

const FRAME := Rect2(95, 14, 450, 332)
const WIDE := 330.0
const EVERY := 0.55

var _talk: Dictionary = PrologueModule.def("celular")
var _story: GameModule = ModuleRegistry.get_module("prologue")
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _shown := 0
var _wait := 0.0
var _options: Array[Button] = []
var _asking := false
var _settle := 0


func _ready() -> void:
	super()
	color = Color(0.05, 0.03, 0.08, 0.86)
	z_index = 10
	if _story.state(_pid).has("reply"):
		while _shown < _thread().size():
			_add_next()
		_show_buttons()


## Todas as mensagens até agora, com o nome de quem joga no lugar certo.
func _thread() -> Array:
	var me: String = ModuleRegistry.get_module("character").sheet(_pid).identity.name
	var all: Array = _talk.messages.map(func(m: Dictionary) -> Dictionary: return m.merged({"text": m.text.replace("{nome}", me)}, true))
	var now: Dictionary = _story.state(_pid)
	if now.has("reply"):
		all.append({"at": "20:50", "who": me, "text": _talk.replies[int(now.reply)], "mine": true})
		all.append(_talk.answer)
	return all


func refresh() -> void:
	super()
	var body := Panel.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("191524")
	skin.border_color = Color("6d4a68")
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(6)
	body.add_theme_stylebox_override("panel", skin)
	body.position = FRAME.position
	body.size = FRAME.size
	_page.add_child(body)
	var bar := ColorRect.new()
	bar.color = Color("23493f")
	bar.position = FRAME.position + Vector2(8, 8)
	bar.size = Vector2(FRAME.size.x - 16, 34)
	_page.add_child(bar)
	_text(_talk.title, Rect2(bar.position + Vector2(14, 7), Vector2(260, 20)), _page, 16)
	_text("20:50", Rect2(bar.position + Vector2(bar.size.x - 66, 7), Vector2(64, 20)), _page, 16, Color("bcd8c8"))
	_scroll.position = FRAME.position + Vector2(12, 48)
	_scroll.size = Vector2(FRAME.size.x - 24, 178)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	_scroll.add_child(_list)


func _process(delta: float) -> void:
	if _settle > 0:  # a altura nova só vale no quadro seguinte
		_settle -= 1
		_scroll.scroll_vertical = 100000
	if _shown >= _thread().size():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_add_next()
		if _shown == _thread().size():
			_show_buttons()


## Um toque adianta as mensagens que faltam.
func _input(event: InputEvent) -> void:
	if _shown >= _thread().size() or Transitions.busy:
		return
	var tap: bool = (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed()
	if tap or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		while _shown < _thread().size():
			_add_next()
		_show_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		for b in _options:
			if b.has_focus():
				get_viewport().set_input_as_handled()
				b.pressed.emit()
				return


func _add_next() -> void:
	var m: Dictionary = _thread()[_shown]
	_shown += 1
	var mine: bool = m.get("mine", false)
	var bubble := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("2f5a45") if mine else Color("2b2540")
	skin.set_corner_radius_all(4)
	skin.content_margin_left = 8
	skin.content_margin_right = 8
	skin.content_margin_top = 4
	skin.content_margin_bottom = 4
	bubble.add_theme_stylebox_override("panel", skin)
	bubble.mouse_filter = Control.MOUSE_FILTER_PASS
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	bubble.add_child(column)
	var head := _text("%s  %s" % [m.who, m.at], Rect2(0, 0, WIDE, 10), column, 8, GOLD)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	var words := _text(m.text, Rect2(0, 0, WIDE, 60), column, 16)
	words.custom_minimum_size.x = minf(WIDE, FONT.get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 4.0)
	_list.add_child(bubble)
	_settle = 3


func _show_buttons() -> void:
	for b in _options:
		b.queue_free()
	_options.clear()
	if _story.state(_pid).has("reply"):
		_options.append(_button("Guardar o celular", Rect2(FRAME.position.x + 12, 310, FRAME.size.x - 24, 28), close))
	else:
		for i: int in _talk.replies.size():
			_options.append(_button(_talk.replies[i], Rect2(FRAME.position.x + 12, 248 + 31 * i, FRAME.size.x - 24, 28), reply.bind(i)))
	for b in _options:
		b.focus_mode = Control.FOCUS_ALL
	_options[0].grab_focus()


## Só a primeira resposta vale; um segundo toque espera a gravação.
func reply(option: int) -> void:
	if _asking or _story.state(_pid).has("reply"):
		return
	_asking = true
	GameSession.request("prologue.reply", {"option": option}, func(r: Dictionary) -> void:
		_asking = false
		if not r.ok or not is_inside_tree():
			return
		for b in _options:
			b.queue_free()
		_options.clear()
		_wait = 0.0
		replied.emit())
