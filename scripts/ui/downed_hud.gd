class_name DownedHud
extends Control
## Módulo 09 — cartão no alto da tela com quem caiu, o tempo de resgate e o
## andamento da reanimação. Vale para quem caiu e para quem pode ajudar.

const CARD := Vector2(264, 46)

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
	_bar.color = DownedView.GREEN
	hide()


## Altura ocupada no alto da tela, para os avisos descerem.
func depth() -> float:
	return CARD.y + 6.0 if visible else 0.0


func refresh(delta: float) -> void:
	_time += delta
	var fallen := _fallen()
	visible = fallen != "" and _combat.downed.party()
	if not visible:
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
		_status.text = "Rasteje até um aliado."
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
