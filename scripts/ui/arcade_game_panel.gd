class_name ArcadeGamePanel
extends PagePanel
## Módulo 09 — tela de um minijogo do arcade: placar, campo, botões de toque e
## o resultado. Jogar é de graça; sair no meio não custa nada.

const FIELD_AT := Vector2(120, 44)
const COUNTDOWN := 3.0
const KEYS := {"left": "move_left", "right": "move_right", "up": "move_up", "down": "move_down", "action": "interact"}
const MEDAL_TINTS := [Color("b8a9c9"), Color("c07840"), Color("c4cbdc"), Color("ffcb54")]

var id := ""
var game: ArcadeGame = null
var result := {}

var _def: Dictionary
var _count := COUNTDOWN
var _sent := false
var _field := Control.new()
var _points: Label
var _clock: Label
var _arcade: GameModule = ModuleRegistry.get_module("arcade")
var _sound := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()


static func create(game_id: String) -> ArcadeGamePanel:
	var p := ArcadeGamePanel.new()
	p.id = game_id
	p._def = DataRegistry.get_def("arcade_games", game_id)
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	color = Color("150e20")
	_field.size = ArcadeGame.FIELD
	_field.clip_contents = true
	_field.draw.connect(_draw_field)
	_field.gui_input.connect(_on_field_input)
	_sound.bus = "Efeitos"
	_music.bus = "Musica"
	_music.volume_db = -10.0
	_music.stream = ArcadeMusic.song()
	add_child(_sound)
	add_child(_music)
	MusicManager.claim(self)
	super()
	begin()


## O campo sai da página enquanto o resultado aparece.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		drop(_field)


## Pede ao host uma partida. Ele marca a hora e sorteia a semente.
func begin() -> void:
	result = {}
	message = ""
	game = null
	_sent = false
	_count = COUNTDOWN
	_music.stop()
	refresh()
	GameSession.request("arcade.start", {"game": id}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		if r.ok:
			game = ArcadeGame.create(id, int(r.changes.seed))
		else:
			message = "A máquina não ligou. Volte para perto do arcade."
		refresh())


func refresh() -> void:
	if _field.get_parent() != null:
		_field.get_parent().remove_child(_field)
	super()
	_text(_def.name, Rect2(16, 10, 330, 20), _page, 16, GOLD)
	_button("Sair", Rect2(530, 6, 94, 28), close)
	if not result.is_empty():
		_show_result()
		return
	_points = _text("", Rect2(350, 6, 90, 16), _page, 8)
	_clock = _text("", Rect2(440, 6, 80, 16), _page, 8)
	_text("Bronze %d  Prata %d  Ouro %d" % _def.medals, Rect2(334, 22, 194, 12), _page, 8, MEDAL_TINTS[0])
	_field.position = FIELD_AT
	_page.add_child(_field)
	_text(_def.text, Rect2(120, 290, 400, 24), _page, 8)
	_text(_def.keys, Rect2(120, 316, 400, 24), _page, 8, MEDAL_TINTS[0])
	if message != "":
		_text(message, Rect2(120, 340, 400, 14), _page, 8, GOLD)
	for key: String in ["left", "right", "up", "down"]:
		var at := Vector2(38, 190) + Vector2(ArcadeGame.DIRS[key]) * Vector2(28, 44)
		var pad := _pad("", Rect2(at, Vector2(44, 40)), key)
		var sign := Control.new()
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sign.position = Vector2(22, 20)
		sign.draw.connect(func() -> void: ArcadeGame.arrow(sign, Vector2.ZERO, Vector2(ArcadeGame.DIRS[key]), 10, ArcadeGame.CREAM))
		pad.add_child(sign)
	if _def.action != "":
		_pad(_def.action, Rect2(530, 170, 94, 72), "action")


func _pad(text: String, rect: Rect2, key: String) -> Button:
	var b := _button(text, rect, Callable())
	b.button_down.connect(send_key.bind(key, true))
	b.button_up.connect(send_key.bind(key, false))
	return b


func send_key(key: String, down: bool) -> void:
	if game == null or _count > 0.0:
		return
	if down:
		game.press(key)
	else:
		game.release(key)


func _on_field_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and game != null and _count <= 0.0:
		game.tap(event.position)


func _process(delta: float) -> void:
	if game == null or not result.is_empty():
		return
	for key: String in KEYS:
		if Input.is_action_just_pressed(KEYS[key]) or (key == "action" and Input.is_action_just_pressed("attack") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			send_key(key, true)
		elif Input.is_action_just_released(KEYS[key]):
			send_key(key, false)
	if _count > 0.0:
		_count -= delta
		if _count <= 0.0:
			_music.play()
	else:
		game.advance(minf(delta, 0.1))
	for s in game.sounds:
		_play(s)
	game.sounds.clear()
	_points.text = "Pontos %d" % game.score
	_clock.text = "Tempo %d" % ceili(game.left)
	_field.queue_redraw()
	if game.done and not _sent:
		send()


func send() -> void:
	_sent = true
	_music.stop()
	GameSession.request("arcade.finish", {"score": game.score}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		result = r.changes if r.ok else {"score": game.score, "medal": 0, "record": false, "coins": 0, "prizes": [], "failed": true}
		if r.ok:
			_checkpoint()
			_play("medalha" if int(result.medal) > 0 else "toque")
		refresh())


func _play(sound: String) -> void:
	_sound.stream = ArcadeMusic.sound(sound)
	_sound.play()


func _draw_field() -> void:
	if game == null:
		return
	game.draw(_field)
	game.draw_floats(_field)
	_field.draw_rect(Rect2(Vector2.ZERO, ArcadeGame.FIELD), Color("9857d8"), false, 4.0)
	if _count > 0.0:
		_field.draw_rect(Rect2(150, 90, 100, 50), Color(0.08, 0.05, 0.12, 0.85))
		ArcadeGame.words(_field, str(ceili(_count)), Vector2(150, 124), 100, GOLD, 32)


func _show_result() -> void:
	var medal := int(result.medal)
	var cup := AtlasTexture.new()
	cup.atlas = load("res://assets/arcade/trofeus.png")
	cup.region = Rect2(medal * 12, 0, 12, 14)
	_icon(cup, Rect2(284, 52, 72, 84))
	_centered("%d pontos" % int(result.score), 146, 16, GOLD)
	_centered(_arcade.MEDALS[medal] if medal > 0 else "Bronze a partir de %d pontos" % int(_def.medals[0]), 170, 16 if medal > 0 else 8, MEDAL_TINTS[medal])
	var lines := PackedStringArray()
	if result.get("failed", false):
		lines.append("O resultado não foi aceito. Tente de novo.")
	if result.record:
		lines.append("Recorde seu!")
	if int(result.coins) > 0:
		lines.append("Prêmio da medalha: +%d moedas" % int(result.coins))
	elif medal > 0:
		lines.append("Você já tinha o prêmio desta medalha.")
	for prize: String in result.prizes:
		lines.append("Conquista: %s" % DataRegistry.get_def("arcade_prizes", prize).name)
	for i in lines.size():
		_centered(lines[i], 196 + i * 14, 8)
	_button("Jogar de novo", Rect2(120, 304, 190, 40), begin)
	_button("Voltar", Rect2(330, 304, 190, 40), close)


func _centered(text: String, y: float, font_size: int, tint := Color("f4e7c9")) -> void:
	_text(text, Rect2(70, y, 500, 20), _page, font_size, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
