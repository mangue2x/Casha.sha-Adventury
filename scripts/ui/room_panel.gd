class_name RoomPanel
extends PagePanel
## Módulo 09 — um lugar por dentro (data/rooms.json): o personagem anda, chega
## perto das peças e usa. O salão do arcade é um cômodo com máquinas.

const ZOOM := 2.0
const CORNER := Vector2(16, 40)
const REACH := 26.0
const WALK := 95.0
const TALK_S := 6.0
const SHARE_S := 0.1  # de quanto em quanto tempo o amigo fica sabendo onde estou

var room: Dictionary
var place_id := ""
var me := Vector2.ZERO
var child: PagePanel = null
var lying := false

var _pieces: Array[Dictionary] = []  # {item, sprite, says}
var _stage: Node2D
var _player: AnimatedSprite2D
var _pet: PetView
var _guests := {}     # player_id -> {body, pet, tag}: quem mais está aqui
var _shared := {}     # o que já contei aos outros
var _share_wait := 0.0
var _goal := Vector2.INF
var _tapped := {}      # peça tocada, para usar ao chegar
var _facing := "down"
var _time := 0.0
var _quiet := 0.15
var _told := 0.0
var _hint: Label
var _speech: Label
var _music: AudioStreamPlayer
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
		_music = AudioStreamPlayer.new()
		_music.stream = ArcadeMusic.song()
		_music.volume_db = -14.0
		_music.bus = "Musica"
		add_child(_music)
		_music.play()
		MusicManager.claim(self)
	if room.get("chime", false):
		add_child(BoraPanel.chime())


func refresh() -> void:
	super()
	_pieces.clear()
	_guests.clear()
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
	_player = _body(_pid)
	_pet = _pet_of(_pid, me)
	_hint = SpeechBox.dress(_text("", Rect2(16, 323, 0, 0), _page, 16))
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF  # a caixa acompanha o texto
	_speech = SpeechBox.dress(_text("", Rect2(16, 316, 608, 42), _page, 8))
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_draw()


func _body(pid: String) -> AnimatedSprite2D:
	var identity: Dictionary = ModuleRegistry.get_module("character").sheet(pid).identity
	var body := AnimatedSprite2D.new()
	body.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	body.offset = PlayerView.OFFSET
	_stage.add_child(body)
	return body


func _pet_of(pid: String, at: Vector2) -> PetView:
	var pets := ModuleRegistry.get_module("pets")
	var species: String = pets.walking(pid)
	if species == "":
		return null
	var view := PetView.create(species, pets.entry(pid, species), _stage)
	view.position = at + Vector2(18, 2)
	return view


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
	var lift := float(item.get("lift", 0))  # peça alta: ordena por uma linha acima da base
	s.position = at - Vector2(0, lift)
	s.offset.y += lift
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
	_share(delta)
	_draw_guests(delta)
	if child != null:
		return
	_walk(delta)
	_told = maxf(0.0, _told - delta)
	_quiet = maxf(0.0, _quiet - delta)
	var near := near_piece()
	_speech.visible = _told > 0.0
	_hint.text = "" if near.is_empty() else ("%s: " % Shortcuts.label("interact") if Shortcuts.visible() else "Toque: ") + name_of(near.item)
	_hint.visible = _told <= 0.0 and _hint.text != ""
	_hint.size = Vector2.ZERO  # encolhe até o texto novo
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
	_lead(_pet, me, delta)


## O pet anda atrás do dono.
func _lead(pet: PetView, owner_at: Vector2, delta: float) -> void:
	if pet == null:
		return
	var spot := owner_at + Vector2(18, 2)
	var moving := pet.position.distance_to(spot) > 20.0
	if moving:
		pet.flip_h = spot.x < pet.position.x
		pet.position = pet.position.move_toward(spot, WALK * delta)
	pet.pose(1 if moving else 0, _time)


func _inside(point: Vector2) -> Vector2:
	return _scenery.clamp_to_floor(place_id, point)


# --- Os dois no mesmo cômodo


## Conta aos outros onde estou, só quando algo muda.
func _share(delta: float) -> void:
	_share_wait -= delta
	if _share_wait > 0.0:
		return
	var now := {"room": place_id, "x": roundf(me.x), "y": roundf(me.y), "facing": _facing, "lying": lying,
		"game": child.id if child is ArcadeGamePanel else ""}
	if now != _shared and GameSession.submit_intent("scenery.room", now).ok:
		_shared = now
		_share_wait = SHARE_S


func _draw_guests(delta: float) -> void:
	var here: Array = _scenery.guests(_pid, place_id)
	for pid: String in _guests.keys():
		if pid not in here:
			_guests[pid].body.queue_free()
			if _guests[pid].pet != null:
				_guests[pid].pet.queue_free()
			_guests.erase(pid)
	for pid: String in here:
		if not ModuleRegistry.get_module("character").has_character(pid):
			continue
		var info: Dictionary = _scenery.inside[pid]
		if not _guests.has(pid):
			var made := _body(pid)
			made.position = info.at
			_guests[pid] = {"body": made, "pet": _pet_of(pid, info.at), "tag": _tag(made), "at": info.at}
		var g: Dictionary = _guests[pid]
		var walking: bool = g.at.distance_to(info.at) > 0.5
		g.at = g.at.move_toward(info.at, WALK * 1.2 * delta)
		var step := ("walk_" if walking else "idle_") + str(info.facing)
		_place(g.body, g.at, info.lying)
		if not info.lying and g.body.animation != step:
			g.body.play(step)
		var who: String = ModuleRegistry.get_module("character").sheet(pid).identity.name
		g.tag.text = who if info.game == "" else "%s\n%s" % [who, DataRegistry.get_def("arcade_games", info.game).name]
		g.tag.position.y = -28.0 if info.game == "" else -38.0
		_lead(g.pet, g.at, delta)


func _tag(body: Node2D) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("9ce6d1"))
	l.add_theme_color_override("font_outline_color", Color("1b1424"))
	l.add_theme_constant_override("outline_size", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size.x = 100
	l.position = Vector2(-50, -28)
	l.z_index = 5
	body.add_child(l)
	return l


func _exit_tree() -> void:
	if not _shared.is_empty():
		_shared = {}
		GameSession.submit_intent("scenery.room", {"room": ""})


func _draw() -> void:
	if _player == null:
		return
	_place(_player, me, lying)


func _place(body: AnimatedSprite2D, at: Vector2, in_bed: bool) -> void:
	body.position = at
	body.offset = PlayerView.OFFSET
	if in_bed:
		var bed := _bed()
		body.position = Vector2(bed.at[0], bed.at[1]) + Vector2(0, 1)
		body.play("idle_down")
		body.offset = Vector2(0, -31)


func _bed() -> Dictionary:
	for p in _pieces:
		if p.item.kind == "cama":
			return p.item
	return {"at": [me.x, me.y]}


func near_piece() -> Dictionary:
	var best := {}
	var reach := REACH
	for p in _pieces:
		if p.item.kind == "movel":
			continue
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
		if p.item.kind == "movel":
			continue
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
		"vendedor":
			_open(BoraPanel.create(item.seller))
		"saida":
			leave()
		"cama":
			if _scenery.guests(_pid, place_id).any(func(pid: String) -> bool: return _scenery.inside[pid].lying):
				say("Já tem gente nesta cama.")
				return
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
	if _music != null:
		_music.stream_paused = panel is ArcadeGamePanel
	panel.closed.connect(func() -> void:
		child = null
		_quiet = 0.2
		if _music != null:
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
