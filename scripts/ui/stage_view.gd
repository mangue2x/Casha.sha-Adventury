class_name StageView
extends Node2D
## Módulo 09 — o que se vê num palco de missão pessoal (scripts/quests/story_stage.gd):
## quem fala, as peças do cenário, a vaga pintada no chão, a fala e a dica. Só lê o
## momento atual; quem anda com o roteiro é o host.

const FACE := 28.0
const WIDE := 226.0
const TIP_WIDE := 280.0

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _stage: StoryStage = _combat.training.stage
var _ground := Node2D.new()
var _cast := {}          # npc -> desenho
var _games := StageGamesView.new()
var _props: Array = []   # [peça, desenho]
var _hud := CanvasLayer.new()
var _box: PanelContainer
var _face: TextureRect
var _words: Label
var _tip: Label
var _shown := -2
var _time := 0.0


## `ground` fica atrás dos lutadores; `bodies` é o plano deles.
func install(ground: Node2D, bodies: Node2D) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.add_child(_ground)
	_ground.draw.connect(_paint)
	_games.install(_stage, bodies)
	ground.add_child(_games)
	add_child(_games.over)
	for person: Dictionary in _stage.def().get("cast", []):
		var who := AnimatedSprite2D.new()
		who.sprite_frames = CharacterComposer.npc_frames(person.npc)
		who.offset = Vector2(0, -6)
		who.position = _at(person.at) + Vector2(8, 8)
		bodies.add_child(who)
		who.play("idle_" + str(person.get("facing", "down")))
		_cast[person.npc] = who
	for prop: Dictionary in _stage.def().get("props", []):
		var s := Sprite2D.new()
		s.texture = load(prop.art)
		s.hframes = int(prop.get("frames", 1))
		s.centered = false
		var tall := s.texture.get_height()
		s.position = _at(prop.at) + Vector2(0, float(prop.size[1]) * VillageMap.TILE)
		s.offset = Vector2(0, -tall)
		s.scale = Vector2.ONE * float(prop.get("scale", 1.0))
		(_ground if prop.get("flat", false) else bodies).add_child(s)
		_props.append([prop, s])
	add_child(_hud)
	_hud.layer = 2
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", SpeechBox.note)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	_face = TextureRect.new()
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_face)
	_words = SpeechBox.white(MenuKit.text("", Rect2(), row, MenuKit.MEDIUM))
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = WIDE
	_tip = SpeechBox.dress_note(MenuKit.text("", Rect2(), _hud, MenuKit.MEDIUM))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.custom_minimum_size.x = TIP_WIDE


## Palco ao ar livre: a pintura do lugar, na cor da região (tests/captura_praca.gd).
static func paint_ground(map: DungeonMap, parent: Node) -> void:
	var file := "res://assets/missoes/%s_%s.png"
	var ground: String = map.definition().ground
	var art := Sprite2D.new()
	var own := "res://assets/missoes/%s.png" % ground  # lugar igual em qualquer região
	art.texture = load(own if ResourceLoader.exists(own) else file % [ground, map.region_id if ResourceLoader.exists(file % [ground, map.region_id]) else "ardor"])
	art.centered = false
	parent.add_child(art)


## Canto de uma célula contada a partir do centro da sala.
func _at(cell: Array) -> Vector2:
	var room: Rect2i = (ModuleRegistry.get_module("world").map as DungeonMap).rooms[0].rect
	return Vector2(room.get_center() + Vector2i(int(cell[0]), int(cell[1]))) * VillageMap.TILE


func refresh(delta: float, busy: bool) -> void:
	_time += delta
	if not _stage.on():
		_hud.hide()
		return
	var now := _stage.beat()
	_hud.visible = not busy and not now.is_empty()
	_games.refresh(delta)
	for pair: Array in _props:
		var prop: Dictionary = pair[0]
		var node: Sprite2D = pair[1]
		node.visible = _stage.shows(prop)
		node.frame = int(_time * 6.0) % node.hframes
		if prop.has("carried"):
			_carry(prop, node)
	if _shown != _stage.at:
		_shown = _stage.at
		_say(now)
		_ground.queue_redraw()
	elif now.get("until", "") == "vaga":
		_ground.queue_redraw()
	if StageGames.is_game(now.get("until", "")) and now.has("hint"):
		var score := _games.score()
		_tip.text = keys(now.hint) + ("\n" + score if score != "" else "")
	# A altura do texto quebrado só fica certa depois de um quadro.
	_box.reset_size()
	_tip.reset_size()
	var view := get_viewport_rect().size
	var margin := SafeArea.margins(view)
	var right: bool = Settings.value("left_handed")
	var bottom := view.y - margin.w - (12.0 if Shortcuts.visible() else 91.0)
	_box.position = Vector2(view.x - margin.z - 12.0 - _box.size.x if right else margin.x + 12.0, bottom - _box.size.y).floor()
	_tip.position = Vector2(view.x - margin.z - 12.0 - _tip.size.x if right else margin.x + 12.0,
		(_box.position.y - 4.0 if _box.visible else bottom) - _tip.size.y).floor()


## Onde começa a fala ou a dica, para os avisos ficarem acima dela.
func top() -> float:
	if _hud.visible:
		for box: Control in [_tip, _box]:
			if box.visible:
				return box.position.y
	return INF


## A peça vai na boca de quem a roubou.
func _carry(prop: Dictionary, node: Sprite2D) -> void:
	var thief := {}
	for e: Dictionary in _combat.enemies.values():
		if e.type == prop.carried and e.hp > 0:
			thief = e
	node.visible = node.visible and not thief.is_empty()
	if node.visible:
		node.position = thief.pos + Vector2(6.0 if thief.dir.x >= 0.0 else -22.0, 1.0)


func _say(now: Dictionary) -> void:
	_box.visible = now.has("text")
	if now.has("text"):
		var npc := str(now.get("who", ""))
		_face.visible = npc != ""
		if npc != "":
			_face.texture = StoryTalk.first_frame(CharacterComposer.npc_sheet(npc)) if DataRegistry.has_def("npcs", npc) else _foe_face(npc)
		_words.text = now.text
	_tip.visible = now.has("hint")
	_tip.text = keys(str(now.get("hint", "")))


func _foe_face(type: String) -> Texture2D:
	return StoryTalk.first_frame(load("res://assets/creatures/%s.png" % DataRegistry.get_def("enemies", type).sprite))


## {especial}, {dominio}, {atacar}, {bolsa} e {bebida} viram a tecla da pessoa ou o nome do botão.
static func keys(text: String) -> String:
	var shown := Shortcuts.visible()
	return text.format({"especial": Shortcuts.label("special") if shown else "botão Poder",
		"dominio": Shortcuts.label("domain") if shown else "botão Domínio",
		"atacar": Shortcuts.label("attack") if shown else "botão Atacar",
		"bolsa": "Aperte " + Shortcuts.label("inventory") if shown else "Toque na Bolsa",
		"bebida": "aperte " + Shortcuts.label("potion_1") if shown else "toque nela, no alto da tela"})


## A vaga: faixa branca tracejada, que fica verde enquanto o robô está parado nela.
func _paint() -> void:
	var now := _stage.beat()
	if now.get("until", "") != "vaga":
		return
	var zone := _stage.zone_of(now)
	var tint := Color("7dff8a") if _stage.parked > 0.0 else Color("ffe9a8")
	_ground.draw_rect(zone, Color(tint, 0.18 + 0.08 * sin(_time * 4.0)))
	for side: Array in [[zone.position, Vector2(zone.end.x, zone.position.y)], [Vector2(zone.end.x, zone.position.y), zone.end],
			[zone.end, Vector2(zone.position.x, zone.end.y)], [Vector2(zone.position.x, zone.end.y), zone.position]]:
		_ground.draw_dashed_line(side[0], side[1], tint, 2.0, 6.0)
	_ground.draw_string(PagePanel.FONT, zone.position + Vector2(0, -4), "VAGA", HORIZONTAL_ALIGNMENT_CENTER, zone.size.x, 8, tint)
