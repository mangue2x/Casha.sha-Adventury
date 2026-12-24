class_name ForgeGamePanel
extends PagePanel
## Módulo 09 — tela do minigame da forja e do resultado. Joga a forja pendente
## do jogador e manda só os toques: a nota vem do host.

const HOT := Color("e2583e")
const COLD := Color("3f8fd6")
const RANK_COLORS := {"D": Color("aebed5"), "C": Color("9ce6d1"), "B": Color("6fb7ee"), "A": Color("b98cff"), "S": Color("ffcb54")}

var game: ForgeGame
var result: Dictionary = {}

var _job: Dictionary
var _forge: GameModule = ModuleRegistry.get_module("forge")
var _board := Control.new()
var _late := 0.0        # tempo que ainda não virou passo do minigame
var _countdown := 2.0
var _sent := false
var _flash := 0.0
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	_job = _load_job()
	game = ForgeGame.new(int(_job.seed))
	_board.size = SCREEN
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_sound)
	super()


func _load_job() -> Dictionary:
	return _forge.fusion.pending(_pid).duplicate(true)


func _job_icon() -> Texture2D:
	return ForgePanel.weapon_icon(_forge.stats(_forge.find(_pid, _job.weapon)))


## Pedido que termina a forja: [intenção, dados].
func _order() -> Array:
	return ["forge.finish", {"trace": game.trace}]


func _rank() -> String:
	return result.weapon.rank


func _center() -> void:
	super()
	_board.position = _page.position


func refresh() -> void:
	super()
	if not result.is_empty():
		_draw_result()
		return
	if _board.get_parent() == null:
		add_child(_board)
	_text("Forjando: %s" % _job.name, Rect2(40, 12, 560, 20), _page, 16, GOLD)
	_text("Segure o fole para manter o calor na faixa. Martele quando o marcador passar pelo meio: uma vez por rodada.",
		Rect2(40, 36, 560, 24), _page, 8)
	var bellows := _button("Fole (E)", Rect2(40, 296, 250, 52), Callable())
	bellows.button_down.connect(blow.bind(true))
	bellows.button_up.connect(blow.bind(false))
	_button("Martelo (Espaço)", Rect2(350, 296, 250, 52), Callable()).button_down.connect(strike)
	if message != "":
		_text(message, Rect2(40, 270, 560, 16), _page, 8, GOLD)


func blow(on: bool) -> void:
	if _countdown <= 0.0 and on != game.blowing:
		game.press(ForgeGame.PRESS if on else ForgeGame.RELEASE)


func strike() -> void:
	if _countdown <= 0.0 and not game.over():
		game.press(ForgeGame.STRIKE)
		_flash = 0.15
		_play("impacto")


func _play(name: String) -> void:
	_sound.stream = load("res://assets/audio/resultados/%s.wav" % name)
	_sound.play()


func _process(delta: float) -> void:
	if not result.is_empty():
		return
	if Input.is_action_just_pressed("interact"):
		blow(true)
	elif Input.is_action_just_released("interact"):
		blow(false)
	if Input.is_action_just_pressed("dodge"):
		strike()
	_flash = maxf(0.0, _flash - delta)
	if _countdown > 0.0:
		_countdown -= delta
	else:
		_late += minf(delta, 0.25)
		while _late >= ForgeGame.STEP and not game.over():
			_late -= ForgeGame.STEP
			game.advance()
	_board.queue_redraw()
	if game.over() and not _sent:
		send()


## A resposta pode demorar no cooperativo; se falhar, dá para mandar de novo.
func send() -> void:
	_sent = true
	var order := _order()
	GameSession.request(order[0], order[1], func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		if not r.ok:
			message = "A forja não foi aceita (%s). Feche e continue a forja no balcão." % r.error
			_button("Fechar", Rect2(230, 200, 180, 40), close)
			_text(message, Rect2(40, 270, 560, 16), _page, 8, GOLD)
			return
		result = r.changes
		_board.hide()
		_play("rank_" + _rank().to_lower())
		refresh())


## Fechar no meio não perde nada: a forja fica guardada no balcão.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not result.is_empty():
			close()


func _draw_board() -> void:
	var bar := Rect2(60, 84, 34, 176)
	_board.draw_rect(bar.grow(3), Color("41445f"))
	_board.draw_rect(bar, Color("191523"))
	var y := func(value: float) -> float: return bar.end.y - bar.size.y * value / 100.0
	var low: float = y.call(game.zone() - ForgeGame.HALF_ZONE)
	var high: float = y.call(game.zone() + ForgeGame.HALF_ZONE)
	_board.draw_rect(Rect2(bar.position.x, high, bar.size.x, low - high), Color(1.0, 0.8, 0.33, 0.35))
	var level: float = y.call(game.heat)
	_board.draw_rect(Rect2(bar.position.x + 8, level, bar.size.x - 16, bar.end.y - level), COLD.lerp(HOT, game.heat / 100.0))
	_board.draw_rect(Rect2(bar.position.x - 6, level - 2, bar.size.x + 12, 4), Color.WHITE if game.in_zone() else HOT)
	# Bigorna, peça e brilho do calor.
	var icon := _job_icon()
	var shake := Vector2(0, 4) if _flash > 0.0 else Vector2.ZERO
	_board.draw_rect(Rect2(270, 168, 180, 16), Color("747f9f"))
	_board.draw_rect(Rect2(310, 184, 100, 14), Color("41445f"))
	_board.draw_texture_rect(icon, Rect2(Vector2(320, 90) + shake, Vector2(80, 80)), false,
		Color.WHITE.lerp(Color(1.8, 0.8, 0.5), game.heat / 130.0))
	if _flash > 0.0:
		for i in 8:
			var ray := Vector2.from_angle(TAU * i / 8.0)
			_board.draw_line(Vector2(360, 134) + ray * 30.0, Vector2(360, 134) + ray * 50.0, GOLD, 3.0)
	# Marcador do martelo.
	var track := Rect2(160, 220, 400, 22)
	_board.draw_rect(track.grow(3), Color("41445f"))
	_board.draw_rect(track, Color("191523"))
	var middle := track.get_center().x
	for band: Array in [[ForgeGame.MISS, Color("5a3a4a")], [0.2, Color("a9744a")], [ForgeGame.PERFECT, GOLD]]:
		_board.draw_rect(Rect2(middle - band[0] * track.size.x, track.position.y, band[0] * track.size.x * 2.0, track.size.y), band[1])
	_board.draw_rect(Rect2(track.position.x + game.marker() * track.size.x - 3, track.position.y - 6, 6, track.size.y + 12), Color.WHITE)
	for i in ForgeGame.ROUNDS:
		var spot := Vector2(290 + i * 35, 262)
		var hit := game.strikes[i]
		_board.draw_circle(spot, 8.0, Color("41445f") if hit < 0.0 else HOT.lerp(GOLD, hit))
		if i == game.round_index():
			_board.draw_arc(spot, 11.0, 0.0, TAU, 20, Color.WHITE, 2.0)
	if _countdown > 0.0:
		_board.draw_string(FONT, Vector2(300, 80), "Prepare-se...", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)


func _draw_result() -> void:
	var w: Dictionary = result.weapon
	var rarity := DataRegistry.get_def("forge_rarities", w.rarity)
	_text("Arma forjada!", Rect2(40, 14, 560, 20), _page, 16, GOLD)
	_icon(ForgePanel.weapon_icon(_forge.stats(w)), Rect2(56, 60, 96, 96))
	_text(w.name, Rect2(180, 52, 420, 20), _page, 16, Color(rarity.color))
	_text(ForgePanel.fused_text(w), Rect2(180, 80, 420, 190), _page, 8)
	_text("Rank %s" % w.rank, Rect2(56, 170, 110, 24), _page, 16, RANK_COLORS[w.rank])
	_text("Nota %d" % int(result.score), Rect2(56, 194, 110, 14), _page, 8)
	if int(result.levels) > 0:
		_text("O ofício subiu para o nível %d!" % _forge.smith_level(str(w.maker_id)), Rect2(40, 280, 560, 16), _page, 8, GOLD)
	_button("Pegar a arma", Rect2(200, 304, 240, 44), close)
