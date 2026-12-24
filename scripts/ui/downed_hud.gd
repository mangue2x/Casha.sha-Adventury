class_name DownedHud
extends Control
## Módulo 09 — cartão no alto da tela com quem caiu, o tempo de resgate e o
## andamento da reanimação. Vale para quem caiu e para quem pode ajudar.

const CARD := Vector2(264, 46)

const WATCH := Vector2(280, 58)
const SIGNALS := ["aqui", "cuidado", "altar", "valeu"]

var top := 60.0

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _pid: String = GameSession.local_player_id
var _time := 0.0
var _card := Panel.new()
var _title: Label
var _clock: Label
var _status: Label
var _amount: Label
var _face: TextureRect
var _bar := ColorRect.new()
var _back := ColorRect.new()
var _shown := ""
var _watch := Panel.new()
var _signals := Control.new()
var _watched: Label
var _trip: Label
var _other: Button  # acompanhar outro aliado
var _life: HeartsBar


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.size = CARD
	add_child(_card)
	_face = MenuKit.picture(null, Rect2(8, 6, 24, 24), _card)
	_title = MenuKit.text("", Rect2(38, 4, 160, 16), _card, 16)
	_clock = MenuKit.text("", Rect2(CARD.x - 60, 4, 50, 16), _card)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status = MenuKit.text("", Rect2(38, 22, 206, 10), _card, 8)
	_amount = MenuKit.text("", Rect2(CARD.x - 80, 22, 70, 10), _card, 8, MenuKit.GOLD)
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for bar: ColorRect in [_back, _bar]:
		bar.position = Vector2(10, 35)
		bar.size = Vector2(CARD.x - 20, 5)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(bar)
	_back.color = Color("1b1424")
	_build_watch()
	_bar.color = DownedView.GREEN
	hide()


## Painel do espectador: quem ele acompanha, a vida, o andar, o altar e os sinais.
func _build_watch() -> void:
	_watch.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	_watch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_watch.size = WATCH
	add_child(_watch)
	_watched = MenuKit.text("", Rect2(10, 5, WATCH.x - 20, 10), _watch, 8, MenuKit.GOLD)
	_life = HeartsBar.new().setup(HeartsBar.HEART, Color("e2405a"))
	_life.position = Vector2(12, 19)
	_watch.add_child(_life)
	_trip = MenuKit.text("", Rect2(10, 32, WATCH.x - 20, 24), _watch, 8)
	add_child(_signals)
	var x := 0.0
	for i in SIGNALS.size():
		var kind: String = SIGNALS[i]
		var label := str(DownedSystem.rules().signals[kind])
		if Shortcuts.visible():
			label = "%d %s" % [i + 1, label]
		var wide := label.length() * 6.0 + 18.0
		var b := MenuKit.button(label, Rect2(x, 0, wide, 30), send.bind(kind), _signals)
		b.add_theme_font_size_override("font_size", 8)
		b.focus_mode = Control.FOCUS_NONE
		x += wide + 6.0
	_signals.size = Vector2(x - 6.0, 30)
	var other := "5 Ver outro" if Shortcuts.visible() else "Ver outro"
	_other = MenuKit.button(other, Rect2(x, 0, other.length() * 6.0 + 18.0, 30), watch_other, _signals)
	_other.add_theme_font_size_override("font_size", 8)
	_other.focus_mode = Control.FOCUS_NONE
	_signals.mouse_filter = Control.MOUSE_FILTER_IGNORE


func send(kind: String) -> void:
	GameSession.submit_intent("combat.signal", {"kind": kind})


func watch_other() -> void:
	GameSession.submit_intent("combat.watch", {})


## As teclas das poções estão livres para quem só assiste.
func watch_keys() -> void:
	if Input.is_action_just_pressed("potion_5"):
		watch_other()
	for i in SIGNALS.size():
		if Input.is_action_just_pressed("potion_%d" % (i + 1)):
			send(SIGNALS[i])


func _refresh_watch() -> void:
	var ally: String = _combat.downed.watched(_pid)
	_watch.position = Vector2(roundf((size.x - WATCH.x) / 2.0), top)
	_other.visible = _combat.downed.standing_allies(_pid).size() > 1
	var wide := _other.position.x + _other.size.x if _other.visible else _signals.size.x
	_signals.position = Vector2(roundf((size.x - wide) / 2.0), size.y - 44.0)
	if ally == "":
		_watched.text = "Espectador: todos caíram."
		return
	var p: Dictionary = _combat.player(ally)
	_watched.text = "Espectador: acompanhando %s, nível %d" % [_sheet(ally).identity.name, int(_sheet(ally).progression.level)]
	_life.show_points(p.hp, int(p.max_hp))
	var trip: Dictionary = _world.trip()
	if trip.is_empty():
		_trip.text = "Você volta quando o grupo chegar à vila."
		return
	var free: bool = _world.map.features.values().any(func(f: Dictionary) -> bool: return f.kind == "altar" and not f.used)
	_trip.text = "Andar %d de %d, salas vencidas: %d\n%s" % [trip.floor, trip.floors, trip.rooms,
		"O altar deste andar pode trazer você." if free else "O altar deste andar já foi usado."]


## Só assistindo: os sinais ocupam o pé da tela.
func watching() -> bool:
	return visible and _signals.visible


## Altura ocupada no alto da tela, para os avisos descerem.
func depth() -> float:
	return (CARD.y if _card.visible else WATCH.y) + 6.0 if visible else 0.0


func refresh(delta: float) -> void:
	_time += delta
	var fallen := _fallen()
	var watching: bool = _combat.player(_pid).get("out", false)
	visible = (fallen != "" or watching) and _combat.downed.party()
	_watch.visible = watching
	_signals.visible = watching
	_card.visible = not watching
	if watching:
		_refresh_watch()
	if not visible or watching:
		_shown = ""
		return
	_card.position = Vector2(roundf((size.x - CARD.x) / 2.0), top)
	var p: Dictionary = _combat.player(fallen)
	var mine := fallen == _pid
	if _shown != fallen:
		_shown = fallen
		_face.texture = CharacterComposer.portrait(_sheet(fallen).identity)
	_title.text = "VOCÊ CAIU!" if mine else "ALIADO CAÍDO!"
	_title.add_theme_color_override("font_color", DownedView.DANGER)
	_clock.text = DownedView.clock_text(p)
	_clock.add_theme_color_override("font_color", DownedView.clock_color(p, _time))
	var helper: String = _combat.downed.helper_of(fallen)
	_bar.visible = helper != ""
	_back.visible = helper != ""
	_amount.visible = helper != ""
	if helper != "":
		var done: float = _combat.player(helper).help_time
		var total: float = _combat.downed.help_time(helper)
		_status.text = "%s reanimando..." % ("Você está" if helper == _pid else str(_sheet(helper).identity.name))
		_amount.text = DownedView.progress_text(done, total)
		_bar.size.x = roundf(_back.size.x * clampf(done / total, 0.0, 1.0))
	elif mine:
		_status.text = "Rasteje até um aliado." if _combat.downed._in_danger(_pid) else "Sem perigo: o tempo parou."
	else:
		_status.text = "%s, nível %d" % [_sheet(fallen).identity.name, int(_sheet(fallen).progression.level)]


## Quem o cartão mostra: o próprio jogador ou o aliado com menos tempo.
func _fallen() -> String:
	if DownedView.is_waiting(_combat.player(_pid)):
		return _pid
	var best := ""
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if DownedView.is_waiting(p) and (best == "" or p.rescue_left < _combat.player(best).rescue_left):
			best = pid
	return best


func _sheet(pid: String) -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(pid)
