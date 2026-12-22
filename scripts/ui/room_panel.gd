class_name RoomPanel
extends PagePanel
## Módulo 09 — um lugar por dentro (data/rooms.json): o personagem anda, chega
## perto das peças e usa. O salão do arcade é um cômodo com máquinas.

const ZOOM := 2.0
const CORNER := Vector2(16, 40)
const REACH := 26.0
const WALK := 95.0
const TALK_S := 6.0

var room: Dictionary
var place_id := ""
var me := Vector2.ZERO
var child: PagePanel = null
var lying := false

var _pieces: Array[Dictionary] = []  # {item, sprite, says}
var _stage: Node2D
var _player: AnimatedSprite2D
var _pet: PetView
var _goal := Vector2.INF
var _tapped := {}      # peça tocada, para usar ao chegar
var _facing := "down"
var _time := 0.0
var _quiet := 0.15
var _told := 0.0
var _hint: Label
var _speech: Label
var _music := AudioStreamPlayer.new()
var _scenery: GameModule = ModuleRegistry.get_module("scenery")
var _arcade: GameModule = ModuleRegistry.get_module("arcade")


static func create(id: String) -> RoomPanel:
	var p := RoomPanel.new()
	p.place_id = id
	p.room = DataRegistry.get_def("rooms", id)
	p.me = Vector2(p.room.start[0], p.room.start[1])
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()
	if room.music:
		_music.stream = ArcadeMusic.song()
		_music.volume_db = -14.0
		_music.bus = "Musica"
		add_child(_music)
		_music.play()


func refresh() -> void:
	super()
	_pieces.clear()
	_text(room.name, Rect2(16, 12, 460, 20), _page, 16, GOLD)
	_button("Sair", Rect2(530, 6, 94, 28), leave)
	var wall := _icon(load(room.art), Rect2(CORNER, Vector2(304, 140) * ZOOM))
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage = Node2D.new()
	_stage.position = CORNER
	_stage.scale = Vector2.ONE * ZOOM
	_stage.y_sort_enabled = true
	_page.add_child(_stage)
	for item: Dictionary in room.items:
		_pieces.append({"item": item, "sprite": _piece(item), "says": 0})
	if room.music:
		_show_decor()
	var identity: Dictionary = ModuleRegistry.get_module("character").sheet(_pid).identity
	_player = AnimatedSprite2D.new()
	_player.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	_player.offset = PlayerView.OFFSET
	_stage.add_child(_player)
	var pets := ModuleRegistry.get_module("pets")
	_pet = null
	if pets.walking(_pid) != "":
		_pet = PetView.create(pets.walking(_pid), pets.entry(_pid, pets.walking(_pid)), _stage)
		_pet.position = me + Vector2(18, 2)
	_hint = _text("", Rect2(16, 326, 600, 20), _page, 16)
	_speech = _text("", Rect2(16, 324, 608, 34), _page, 8, GOLD)
	_draw()


func _piece(item: Dictionary) -> Node2D:
	var at := Vector2(item.at[0], item.at[1])
	if item.kind == "pessoa":
		var who := AnimatedSprite2D.new()
		who.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.npc_sheet(item.npc))
		who.offset = PlayerView.OFFSET
		who.position = at
		_stage.add_child(who)
		who.play("idle_down")
		return who
	var s := Sprite2D.new()
	s.texture = load(item.art)
	if item.has("grid"):
		s.hframes = int(item.grid[0])
		s.vframes = int(item.grid[1])
		s.frame = int(item.frame)
	s.offset = Vector2(0, -s.texture.get_height() / float(s.vframes) / 2.0)
	s.position = at
	_stage.add_child(s)
	if item.kind == "maquina":
		var cup := Sprite2D.new()  # medalha que o jogador já tem nesta máquina
		cup.name = "Trofeu"
		cup.texture = load("res://assets/arcade/trofeus.png")
		cup.hframes = 4
		cup.position = Vector2(0, -7)
		s.add_child(cup)
	return s


func _show_decor() -> void:
	for prize: Dictionary in _arcade.decor(_pid):
		var s := Sprite2D.new()
		s.texture = load("res://assets/arcade/decor_%s.png" % prize.id)
		s.position = Vector2(prize.at[0], prize.at[1])
		if prize.on == "chao":
			s.offset = Vector2(0, -s.texture.get_height() / 2.0)
		else:
			s.z_index = 0
			s.offset = Vector2(0, s.position.y)
			s.position.y = 0.0  # na parede ou no chão, sempre atrás de quem anda
		_stage.add_child(s)


# --- Andar e usar


func _process(delta: float) -> void:
	_time += delta
	for p in _pieces:
		if p.item.kind == "maquina":
			p.sprite.frame = int(p.item.frame) + (8 if int(_time * 2.5 + int(p.item.frame) * 0.4) % 2 else 0)
			p.sprite.get_node("Trofeu").frame = _arcade.medal(_pid, p.item.game)
		elif p.item.kind == "pessoa":
			p.sprite.offset.y = PlayerView.OFFSET.y - (1.0 if int(_time * 3.0 + p.item.at[0]) % 4 == 0 else 0.0)
	if child != null:
		return
	_walk(delta)
	_told = maxf(0.0, _told - delta)
	_quiet = maxf(0.0, _quiet - delta)
	var near := near_piece()
	_speech.visible = _told > 0.0
	_hint.visible = _told <= 0.0
	_hint.text = "" if near.is_empty() else ("%s: " % Shortcuts.label("interact") if Shortcuts.visible() else "Toque: ") + name_of(near.item)
	if _quiet <= 0.0 and Input.is_action_just_pressed("interact"):
		if lying:
			lying = false
		elif not near.is_empty():
			use(near)
	_draw()


func _walk(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_goal = Vector2.INF
		_tapped = {}
	elif _goal != Vector2.INF:
		dir = me.direction_to(_goal) if me.distance_to(_goal) > 2.0 else Vector2.ZERO
		if dir == Vector2.ZERO:
			_goal = Vector2.INF
			if not _tapped.is_empty():
				var piece := _tapped
				_tapped = {}
				use(piece)
	if dir != Vector2.ZERO:
		lying = false
		_facing = CharacterSpriteBuilder.direction_from_vector(dir, _facing)
		me = _inside(me + dir * WALK * delta)
	var step := "walk_" if dir != Vector2.ZERO else "idle_"
	if _player.animation != step + _facing:
		_player.play(step + _facing)
	if _pet != null:
		var spot := me + Vector2(18, 2)
		var moving := _pet.position.distance_to(spot) > 20.0
		if moving:
			_pet.flip_h = spot.x < _pet.position.x
			_pet.position = _pet.position.move_toward(spot, WALK * delta)
		_pet.pose(1 if moving else 0, _time)


func _inside(point: Vector2) -> Vector2:
	return point.clamp(Vector2(room.floor[0], room.floor[1]), Vector2(room.floor[0] + room.floor[2], room.floor[1] + room.floor[3]))


func _draw() -> void:
	if _player == null:
		return
	_player.position = me
	_player.rotation = 0.0
	_player.offset = PlayerView.OFFSET
	if lying:
		var bed := _bed()
		_player.position = Vector2(bed.at[0], bed.at[1]) + Vector2(0, 1)
		_player.play("idle_down")
		_player.offset = Vector2(0, -31)


func _bed() -> Dictionary:
	for p in _pieces:
		if p.item.kind == "cama":
			return p.item
	return {"at": [me.x, me.y]}


func near_piece() -> Dictionary:
	var best := {}
	var reach := REACH
	for p in _pieces:
		var distance := me.distance_to(_inside(Vector2(p.item.at[0], p.item.at[1])))
		if distance <= reach:
			best = p
			reach = distance
	return best


static func name_of(item: Dictionary) -> String:
	return DataRegistry.get_def("arcade_games", item.game).name if item.kind == "maquina" else item.label


## Tocar numa peça leva até ela e usa; tocar no chão só anda.
func _gui_input(event: InputEvent) -> void:
	if child != null or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var point: Vector2 = (event.position - _page.position - CORNER) / ZOOM
	_goal = _inside(point)
	_tapped = {}
	for p in _pieces:
		var at := Vector2(p.item.at[0], p.item.at[1])
		if Rect2(at + Vector2(-17, -44), Vector2(34, 48)).has_point(point):
			_tapped = p
			_goal = _inside(at + Vector2(0, 2))


func use(piece: Dictionary) -> void:
	var item: Dictionary = piece.item
	if piece.sprite is Sprite2D:
		var t := create_tween()
		t.tween_property(piece.sprite, "scale", Vector2(1.08, 0.92), 0.07)
		t.tween_property(piece.sprite, "scale", Vector2.ONE, 0.12)
	match item.kind:
		"maquina":
			_open(ArcadeGamePanel.create(item.game))
		"recordes", "trofeus":
			_open(ArcadeBoard.create("Recordes" if item.kind == "recordes" else "Conquistas"))
		"cama":
			lying = true
			say("Colchão de palha, travesseiro de verdade. Ande para levantar.")
		"gaveta":
			piece.sprite.frame = 1
			_search(piece)
		_:
			_next_line(piece)


## Gaveta autorizada: a primeira vez pode ter alguma coisa.
func _search(piece: Dictionary) -> void:
	var secret: String = piece.item.get("secret", "")
	if secret == "" or _scenery.found(_pid, secret):
		_next_line(piece)
		return
	GameSession.request("scenery.use", {"spot": secret}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		if r.ok:
			_checkpoint()
			say("%s +%d moedas." % [_scenery.def(secret).text, r.changes.coins])
		else:
			_next_line(piece))


func _next_line(piece: Dictionary) -> void:
	var lines: Array = piece.item.lines
	say(lines[piece.says % lines.size()])
	piece.says += 1


func say(text: String) -> void:
	_speech.text = text
	_told = TALK_S


func _open(panel: PagePanel) -> void:
	child = panel
	_music.stream_paused = panel is ArcadeGamePanel
	panel.closed.connect(func() -> void:
		child = null
		_quiet = 0.2
		_music.stream_paused = false
		refresh())
	add_child(panel)


func leave() -> void:
	super.close()


## Voltar fecha primeiro o que está aberto por cima.
func close() -> void:
	if child != null:
		child.close()
	else:
		leave()
