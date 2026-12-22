class_name DownedView
extends Node2D
## Módulo 09 — o que aparece no mundo em volta de quem caiu, de quem reanima e de
## quem voltou: contagem, pedido de ajuda, barra, partículas e escudo. Só lê.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const HEAL := preload("res://assets/effects/reanimar_cura.png")
const RAISE := preload("res://assets/effects/reanimar_ressurreicao.png")
const SHIELD := preload("res://assets/effects/reanimar_escudo.png")
const CALL := preload("res://assets/effects/reanimar_socorro.png")
const GREEN := Color("59d98b")
const DANGER := Color("ff4d4d")
const RAISE_S := 1.1
const SIGNAL_S := 2.2
const BAR := Vector2(44, 6)

## Nó entre o chão e os corpos.
var ground: Node2D:
	set(value):
		ground = value
		ground.draw.connect(_draw_ground)
var sounds: CombatSounds

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _time := 0.0
var _raised: Dictionary = {}   # player_id -> quando voltou
var _signals: Dictionary = {}  # player_id -> [texto, quando]
var _beat := -1


func refresh(delta: float) -> void:
	_time += delta
	for fact: Dictionary in _combat.events:
		match fact.type:
			"revived":
				_raised[fact.player] = _time
			"signal":
				_signals[fact.player] = [str(DownedSystem.rules().signals.get(fact.kind, "")), _time]
	_ring_alarm()
	queue_redraw()


## Um bipe por segundo na reta final e um toque leve durante a reanimação.
func _ring_alarm() -> void:
	var beat := int(_time)
	if beat == _beat or sounds == null or not _combat.downed.party():
		return
	_beat = beat
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.get("helping", false):
			sounds.hear({"type": "reviving"})
		elif is_urgent(p) and _combat.downed.helper_of(pid) == "":
			sounds.hear({"type": "alarm"})


static func is_waiting(p: Dictionary) -> bool:
	return p.get("down", false) and not p.get("out", false)


## Faltam poucos segundos para o resgate acabar.
static func is_urgent(p: Dictionary) -> bool:
	return is_waiting(p) and p.rescue_left <= float(DownedSystem.rules().alert_s)


## A cor da contagem: creme e, na reta final, vermelho piscando.
static func clock_color(p: Dictionary, time: float) -> Color:
	if not is_urgent(p):
		return MenuKit.CREAM
	return DANGER if fmod(time, 0.5) < 0.3 else Color(1.0, 0.8, 0.8)


## "0:32", arredondando para cima.
static func clock_text(p: Dictionary) -> String:
	return MenuKit.clock(ceilf(p.rescue_left))


## "2,5 / 4 s"
static func progress_text(done: float, total: float) -> String:
	return "%s / %s s" % [("%.1f" % minf(done, total)).replace(".", ","), str(snappedf(total, 0.1)).trim_suffix(".0").replace(".", ",")]


func _draw_ground() -> void:
	if not _combat.downed.party():
		return
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if not is_waiting(p):
			continue
		var color := DANGER if is_urgent(p) and _combat.downed.helper_of(pid) == "" else GREEN
		var at: Vector2 = _world.actor(pid).position + Vector2(0, -2)
		for i in 16:  # elipse tracejada, girando devagar
			var from := TAU * i / 16.0 + _time * 0.6
			ground.draw_line(at + Vector2(cos(from) * 20.0, sin(from) * 11.0),
				at + Vector2(cos(from + 0.22) * 20.0, sin(from + 0.22) * 11.0), color, 1.5)


func _draw() -> void:
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.is_empty():
			continue
		var at: Vector2 = _world.actor(pid).position
		var since: float = _time - float(_raised.get(pid, -10.0))
		if since < RAISE_S:
			_frame(RAISE, 16, int(since / RAISE_S * 16.0), at + Vector2(0, -25), 0.8)
		if p.ward_left > 0.0 and (p.ward_left > 0.6 or fmod(_time, 0.2) < 0.12):
			_frame(SHIELD, 8, int(_time * 10.0) % 8, at + Vector2(0, -7), 0.75)
		if is_waiting(p) and _combat.downed.party():
			_draw_fallen(pid, p, at)
		var said: Array = _signals.get(pid, ["", -10.0])
		if _time - said[1] < SIGNAL_S:
			_say(said[0], at + Vector2(0, 14 if p.out else (-44 if p.down else -34)), Color("9ce6d1") if p.out else MenuKit.GOLD)


func _draw_fallen(pid: String, p: Dictionary, at: Vector2) -> void:
	var helper: String = _combat.downed.helper_of(pid)
	if helper != "":
		if Settings.value("particles"):
			_frame(HEAL, 12, int(_time * 12.0) % 12, at + Vector2(0, -14), 1.0)
		_draw_bar(at.lerp(_world.actor(helper).position, 0.5) + Vector2(0, -28), _combat.player(helper).help_time, _combat.downed.help_time(helper))
	elif pid != GameSession.local_player_id or p.call_left > 0.0:  # o próprio jogador já tem o cartão
		var hop: float = absf(sin(_time * 12.0)) * 4.0 if p.call_left > 0.0 else sin(_time * 3.0)
		_frame(CALL, 2, int(_time * (6.0 if p.call_left > 0.0 else 2.0)) % 2, at + Vector2(0, -31 - hop), 1.0)
	_say(clock_text(p), at + Vector2(0, -16), clock_color(p, _time))


func _draw_bar(center: Vector2, done: float, total: float) -> void:
	var box := Rect2((center - BAR / 2.0).round(), BAR)
	draw_rect(box.grow(1), MapArt.OUTLINE)
	draw_rect(box, Color("2c2438"))
	draw_rect(Rect2(box.position, Vector2(roundf(BAR.x * clampf(done / total, 0.0, 1.0)), BAR.y)), GREEN)
	draw_rect(Rect2(box.position, Vector2(roundf(BAR.x * clampf(done / total, 0.0, 1.0)), 2)), Color("d9ffe3"))
	_say(progress_text(done, total), center + Vector2(0, -6), MenuKit.CREAM)


func _frame(sheet: Texture2D, count: int, at: int, center: Vector2, alpha: float) -> void:
	var size := Vector2(sheet.get_width() / float(count), sheet.get_height())
	draw_texture_rect_region(sheet, Rect2((center - size / 2.0).round(), size), Rect2(clampi(at, 0, count - 1) * size.x, 0, size.x, size.y), Color(1, 1, 1, alpha))


func _say(text: String, at: Vector2, color: Color) -> void:
	var from := (at - Vector2(60, 0)).round()
	draw_string(FONT, from + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, MapArt.OUTLINE)
	draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, color)
