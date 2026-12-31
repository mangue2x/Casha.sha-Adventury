class_name RoomPanel
extends PagePanel
## Módulo 09 — um lugar por dentro (data/rooms.json): o personagem anda, chega
## perto das peças e usa. O salão do arcade é um cômodo com máquinas. Portas
## internas trocam de cômodo sem sair desta tela.

signal boarded(stop: String)  # escolheu uma viagem no guichê

const ZOOM := 2.0
const BODY_SCALE := 1.25
const CORNER := Vector2(16, 40)
const REACH := 26.0
const PERSON := Vector2(9, 5)  # o que uma pessoa parada ocupa em volta dos pés
const GRID := 4  # malha do caminho até onde se tocou
const WALK := 95.0
const TALK_S := 6.0
const FADE_S := 0.18
const TALK_BASE := 146.0  # a sala sobe na conversa até os pés de quem fala ficarem aqui
const STUCK_S := 0.3      # parado contra um móvel, desiste do toque
const BALLOON_WIDE := 200.0
const STROLL_S := 5.0  # quanto um morador fica em cada ponta do passeio
const ACTIONS := ["Sair", "Falar", "Voltar", "Trocar", "Entrar", "Deitar", "Tocar", "Subir", "Pisar", "Olhar", "Ler"]  # começo de nome que já diz o que fazer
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
var _route: Array[Vector2] = []  # desvios até _goal
var _prizes: Array[Rect2] = []   # prêmios do arcade que ficam no chão
var _tapped := {}      # peça tocada, para usar ao chegar
var _facing := "down"
var _stride_phase := 0.0
var _time := 0.0
var _quiet := 0.15
var _told := 0.0
var _hint: Label
var _speech: Label
var _veil: ColorRect
var _moving: Array[Dictionary] = []  # {node, anim, home}: detalhes que se mexem
var _lights: Array[Sprite2D] = []
var _music := AudioStreamPlayer.new()
var _ambience: AudioStreamPlayer
var _scenery: GameModule = ModuleRegistry.get_module("scenery")
var _arcade: GameModule = ModuleRegistry.get_module("arcade")
var _bell: GameModule = ModuleRegistry.get_module("bell")
var _sound := AudioStreamPlayer.new()
var _plate_seen := -1    # última placa que esta tela já mostrou
var _plate_left := 0.0
var _known := 0          # o que da missão do sino esta tela já mostra
var _arrows: Array[Dictionary] = []  # {node, mark}: seta sobre quem a missão espera
var _balloon: Label  # a fala que está no ar no salão
var _stuck := 0.0
var _patrons: GameModule = ModuleRegistry.get_module("patrons")
var _controls := WalkControls.new()
var _signs: Array[Dictionary] = []  # {sign, item, over}: quem tem missão e a porta até a pessoa
var _faces := {}  # pessoa -> ícone da missão, de MapMarkers.faces()
var _faces_wait := 0.0
var _aim: TargetMark  # desenho sobre a peça que o botão vai usar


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
	_route.clear()
	_tapped = {}
	lying = false


## Estabelecimento a que este cômodo pertence, com a porta na rua.
func street_place() -> String:
	return _scenery.place_of(place_id)


## Atravessa uma porta interna.
func go(id: String, arrive: Array) -> void:
	_settle(id, arrive)
	_told = 0.0
	_quiet = 0.3  # o mesmo toque não atravessa a porta de volta
	_share_wait = 0.0
	refresh()
	_play_music()
	_veil.color.a = 1.0
	create_tween().tween_property(_veil, "color:a", 0.0, FADE_S)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # o toque no chão é do analógico
	add_child(_controls)
	_music.stream = ArcadeMusic.song()
	_music.volume_db = -14.0
	_music.bus = "Musica"
	add_child(_music)
	_sound.bus = "Efeitos"
	add_child(_sound)
	_play_music()
	if room.get("chime", false):
		add_child(BoraPanel.chime())


## O salão do arcade tem música própria; fora dele, a trilha do jogo volta.
func _play_music() -> void:
	if _music.playing != bool(room.music):
		_music.playing = room.music
	if room.music:
		MusicManager.claim(self)
	else:
		MusicManager.release(self)


func refresh() -> void:
	super()
	_pieces.clear()
	_guests.clear()
	_moving.clear()
	_prizes.clear()
	_lights.clear()
	_arrows.clear()
	_signs.clear()
	_faces_wait = 0.0
	_known = _progress()
	_text(room.name, Rect2(16, 12, 460, 20), _page, 16, GOLD)
	_button("Sair", Rect2(530, 6, 94, 28), leave)
	_purse(Vector2(372, 11))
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
		_add_arrow(item, _pieces[-1].sprite)
		_add_sign(item, _pieces[-1].sprite)
	if room.music or room.has("decor_at"):
		_show_decor()
	for l: Array in room.get("lights", []):
		var spot := Node2D.new()
		spot.position = Vector2(l[0], l[1])
		spot.z_index = 2
		_stage.add_child(spot)
		Glow.add(spot, Vector2.ZERO, Color(l[2]), float(l[3]))
		_lights.append(spot.get_child(0))
	if room.has("windows"):
		_stage.add_child(RoomSky.create(room))
	_aim = TargetMark.new()
	_aim.z_index = 5
	_aim.hide()
	_stage.add_child(_aim)
	_player = _body(_pid)
	_pet = _pet_of(_pid, me)
	_hint = SpeechBox.dress(_text("", Rect2(16, 323, 0, 0), _page, 16))
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF  # a caixa acompanha o texto
	_speech = SpeechBox.dress(_text("", Rect2(16, 316, 608, 42), _page, 8))
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_balloon = SpeechBox.dress(_text("", Rect2(), _page, 8))
	_balloon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balloon.z_index = 46  # à frente dos sinais de missão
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


## Muda quando uma descoberta do sino troca peças ou pessoas de lugar.
func _progress() -> int:
	return hash([_bell.book(_pid).get("found", []), _bell.has(_pid, "mago"), _bell.has(_pid, "feita")])


## Redesenha a sala no lugar, sem perder a fala que está na tela.
func _renew() -> void:
	var text := _speech.text
	refresh()
	_speech.text = text


## Seta sobre quem a missão espera. Só aparece enquanto espera.
func _add_arrow(item: Dictionary, sprite: Node2D) -> void:
	var mark := str(item.get("mark", item.get("npc", "")))
	if mark == "":
		return
	var s := Sprite2D.new()
	s.texture = load("res://assets/ui/seta_direita.png")
	s.rotation = PI / 2.0
	s.scale = Vector2(0.5, 0.5)
	s.z_index = 4
	s.hide()
	_stage.add_child(s)
	_arrows.append({"node": s, "mark": mark, "over": sprite})


func _draw_arrows() -> void:
	var wanted: String = "" if child != null else _bell.wanted(_pid)
	for a in _arrows:
		a.node.visible = a.mark == wanted
		var high := 22.0
		if a.over is Sprite2D:
			high = minf(a.over.texture.get_height() / float(a.over.vframes) + 5.0, a.over.position.y - 6.0)
		a.node.position = a.over.position + Vector2(0, -high + sin(_time * 4.0) * 1.5)


static func _talks(item: Dictionary) -> bool:
	return item.kind in ["fregues", "conversa"] or (item.kind == "pessoa" and item.has("talk"))


func _add_sign(item: Dictionary, sprite: Node2D) -> void:
	if not _talks(item) and item.kind != "porta":
		return
	var sign := QuestSign.new()
	_stage.add_child(sign)
	_signs.append({"sign": sign, "item": item, "over": sprite})


## Exclamação ou interrogação em quem tem missão, e na porta do cômodo da pessoa.
func _draw_signs() -> void:
	_faces_wait -= get_process_delta_time()
	if _faces_wait <= 0.0:
		_faces_wait = 0.25
		_faces = MapMarkers.faces(_pid)
	for s: Dictionary in _signs:
		var kind: String = behind(s.item.to, _faces) if s.item.kind == "porta" else _faces.get(s.item.npc, "")
		var pointed: bool = _arrows.any(func(a: Dictionary) -> bool: return a.over == s.over and a.node.visible)
		if kind == "" or child != null or pointed or _is_gone(s):
			s.sign.hide()
			continue
		var high := 27.0
		if s.over is Sprite2D:
			high = minf(s.over.texture.get_height() / float(s.over.vframes) + 3.0, s.over.position.y - 12.0)
		s.sign.point(kind, s.over.position - Vector2(0, high), _time)


## O sinal de quem está atrás desta porta, ou "". A missão atual vem primeiro.
static func behind(to: String, faces: Dictionary) -> String:
	var found := ""
	for item: Dictionary in DataRegistry.get_def("rooms", to).items:
		var kind: String = faces.get(item.npc, "") if _talks(item) else ""
		if kind == MapMarkers.CURRENT:
			return kind
		if found == "":
			found = kind
	return found


func _body(pid: String) -> AnimatedSprite2D:
	var identity: Dictionary = ModuleRegistry.get_module("character").sheet(pid).identity
	var body := AnimatedSprite2D.new()
	body.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity), true)
	body.scale = Vector2.ONE * BODY_SCALE
	body.offset = PlayerView.OFFSET / BODY_SCALE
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
		who.sprite_frames = CharacterComposer.npc_frames(item.npc)
		who.offset = PlayerView.OFFSET
		who.position = at
		if item.has("bed"):  # deitado, por cima do lençol
			who.position = Vector2(item.bed[0], item.bed[1])
			who.offset = Vector2(item.pose[0], item.pose[1])
			var head := AtlasTexture.new()
			head.atlas = CharacterComposer.npc_sheet(item.npc)
			head.region = Rect2(0, 0, 16, 10)  # a coberta esconde o resto
			who.sprite_frames.add_animation("deitado")
			who.sprite_frames.add_frame("deitado", head)
		else:
			who.scale = Vector2.ONE * BODY_SCALE
			who.offset /= BODY_SCALE
		_stage.add_child(who)
		who.play("deitado" if item.has("bed") else "idle_down")
		return who
	if item.kind == "vendedor":
		var keeper := AnimatedSprite2D.new()
		keeper.sprite_frames = CharacterComposer.npc_frames(item.seller)
		keeper.offset = PlayerView.OFFSET - Vector2(0, item.get("raise", 0))  # o degrau atrás do balcão
		keeper.scale = Vector2.ONE * BODY_SCALE
		keeper.offset /= BODY_SCALE
		keeper.position = at
		_stage.add_child(keeper)
		keeper.play("idle_down")
		return keeper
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
	match item.kind:
		"vitrine":
			var i := 0
			for game in DataRegistry.list_defs("arcade_games"):
				_cup_on(s, _arcade.medal(_pid, game.id), Vector2(-56 + i * 16, -20))
				i += 1
		"relogio":
			var hands := Node2D.new()
			hands.position = Vector2(0, s.offset.y)
			hands.draw.connect(_draw_hands.bind(hands))
			s.add_child(hands)
			_moving.append({"node": hands, "anim": "relogio"})
		"porta" when s.hframes == 2:  # grade fechada ou aberta
			s.frame = 1 if _bell.is_open(_pid, item.to) else 0
	if item.has("shows"):
		var t: Dictionary = ModuleRegistry.get_module("homes").shown_trophy(_pid)
		if not t.is_empty():
			_cup_on(s, t.cup, Vector2(0, -s.texture.get_height() - 7))
	if item.has("pet"):
		_show_pet(item, at)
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
	body.position = _patrons.who[item.npc].at
	_stage.add_child(body)
	var thought := Sprite2D.new()
	thought.name = "Pensamento"
	thought.texture = load(Patrons.ART + "pensamentos.png")
	thought.hframes = 6
	thought.vframes = Patrons.THOUGHTS.size()
	thought.position = Vector2(8, -23)
	thought.z_index = 3  # à frente da sombra da madrugada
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
	var lift := float(item.get("lift", 0))  # peça alta: ordena por uma linha acima da base
	s.offset = Vector2(0, lift - s.texture.get_height() / float(s.vframes) / 2.0)
	s.position = at - Vector2(0, lift)
	s.flip_h = item.get("flip", false)
	_stage.add_child(s)
	if item.has("glow"):
		_moving.append({"node": s, "anim": "missao", "level": mission_level(item.glow)})
	if item.has("anim"):
		_moving.append({"node": s, "anim": item.anim, "home": s.offset})
		if item.anim in ["borbulha", "peixes"]:
			for i in 4:
				var bubble := ColorRect.new()
				bubble.size = Vector2.ONE * (1 + i % 2)
				bubble.color = Color("d8fff4", 0.8)
				bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
				s.add_child(bubble)
	return s


## Peças sem uso. As do piso e da parede ficam atrás de quem anda.
func _furnish(d: Dictionary) -> void:
	var s := _sprite(d)
	match d.get("on", "movel"):
		"piso":
			s.offset.y += s.position.y
			s.position.y = 0.0
		"parede":  # at é o meio da peça
			s.offset.y = s.position.y
			s.position.y = 0.0
		"frente":
			s.z_index = 3
	for m in _moving:
		if m.node == s:
			m.home = s.offset


func _cup_on(owner_node: Node2D, medal: int, at: Vector2) -> void:
	var cup := Sprite2D.new()
	cup.texture = load("res://assets/arcade/trofeus.png")
	cup.hframes = 4
	cup.frame = medal
	cup.position = at
	owner_node.add_child(cup)


## O pet que já é do jogador e não saiu com ele descansa na cama dele.
func _show_pet(item: Dictionary, at: Vector2) -> void:
	var pets := ModuleRegistry.get_module("pets")
	if pets.owned(_pid).has(item.pet) and pets.walking(_pid) != item.pet:
		var view := PetView.create(item.pet, pets.entry(_pid, item.pet), _stage)
		var spot: Array = item.get("pet_at", [0, -10])
		view.position = at + Vector2(0, 1)
		view.offset += Vector2(spot[0], spot[1])
		_moving.append({"node": view, "anim": "pet", "home": view.offset, "walk": float(item.get("pet_walk", 0))})


## 0: missão por começar; 1: aceita; 2: concluída.
func mission_level(quest: String) -> int:
	var quests := ModuleRegistry.get_module("quests")
	return 2 if quests.is_done(_pid, quest) else (0 if quests.current_step(_pid, quest).is_empty() else 1)


## Hora do aparelho, com o ponteiro dos segundos aos saltos.
func _draw_hands(hands: Node2D) -> void:
	var now := Time.get_time_dict_from_system()
	for part: Array in [[(now.hour % 12 + now.minute / 60.0) / 12.0, 5.0, Color("231a30")], [now.minute / 60.0, 8.0, Color("231a30")],
			[now.second / 60.0, 8.0, Color("d8433f")]]:
		hands.draw_line(Vector2.ZERO, Vector2.UP.rotated(part[0] * TAU) * part[1], part[2], 1.0)


## Morador da sala: respira, passeia quando ninguém está perto, vira para quem
## chega e gesticula enquanto fala.
func _act(p: Dictionary) -> void:
	var who: AnimatedSprite2D = p.sprite
	if p.item.has("bed"):
		return
	who.offset.y = PlayerView.OFFSET.y - (1.0 if int(_time * 3.0 + p.item.at[0]) % 4 == 0 else 0.0)
	var way := "down"
	if CharacterComposer.NPC_FRONTAL:
		way = "left" if String(who.animation).ends_with("_left") else "right"
	var step := "idle_"
	var home := Vector2(p.item.at[0], p.item.at[1])
	if child is TalkPanel and child.npc == p.item.npc:
		way = CharacterComposer.npc_facing(me - who.position, way)
		step = "gesto_" if who.sprite_frames.has_animation("gesto_" + way) else "idle_"
	elif me.distance_to(who.position) < 34.0:
		way = CharacterComposer.npc_facing(me - who.position, way)
	elif p.item.has("stroll"):
		# Anda até uma ponta, para, volta e para de novo. Continua de onde parou.
		var goal: float = p.item.stroll[int(_time / STROLL_S + home.x) % 2]
		if absf(goal - who.position.x) > 1.0:
			way = "right" if goal > who.position.x else "left"
			step = "walk_"
			who.position.x = move_toward(who.position.x, goal, 14.0 * get_process_delta_time())
	if who.animation != step + way:
		who.play(step + way)


func _animate() -> void:
	for m in _moving:
		var node: Node2D = m.node
		match m.anim:
			"pulso":
				node.self_modulate = Color.WHITE * (1.0 + 0.18 * sin(_time * 2.4))
				node.self_modulate.a = 1.0
			"tear":
				node.offset.x = m.home.x + (1.0 if int(_time * 3.0) % 6 == 0 else 0.0)
			"balanco":
				node.rotation = sin(_time * 1.3) * 0.05
			"quadros":
				node.frame = int(_time * 6.0) % node.hframes
			"borbulha", "peixes":
				for i in node.get_child_count():
					var rise := fposmod(_time * (7.0 + i) + i * 9.0, 13.0)
					node.get_child(i).position = Vector2(-2 + i * 2, -18 - rise) if m.anim == "borbulha" else Vector2(-13 + i * 9, -11 - rise)
			"relogio":
				node.queue_redraw()
			"missao":
				var light: float = [0.55, 0.8 + 0.2 * sin(_time * 3.0), 1.15 + 0.1 * sin(_time * 1.5)][m.level]
				node.self_modulate = Color(light, light, light)
			"pet":
				_animate_pet(node, m)
	for i in _lights.size():  # chama e lampião tremem um pouco
		_lights[i].modulate.a = 0.22 + 0.04 * sin(_time * 5.0 + i * 2.0) + 0.02 * sin(_time * 13.0 + i)


## Parado, dorme. Com caminho, vai e volta e descansa nas pontas; a ponte cede
## um pouco no meio.
func _animate_pet(view: PetView, m: Dictionary) -> void:
	if m.walk <= 0.0:
		view.pose(5, _time)
		return
	var part := fposmod(_time / 6.0, 2.0)
	var way := clampf((part if part < 1.0 else 2.0 - part) * 1.4 - 0.2, 0.0, 1.0)
	view.flip_h = part >= 1.0
	view.offset = m.home + Vector2(m.walk * way, 7.0 * (1.0 - pow(way * 2.0 - 1.0, 2.0)))
	view.pose(1 if way > 0.0 and way < 1.0 else 0, _time)


func _show_decor() -> void:
	for prize: Dictionary in _arcade.decor(_pid):
		var at: Array = room.get("decor_at", {}).get(prize.id, prize.at)
		var s := Sprite2D.new()
		s.texture = load("res://assets/arcade/decor_%s.png" % prize.id)
		s.position = Vector2(at[0], at[1])
		if prize.on == "chao":
			s.offset = Vector2(0, -s.texture.get_height() / 2.0)
			var wide := s.texture.get_width() + 10.0
			_prizes.append(Rect2(s.position - Vector2(wide / 2.0, 6), Vector2(wide, 6)))
		else:
			s.z_index = 0
			s.offset = Vector2(0, s.position.y)
			s.position.y = 0.0  # na parede ou no chão, sempre atrás de quem anda
		_stage.add_child(s)


# --- Andar e usar


func _process(delta: float) -> void:
	if not ModuleRegistry.get_module("character").has_character(_pid):
		return  # a conexão caiu e a ficha já saiu: a tela fica parada até a volta ao salão
	_time += delta
	for p in _pieces:
		if p.item.kind == "maquina":
			p.sprite.frame = int(p.item.frame) + (8 if int(_time * 2.5 + int(p.item.frame) * 0.4) % 2 else 0)
			p.sprite.get_node("Trofeu").frame = _arcade.medal(_pid, p.item.game)
		elif p.item.kind == "pessoa":
			_act(p)
		elif p.item.kind == "fregues":
			_act_patron(p, delta)
	_animate()
	_glow_plates()
	_draw_arrows()
	_draw_signs()
	_draw_balloon()
	_share(delta)
	_draw_guests(delta)
	_controls.show_controls(child == null)
	if child != null:
		_aim.hide()
		_hint.hide()  # não aparece por trás da caixa de conversa
		return
	if _known != _progress():
		_renew()
	_walk(delta)
	_told = maxf(0.0, _told - delta)
	_quiet = maxf(0.0, _quiet - delta)
	var near := near_piece()
	var verb := "Levantar" if lying else ("Usar" if near.is_empty() else verb_of(near.item))
	_controls.offer(lying or not near.is_empty(), verb)
	if near.is_empty() or lying:
		_aim.hide()
	else:
		var high := 22.0
		if near.sprite is Sprite2D:
			high = near.sprite.texture.get_height() / float(near.sprite.vframes) + 3.0
		var over := _at(near)
		_aim.point(TargetMark.kind_for(verb), Vector2(over.x, maxf(over.y - high, 12.0)), _time)
	_speech.visible = _told > 0.0
	_hint.text = "" if near.is_empty() else ("%s: " % Shortcuts.label("interact") if Shortcuts.visible() else "") + hint_of(verb, name_of(near.item))
	_hint.visible = _told <= 0.0 and _hint.text != ""
	_hint.size = Vector2.ZERO  # encolhe até o texto novo
	if _quiet <= 0.0 and not Transitions.busy and Input.is_action_just_pressed("interact"):
		if lying:
			lying = false
		elif not near.is_empty():
			use(near)
	_draw()


func _walk(delta: float) -> void:
	var before := me
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = _controls.stick.direction
	if dir != Vector2.ZERO:
		_goal = Vector2.INF
		_tapped = {}
	elif _goal != Vector2.INF:
		while not _route.is_empty() and (me.distance_to(_route[0]) <= 2.0 or (_route.size() > 1 and _is_clear(me, _route[1]))):
			_route.pop_front()
		var next := _goal if _route.is_empty() else _route[0]
		dir = me.direction_to(next) if me.distance_to(_goal) > 2.0 else Vector2.ZERO
		if dir == Vector2.ZERO:
			_goal = Vector2.INF
			if not _tapped.is_empty():
				var piece := _tapped
				_tapped = {}
				use(piece)
	if dir != Vector2.ZERO:
		lying = false
		_facing = CharacterSpriteBuilder.walk_direction(dir, _facing)
		me = _step(me, dir * WALK * delta)
		_stuck = 0.0 if me.distance_to(before) > WALK * delta * 0.3 else _stuck + delta
		if _goal != Vector2.INF and _stuck > STUCK_S:  # um móvel no caminho
			_goal = me
			_route.clear()
	var traveled := before.distance_to(me)
	var step := "walk_" if traveled > 0.01 else "idle_"
	if _player.animation != step + _facing:
		_player.play(step + _facing)
	if step == "walk_":
		_stride_phase = CharacterSpriteBuilder.stride(_stride_phase, traveled, false)
		CharacterSpriteBuilder.plant_step(_player, _stride_phase)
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


## Um passo a partir de `from`. Contra um móvel, desliza ao lado dele; o que não
## dá para contornar segura o passo.
func _step(from: Vector2, motion: Vector2) -> Vector2:
	for way: Vector2 in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		var to := _inside(from + way)
		if to != from and to.distance_to(from) <= motion.length() * 1.5 and not _meets(from, to):
			return to
	# Quem já estava dentro de alguma coisa sai pelo lado mais perto.
	return from if _scenery.is_free(place_id, from) else _inside(from)


## Tem gente ou um prêmio no caminho? Só segura quem chega mais perto: quem já está
## encostado sempre consegue sair.
func _meets(from: Vector2, to: Vector2) -> bool:
	return _bodies().any(func(b: Rect2) -> bool:
		return b.has_point(to) and to.distance_to(b.get_center()) < from.distance_to(b.get_center()))


func _bodies() -> Array[Rect2]:
	var all := _prizes.duplicate()
	for p in _pieces:
		if p.item.kind in ["pessoa", "vendedor", "fregues", "conversa"] and not p.item.has("bed") and not _is_gone(p):
			all.append(Rect2(p.sprite.position - PERSON, PERSON * 2.0))
	return all


func _is_open(point: Vector2, bodies: Array[Rect2]) -> bool:
	return _scenery.is_free(place_id, point) and not bodies.any(func(b: Rect2) -> bool: return b.has_point(point))


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var bodies := _bodies()
	for i in ceili(from.distance_to(to) / 2.0) + 1:
		if not _is_open(from.move_toward(to, i * 2.0), bodies):
			return false
	return true


## Caminho até onde se tocou, em volta dos móveis e das pessoas.
func _find_route(to: Vector2) -> Array[Vector2]:
	var path: Array[Vector2] = []
	if _is_clear(me, to):
		return path
	var bodies := _bodies()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 304 / GRID + 1, 140 / GRID + 1)
	grid.cell_size = Vector2.ONE * GRID
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var marks: Array[Vector2] = [me, to]
	var ends: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
	var gaps: Array[float] = [INF, INF]
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var point := Vector2(x, y) * GRID
			if not _is_open(point, bodies):
				grid.set_point_solid(Vector2i(x, y))
				continue
			for i in 2:
				if point.distance_to(marks[i]) < gaps[i]:
					gaps[i] = point.distance_to(marks[i])
					ends[i] = Vector2i(x, y)
	path.assign(grid.get_point_path(ends[0], ends[1], true))
	return path


# --- Os dois no mesmo cômodo


## Conta aos outros onde estou, só quando algo muda.
func _share(delta: float) -> void:
	_share_wait -= delta
	if _share_wait > 0.0:
		return
	# Dois na mesma cama: fica quem o anfitrião aceitou primeiro.
	if lying and _shared.get("lying", false) and not _scenery.inside.get(_pid, {}).get("lying", true) \
			and _scenery.guests(_pid, place_id).any(func(pid: String) -> bool: return _scenery.inside[pid].lying):
		lying = false
		say("Já tem gente nesta cama.")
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
	body.scale = Vector2.ONE * (1.0 if in_bed else BODY_SCALE)
	body.offset = PlayerView.OFFSET / body.scale.y
	if in_bed:
		var bed := _bed()
		var pose: Array = bed.get("pose", [0, -25])
		body.position = Vector2(bed.at[0], bed.at[1]) + Vector2(0, 1)
		body.play("idle_down")
		body.offset = Vector2(pose[0], pose[1])


func _bed() -> Dictionary:
	for p in _pieces:
		if p.item.kind == "cama":
			return p.item
	return {"at": [me.x, me.y]}


func near_piece() -> Dictionary:
	var best := {}
	var reach := REACH
	for p in _pieces:
		if p.item.kind == "movel" or _is_gone(p):
			continue
		var distance := me.distance_to(_inside(_at(p)))
		if distance <= reach:
			best = p
			reach = distance
	return best


## Freguês que já foi para casa: não dá para falar nem tocar.
func _is_gone(p: Dictionary) -> bool:
	return p.item.kind == "fregues" and _patrons.who[p.item.npc].gone


## Onde a peça está. Freguês passeia.
func _at(p: Dictionary) -> Vector2:
	return p.sprite.position if p.item.kind == "fregues" else Vector2(p.item.at[0], p.item.at[1])


## O que o botão faz com a peça.
static func verb_of(item: Dictionary) -> String:
	return {"pessoa": "Conversar", "fregues": "Conversar", "conversa": "Conversar", "vendedor": "Conversar", "porta": "Abrir",
		"trancada": "Abrir", "bebida": "Abrir", "gaveta": "Abrir", "saida": "Sair", "cama": "Deitar", "maquina": "Jogar", "nota": "Ler", "livro": "Ler",
		"olhar": "Examinar", "recordes": "Ver", "trofeus": "Ver", "vitrine": "Ver"}.get(item.kind, "Usar")


## Dica do que está perto. O nome que já diz a ação ("Sair para a rua") vai sozinho.
static func hint_of(verb: String, name: String) -> String:
	return name if name.get_slice(" ", 0) in ACTIONS else "%s: %s" % [verb, name]


static func name_of(item: Dictionary) -> String:
	return DataRegistry.get_def("arcade_games", item.game).name if item.kind == "maquina" else item.label


func _unhandled_input(event: InputEvent) -> void:
	if Settings.value("tap_walk"):
		_tap(event)


## Para quem liga em Configurações: tocar numa peça leva até ela e usa; tocar no
## chão só anda.
func _tap(event: InputEvent) -> void:
	if child != null or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var point: Vector2 = (event.position - _page.position - CORNER) / ZOOM
	_goal = _inside(point)
	_tapped = {}
	for p in _pieces:
		if p.item.kind == "movel" or _is_gone(p):
			continue
		var at := _at(p)
		var half := Vector2(17, 44)
		if p.sprite is Sprite2D:
			half = half.max(Vector2(p.sprite.texture.get_width() / float(p.sprite.hframes) / 2.0, p.sprite.texture.get_height() / float(p.sprite.vframes)))
		if Rect2(at - half, Vector2(half.x * 2.0, half.y + 4.0)).has_point(point):
			_tapped = p
			_goal = _inside(at + Vector2(0, PERSON.y + 2.0 if p.sprite is AnimatedSprite2D else 2.0))
	_route = _find_route(_goal)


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
		"fregues", "conversa":
			_talk(piece)
		"musica":
			say("A máquina engoliu a ficha. Agora: %s." % BarMusic.skip())
		"cama":
			if _scenery.guests(_pid, place_id).any(func(pid: String) -> bool: return _scenery.inside[pid].lying):
				say("Já tem gente nesta cama.")
				return
			lying = true
			say(item.get("rest", "Colchão de palha, travesseiro de verdade. Ande para levantar."))
		"porta":
			if _bell.is_open(_pid, item.to):
				go(item.to, item.arrive)
			else:
				say(item.locked)
		"pessoa" when item.has("prologue"):
			_talk_opening(piece)
		"pessoa" when item.has("talk"):
			_talk(piece)
		"placa_runica":
			_touch(int(item.plate))
		"altar":
			_use_altar(piece)
		"sino":
			_sound.stream = BellOmen.SOUND
			_sound.play()
			_next_line(piece)
		"servico":
			var panel := RoomServices.open(item.service, self)
			if panel != null:
				_open(panel)
		"nota":
			_read_note(piece)
		"bebida":
			_find_drink(piece)
		"emblema":
			say(item.lines[mission_level(item.glow)])
		"vitrine":
			_open(ArcadeBoard.create("Recordes"))
		"relogio":
			var now := Time.get_time_dict_from_system()
			say("São %02d:%02d. O ônibus sai quando a turma estiver pronta." % [now.hour, now.minute])
		"gaveta":
			piece.sprite.frame = 1
			_search(piece)
		_:
			_next_line(piece)


func _touch(plate: int) -> void:
	GameSession.request("bell.touch", {"plate": plate}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		if not r.ok:
			if r.error == "busy":
				say("Outra pessoa está no meio da ordem. Espere a vez dela.")
			return
		if r.changes.result in ["erro", "abriu"]:
			_checkpoint()
		if r.changes.result == "erro":
			say("A água some e a ordem recomeça." + (" Irmão Bento, no arquivo, tem uma dica." if r.changes.hint else "")))


## O altar da nave: sem a missão no ponto certo, só responde com uma fala.
func _use_altar(piece: Dictionary) -> void:
	if _bell.found(_pid, _bell.RESTORED):
		say(piece.item.restored)
	elif _bell.wanted(_pid) != piece.item.mark:
		_next_line(piece)
	else:
		GameSession.request("bell.restore", {}, func(r: Dictionary) -> void:
			if not is_inside_tree() or not r.ok:
				return
			_checkpoint()
			_sound.stream = BellOmen.SOUND
			_sound.play()
			say("Você amarra a corda e o sino toca. Agora você é Guardião do Sino, com título e estola azul. Dá para guardar a estola em qualquer provador ou espelho."))


## O que a placa respondeu, para todos que estão na cripta.
func _tell_plate(now: Dictionary) -> void:
	match now.result:
		"certo":
			say("A água responde. Sinal %d de %d." % [now.step, _bell.sequence().size()])
		"recomeco":
			say("A flor apaga tudo. A ordem começa do zero.")
		"erro" when now.by != _pid:  # quem errou já ouviu
			say("A água some. A ordem começa de novo.")
		"abriu" when _bell.found(_pid, _bell.PULSES):
			say("Três arcos acendem na parede, com o sino no meio. É o Mago que usa o sino para chamar os macacos.")
		"abriu":
			say("A cripta inteira acende. Para valer para você também, veja antes a água da lagoa piscar.")


## Alguém pisou numa placa: ela acende e soa para todos que estão na cripta.
func _glow_plates() -> void:
	var now: Dictionary = _bell.plate
	if int(now.n) != _plate_seen:
		if _plate_seen >= 0 and int(now.n) > 0:
			_plate_left = 1.8 if now.result == "abriu" else 0.7
			_tell_plate(now)
			_sound.stream = PulsePanel.SOUNDS[1 if int(now.plate) == 1 else 0]
			_sound.play()
		_plate_seen = int(now.n)
	_plate_left = maxf(0.0, _plate_left - get_process_delta_time())
	for p in _pieces:
		if p.item.kind == "placa_runica":
			p.sprite.frame = int(p.item.plate) + (3 if _plate_left > 0.0 and (now.result == "abriu" or int(now.plate) == int(p.item.plate)) else 0)


# --- Os fregueses do salão


## Mostra o que o host decidiu para este freguês.
func _act_patron(p: Dictionary, delta: float) -> void:
	var body: AnimatedSprite2D = p.sprite
	var w: Dictionary = _patrons.who[p.item.npc]
	body.visible = not w.gone
	if w.gone:
		body.position = w.at
		return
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
			var head: Vector2 = CORNER + (p.sprite.position + Vector2(0, -18)) * ZOOM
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


## Acordar aqui, no fim da abertura. Na primeira vez a Tia Branca já está falando.
func wake_up(first: bool) -> void:
	lying = true
	say("Você está na cama. Ande para levantar.")
	_draw()
	if first:
		_speak(PrologueModule.def("tia_branca").first)


## As perguntas à Tia Branca durante a abertura. Ela não sabe quem achou ninguém.
func _talk_opening(_piece: Dictionary) -> void:
	_speak("Pergunta o que quiser, meu bem.")


func _speak(text: String) -> void:
	var talk := PrologueModule.def("tia_branca")
	var options: Array = talk.asks.map(func(a: Dictionary) -> String: return a.ask) + [talk.bye]
	var panel := StoryTalk.create([{"name": "Tia Branca", "face": StoryTalk.first_frame(CharacterComposer.npc_sheet("dona_zefinha")), "text": text}], options)
	_open(panel, true, 76.0)  # ela e a cama ficam à vista
	panel.closed.connect(func() -> void:
		if panel.answer >= 0 and panel.answer < talk.asks.size():
			_speak(talk.asks[panel.answer].text))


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


## Barril ou caixote com bebida. Vazio, responde com a fala dele.
func _find_drink(piece: Dictionary) -> void:
	_share_wait = 0.0
	_share(0.0)  # o host confere a distância
	GameSession.request("alchemy.search", {"id": piece.item.id}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		if r.ok:
			_checkpoint()
			var drink := Seals.def(r.changes.item)
			say("+%d %s. %s." % [r.changes.amount, drink.name, BoraPanel.short_effect(drink)])
		elif r.error == "full":
			say("Sua bolsa não cabe mais disso.")
		else:
			_next_line(piece))


## Pista anotada: a primeira leitura vai para o mapa de papel.
func _read_note(piece: Dictionary) -> void:
	var note := DataRegistry.get_def("notes", piece.item.note)
	var kin: Dictionary = piece.item.get("family", {})
	var own := str(kin.get(ModuleRegistry.get_module("character").lineage(_pid).get("id", ""), ""))
	if ModuleRegistry.get_module("homes").knows(_pid, note.id) and piece.says % 2 == 1:
		_next_line(piece)
		return
	piece.says += 1
	GameSession.request("homes.note", {"id": note.id}, func(r: Dictionary) -> void:
		if is_inside_tree() and r.ok:
			if r.changes.fresh:
				_checkpoint()
			say((note.text if own == "" else own) + (" (Anotado no mapa do cartógrafo.)" if r.changes.fresh else "")))


func cheer_pet() -> void:
	if _pet != null:
		var t := create_tween()
		for i in 2:
			t.tween_property(_pet, "offset:y", _pet.offset.y - 6.0, 0.12)
			t.tween_property(_pet, "offset:y", _pet.offset.y, 0.12)


## Escolheu o destino no guichê: a tela da sala fecha e a cena cuida da viagem.
func travel(stop: String) -> void:
	if child != null:
		child.close()
	boarded.emit(stop)
	leave()


func _next_line(piece: Dictionary) -> void:
	var lines: Array = piece.item.rain_lines if piece.item.has("rain_lines") and _patrons.is_raining() else piece.item.lines
	say(lines[piece.says % lines.size()])
	piece.says += 1


func say(text: String) -> void:
	_speech.text = text
	_told = TALK_S


## Com `over`, a sala continua à vista por trás, sobe `lift` e não é refeita na volta.
func _open(panel: PagePanel, over := false, lift := 0.0) -> void:
	child = panel
	_page.visible = over  # as luzes da sala não vazam por baixo do balcão
	if over:
		_page.position.y -= lift
	_music.stream_paused = panel is ArcadeGamePanel
	panel.closed.connect(func() -> void:
		child = null
		_quiet = 0.2
		_music.stream_paused = false
		_page.show()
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
	elif _told > 0.0:
		_told = 0.0
	else:
		leave()
