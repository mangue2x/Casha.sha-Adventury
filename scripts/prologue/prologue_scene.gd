class_name PrologueScene
extends Control
## Módulo 09 — a abertura no mundo real: quarto, sala, rua, Uber, estacionamento,
## roda e a noite no Bora Bora. O que fica guardado está em PrologueModule; os
## lugares e as falas, em data/prologue.json. A briga acontece em village_scene.gd,
## com o combate do jogo.

const ZOOM := 2.0
const SCREEN := Vector2(640, 360)
const WALK := 78.0
const REACH := 20.0
const FADE_S := 0.3
const TALK_S := 4.5
const PERSON := Vector2(8, 5)
const CAR_FROM := Vector2(420, 147)
const CAR_TO := Vector2(158, 147)
const CAR_S := 1.7
const CAR_DOOR := Vector2(158, 114)
const CAR_REACH := 26.0
const PARKED := Vector2(52, 158)     # no meio-fio: a vaga é menor que o carro
const CIRCLE := Vector2(236, 116)     # meio da roda, vista do estacionamento
const CIRCLE_REACH := 62.0
const BAR_DOOR := Vector2(160, 94)
const DIZZY_S := 0.8      # a vista roda antes de escurecer
const FAINT_S := 1.6      # escurecendo devagar
const DARK_S := 1.0
const LAST_DARK_S := 2.2
const WAKE_S := 0.9
const PEOPLE := 2         # pessoas diferentes com quem falar até o próximo apagão
const BESIDE_POOL := Vector2(226, 112)
const MUSIC := "coracao_parcelado"
const SPOTS: Array[Vector2] = [Vector2(0, 13), Vector2(-15, 2), Vector2(15, 2), Vector2(0, -11), Vector2(-14, 9), Vector2(14, 9)]

var place := ""
var me := Vector2.ZERO
var child: PagePanel = null     # conversa, celular, quadro ou roupas por cima
var ride: UberRide = null
var circle: BrawlCircle = null
var pool: PoolTable = null
var toast: BarToast = null
var menu: GameMenu = null
var pieces: Array[Dictionary] = []  # {item, node}
var friends: Array[FriendBody] = []
var car: Sprite2D = null
## Uma passagem em curso: ninguém anda, usa nem conta outro apagão.
var cutting := false

var _pid: String = GameSession.local_player_id
var _story: GameModule = ModuleRegistry.get_module("prologue")
var _page := Control.new()
var _stage := Node2D.new()
var _player: AnimatedSprite2D
var _controls := WalkControls.new()
var _aim: TargetMark
var _alert: Sprite2D
var _hint: Label
var _speech: Label
var _goal_label: Label
var _veil := ColorRect.new()
var _sway := ColorRect.new()    # a vista de quem bebeu
var _duck := AudioStreamPlayer.new()
var _buzz := AudioStreamPlayer.new()
var _night := AudioStreamPlayer.new()
var _touch := TouchSounds.new()
var _area := {}
var _facing := "down"
var _time := 0.0
var _told := 0.0
var _quiet := 0.2
var _says := {}
var _after_says := {}
var _car_time := -1.0
var _walkers: Array[FriendBody] = []   # quem veio no carro
var _entering := false
var _leaving := false
var _met: Array[String] = []    # com quem já falou desde o último apagão


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color("0b0812")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.size = SCREEN
	_page.clip_contents = true
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	resized.connect(_center)
	_center()
	add_child(_controls)
	_hint = SpeechBox.dress(MenuKit.text("", Rect2(16, 326, 0, 0), self, 16))
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_speech = SpeechBox.dress(MenuKit.text("", Rect2(16, 316, 608, 40), self, 16))
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_label = SpeechBox.dress(MenuKit.text("", Rect2(8, 8, 0, 0), self, 8))
	_goal_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var pause := MenuKit.button("Menu", Rect2(0, 6, 62, 28), open_menu, self)
	pause.focus_mode = Control.FOCUS_NONE
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 6)
	pause.name = "Menu"
	for l: Label in [_hint, _speech, _goal_label]:
		l.hide()
	_sway.material = ShaderMaterial.new()
	_sway.material.shader = load("res://assets/shaders/tontura.gdshader")
	_sway.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sway.z_index = 19
	_sway.hide()
	add_child(_sway)
	_sway.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color("0b0812")
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.z_index = 20
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_duck.stream = load("res://assets/audio/abertura/quack.wav")
	_buzz.stream = load("res://assets/audio/abertura/celular.wav")
	var crickets: AudioStreamOggVorbis = load("res://assets/audio/ambiente/grilos.ogg")
	crickets.loop = true
	_night.stream = crickets
	_night.volume_db = -14.0
	for sound: AudioStreamPlayer in [_duck, _buzz, _night]:
		sound.bus = "Ambiente"
		add_child(sound)
	add_child(_touch)
	if not Transitions.staging:
		begin()


func _center() -> void:
	_page.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


## Volta ao ponto guardado.
func begin() -> void:
	match _story.step(_pid):
		"rua":
			go("rua")
			_car_time = 0.0
		"roda":
			_park()
		"bar" when _story.walk_in:
			_story.walk_in = false
			_enter_bar()
		"bar":
			_resume_bar()
		_:
			go("quarto")


# --- Lugares


func go(id: String, arrive: Array = []) -> void:
	place = id
	_area = PrologueModule.def("lugar_" + id)
	var at: Array = arrive if arrive.size() == 2 else _area.start
	me = Vector2(at[0], at[1])
	_told = 0.0
	_car_time = -1.0
	car = null
	for node in _page.get_children():
		_page.remove_child(node)
		node.queue_free()
	pieces.clear()
	friends.clear()
	_walkers.clear()
	_met.clear()
	toast = null
	var ground := Sprite2D.new()
	ground.texture = load(_area.art)
	ground.centered = false
	ground.scale = Vector2.ONE * ZOOM
	_page.add_child(ground)
	var outside: bool = _area.get("outside", false)
	_page.clip_contents = not outside
	for side: float in [-SCREEN.x, SCREEN.x] if outside else []:  # telas largas: a rua continua
		var more: Sprite2D = ground.duplicate()
		more.flip_h = true
		more.position.x = side
		_page.add_child(more)
	_stage = Node2D.new()
	_stage.scale = Vector2.ONE * ZOOM
	_stage.y_sort_enabled = true
	_page.add_child(_stage)
	_alert = null
	for item: Dictionary in _area.pieces:
		if item.kind == "slovan" and _blackouts() > 0:
			continue  # já bebeu
		var node: Sprite2D = null
		if item.art != "":
			node = Sprite2D.new()
			node.texture = load(item.art)
			node.position = Vector2(item.at[0], item.at[1])
			_stage.add_child(node)
		pieces.append({"item": item, "node": node})
		if item.kind == "slovan" or (item.kind == "celular" and not _story.state(_pid).has("reply")):
			_add_alert(Vector2(item.at[0], item.at[1] - 15))
	for f: Array in _area.get("friends", []):
		friends.append(FriendBody.create(f[0], Vector2(f[1], f[2]), _stage))
	_player = AnimatedSprite2D.new()
	_player.offset = PlayerView.OFFSET
	_stage.add_child(_player)
	dress()
	_aim = TargetMark.new()
	_aim.z_index = 5
	_aim.hide()
	_stage.add_child(_aim)
	_play_music()
	_draw_player(false)


## A roupa de agora, do guarda-roupa.
func dress() -> void:
	_player.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(_sheet().identity), true)
	_player.play("idle_" + _facing)


func _add_alert(at: Vector2) -> void:
	_alert = Sprite2D.new()
	_alert.texture = load("res://assets/abertura/alerta_vibrando.png")
	_alert.hframes = 4
	_alert.position = at
	_alert.z_index = 4
	_stage.add_child(_alert)


## Em casa e na rua, só a noite. No bar, a música do salão, abafada do lado de fora.
func _play_music() -> void:
	var inside := place == "bar"
	if inside or place == "estacionamento":
		MusicManager.claim(self, MUSIC, 1.0 if inside else 0.4)
	else:
		MusicManager.claim(self)
	if _night.playing == inside:
		_night.playing = not inside


## Escurece, troca e clareia. Uma passagem por vez.
func _cut(change: Callable, dark := 0.05, after := Callable()) -> void:
	if cutting:
		return
	cutting = true
	_aim.hide()
	var t := create_tween()
	t.tween_property(_veil, "modulate:a", 1.0, FADE_S)
	t.tween_interval(dark)
	t.tween_callback(change)
	t.tween_property(_veil, "modulate:a", 0.0, FADE_S)
	t.tween_callback(func() -> void:
		cutting = false
		_quiet = 0.2
		if after.is_valid():
			after.call())


# --- A cada quadro


func _process(delta: float) -> void:
	_time += delta
	if place == "" or not _character().has_character(_pid):
		return
	if _alert != null:
		_alert.frame = int(_time * 8.0) % 4
	if place == "quarto" and _alert != null and child == null and menu == null and not Transitions.busy and not _buzz.playing and fmod(_time, 2.4) < delta:
		_buzz.play()
	_told = maxf(0.0, _told - delta)
	_quiet = maxf(0.0, _quiet - delta)
	var free := is_free()
	_controls.show_controls(free)
	($Menu as Button).visible = _can_pause()
	_draw_goal()
	if _sway.visible:
		_sway.material.set_shader_parameter("turn", _time)
		_sway.material.set_shader_parameter("extent", size)
	_speech.visible = free and _told > 0.0
	if menu != null:
		return
	_drive(delta)
	if toast == null:
		_live(delta)
	if _entering:
		_walk_in(delta)
	if not free:
		_hint.hide()
		_aim.hide()
		if not _entering:
			_draw_player(false)
		return
	_draw_player(_walk(delta))
	if place == "estacionamento" and me.distance_to(CIRCLE) < CIRCLE_REACH:
		_open_circle()
		return
	var near := near_target()
	var verb: String = "Usar" if near.is_empty() else near.verb
	_controls.offer(not near.is_empty(), verb)
	_hint.visible = _told <= 0.0 and not near.is_empty()
	if near.is_empty():
		_aim.hide()
		return
	_aim.point(TargetMark.kind_for(verb), near.mark, _time)
	_hint.text = ("%s: " % Shortcuts.label("interact") if Shortcuts.visible() else "") + RoomPanel.hint_of(verb, near.label)
	_hint.size = Vector2.ZERO
	if _quiet <= 0.0 and Input.is_action_just_pressed("interact"):
		use(near)


## A pessoa está no controle?
func is_free() -> bool:
	return child == null and ride == null and circle == null and pool == null and menu == null and not cutting \
		and not _entering and not _leaving and not Transitions.busy


func _can_pause() -> bool:
	return ride == null and circle == null and pool == null and child == null and not cutting and not _leaving and not Transitions.busy


func _walk(delta: float) -> bool:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = _controls.stick.direction
	if dir == Vector2.ZERO:
		return false
	_facing = CharacterSpriteBuilder.walk_direction(dir, _facing)
	me = slide(me, dir * WALK * delta)
	return true


## Um passo; contra um móvel ou uma pessoa, desliza ao lado.
func slide(from: Vector2, motion: Vector2) -> Vector2:
	for way: Vector2 in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if way != Vector2.ZERO and is_open(from + way, from):
			return from + way
	return from


## Dá para pisar aqui? Com `from`, quem já está encostado sempre consegue sair.
func is_open(at: Vector2, from := Vector2.INF) -> bool:
	var floor_rect := Rect2(_area.floor[0], _area.floor[1], _area.floor[2], _area.floor[3])
	if not floor_rect.has_point(at):
		return false
	var solids: Array = _area.solids.map(func(s: Array) -> Rect2: return Rect2(s[0], s[1], s[2], s[3]))
	for f in friends:
		solids.append(Rect2(f.position - PERSON, PERSON * 2.0))
	return not solids.any(func(r: Rect2) -> bool:
		return r.has_point(at) and (from == Vector2.INF or at.distance_to(r.get_center()) < from.distance_to(r.get_center())))


func _draw_player(moving: bool) -> void:
	_player.position = me.round()
	var anim := ("walk_" if moving else "idle_") + _facing
	if _player.animation != anim or not _player.is_playing():
		_player.play(anim)


## Os amigos olham para quem chega perto.
func _live(delta: float) -> void:
	for f in friends:
		if f in _walkers:
			continue
		f.facing = "down"
		if f.position.distance_to(me) < 30.0:
			f.look(me)
		f.pose("idle_" + f.facing)
	for i in _walkers.size():
		if _entering:
			break
		var spot := me + Vector2(-16 - 13 * i, 5 - 9 * i)
		if _walkers[i].goal == Vector2.INF and _walkers[i].position.distance_to(spot) > 16.0:
			_walkers[i].goal = spot
		if _walkers[i].goal != Vector2.INF:
			_walkers[i].goal = spot
		_walkers[i].walk(delta, WALK * 0.9)


func _draw_goal() -> void:
	var talk := PrologueModule.def("celular")
	_goal_label.visible = _story.state(_pid).has("reply") and ride == null and circle == null and pool == null and child == null and not cutting
	if not _goal_label.visible:
		return
	var objective: String = talk.objective
	if place == "bar":
		objective = PrologueModule.def("amigos").objectives[mini(_blackouts(), 1)]
	var text := "%s\n%s" % [talk.chapter, objective]
	if _goal_label.text != text:
		_goal_label.text = text
		_goal_label.size = Vector2.ZERO


# --- Usar


## O alvo ao alcance: {kind, label, verb, mark, item ou friend}, ou {}.
func near_target() -> Dictionary:
	var best := {}
	var reach := REACH
	for p in pieces:
		var item: Dictionary = p.item
		var distance := me.distance_to(Vector2(item.from[0], item.from[1]))
		if item.has("side"):
			distance = minf(distance, me.distance_to(Vector2(item.side[0], item.side[1])))
		if distance < reach:
			reach = distance
			best = {"kind": item.kind, "label": item.label, "verb": item.verb, "mark": Vector2(item.at[0], item.at[1] - 10), "item": item}
	for f in friends:
		if f in _walkers:
			continue
		var distance := me.distance_to(f.position) - 4.0
		if distance < reach:
			reach = distance
			best = {"kind": "amigo", "label": DataRegistry.get_def("friends", f.id).name, "verb": "Conversar",
				"mark": f.position + Vector2(0, -16), "friend": f.id}
	if car != null and _car_time >= CAR_S and me.distance_to(CAR_DOOR) < CAR_REACH:
		best = {"kind": "uber", "label": "Uber", "verb": "Entrar", "mark": CAR_TO + Vector2(0, -26)}
	return best


func use(target: Dictionary) -> void:
	if not is_free():
		return
	match target.kind:
		"celular":
			var phone := PhonePanel.new()
			phone.replied.connect(_on_replied)
			_open(phone)
		"patinho":
			_duck.play()  # a mesma instância recomeça do início
			_squeeze(target.item.id)
		"quadro":
			var picture: Texture2D = load(target.item.picture)
			if target.item.has("crop"):  # um pedaço do próprio cenário
				var part := AtlasTexture.new()
				part.atlas = picture
				part.region = Rect2(target.item.crop[0], target.item.crop[1], target.item.crop[2], target.item.crop[3])
				picture = part
			_open(PicturePanel.create(target.label, picture))
		"guarda_roupa":
			_touch.touch("porta")
			_open_wardrobe()
		"porta":
			_touch.touch("porta")
			_cut(go.bind(target.item.to, target.item.arrive))
		"rua":
			_go_out()
		"uber":
			_ride()
		"fala":
			var n: int = _says.get(target.item.id, 0)
			_says[target.item.id] = n + 1
			say(target.item.lines[n % target.item.lines.size()])
		"slovan":
			_make_toast()
		"sinuca":
			_open_pool()
		"amigo":
			talk_to(target.friend)


func say(text: String) -> void:
	_speech.text = text
	_told = TALK_S


func _squeeze(id: String) -> void:
	for p in pieces:
		if p.item.id == id and p.node != null:
			var t := create_tween()
			t.tween_property(p.node, "scale", Vector2(1.2, 0.8), 0.06)
			t.tween_property(p.node, "scale", Vector2.ONE, 0.12)


## Uma tela por cima. `after` roda depois de ela fechar.
func _open(panel: PagePanel, after := Callable()) -> void:
	child = panel
	panel.z_index = 10  # por cima dos avisos do cenário
	panel.closed.connect(func() -> void:
		child = null
		_quiet = 0.25
		if after.is_valid():
			after.call())
	add_child(panel)
	move_child(_veil, -1)


func _on_replied() -> void:
	if _alert != null:
		_alert.queue_free()
		_alert = null


func _open_wardrobe() -> void:
	var talk := StoryTalk.create([{"name": "Guarda-roupa", "face": CharacterComposer.portrait(_sheet().identity), "text": "Com que roupa eu vou?"}],
		["Trocar de camisa", "Ver todas as roupas", "Vou assim mesmo"])
	_open(talk, func() -> void:
		if talk.answer == 0:
			next_shirt()
		elif talk.answer == 1:
			_open(AtelierPanel.create(Casual.worn(_sheet().identity)), _after_atelier))


func _after_atelier() -> void:
	ModuleRegistry.get_module("save").checkpoint()
	dress()


## A próxima camisa. A roupa casual troca só a peça da camisa; a do ritual, a cor.
func next_shirt() -> void:
	var worn := Casual.worn(_sheet().identity)
	var kind := "character.set_cloth"
	var payload := {}
	if worn.is_empty():
		var at := Ritual.CLOTHS.find(str(_sheet().identity.appearance.cloth))
		payload = {"cloth": Ritual.CLOTHS[(at + 1) % Ritual.CLOTHS.size()]}
	else:
		var shirts: Array = Casual.pieces("Camisa").map(func(p: Dictionary) -> String: return p.id)
		kind = "character.set_casual"
		payload = {"look": worn.merged({"Camisa": shirts[(shirts.find(worn.Camisa) + 1) % shirts.size()]}, true)}
	GameSession.request(kind, payload, func(r: Dictionary) -> void:
		if r.ok:
			ModuleRegistry.get_module("save").checkpoint()
			dress()
			_open_wardrobe())


# --- Rua e Uber


func _go_out() -> void:
	if not _story.state(_pid).has("reply"):
		say("O celular tá vibrando no quarto. Melhor ver antes de sair.")
		return
	GameSession.request("prologue.advance", {"to": "rua"}, func(r: Dictionary) -> void:
		if r.ok:
			_touch.touch("porta")
			_cut(go.bind("rua"), 0.05, func() -> void: _car_time = 0.0))


## O carro entra pela direita e freia na frente da casa.
func _drive(delta: float) -> void:
	if place != "rua" or _car_time < 0.0:
		return
	if car == null:
		car = Sprite2D.new()
		car.texture = load("res://assets/abertura/uber_lado.png")
		car.z_index = 1
		_stage.add_child(car)
	_car_time += delta
	var t := clampf(_car_time / CAR_S, 0.0, 1.0)
	car.position = CAR_FROM.lerp(CAR_TO, 1.0 - pow(1.0 - t, 2.0)).round()


func _ride() -> void:
	_cut(func() -> void:
		ride = UberRide.new()
		add_child(ride)
		move_child(_veil, -1)
		ride.finished.connect(_arrive))


func _arrive() -> void:
	GameSession.request("prologue.advance", {"to": "roda"}, func(r: Dictionary) -> void:
		if not r.ok:
			return
		_cut(func() -> void:
			ride.queue_free()
			ride = null
			_park(), 0.25))


# --- Estacionamento e roda


func _park() -> void:
	go("estacionamento")
	_facing = "right"
	_add_car(PARKED)
	for i: int in 2:
		_walkers.append(FriendBody.create(["nicolas_sousa", "romulo"][i], me + Vector2(-8 - 4 * i, 14 - 26 * i), _stage))
		friends.append(_walkers[-1])
	# A roda já se vê de longe, de costas para quem chega.
	for i: int in 9:
		var id: String = ["pedro", "nicolau", "tavares", "diego", "rafael", "ze", "henryco", "heitor", "anthony"][i]
		var b := FriendBody.create(id, CIRCLE + Vector2(38, 0).rotated(TAU * i / 9.0) * Vector2(1.0, 0.62), _stage)
		b.look(CIRCLE)
		b.pose("idle_" + b.facing)


func _add_car(at: Vector2) -> void:
	var parked := Sprite2D.new()
	parked.texture = load("res://assets/abertura/uber_vazio.png")
	parked.position = at
	_stage.add_child(parked)


func _open_circle() -> void:
	circle = BrawlCircle.new()
	circle.chosen.connect(_on_chosen)
	add_child(circle)
	move_child(_veil, -1)


func _on_chosen(help: bool) -> void:
	if help:
		if _leaving or Transitions.busy:
			return
		_leaving = true
		Transitions.run(LoadingJobs.to_brawl(self))
		return
	GameSession.request("prologue.advance", {"to": "bar"}, func(r: Dictionary) -> void:
		if r.ok:
			_cut(_enter_bar))


## O grupo inteiro entra andando, com Júlio no meio, e a noite segue lá dentro.
func _enter_bar() -> void:
	if circle != null:
		circle.queue_free()
		circle = null
	go("estacionamento", [186, 128])
	_add_car(PARKED)
	for spot: Array in [["julio", 172, 126], ["nicolas_sousa", 196, 138], ["romulo", 160, 138]]:
		var b := FriendBody.create(spot[0], Vector2(spot[1], spot[2]), _stage)
		b.goal = BAR_DOOR + Vector2((spot[1] - 178) * 0.7, 0)
		friends.append(b)
		_walkers.append(b)
	_entering = true


func _walk_in(delta: float) -> void:
	if cutting:
		return
	me = me.move_toward(BAR_DOOR, WALK * 0.8 * delta)
	_facing = "up"
	_draw_player(me != BAR_DOOR)
	for w in _walkers:
		w.walk(delta, WALK * 0.8)
	if me == BAR_DOOR:
		_cut(func() -> void:
			_entering = false
			go("bar")
			_facing = "up")


# --- Bora Bora


func _blackouts() -> int:
	return int(_story.state(_pid).get("blackouts", 0))


func body_of(friend: String) -> FriendBody:
	for f in friends:
		if f.id == friend:
			return f
	return null


func talk_to(friend: String) -> void:
	var pages := _friend_pages(friend)
	if pages.is_empty():
		say("Por enquanto, a conversa acabou.")
		return
	_talk(pages, friend)


## As rodas de conversa antes e depois do brinde têm suas próprias falas.
func _friend_pages(friend: String) -> Array:
	var texts := PrologueModule.def("amigos")
	var after := _blackouts() > 0
	var lines: Array = (texts.after_blackout if after else texts.lines)[friend]
	var counters := _after_says if after else _says
	var n: int = counters.get(friend, 0)
	if n >= lines.size():
		return []
	counters[friend] = n + 1
	var line: Variant = lines[n]
	if line is String:
		return [StoryTalk.said(friend, line)]
	var opening := StoryTalk.said(friend, line.text)
	opening["next"] = line.question
	return [opening, StoryTalk.said(friend, line.reply)]


func _talk(pages: Array, friend: String, counts := true) -> void:
	var body := body_of(friend)
	if body != null:
		body.look(me)
		_facing = CharacterSpriteBuilder.direction_from_vector(body.position - me, _facing)
	_open(StoryTalk.create(pages), func() -> void:
		if counts:
			_meet(friend))


## Uma pessoa a mais na noite. A segunda diferente traz o próximo apagão.
func _meet(friend: String) -> void:
	if _blackouts() == 0:
		return
	if friend not in _met:
		_met.append(friend)
	if _met.size() >= PEOPLE:
		black_out(_met)


func _open_pool() -> void:
	if _blackouts() == 0:
		say("Nicolas ainda tá arrumando as bolas.")
		return
	pool = PoolTable.new()
	pool.scale = Vector2.ONE * ZOOM
	pool.position = _page.position
	pool.returned.connect(_on_pool_left)
	add_child(pool)
	move_child(_veil, -1)


## Partida completa ou não, sair da mesa é encerrar a conversa com Nicolas.
func _on_pool_left(_mine: int, _his: int, _completed: bool) -> void:
	_meet(PrologueModule.POOL_FRIEND)
	if not cutting and not _leaving:
		_cut(_drop_pool)


## A Slovan é de todo mundo: o bar inteiro brinda, vira e sente. O apagão já fica
## guardado aqui, então um toque repetido não serve outra.
func _make_toast() -> void:
	GameSession.request("prologue.blackout", {"n": 1}, func(r: Dictionary) -> void:
		if not r.ok:
			return
		cutting = true
		_aim.hide()
		_facing = "down"
		for f in friends:
			f.facing = "down"
			f.pose("idle_down")
		for p in pieces:
			if p.item.kind == "slovan":
				p.node.hide()
		if _alert != null:
			_alert.queue_free()
			_alert = null
		toast = BarToast.create(_player, friends, _stage)
		toast.finished.connect(_faint.bind(_resume_bar.bind(false), DARK_S, _greet)))


## O próximo apagão, depois de falar com as pessoas de `met`. Conta um só: a
## passagem barra o resto, e o módulo confere o número.
func black_out(met: Array) -> void:
	if cutting or _leaving or Transitions.busy:
		return
	GameSession.request("prologue.blackout", {"n": _blackouts() + 1, "met": met.duplicate()}, func(r: Dictionary) -> void:
		if not r.ok:
			return
		if int(r.changes.blackouts) >= PrologueModule.LAST_BLACKOUT:
			_leaving = true
			MusicManager.claim(self)
			_faint(_drop_pool, LAST_DARK_S)
			return
		_faint(func() -> void:
			_drop_pool()
			_resume_bar(false), DARK_S, _greet))


## A vista roda, escurece devagar e fica um tempo no escuro. Com `after`, a pessoa
## acorda ainda tonta; sem ele, a noite acabou e vem a casa da Tia Branca.
func _faint(change: Callable, dark: float, after := Callable()) -> void:
	cutting = true
	_aim.hide()
	_sway.show()
	var t := create_tween()
	t.tween_method(_set_sway, 0.0, 0.6, DIZZY_S)
	t.tween_property(_veil, "modulate:a", 1.0, FAINT_S).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_method(_set_sway, 0.6, 1.0, FAINT_S)
	t.tween_callback(change)
	t.tween_interval(dark)
	if not after.is_valid():
		t.tween_callback(func() -> void: Transitions.run(LoadingJobs.to_waking(self)))
		return
	t.tween_property(_veil, "modulate:a", 0.0, WAKE_S)
	t.parallel().tween_method(_set_sway, 0.7, 0.0, WAKE_S)
	t.tween_callback(func() -> void:
		_sway.hide()
		cutting = false
		_quiet = 0.2
		after.call())


func _set_sway(strength: float) -> void:
	_sway.material.set_shader_parameter("strength", strength)


func _drop_pool() -> void:
	if pool != null:
		pool.queue_free()
		pool = null


## O bar como o último apagão deixou: ao lado da sinuca ou de quem está falando.
func _resume_bar(greets := true) -> void:
	go("bar")
	if _blackouts() == 0:
		return
	if _blackouts() == 1:
		me = free_spot(BESIDE_POOL)
	else:
		me = free_spot(body_of(_story.state(_pid).last).position)
	if greets:
		_greet()


## Um ponto livre junto de alguém, nunca em cima dele.
func free_spot(near: Vector2) -> Vector2:
	if is_open(near):
		return near
	for spot in SPOTS:
		if is_open(near + spot):
			return near + spot
	return Vector2(_area.start[0], _area.start[1])


## A conversa que já estava aberta quando a tela voltou. Não foi a pessoa que
## abriu, então não entra na conta das duas.
func _greet() -> void:
	var texts := PrologueModule.def("amigos")
	if _blackouts() == 1:
		_talk([StoryTalk.said(PrologueModule.POOL_FRIEND, texts.asleep)], PrologueModule.POOL_FRIEND, false)
		return
	var who: String = _story.state(_pid).last
	var wake: String = texts.wake_lines[_blackouts() - 2]
	_talk([StoryTalk.said(who, wake)], who, false)


# --- Menu e saída


func open_menu() -> void:
	if menu != null or not _can_pause():
		return
	menu = GameMenu.create(exit_facts)
	menu.closed.connect(func() -> void:
		menu = null
		_quiet = 0.25)
	menu.leave.connect(_on_leave)
	add_child(menu)


func exit_facts() -> Dictionary:
	return ExitRules.facts("prologo")


func _on_leave(kind: String) -> void:
	if _leaving or Transitions.busy:
		return
	var network := ModuleRegistry.get_module("network")
	menu.dismiss()
	match kind:
		ExitRules.SKIP_OPENING:
			GameSession.request("prologue.skip", {}, func(r: Dictionary) -> void:
				if r.ok:
					_leaving = true
					Transitions.run(LoadingJobs.to_waking(self)))
		ExitRules.QUIT:
			_leaving = true
			Transitions.quit(network.gone, network.close)
		_:
			_leaving = true
			Transitions.run(LoadingJobs.to_title(self))


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel")) or event.is_echo() or menu != null:
		return
	get_viewport().set_input_as_handled()
	if pool != null:
		pool.leave()
	elif child != null:
		child.close()
	else:
		open_menu()


func load_failed() -> void:
	_leaving = false
	get_tree().change_scene_to_file(LoadingJobs.LOBBY)


func _exit_tree() -> void:
	MusicManager.release(self)


func _sheet() -> Dictionary:
	return _character().sheet(_pid)


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
