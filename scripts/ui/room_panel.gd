class_name RoomPanel
extends PagePanel
## Módulo 09 — um lugar por dentro (data/rooms.json): o personagem anda, chega
## perto das peças e usa. O salão do arcade é um cômodo com máquinas. Portas
## internas trocam de cômodo sem sair desta tela.

const ZOOM := 2.0
const CORNER := Vector2(16, 40)
const REACH := 26.0
const WALK := 95.0
const TALK_S := 6.0
const FADE_S := 0.18
const TALK_BASE := 146.0  # a sala sobe na conversa até os pés de quem fala ficarem aqui
const STUCK_S := 0.3      # parado contra um móvel, desiste do toque
const BALLOON_WIDE := 200.0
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
var _veil: ColorRect
var _balloon: Label        # a fala que está no ar no salão
var _moving: Array[Sprite2D] = []  # peças de vários quadros
var _lights: Array[Sprite2D] = []
var _stuck := 0.0
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _scenery: GameModule = ModuleRegistry.get_module("scenery")
var _arcade: GameModule = ModuleRegistry.get_module("arcade")
var _patrons: GameModule = ModuleRegistry.get_module("patrons")


static func create(id: String) -> RoomPanel:
	var p := RoomPanel.new()
	p._settle(id, [])
	return p


func _settle(id: String, arrive: Array) -> void:
	place_id = id
	room = DataRegistry.get_def("rooms", id)
	var at: Array = arrive if arrive.size() == 2 else room.start
	me = Vector2(at[0], at[1])
	_goal = Vector2.INF
	_tapped = {}
	lying = false


## Atravessa uma porta interna.
func go(id: String, arrive: Array) -> void:
	_settle(id, arrive)
	_told = 0.0
	_quiet = 0.3  # o mesmo toque não atravessa a porta de volta
	_share_wait = 0.0
	refresh()
	_veil.color.a = 1.0
	create_tween().tween_property(_veil, "color:a", 0.0, FADE_S)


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
	_moving.clear()
	_lights.clear()
	_text(room.name, Rect2(16, 12, 460, 20), _page, 16, GOLD)
	_button("Sair", Rect2(530, 6, 94, 28), leave)
	var wall := _icon(load(room.art), Rect2(CORNER, Vector2(304, 140) * ZOOM))
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage = Node2D.new()
	_stage.position = CORNER
	_stage.scale = Vector2.ONE * ZOOM
	_stage.y_sort_enabled = true
	_page.add_child(_stage)
	for d: Dictionary in _scenery.decor(place_id):
		_furnish(d)
	for item: Dictionary in _scenery.pieces(place_id, _pid):
		_pieces.append({"item": item, "sprite": _piece(item), "says": 0})
	if room.music:
		_show_decor()
	for l: Array in room.get("lights", []):
		var spot := Node2D.new()
		spot.position = Vector2(l[0], l[1])
		spot.z_index = 2
		_stage.add_child(spot)
		Glow.add(spot, Vector2.ZERO, Color(l[2]), float(l[3]))
		_lights.append(spot.get_child(0))
	_player = _body(_pid)
	_pet = _pet_of(_pid, me)
	_hint = SpeechBox.dress(_text("", Rect2(16, 323, 0, 0), _page, 16))
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF  # a caixa acompanha o texto
	_speech = SpeechBox.dress(_text("", Rect2(16, 316, 608, 42), _page, 8))
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_balloon = SpeechBox.dress(_text("", Rect2(), _page, 8))
	_balloon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balloon.hide()
	_veil = ColorRect.new()
	_veil.color = Color(0.05, 0.03, 0.08, 0.0)
	_veil.position = CORNER
	_veil.size = Vector2(304, 140) * ZOOM
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_veil)
	_surround()
	_draw()


## O som do lugar: a mata pingando atrás da música do salão de Igarasselva.
func _surround() -> void:
	var file: String = room.get("ambience", "")
	if file == "":
		if _ambience != null:
			_ambience.stop()
		return
	if _ambience == null:
		_ambience = AudioStreamPlayer.new()
		_ambience.bus = "Efeitos"
		_ambience.volume_db = -7.0
		add_child(_ambience)
	var stream: AudioStreamOggVorbis = load(file)
	stream.loop = true
	if _ambience.stream != stream or not _ambience.playing:
		_ambience.stream = stream
		_ambience.play()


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
	if item.kind == "fregues":
		return _patron(item)
	if item.kind == "conversa":  # desenhado como freguês, mas fica no lugar
		var still := AnimatedSprite2D.new()
		still.sprite_frames = Patrons.frames(item.npc)
		still.offset = Patrons.OFFSET
		still.position = at
		still.flip_h = item.get("flip", false)
		_stage.add_child(still)
		still.play(item.anim)
		return still
	if not item.has("art"):  # já está desenhada no fundo
		var mark := Node2D.new()
		mark.position = at
		_stage.add_child(mark)
		return mark
	var s := _sprite(item)
	if item.kind == "maquina":
		var cup := Sprite2D.new()  # medalha que o jogador já tem nesta máquina
		cup.name = "Trofeu"
		cup.texture = load("res://assets/arcade/trofeus.png")
		cup.hframes = 4
		cup.position = Vector2(0, -7)
		s.add_child(cup)
	return s


## Freguês do salão, com o balão do que está pensando.
func _patron(item: Dictionary) -> AnimatedSprite2D:
	var body := AnimatedSprite2D.new()
	body.sprite_frames = Patrons.frames(item.npc)
	body.offset = Patrons.OFFSET
	body.position = _patrons.place_of(item.npc)
	_stage.add_child(body)
	var thought := Sprite2D.new()
	thought.name = "Pensamento"
	thought.texture = load(Patrons.ART + "pensamentos.png")
	thought.hframes = 6
	thought.vframes = Patrons.THOUGHTS.size()
	thought.position = Vector2(8, -34)
	thought.z_index = 1
	body.add_child(thought)
	return body


func _sprite(item: Dictionary) -> Sprite2D:
	var at := Vector2(item.at[0], item.at[1])
	var s := Sprite2D.new()
	s.texture = load(item.art)
	if item.has("grid"):
		s.hframes = int(item.grid[0])
		s.vframes = int(item.grid[1])
		s.frame = int(item.get("frame", 0))
	s.flip_h = item.get("flip", false)
	s.offset = Vector2(0, -s.texture.get_height() / float(s.vframes) / 2.0)
	var lift := float(item.get("lift", 0))  # peça alta: ordena por uma linha acima da base
	s.position = at - Vector2(0, lift)
	s.offset.y += lift
	_stage.add_child(s)
	if item.get("anim", "") == "quadros":
		_moving.append(s)
	return s


## Peças sem uso. As da parede ficam atrás de quem anda, e `at` é o meio delas.
func _furnish(d: Dictionary) -> void:
	var s := _sprite(d)
	if d.get("on", "movel") == "parede":
		s.offset.y = s.position.y
		s.position.y = 0.0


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
		elif p.item.kind == "fregues":
			_act(p, delta)
	for s in _moving:
		s.frame = int(_time * 8.0) % s.hframes
	for i in _lights.size():  # lâmpada velha treme um pouco
		_lights[i].modulate.a = 0.22 + 0.03 * sin(_time * 5.0 + i * 2.0)
	_draw_balloon()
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
		var before := me
		me = _inside(me + dir * WALK * delta)
		_stuck = 0.0 if me.distance_to(before) > WALK * delta * 0.3 else _stuck + delta
		if _goal != Vector2.INF and _stuck > STUCK_S:  # um móvel no caminho
			_goal = me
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
		var distance := me.distance_to(_inside(_at(p)))
		if distance <= reach:
			best = p
			reach = distance
	return best


## Onde a peça está. Freguês passeia.
func _at(p: Dictionary) -> Vector2:
	return p.sprite.position if p.item.kind == "fregues" else Vector2(p.item.at[0], p.item.at[1])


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
		var at := _at(p)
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
		"porta":
			go(item.to, item.arrive)
		"fregues", "conversa":
			_talk(piece)
		"musica":
			say("A máquina engoliu a ficha. Agora: %s." % BarMusic.skip())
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


# --- Os fregueses do salão


## Mostra o que o host decidiu para este freguês.
func _act(p: Dictionary, delta: float) -> void:
	var body: AnimatedSprite2D = p.sprite
	var w: Dictionary = _patrons.who[p.item.npc]
	body.position = w.at if body.position.distance_to(w.at) > 24.0 else body.position.move_toward(w.at, 48.0 * delta)
	body.flip_h = w.flip
	if p.get("anim", "") != w.anim:
		p.anim = w.anim
		if w.anim == Patrons.SIT:
			body.play_backwards("levantando")
		else:
			body.play(w.anim)
	var thought: Sprite2D = body.get_node("Pensamento")
	thought.visible = w.thought != "" and _patrons.line.get("npc", "") != p.item.npc
	if thought.visible:
		thought.frame_coords = Vector2i(int(_time * 5.0) % 6, Patrons.THOUGHTS.find(w.thought))


## A fala no ar, em cima de quem fala. Some durante a conversa do jogador.
func _draw_balloon() -> void:
	var said: Dictionary = _patrons.line
	_balloon.visible = not said.is_empty() and place_id == _patrons.room_of(said.npc) and child == null
	if not _balloon.visible:
		return
	if _balloon.text != said.text:
		_balloon.text = said.text
		var wide := FONT.get_string_size(said.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 26.0
		_balloon.custom_minimum_size.x = minf(wide, BALLOON_WIDE)
		_balloon.size = Vector2.ZERO
	for p in _pieces:
		if p.item.get("npc", "") == said.npc:
			var head: Vector2 = CORNER + (p.sprite.position + Vector2(0, -30)) * ZOOM
			SpeechBox.fit(_balloon, head.x, head.y)
			_balloon.position.x = clampf(_balloon.position.x, 2.0, SCREEN.x - _balloon.size.x - 2.0)
			_balloon.position.y = maxf(_balloon.position.y, 2.0)


func _talk(piece: Dictionary) -> void:
	_share_wait = 0.0
	_share(0.0)  # o host confere a distância
	GameSession.request("quests.talk", {"npc": piece.item.npc}, func(r: Dictionary) -> void:
		if is_inside_tree() and r.ok and child == null:
			_told = 0.0
			_open(TalkPanel.create(r.changes), true, maxf(0.0, CORNER.y + _at(piece).y * ZOOM - TALK_BASE)))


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


## Com `over`, a sala continua à vista por trás, sobe `lift` e não é refeita na volta.
func _open(panel: PagePanel, over := false, lift := 0.0) -> void:
	child = panel
	if over:
		_page.position.y -= lift
	if _music != null:
		_music.stream_paused = panel is ArcadeGamePanel
	panel.closed.connect(func() -> void:
		child = null
		_quiet = 0.2
		if _music != null:
			_music.stream_paused = false
		_center()
		if not over:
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
