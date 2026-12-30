class_name PlayerView
extends AnimatedSprite2D
## Módulo 09 — desenha um jogador: corpo, arma na mão e efeitos visuais dos
## elixires. Serve para o jogador local e para os amigos da sala. Só lê estado.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const FACING := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const HEXU_INFERNO := "hexu_inferno"  # a forma do Hexu dentro do Inferno Baiano
const HEXU_UNARMED := "hexu_inferno_sem_espada"
const ECHO := {"sheet": "res://assets/characters/formas/hexu_sombra.png"}  # o Hexu fora do corpo
## Formas de O Bicho Vai Pegar: duas são as do Estouro da Horda.
const WILD_FORMS := {"lobisomem": {"sheet": "res://assets/characters/formas/lobisomem.png"},
	"gorila": {"sheet": "res://assets/characters/formas/gorila.png"},
	"sapo_musculoso": {"sheet": "res://assets/characters/formas/sapo_musculoso.png"}}
const WEAPON_FRAMES := 12
const WEAPON_FPS := 16.0
const COPIES := 3
const BODY_ROWS := ["down", "up", "right", "left"]  # linhas da arte em volta do corpo
const GRIP := Vector2(-10, -16)  # o cabo fica na mão
const HEXU_HAT := preload("res://assets/characters/formas/hexu_chapeu.png")
const WEAK_FORM := "_fraco"
const HAND := Vector2(0, -5)
const BIG_HEAD := 1.7    # Cabeção
const HEAD_PART := 0.56  # parte do quadro que é cabeça
const OFFSET := Vector2(0, -6)
const SKIN_OFFSET := Vector2(0, -9)  # quadro de 24, com os pés na linha 23

var pid := ""
var held := Sprite2D.new()
var burst := Sprite2D.new()  # brilho do golpe das armas desenhadas em volta do corpo
var twin: Sprite2D  # a segunda arma da Hora Extra
var melee := MeleeView.new()  # arma corpo a corpo
var melee_twin := MeleeView.new()
var _loaded := 0  # nível do golpe carregado que está saindo
var cry := Sprite2D.new()  # onda do Choro, atrás do corpo
var fire := Sprite2D.new()  # telefone e fogo da Hora Extra de quem não tem folha própria
var hat := Sprite2D.new()  # o chapéu do Hexu que não conseguiu incorporar
var speech := Label.new()  # fala da chefia
var own_skins := true
var head := Sprite2D.new()  # Cabeção: a parte de cima do quadro, ampliada
var dancer := AnimatedSprite2D.new()  # cópia do Molejo
var copies: Array[AnimatedSprite2D] = []
var echo := AnimatedSprite2D.new()  # o Hexu que saiu do corpo na ressaca

var _look := 0  # aparência com que este desenho foi montado
var _last_stride_at := Vector2.INF
var _stride_phase := 0.0
var _walk_facing := "right"
var hurt_at := -10.0  # quando levou o último golpe, no relógio de refresh()

var _was_down := false
var _crawl_left := false
var _rose_at := -10.0
var _title: Label = null
var _tag: Label = null
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


## Cria o jogador dentro de um nó com ordenação por profundidade.
static func create(player_id: String, parent: Node2D) -> PlayerView:
	var view := PlayerView.new()
	view.pid = player_id
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(player_id)
	var identity: Dictionary = sheet.identity
	var armor := Armor.look(sheet)
	view._look = _look_of(sheet)
	view.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity, armor), true)
	CharacterSpriteBuilder.merge(view.sprite_frames,
		CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity, armor)))
	var own := CharacterComposer.own_sheet(identity)
	if own != null:
		CharacterSpriteBuilder.add_dodge(view.sprite_frames, CharacterComposer.dodge_sheet(identity, armor))
	# Todos levam as formas: a Mão Leve copia o poder dos outros.
	for d in DataRegistry.list_defs("powers"):
		if d.has("form"):
			CharacterSpriteBuilder.add_form(view.sprite_frames, d.id, d.form)
			if d.get("weak", {}).get("form") != null:
				CharacterSpriteBuilder.add_form(view.sprite_frames, d.id + WEAK_FORM, RacePowers.def(d.id, true).form)
			if d.id == "hexu":
				for variant: String in [HEXU_INFERNO, HEXU_UNARMED]:
					CharacterSpriteBuilder.add_form(view.sprite_frames, variant, {"sheet": "res://assets/characters/formas/%s.png" % variant})
		if d.id == Jokenpo.POWER:
			JoArt.add(view.sprite_frames)
			continue
		for shape: String in d.get("forms", {}):
			CharacterSpriteBuilder.add_form(view.sprite_frames, shape, d.forms[shape])
		if d.id == "estouro":
			CharacterSpriteBuilder.add_form(view.sprite_frames, "sapo_musculoso", WILD_FORMS.sapo_musculoso)
		if d.has("run"):
			CharacterSpriteBuilder.add_run(view.sprite_frames, d.id, load(d.run))
		for after: bool in [false, true]:
			var skin := CharacterComposer.power_sheet(identity, d.id, after)
			if skin != null:
				CharacterSpriteBuilder.add_skin(view.sprite_frames, d.id + ("_depois_" if after else "_"), skin, true)
		if d.has("call") and CharacterComposer.power_sheet(identity, d.id) != null:
			view.sprite_frames.add_animation("ligacao")
			view.sprite_frames.set_animation_speed("ligacao", 0.0)
			for i in d.call.frames_ms.size():
				view.sprite_frames.add_frame("ligacao", CharacterSpriteBuilder._cell(CharacterComposer.call_sheet(identity, d.call.sheet), i, 0, 24))
		if d.has("pose") and own != null and DataRegistry.get_def("lineages", identity.lineage).power == d.id:
			view.sprite_frames.add_animation("pose")
			view.sprite_frames.set_animation_speed("pose", 0.0)
			for i in 4:
				view.sprite_frames.add_frame("pose", CharacterSpriteBuilder._cell(CharacterComposer.call_sheet(identity, d.pose.sheet), i, 0, 16))
	DownedFrames.add(view.sprite_frames, CharacterComposer.base_sheet(identity, armor))
	view.offset = OFFSET
	parent.add_child(view)
	for i in COPIES:
		var copy := AnimatedSprite2D.new()
		copy.sprite_frames = view.sprite_frames
		copy.offset = view.offset
		copy.modulate.a = 0.6
		parent.add_child(copy)
		view.copies.append(copy)
	view.dancer.sprite_frames = view.sprite_frames
	parent.add_child(view.dancer)
	CharacterSpriteBuilder.add_form(view.sprite_frames, "hexu_sombra", ECHO)
	view.echo.sprite_frames = view.sprite_frames
	view.echo.offset = _form_offset(ECHO)
	view.echo.visible = false
	parent.add_child(view.echo)
	view.head.region_enabled = true
	view.add_child(view.head)
	view.cry.texture = load("res://assets/effects/choro.png")
	view.cry.hframes = 4
	view.cry.scale = Vector2(2, 2)
	view.cry.position = Vector2(0, -10)
	view.cry.show_behind_parent = true
	view.add_child(view.cry)
	view.fire.hframes = 4
	view.add_child(view.fire)
	view.hat.texture = HEXU_HAT
	view.hat.visible = false
	view.add_child(view.hat)
	view._style(view.speech, "ffcb54")
	SpeechBox.dress(view.speech)
	view.speech.z_index = 1
	view.add_child(view.speech)
	view.held.texture = load("res://assets/weapons/ataque/pistola.png")
	view.held.hframes = WEAPON_FRAMES
	view.held.centered = false
	view.held.offset = GRIP
	view.held.position = HAND
	view.add_child(view.held)
	view.twin = view.held.duplicate()
	view.held.add_child(view.burst)
	view.add_child(view.twin)
	view.add_child(view.melee_twin)
	view.add_child(view.melee)
	if player_id != GameSession.local_player_id:
		view._add_name(str(identity.name))
	return view


static func _look_of(sheet: Dictionary) -> int:
	var identity: Dictionary = sheet.get("identity", {})
	return hash([identity.get("lineage"), identity.get("appearance"), identity.get("stole", false), identity.get("casual"), Armor.look(sheet)])


## O personagem trocou de roupa depois que este desenho foi montado?
func is_outdated() -> bool:
	return _look != _look_of(ModuleRegistry.get_module("character").sheet(pid))


## Título conquistado no arcade, acima da cabeça.
func show_title(text: String) -> void:
	if _title == null:
		if text == "":
			return
		_title = Label.new()
		_style(_title, "ffcb54")
		_title.size.x = 140
		_title.position = Vector2(-70, -28 if pid == GameSession.local_player_id else -38)
		_title.z_index = 5
		add_child(_title)
	_title.text = text
	_title.visible = text != ""


func _add_name(text: String) -> void:
	var l := Label.new()
	_tag = l
	l.text = text
	_style(l, "9ce6d1")
	l.size.x = 100
	l.position = Vector2(-50, -28)
	add_child(l)


## Com os amigos juntos, os nomes sobem um degrau em vez de se cobrir. Quem está mais
## embaixo na tela fica com o nome no lugar de sempre.
static func space_names(views: Array) -> void:
	var shown := views.filter(func(v: PlayerView) -> bool: return v.visible and v._tag != null and v._tag.visible)
	shown.sort_custom(func(a: PlayerView, b: PlayerView) -> bool: return a.position.y > b.position.y)
	var taken: Array[Rect2] = []
	for v: PlayerView in shown:
		var wide := FONT.get_string_size(v._tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 4.0
		var tall := 20.0 if v._title != null and v._title.visible else 10.0  # o título vai em cima do nome
		var area := Rect2(v.position + Vector2(-wide / 2.0, -18.0 - tall), Vector2(wide, tall))
		var lift := 0.0
		while lift < 60.0 and taken.any(func(r: Rect2) -> bool: return r.intersects(area)):
			lift += 10.0
			area.position.y -= 10.0
		taken.append(area)
		v._tag.position.y = -28.0 - lift
		v._tag.z_index = 5
		if v._title != null:
			v._title.position.y = -38.0 - lift


func _style(l: Label, color: String) -> void:
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(color))
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Tira do mapa o jogador e as cópias dele.
func remove() -> void:
	for copy in copies:
		copy.queue_free()
	dancer.queue_free()
	echo.queue_free()
	queue_free()


func refresh(time: float) -> void:
	var a: Dictionary = _world.actor(pid)
	if a.is_empty():
		return
	_draw_echo()
	position = a.position
	var traveled := position.distance_to(_last_stride_at) if _last_stride_at.is_finite() else 0.0
	_last_stride_at = position
	var dodging: bool = a.dodge_left > 0.0
	var walking: bool = a.dir != Vector2.ZERO and traveled > 0.01 and traveled < 24.0
	var moving: bool = dodging or walking
	if a.dir != Vector2.ZERO and not dodging:
		_walk_facing = CharacterSpriteBuilder.walk_direction(a.dir, _walk_facing)
		if walking:
			_stride_phase = CharacterSpriteBuilder.stride(_stride_phase, traveled, a.run)
	var p: Dictionary = _combat.player(pid)
	var attacking: bool = p.get("attack_left", 0.0) > 0.0
	var facing: String = a.facing
	var sight: Vector2 = Vector2.ZERO if dodging else _combat.aim_dir(pid)
	if sight != Vector2.ZERO:
		facing = CharacterSpriteBuilder.direction_from_vector(sight, facing)
	elif attacking:
		facing = CharacterSpriteBuilder.direction_from_vector(p.attack_dir, facing)
	var wild: String = _combat.domain.shape_of(pid)
	var shape := WILD_FORMS[wild] as Dictionary if wild != "" else RacePowers.shape(p)
	var formed := not shape.is_empty()
	var calling: float = RacePowers.calling(p) if formed or p.get("power", "") != "" else 0.0
	if _tag != null:
		_tag.visible = not p.get("down", false)  # o lugar é da contagem
	var skin := _skin(p, calling)
	var body := _body(p, a, time, attacking or dodging)
	var on_phone: bool = calling > 0.0 and own_skins and sprite_frames.has_animation("ligacao") and not moving and not attacking
	offset = SKIN_OFFSET if on_phone or _is_big(skin) else OFFSET
	var leaving := _leaving(p)
	if leaving:
		offset = _form_offset(RacePowers.def(p.after, p.get("after_weak", false)).form)
	_draw_call(p, calling, skin, on_phone, time)
	var hand := JoArt.sheet_of(p) if wild == "" and _world.map.area != "vila" and not p.get("down", false) else ""
	if hand != "" and (not hand.begins_with("postura") or not dodging):
		offset = JoArt.offset(sprite_frames, hand) + JoArt.lift(hand, time)
		play(JoArt.clip(hand, p, facing, moving))
	elif formed and JoArt.drawing(p) and wild == "":
		play(("walk_" if moving else "idle_") + _walk_facing)  # as mãos passam em cima da cabeça
	elif formed:
		if wild == "" and RacePowers.form(p).is_empty() and not (p.power == "hexu" and _combat.domain.demonic(pid)):  # a forma infernal entra direto
			_play_assembly(p.power, "walk" if moving else "idle", facing, shape)
		else:
			offset = _form_offset(shape)
			var prefix: String = wild if wild != "" else (p.shape if p.get("shape", "") != "" else p.power)
			if prefix == "hexu" and _combat.domain.demonic(pid):
				prefix = HEXU_INFERNO if _combat.domain.has_sword(pid) or not _combat.domain.infernal(pid) else HEXU_UNARMED
			if wild == "" and p.get("weak", false) and prefix == p.power:
				prefix += WEAK_FORM  # o robô de papelão
			play("%s_%s_%s" % [prefix, "atacar" if attacking and not dodging else ("walk" if moving else "idle"), facing])
	elif not body.is_empty():
		offset = DownedFrames.OFFSET
		if animation != DownedFrames.PREFIX + body[0]:
			play(DownedFrames.PREFIX + body[0])
		pause()
		frame = _body_frame(body[0], body[1])
	elif leaving:
		play(p.after + "_volta")
	elif _posing(p) and not moving and not attacking:
		play("pose")
		frame = mini(3, int((RacePowers.time_of(p) - p.power_left) * 1000.0 / float(RacePowers.of(p).pose.frame_ms)))
	elif on_phone:
		play("ligacao")
		frame = _call_frame(RacePowers.of(p).call, calling)
	elif attacking and not dodging:
		play(skin + "atacar_" + facing)
	elif dodging and sprite_frames.has_animation("esquiva_" + facing):
		play((skin if _is_big(skin) else "") + "esquiva_" + facing)
	else:
		play(skin + ("walk_" if moving else "idle_") + _walk_facing)
	if walking and not dodging and String(animation).contains("walk_"):
		CharacterSpriteBuilder.plant_step(self, _stride_phase)
	_draw_weapon(p, facing, dodging, moving)
	hat.visible = p.get("power", "") == "hexu" and p.get("weak", false) and not p.get("down", false)
	hat.position = Vector2(0, -15 + (frame % 2 if moving else 0))
	speed_scale = 2.0 if dodging else 1.0
	cry.visible = p.get("power", "") == "choro"
	cry.frame = int(time * 7.0) % 4
	var power := RacePowers.of(p)
	modulate = Color(str(power.get("tint", "ffffff"))) * PowerArt.tint(p)
	if p.get("out", false):
		modulate.a = 0.0  # o espectador só acompanha
		return
	modulate.a = 0.6 if dodging else (0.35 if _alchemy.has_visual(pid, "fantasma") or p.get("mist_left", 0.0) > 0.0 else 1.0)
	for id: String in Ailments.active(p):
		modulate = modulate.lerp(Color(Color(DataRegistry.get_def("ailments", id).color), modulate.a), 0.35 + 0.2 * sin(time * 9.0))
	# Clarão branco no golpe e, em seguida, um piscar vermelho.
	var since := time - hurt_at
	if since < 0.1 and Settings.value("flashes"):
		modulate = Color(4, 4, 4, modulate.a)
	elif since < 0.5 and int(since * 16.0) % 2 == 0:
		modulate = Color(2.2, 0.5, 0.5, modulate.a)
	var size: Array = power.get("scale", [1, 1])
	scale = Vector2(size[0], size[1]) * (1.7 if _alchemy.has_visual(pid, "gigante") else 1.0)
	_draw_head()
	_draw_dancer(time)
	var show_copies: bool = _alchemy.has_visual(pid, "copias")
	for i in copies.size():
		copies[i].visible = show_copies
		copies[i].offset = offset
		if show_copies:
			copies[i].position = a.position + Vector2.from_angle(time * 1.5 + TAU * i / copies.size()) * 26.0
			copies[i].play(animation)
			if walking and not dodging and String(animation).contains("walk_"):
				CharacterSpriteBuilder.plant_step(copies[i], _stride_phase)


## [animação, segundos desde o começo] de quem caiu, ajuda ou acabou de levantar;
## vazio para o corpo de sempre. Também vira o corpo para o lado certo.
func _body(p: Dictionary, a: Dictionary, time: float, busy: bool) -> Array:
	var down: bool = p.get("down", false)
	if _was_down and not down:
		_rose_at = time
	_was_down = down
	if p.get("helping", false):
		flip_h = _world.actor(p.helped).get("position", position).x < position.x
		var kneel := DownedFrames.seconds("ajoelha")
		return ["ajoelha", p.help_time] if p.help_time < kneel else ["reanima", p.help_time - kneel]
	if not down:
		flip_h = false
		return ["levanta", time - _rose_at] if time - _rose_at < DownedFrames.seconds("levanta") and not busy else []
	if p.down_time < DownedFrames.seconds("queda"):
		flip_h = a.facing == "left"
		return ["queda", p.down_time]
	if p.call_left > 0.0:
		return ["ajuda", time]
	if a.dir != Vector2.ZERO and _combat.downed.party() and _combat.downed.helper_of(pid) == "":
		if absf(a.dir.x) > 0.1:
			_crawl_left = a.dir.x < 0.0
		flip_h = _crawl_left
		return ["rasteja", time]
	return ["respira", time]


static func _body_frame(anim: String, since: float) -> int:
	var count := int(DownedFrames.ANIMATIONS[anim][0])
	var at := int(since * float(DownedFrames.ANIMATIONS[anim][1]))
	return at % count if DownedFrames.ANIMATIONS[anim][2] else mini(at, count - 1)


func _draw_head() -> void:
	var art: AtlasTexture = null
	if _combat.blessings.has("cabecao") and not String(animation).begins_with(DownedFrames.PREFIX):
		art = sprite_frames.get_frame_texture(animation, frame) as AtlasTexture
	head.visible = art != null
	if art == null:
		return
	var tall := art.region.size.y * HEAD_PART
	head.texture = art.atlas
	head.region_rect = Rect2(art.region.position, Vector2(art.region.size.x, tall))
	head.scale = Vector2(BIG_HEAD, BIG_HEAD)
	# A base da cabeça ampliada fica no pescoço.
	head.position = offset + Vector2(0, tall - art.region.size.y / 2.0 - tall * BIG_HEAD / 2.0 + 1.0)


func _draw_dancer(time: float) -> void:
	var mine: Array = _combat.perks.things.filter(func(t: Dictionary) -> bool: return t.kind == "copia" and t.owner == pid)
	dancer.visible = not mine.is_empty()
	if mine.is_empty():
		return
	dancer.position = mine[0].pos + Vector2(sin(time * 9.0) * 4.0, 0)
	dancer.offset = OFFSET + Vector2(0, -absf(sin(time * 9.0)) * 3.0)
	dancer.modulate = Color(1.0, 0.8, 1.0, 0.75)
	dancer.play("walk_" + ["down", "left", "up", "right"][int(time * 5.0) % 4])


func _draw_echo() -> void:
	var p: Dictionary = _combat.player(pid)
	var at: Vector2 = p.get("echo", PowerUpgrades.NEVER)
	var was := echo.visible
	echo.visible = at != PowerUpgrades.NEVER
	if not echo.visible:
		return
	var moved := was and echo.position.distance_to(at) > 0.2
	# O amigo recebe 20 posições por segundo: o desenho desliza até a última.
	echo.position = echo.position.lerp(at, 0.4) if was and not GameSession.is_authority() else at
	var facing := CharacterSpriteBuilder.direction_from_vector(p.echo_dir)
	var striking := not moved and float(p.get("echo_rest", 0.0)) > 0.35
	echo.play("hexu_sombra_%s_%s" % ["atacar" if striking else ("walk" if moved else "idle"), facing])


## Mariapolus ergue o cálice durante a Invocação, enquanto está parada.
func _posing(p: Dictionary) -> bool:
	return sprite_frames.has_animation("pose") and RacePowers.of(p).has("pose")


## Antes da forma: a montagem dela ou, no Estouro da Horda, a corrida de quatro.
func _play_assembly(power: String, step: String, facing: String, shape: Dictionary) -> void:
	if shape.has("assembly"):
		offset = _form_offset(shape)
		play(power + "_montagem")
	else:
		offset = OFFSET
		play("%s_corre_%s_%s" % [power, step, facing])


## Mantém os pés no mesmo ponto em quadros de qualquer tamanho.
static func _form_offset(form: Dictionary) -> Vector2:
	return Vector2(0, 2.0 - (load(form.sheet) as Texture2D).get_height() / 8.0)


## Prefixo das animações da folha própria do poder ou do que vem depois dele.
func _skin(p: Dictionary, calling: float) -> String:
	var prefix := ""
	if p.get("power", "") != "":
		prefix = "" if p.get("weak", false) else p.power + "_"  # o Cafezinho não pega fogo
	elif p.get("after", "") != "":
		prefix = p.after + "_depois_"
	return prefix if own_skins and calling <= 0.0 and sprite_frames.has_animation(prefix + "idle_down") else ""


## As folhas de 24x24 têm todas as animações; as de 16x16, só as do corpo cansado.
func _is_big(skin: String) -> bool:
	return skin != "" and sprite_frames.get_frame_texture(skin + "idle_down", 0).get_height() == 24


## true enquanto a forma do poder que acabou se desfaz.
func _leaving(p: Dictionary) -> bool:
	if p.get("power", "") != "" or p.get("after", "") == "" or p.get("down", false):
		return false
	var d := RacePowers.def(p.after, p.get("after_weak", false))
	return d.has("form") and d.form.has("leave_s") and float(d.after.duration) - p.after_left < float(d.form.leave_s)


static func _call_frame(info: Dictionary, calling: float) -> int:
	var total := 0.0
	for ms: float in info.frames_ms:
		total += ms
	var passed := (1.0 - calling / float(info.seconds)) * total
	for i in info.frames_ms.size():
		passed -= float(info.frames_ms[i])
		if passed < 0.0:
			return i
	return info.frames_ms.size() - 1


## Ligação e fogo da Hora Extra. A fala segue na tela no começo do poder, para dar tempo de ler.
func _draw_call(p: Dictionary, calling: float, skin: String, on_phone: bool, time: float) -> void:
	var d := RacePowers.of(p)
	speech.visible = false
	fire.visible = d.has("call") and skin == "" and not on_phone
	if not d.has("call"):
		return
	speech.text = d.call.line
	SpeechBox.fit(speech, 0.0, -30.0)
	speech.visible = _call_frame(d.call, calling) >= int(d.call.line_from) and p.power_left > RacePowers.time_of(p) - 0.6
	fire.show_behind_parent = calling <= 0.0
	fire.texture = load("res://assets/effects/%s.png" % ("hora_extra" if calling > 0.0 else "aura"))
	fire.position = Vector2(0, -22) if calling > 0.0 else SKIN_OFFSET
	fire.frame = int(time * 8.0) % (2 if calling > 0.0 else 4)


## Arma na mão fora da vila. No ataque, a animação começa no quadro do golpe,
## porque o dano já foi aplicado pelo host.
func _draw_weapon(p: Dictionary, facing: String, dodging: bool, moving: bool) -> void:
	held.visible = not _leaving(p) and _world.map.area != "vila" and not dodging and not p.get("down", false) \
		and RacePowers.shape(p).is_empty() and _combat.domain.shape_of(pid) == "" and not String(animation).begins_with(DownedFrames.PREFIX)
	held.visible = held.visible and animation != "pose"
	twin.visible = held.visible and RacePowers.of(p).get("mods", {}).get("twin", 0) > 0 and RacePowers.calling(p) <= 0.0
	melee.visible = held.visible
	melee_twin.visible = twin.visible
	if not held.visible:
		return
	var weapon: Dictionary = _combat.weapon(pid)
	if weapon.get("jo", false):  # a arma já vem desenhada no corpo
		held.visible = false
		twin.visible = false
		melee.visible = false
		melee_twin.visible = false
		return
	if WeaponArt.melee(weapon):
		_draw_melee(p, weapon, facing, moving)
		return
	melee.visible = false
	melee_twin.visible = false
	var pose := int(weapon.strike_frame) + int(p.get("since_attack", 10.0) * WEAPON_FPS)
	var dir: Vector2 = FACING[facing]
	if pose < WEAPON_FRAMES:
		dir = p.attack_dir
	else:
		pose = 0
	# Com alguém na mira, a arma o acompanha entre um tiro e outro.
	var sight: Vector2 = _combat.aim_dir(pid)
	if sight != Vector2.ZERO:
		dir = sight
	var around := WeaponArt.around_body(weapon)
	held.frame = 0  # antes de mudar a grade, para o quadro nunca passar do fim
	held.texture = WeaponArt.texture("corpo" if around else "ataque", weapon)
	held.vframes = BODY_ROWS.size() if around else 1
	held.centered = around
	held.offset = Vector2.ZERO if around else GRIP
	held.position = OFFSET if around else HAND
	burst.visible = around and pose > 0
	if around:
		_draw_around(weapon, pose, facing)
	else:
		held.flip_h = false
		held.frame = pose
		held.rotation = dir.angle()
		# O disparo empurra a arma para trás por um instante.
		held.position -= dir * float(WeaponMoves.family(weapon).get("kick", 0.0)) * maxf(0.0, 1.0 - p.get("since_attack", 10.0) / 0.14)
		# O desenho aponta para a direita; à esquerda ele é virado para não ficar de ponta-cabeça.
		held.flip_v = dir.x < 0.0
		held.show_behind_parent = dir.y < -0.5
	if twin.visible:
		twin.frame = 0
		twin.texture = held.texture
		twin.vframes = held.vframes
		twin.centered = held.centered
		twin.offset = held.offset
		twin.flip_h = held.flip_h
		twin.frame = held.frame
		twin.rotation = held.rotation
		twin.flip_v = held.flip_v
		twin.show_behind_parent = held.show_behind_parent
		twin.position = held.position + dir.orthogonal() * 7.0


func _draw_melee(p: Dictionary, weapon: Dictionary, facing: String, moving: bool) -> void:
	held.visible = false
	twin.visible = false
	var since: float = p.get("since_attack", 10.0)
	var charge: float = p.get("charge", -1.0)
	# Quem solta a carga ataca no quadro seguinte: o nível é o da última carga vista.
	if charge >= 0.0:
		_loaded = WeaponMoves.charge_level(charge)
	elif since > MeleeView.LONGEST or int(p.get("step", 0)) > 0:
		_loaded = 0
	var look := weapon.merged({"move": WeaponArt.model(weapon).move, "rest": WeaponArt.model(weapon).get("rest", MeleeView.REST_ANGLE)}, true)
	look = MeleeView.strike(look, int(p.get("step", 0)), _loaded if charge < 0.0 else 0)
	# Carregando, a mira segue o olhar; no golpe, a direção dele.
	var aim: Vector2 = FACING[facing] if charge >= 0.0 else p.attack_dir
	# A mão acompanha o passo do corpo.
	var step := -1.0 if moving and frame % 2 == 1 else 0.0
	melee.pose(look, facing, aim, since, step, charge)
	if melee_twin.visible:
		melee_twin.position = aim.orthogonal() * 7.0 if since < MeleeView.duration(look) else Vector2(-12 if facing in ["down", "up"] else -4, 0)
		melee_twin.pose(look, facing, aim, since, step, charge)


## Arma à distância desenhada em volta do corpo, uma linha por direção.
func _draw_around(weapon: Dictionary, pose: int, facing: String) -> void:
	held.rotation = 0.0
	held.flip_v = false
	held.flip_h = false
	held.show_behind_parent = facing == "up"
	held.frame_coords = Vector2i(pose, BODY_ROWS.find(facing))
	burst.frame = 0
	burst.texture = WeaponArt.texture("efeito", weapon)
	burst.hframes = WEAPON_FRAMES
	burst.vframes = BODY_ROWS.size()
	burst.frame_coords = held.frame_coords
