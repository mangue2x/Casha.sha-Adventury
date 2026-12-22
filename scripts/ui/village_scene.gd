extends Node2D
## Módulo 09 — cena de exploração (vila e arredores): desenha o mapa, envia a
## direção do jogador ao host, mostra conversas e o estado do combate.
## Nenhuma regra de jogo fica aqui.

const LOBBY_SCENE := "res://scenes/menus/abertura.tscn"
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const PORTAL := preload("res://assets/lobby/portal.png")
const TERRAIN := {"grama": 0, "terra": 1, "agua": 2, "areia": 3, "pedra": 4}
## Ordem dos bits igual à dos manifestos em assets/tilesets.
const NEIGHBORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

const EXIT_LABELS := {"salao": "Voltar ao salão", "arredores": "Sair para os arredores", "vila": "Voltar para a vila",
	"masmorra": "Entrar nas ruínas", "atalho": "Sair das ruínas", "descer": "Descer a escada",
	"retorno": "Voltar para a vila"}
const AREA_NAMES := {"arredores": "Arredores de ", "masmorra": "Ruínas de "}
const FEATURE_ART := {"bau": "res://assets/lobby/bau.png", "fonte": "res://assets/lobby/alquimia.png"}
const WALL := preload("res://assets/lobby/parede.png")
const DRINK_ERRORS := {"cooldown": "Essa poção ainda está voltando.", "empty": "Frasco vazio. Prepare mais na bolsa.",
	"too_many_effects": "Só dois elixires por vez."}
const CARD := Vector2(200, 270)  # cartão de uma perk; três cabem em 640x360
const TAP_RADIUS := 18.0  # distância do toque até a criatura, no mundo

var dialogue: Control = null
var defeat_panel: Control = null
var inventory: InventoryPanel = null
var offer_panel: Control = null

var _world: GameModule = ModuleRegistry.get_module("world")
var _pid: String = GameSession.local_player_id
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _stage: Node2D
var _drawn_map: VillageMap
var _view: CombatView
var _marker: Sprite2D
var _objects: Node2D
var _player: PlayerView
var _friends: Dictionary = {}  # player_id -> PlayerView
var _recover_button: Button
var _leaving := false
var _camera := Camera2D.new()
var _portals: Array[Sprite2D] = []
var _hud := CanvasLayer.new()
var _stick := TouchStick.new()
var _touch := Node2D.new()
var _hint: Label
var _info: Label
var _hearts: HeartsBar
var _shields: HeartsBar
var _alcoholism_bar: TextureProgressBar
var _alcoholism: Label
var _xp_bar: TextureProgressBar
var _swap: TouchScreenButton
var _swap_icon: Sprite2D
var _potion_buttons: Array[TouchScreenButton] = []
var _bag: TouchScreenButton
var _power: TouchScreenButton
var _tech: TouchScreenButton
var _brega := BregaFunk.new()
var _effects: Label
var _toast: Label
var _toast_left := 0.0
var _plants: Dictionary = {}  # célula -> Sprite2D
var _companions: GameModule = ModuleRegistry.get_module("companions")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _network: GameModule = ModuleRegistry.get_module("network")
var _gates: Dictionary = {}     # célula -> Sprite2D da passagem fechada
var _features: Dictionary = {}  # célula -> Sprite2D
var _follower_nodes: Dictionary = {}  # player_id -> Sprite2D
var _objective: Label
var _masks: Dictionary = {}
var _sent_dir := Vector2.ZERO
var _sent_run := false
var _time := 0.0
var _sent_help := false
var _offer_note: Label
var _offer_votes: Array[Label] = []


func _ready() -> void:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var campaign: Dictionary = ModuleRegistry.get_module("save").campaign
	if GameSession.is_authority():  # o amigo já recebeu o mapa do anfitrião
		_world.enter_village(_pid, sheet.identity.region, int(campaign.seed))
	EventBus.toast_requested.connect(toast)
	_camera.zoom = Vector2(2, 2)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = VillageMap.SIZE.x * VillageMap.TILE
	_camera.limit_bottom = VillageMap.SIZE.y * VillageMap.TILE
	add_child(_camera)
	_camera.make_current()
	_build_stage()
	_build_hud()
	get_viewport().size_changed.connect(_layout_touch)
	_layout_touch()
	_combat.tick(0.0)
	_draw_player()
	_draw_hud()


## Monta o cenário do mapa atual. Refeito quando o grupo muda de área.
func _build_stage() -> void:
	if _stage != null:
		_stage.free()
	_drawn_map = _world.map
	_stage = Node2D.new()
	add_child(_stage)
	_build_ground()
	var ground := Node2D.new()
	_stage.add_child(ground)
	_build_objects()
	_view = CombatView.new()
	_view.ground = ground
	_view.bodies = _objects
	_stage.add_child(_view)


func _exit_tree() -> void:
	if not GameSession.is_authority():
		GameSession.request("world.exit")
	elif _world.map != null:
		_world.leave()


func _notification(what: int) -> void:
	# No celular o sistema pode fechar o jogo depois de minimizado.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		ModuleRegistry.get_module("save").checkpoint()


func _process(delta: float) -> void:
	_time += delta
	_toast_left -= delta
	_toast.visible = _toast_left > 0.0
	if inventory != null and GameSession.mode == GameSession.Mode.SOLO:
		return  # sozinho, o inventário pausa o jogo
	if dialogue is ExpeditionPanel and GameSession.mode == GameSession.Mode.SOLO:
		return  # sozinho, a escolha da expedição pausa
	_draw_offer()
	if offer_panel != null and GameSession.mode == GameSession.Mode.SOLO:
		_draw_hud()
		return  # sozinho, a escolha também pausa
	_send_input()
	_world.tick(delta)
	_alchemy.tick(delta)
	_combat.tick(delta)
	_companions.tick(delta)
	_network.tick(delta)
	if _world.map == null:  # o anfitrião fechou a exploração ou a conexão caiu
		return_to_lobby()
		return
	if _world.map != _drawn_map or _world.map.exits.size() != _portals.size():
		_close_dialogue()  # quem conversava pode ter mudado de mapa com o grupo
		_build_stage()
	for portal in _portals:
		portal.frame = int(_time * 6) % portal.hframes
	_view.refresh(delta)
	_draw_player()
	_draw_hud()
	if _combat.player(_pid).get("down", false):
		_hint.text = ""
		if defeat_panel == null:
			_show_defeat()
		_draw_defeat()
		return
	if defeat_panel != null:
		_close_defeat()  # um aliado ajudou
	if dialogue != null or inventory != null or offer_panel != null:
		return
	var target := _target()
	_hint.text = "" if target.is_empty() else "E / Usar: " + str(target.label)
	_hold_help(target)
	if Input.is_action_just_pressed("dodge") and _world.actor(_pid).dodge_cooldown <= 0.0:
		GameSession.submit_intent("world.dodge")
	if Input.is_action_just_pressed("swap_weapon"):
		GameSession.submit_intent("combat.swap")
	if Input.is_action_just_pressed("special"):
		GameSession.submit_intent("combat.power")
	if Input.is_action_just_pressed("technique"):
		GameSession.request("combat.technique", {}, func(r: Dictionary) -> void:
			if r.get("error") == "no_alcoholism":
				toast("Falta Alcoolismo para a técnica.")
			elif r.get("error") == "no_companion":
				toast("Nenhum Primordial está com você."))
	for i in _potion_buttons.size():
		if Input.is_action_just_pressed("potion_%d" % (i + 1)):
			drink(i)
	if Input.is_action_just_pressed("inventory"):
		open_inventory()
	elif Input.is_action_just_pressed("interact"):
		interact()


func interact() -> void:
	var target := _target()
	if target.is_empty():
		return
	if target.id == "salao":
		return_to_lobby()
		return
	match target.id:
		"ajudar":
			pass  # é segurando: ver _hold_help()
		"primordial":
			GameSession.request("companions.bond", {}, func(r: Dictionary) -> void:
				if r.ok:
					toast("%s agora anda com você!" % DataRegistry.get_def("companions", r.changes.species).name))
		"uso":
			GameSession.request("combat.use", {}, _on_used)
		"coleta":
			GameSession.request("alchemy.gather", {}, func(r: Dictionary) -> void:
				if r.ok:
					toast("+%d %s" % [r.changes.amount, DataRegistry.get_def("ingredients", r.changes.item).name])
				elif r.error == "full":
					toast("Sua bolsa não cabe mais disso."))
		_:
			if target.id == "masmorra":
				_show_expeditions()
			elif target.id == "arredores" and _expedition() != null:
				_show_confirm("Abandonar a expedição? As perks se perdem, e o grupo todo sai.", _travel.bind(target.id))
			elif target.id in _world.map.exits:
				_travel(target.id)
			else:
				GameSession.request("quests.talk", {"npc": target.id}, func(r: Dictionary) -> void:
					if r.ok:
						_show_dialogue(r.changes))


func _travel(to: String) -> void:
	_close_dialogue()
	GameSession.request("world.travel", {"to": to}, func(r: Dictionary) -> void:
		if r.get("error") == "ally_down":
			toast("Levante seu aliado antes de descer."))


## O andar atual, se o grupo estiver em uma expedição.
func _expedition() -> DungeonMap:
	var dungeon := _world.map as DungeonMap
	return dungeon if dungeon != null and dungeon.expedition != "" else null


func _show_expeditions() -> void:
	_close_dialogue()
	_hint.text = ""
	_touch.hide()
	var panel := ExpeditionPanel.new()
	panel.closed.connect(_close_dialogue)
	panel.chosen.connect(func(id: String) -> void:
		_close_dialogue()
		GameSession.request("world.expedition", {"id": id}))
	_hud.add_child(panel)
	dialogue = panel


## Pergunta antes de uma ação que não tem volta.
func _show_confirm(text: String, action: Callable) -> void:
	_close_dialogue()
	_hint.text = ""
	_touch.hide()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	_hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var label := _label(text, box)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 420
	_menu_button("Ficar", box, _close_dialogue).grab_focus()
	_menu_button("Abandonar", box, action)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dialogue = panel


## Levantar um aliado: vale enquanto o botão ficar apertado.
func _hold_help(target: Dictionary) -> void:
	var holding: bool = target.get("id", "") == "ajudar" and Input.is_action_pressed("interact")
	var p: Dictionary = _combat.player(_pid)
	if p.get("helping", false):
		_hint.text = "Segure... %d s" % ceili(_combat.help_time(_pid) - p.help_time)
	elif not target.is_empty() and target.id == "ajudar":
		_hint.text = "Segure " + _hint.text
	if holding != _sent_help:
		_sent_help = holding
		GameSession.request("combat.help", {"hold": holding})


## Escolha da perk: abre com a oferta e fecha quando o grupo decide.
func _draw_offer() -> void:
	var offer: Dictionary = _combat.blessings.offer
	if offer.is_empty():
		if offer_panel != null:
			offer_panel.queue_free()
			offer_panel = null
			_touch.show()
		return
	if offer_panel == null:
		_show_offer(offer)
	var mine: int = offer.votes.get(_pid, -1)
	var group: int = _world.player_ids().size()
	for i in _offer_votes.size():
		var count: int = offer.votes.values().count(i)
		_offer_votes[i].text = "" if group < 2 or count == 0 else \
			"%d voto%s%s" % [count, "" if count == 1 else "s", ", com o seu" if mine == i else ""]
	if group < 2:
		_offer_note.text = "Vale até o fim da expedição."
	elif offer.votes.is_empty():
		_offer_note.text = "O grupo vota. No empate, vale o voto do anfitrião."
	else:
		_offer_note.text = ("Falta o seu voto: %d s" if mine < 0 else "Esperando o grupo: %d s") % ceili(offer.left)


func _show_offer(offer: Dictionary) -> void:
	_close_dialogue()
	_touch.hide()
	_hint.text = ""
	offer_panel = ColorRect.new()
	(offer_panel as ColorRect).color = Color(0.08, 0.05, 0.12, 0.88)
	_hud.add_child(offer_panel)
	offer_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	offer_panel.add_child(column)
	_label("Escolha um elixir", column).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	_offer_votes.clear()
	var looks := ElixirArt.seeds(offer.get("looks", range(offer.options.size())))
	for i: int in offer.options.size():
		var b := _perk_card(Blessings.info(offer.options[i]), looks[i], row, choose_blessing.bind(i))
		if i == 0:
			b.grab_focus()
	_offer_note = _label("", column)
	_offer_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH


## Cartão de uma opção: elixir, nome, raridade, descrição, vantagem e penalidade.
func _perk_card(info: Dictionary, look: int, row: Node, action: Callable) -> Button:
	var b := _menu_button("", row, action)
	b.custom_minimum_size = CARD
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var art := ElixirArt.create(look)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(art)
	var tint: Color = PerksPage.COLORS[info.rarity]
	PerksPage.text(info.name, box, 16, tint)
	PerksPage.text(PerksPage.RARITIES[info.rarity], box, 8, tint)
	if info.text != "":
		PerksPage.text(info.text, box)
	PerksPage.text(info.gain, box, 8, PerksPage.GAIN)
	if info.loss != "":
		PerksPage.text("Penalidade: " + info.loss, box, 8, PerksPage.LOSS)
	_offer_votes.append(PerksPage.text("", box, 8, Color("ffcb54")))
	for child in box.get_children():
		if child is Label:
			(child as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func choose_blessing(option: int) -> void:
	GameSession.request("combat.choose", {"option": option})
	if GameSession.mode == GameSession.Mode.SOLO:
		_combat.blessings.tick(0.0)  # o jogo está pausado
		_draw_offer()


func _on_used(r: Dictionary) -> void:
	if not r.ok:
		return
	if r.changes.kind == "fonte":
		toast("Vida recuperada!")
		return
	var names := PackedStringArray()
	for item: String in r.changes.items:
		names.append("+%d %s" % [r.changes.items[item], DataRegistry.get_def("ingredients", item).name])
	var rarity: String = r.changes.rarity
	toast(("" if rarity == "comum" else "Baú %s!\n" % PerksPage.RARITIES[rarity].to_lower()) + ", ".join(names))


func open_inventory() -> void:
	if inventory != null or dialogue != null or defeat_panel != null or offer_panel != null:
		return
	_hint.text = ""
	_touch.hide()
	inventory = InventoryPanel.new()
	inventory.closed.connect(func() -> void:
		inventory = null
		_touch.show())
	_hud.add_child(inventory)


func drink(slot: int) -> void:
	GameSession.request("alchemy.drink", {"slot": slot}, func(r: Dictionary) -> void:
		if r.ok:
			var combo: String = r.changes.effect.id
			toast(r.changes.effect.name + (": " + str(DataRegistry.get_def("combos", combo).name) if DataRegistry.has_def("combos", combo) else ""))
		elif DRINK_ERRORS.has(r.error):
			toast(DRINK_ERRORS[r.error]))


## Aviso curto no alto da tela.
func toast(text: String) -> void:
	_toast.text = text
	_toast_left = 2.0


func choose(option: int) -> void:
	GameSession.request("quests.choose", {"option": option}, func(r: Dictionary) -> void:
		if r.ok and not r.changes.ended:
			_show_dialogue(r.changes)
			return
		_close_dialogue()
		ModuleRegistry.get_module("save").checkpoint())


func recover() -> void:
	GameSession.request("combat.recover", {}, func(r: Dictionary) -> void:
		if r.ok:
			_close_defeat())


func _close_defeat() -> void:
	if defeat_panel != null:
		defeat_panel.queue_free()
		defeat_panel = null
		_touch.show()


## Tocar numa criatura faz dela o alvo prioritário; tocar nela de novo desfaz.
## Toques no vazio não contam, porque os botões da direita também passam por aqui.
func _unhandled_input(event: InputEvent) -> void:
	if dialogue is ExpeditionPanel and event.is_action_pressed("ui_cancel"):
		_close_dialogue()
		return
	if inventory != null and event.is_action_pressed("ui_cancel"):
		inventory.close()
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if dialogue != null or defeat_panel != null or inventory != null or offer_panel != null or event.position.x < get_viewport_rect().size.x * _stick.width_ratio:
		return
	var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
	var best := ""
	var best_distance := TAP_RADIUS
	for e: Dictionary in _combat.enemies.values():
		var distance := point.distance_to(e.pos + Vector2(0, -5))
		if e.state != _combat.State.DEFEATED and distance < best_distance:
			best = e.id
			best_distance = distance
	if best != "":
		var same: bool = _combat.player(_pid).get("target", "") == best
		GameSession.submit_intent("combat.target", {"id": "" if same else best})


func return_to_lobby() -> void:
	if _leaving:
		return
	_leaving = true
	ModuleRegistry.get_module("save").checkpoint()
	get_tree().change_scene_to_file(LOBBY_SCENE)


## Só envia quando a direção muda; o host repete o último valor.
func _send_input() -> void:
	var dir := Vector2.ZERO
	var run := false
	if dialogue == null and defeat_panel == null and inventory == null and offer_panel == null:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		run = Input.is_key_pressed(KEY_SHIFT)
		if dir == Vector2.ZERO:
			dir = _stick.direction
			run = dir.length() > 0.9
	if dir.is_equal_approx(_sent_dir) and run == _sent_run:
		return
	if GameSession.submit_intent("world.input", {"dir": [dir.x, dir.y], "run": run}).ok:
		_sent_dir = dir
		_sent_run = run


func _target() -> Dictionary:
	var ally: String = _combat.downed_ally(_pid)
	if ally != "":
		return {"id": "ajudar", "label": "Levantar " + str(ModuleRegistry.get_module("character").sheet(ally).identity.name)}
	for npc: String in _world.map.npcs:
		if _world.is_near_npc(_pid, npc):
			return {"id": npc, "label": DataRegistry.get_def("npcs", npc).name}
	var exit: String = _world.near_exit(_pid)
	if exit != "":
		return {"id": exit, "label": "Abandonar expedição" if exit == "arredores" and _expedition() != null else EXIT_LABELS[exit]}
	var feature: Dictionary = _world.near_feature(_pid)
	match feature.get("kind", ""):
		"bau":
			return {"id": "uso", "label": "Abrir baú"}
		"fonte":
			return {"id": "uso", "label": "Beber da fonte"}
		"primordial":
			if _quests.species_to_bond(_pid) == feature.species:
				return {"id": "primordial", "label": "Oferecer cuscuz a " + str(DataRegistry.get_def("companions", feature.species).name)}
	var resource: Dictionary = _alchemy.near_resource(_pid)
	if not resource.is_empty():
		return {"id": "coleta", "label": "Colher " + str(DataRegistry.get_def("ingredients", resource.item).name)}
	return {}


func _draw_player() -> void:
	var a: Dictionary = _world.actor(_pid)
	if a.is_empty():
		return
	_camera.position = a.position
	_player.refresh(_time)
	_draw_friends()
	var target: Dictionary = _combat.enemies.get(_combat.player(_pid).get("target", ""), {})
	_marker.visible = not target.is_empty() and target.state != _combat.State.DEFEATED
	if _marker.visible:
		_marker.position = target.pos + Vector2(0, -24)
	_draw_features()
	_draw_followers()
	for cell: Vector2i in _plants:
		_plants[cell].visible = _alchemy.is_grown(cell)


func _draw_friends() -> void:
	for pid: String in _friends.keys():
		if _world.actor(pid).is_empty():
			_friends[pid].remove()
			_friends.erase(pid)
	for pid: String in _world.player_ids():
		if pid == _pid or not ModuleRegistry.get_module("character").has_character(pid):
			continue
		if not _friends.has(pid):
			_friends[pid] = PlayerView.create(pid, _objects)
		_friends[pid].refresh(_time)


func _draw_features() -> void:
	for cell: Vector2i in _gates:
		_gates[cell].visible = _world.map.blocked.has(cell)
	for cell: Vector2i in _world.map.features:
		var feature: Dictionary = _world.map.features[cell]
		if not _features.has(cell):
			var s := Sprite2D.new()
			var spirit: bool = feature.kind == "primordial"
			s.texture = load("res://assets/primordiais/%s.png" % feature.species if spirit else FEATURE_ART[feature.kind])
			s.hframes = 7 if spirit else 1
			s.offset = Vector2(0, -5 if spirit else -8)
			s.position = VillageMap.center_of(cell)
			_objects.add_child(s)
			_features[cell] = s
		var node: Sprite2D = _features[cell]
		if feature.kind == "primordial":
			node.frame = int(_time * 6) % 4
			node.visible = _quests.species_to_bond(_pid) == feature.species
		else:
			node.modulate = Color(0.5, 0.5, 0.55) if feature.used else Color.WHITE


func _draw_followers() -> void:
	for pid: String in _follower_nodes:
		_follower_nodes[pid].visible = _companions.followers.has(pid)
	for pid: String in _companions.followers:
		var species: String = _companions.active(pid)
		if species == "":
			continue
		if not _follower_nodes.has(pid):
			var s := Sprite2D.new()
			s.texture = load("res://assets/primordiais/%s.png" % species)
			s.hframes = 7
			s.offset = Vector2(0, -5)
			_objects.add_child(s)
			_follower_nodes[pid] = s
		var f: Dictionary = _companions.followers[pid]
		var node: Sprite2D = _follower_nodes[pid]
		node.position = f.pos
		node.flip_h = f.facing_left
		node.frame = 4 + int(f.since_attack * 10) if f.since_attack < 0.3 else int(_time * 6) % 4


## Chão de pedra sobre fundo escuro, com parede em volta de tudo que é pisável.
func _build_dungeon_ground(tiles: TileSet) -> void:
	var back := ColorRect.new()
	back.color = Color("120d1c")
	back.size = Vector2(VillageMap.SIZE * VillageMap.TILE)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(back)
	var walls := {}
	for cell: Vector2i in _world.map.plaza:
		for step in NEIGHBORS:
			if not _world.map.plaza.has(cell + step):
				walls[cell + step] = true
	for cell: Vector2i in walls:
		_wall_at(cell, _stage)
	_add_layer(tiles, "pedra", _world.map.plaza)


func _wall_at(cell: Vector2i, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = WALL
	s.position = VillageMap.center_of(cell)
	parent.add_child(s)
	return s


func _build_ground() -> void:
	if _expedition() != null:
		ExpeditionArt.build_ground(_expedition(), _stage)
		return
	var folder := "res://assets/tilesets/%s/" % _world.map.region_id
	var tiles: TileSet = load(folder + "terrenos.tres")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "manifest.json"))
	for i in manifest.masks.size():
		_masks[int(manifest.masks[i])] = i
	if _world.map.area == "masmorra":
		_build_dungeon_ground(tiles)
		return
	var all := {}
	for y in VillageMap.SIZE.y:
		for x in VillageMap.SIZE.x:
			all[Vector2i(x, y)] = true
	_add_layer(tiles, "grama", all, true)
	_add_layer(tiles, "areia", _world.map.shore)
	_add_layer(tiles, "terra", _world.map.paths)
	_add_layer(tiles, "agua", _world.map.water)
	_add_layer(tiles, "pedra", _world.map.plaza)


func _add_layer(tiles: TileSet, terrain: String, cells: Dictionary, solid := false) -> void:
	var layer := TileMapLayer.new()
	layer.tile_set = tiles
	_stage.add_child(layer)
	for cell: Vector2i in cells:
		var i: int = _masks[255 if solid else mask_for(cells, cell)]
		layer.set_cell(cell, TERRAIN[terrain], Vector2i(0, i) if terrain == "agua" else Vector2i(i % 8, floori(i / 8.0)))


## Vizinhos iguais em bits. Um canto só conta se os dois lados dele contarem.
static func mask_for(cells: Dictionary, cell: Vector2i) -> int:
	var mask := 0
	for bit: int in [0, 2, 4, 6]:
		if cells.has(cell + NEIGHBORS[bit]):
			mask |= 1 << bit
	for bit: int in [1, 3, 5, 7]:
		var sides := (1 << (bit - 1)) | (1 << ((bit + 1) % 8))
		if (mask & sides) == sides and cells.has(cell + NEIGHBORS[bit]):
			mask |= 1 << bit
	return mask


func _build_objects() -> void:
	_objects = Node2D.new()
	_objects.y_sort_enabled = true
	_stage.add_child(_objects)
	var folder := "res://assets/tilesets/%s/" % _world.map.region_id
	for corner: Vector2i in _world.map.houses:
		_add_prop(load(folder + "casa.png"), corner, 3)
	for corner: Vector2i in _world.map.trees:
		_add_prop(load(folder + "arvore.png"), corner, 2)
	_portals.clear()
	for id: String in _world.map.exits:
		var portal := Sprite2D.new()
		portal.texture = PORTAL
		portal.hframes = 4
		portal.offset = Vector2(0, -24)
		portal.position = VillageMap.center_of(_world.map.exits[id])
		if _expedition() != null:
			ExpeditionArt.dress_exit(portal, id)
		_objects.add_child(portal)
		_portals.append(portal)
	_features.clear()
	_follower_nodes.clear()
	_gates.clear()
	if _world.map is DungeonMap:
		for room in (_world.map as DungeonMap).rooms:
			if room.kind in DungeonMap.FIGHTS:
				for cell: Vector2i in room.doors:
					_gates[cell] = _wall_at(cell, _objects)
					if _expedition() != null:
						_gates[cell].texture = ExpeditionArt.piece(_expedition(), "porta_fechada")
	_plants.clear()
	for cell: Vector2i in _world.map.resources:
		var plant := Sprite2D.new()
		plant.texture = load("res://assets/ingredients/%s.png" % _world.map.resources[cell])
		plant.position = VillageMap.center_of(cell)
		plant.offset = Vector2(0, -4)
		_objects.add_child(plant)
		_plants[cell] = plant
	for npc_id: String in _world.map.npcs:
		var npc := AnimatedSprite2D.new()
		npc.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(DataRegistry.get_def("npcs", npc_id)))
		npc.offset = Vector2(0, -6)
		npc.position = VillageMap.center_of(_world.map.npcs[npc_id])
		_objects.add_child(npc)
		npc.play("idle_down")
	_friends.clear()
	_player = PlayerView.create(_pid, _objects)
	_marker = Sprite2D.new()
	_marker.texture = load("res://assets/ui/seta_direita.png")
	_marker.rotation = PI / 2.0
	_marker.scale = Vector2(0.6, 0.6)
	_stage.add_child(_marker)


## A base do sprite fica na posição do nó, que é o que ordena a profundidade.
func _add_prop(texture: Texture2D, corner: Vector2i, cells: int) -> void:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = Vector2(0, -cells * VillageMap.TILE)
	s.position = Vector2(corner.x, corner.y + cells) * VillageMap.TILE
	_objects.add_child(s)


func _build_hud() -> void:
	add_child(_hud)
	add_child(_brega)
	_stick.width_ratio = 0.5
	_hud.add_child(_stick)
	var margin := SafeArea.margins(get_viewport_rect().size)
	var corner := Vector2(margin.x + 8, margin.y + 8)
	_info = _label("", _hud)
	_info.position = corner
	_hearts = HeartsBar.new().setup(HeartsBar.HEART, Color("e2405a"))
	_hearts.position = corner + Vector2(4, 42)
	_hud.add_child(_hearts)
	_shields = HeartsBar.new().setup(HeartsBar.SHIELD, Color("6fb7ee"))
	_shields.position = corner + Vector2(4, 56)
	_hud.add_child(_shields)
	_alcoholism_bar = _bar("energia", corner + Vector2(0, 70))
	_alcoholism = _label("", _hud)
	_alcoholism.position = corner + Vector2(100, 70)
	_alcoholism.add_theme_font_size_override("font_size", 8)
	_xp_bar = _bar("xp", corner + Vector2(0, 84))
	_effects = _label("", _hud)
	_effects.position = corner + Vector2(0, 122)
	_objective = _label("", _hud)
	_objective.position = corner + Vector2(0, 100)
	_objective.size = Vector2(250, 20)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.add_theme_font_size_override("font_size", 8)
	_objective.add_theme_color_override("font_color", Color("ffcb54"))
	_effects.add_theme_font_size_override("font_size", 8)
	_toast = _label("", _hud)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = margin.y + 60
	_toast.add_theme_color_override("font_color", Color("ffcb54"))
	_hint = _label("", _hud)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -28
	_hud.add_child(_touch)
	_touch_button("toque_habilidade", "dodge", "Esquiva")
	_touch_button("toque_interagir", "interact", "Usar")
	_power = _touch_button("toque_ataque", "special", "Poder")
	var power_icon := PowerArt.icon(ModuleRegistry.get_module("character").power(_pid))
	if power_icon != null:
		_power.texture_normal = load("res://assets/ui/atalho.png")
		_power.get_child(0).position = Vector2(-12, 24)
		var face := Sprite2D.new()
		face.texture = power_icon
		face.position = Vector2(12, 12)
		_power.add_child(face)
	_tech = _touch_button("toque_habilidade", "technique", "Técnica")
	_swap = _touch_button("toque_ataque", "swap_weapon", "Arma")
	_swap.texture_normal = load("res://assets/ui/atalho.png")
	_swap_icon = Sprite2D.new()
	_swap_icon.position = Vector2(12, 12)
	_swap.add_child(_swap_icon)
	for i in _alchemy.SLOTS:
		var b := _touch_button("atalho", "potion_%d" % (i + 1), "")
		b.scale = Vector2(1.5, 1.5)
		var icon := Sprite2D.new()
		icon.position = Vector2(12, 12)
		b.add_child(icon)
		b.get_child(0).position = Vector2(-12, 24)  # doses ou espera
		_potion_buttons.append(b)
	_bag = _touch_button("atalho", "inventory", "Bolsa")
	_bag.scale = Vector2(1.5, 1.5)
	_bag.get_child(0).position = Vector2(-12, 24)
	var bag_icon := Sprite2D.new()
	bag_icon.texture = load("res://assets/ui/icone_inventario.png")
	bag_icon.position = Vector2(12, 12)
	_bag.add_child(bag_icon)


func _bar(art: String, pos: Vector2) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = load("res://assets/ui/barra_%s.png" % art)
	b.texture_progress = load("res://assets/ui/preenchimento_%s.png" % art)
	b.texture_progress_offset = Vector2(4, 3)
	b.position = pos
	b.max_value = 1.0
	b.step = 0.001
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(b)
	return b


func _draw_hud() -> void:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var level := int(sheet.progression.level)
	var place: String = DataRegistry.get_def("regions", _world.map.region_id).name
	place = AREA_NAMES.get(_world.map.area, "") + place
	var floor_map := _expedition()
	if floor_map != null:
		place = "%s: andar %d" % [floor_map.definition().name, floor_map.floor_number]
	_objective.text = _quests.objective(_pid)
	_info.text = "%s  Nv %d\n%s" % [sheet.identity.name, level, place]
	var p: Dictionary = _combat.player(_pid)
	_hearts.show_points(p.get("hp", 0.0), int(p.get("max_hp", 0)))
	_shields.show_points(p.get("shield", 0.0), int(p.get("max_shield", 0)))
	_alcoholism_bar.value = p.get("alcoholism", 0.0) / float(p.get("max_alcoholism", 1))
	_alcoholism.text = "Alcoolismo %d/%d" % [int(p.get("alcoholism", 0.0)), int(p.get("max_alcoholism", 0))]
	_xp_bar.value = float(sheet.progression.xp) / CharacterRules.xp_goal(level)
	_swap_icon.texture = load("res://assets/weapons/mao/%s.png" % _combat.weapon(_pid).sprite)
	var potions: Array = _alchemy.potions(_pid)
	for i in _potion_buttons.size():
		var potion: Dictionary = potions[i]
		var wait: float = _alchemy.cooldown_left(_pid, i)
		var icon: Sprite2D = _potion_buttons[i].get_child(1)
		icon.texture = FlaskArt.icon(potion.flask, Color(_alchemy.COLORS[int(potion.color)]))
		icon.modulate = Color.WHITE if wait <= 0.0 and int(potion.doses) > 0 else Color(0.35, 0.35, 0.4)
		(_potion_buttons[i].get_child(0) as Label).text = "%ds" % ceili(wait) if wait > 0.0 else "x%d" % int(potion.doses)
	var lines := PackedStringArray()
	for pid: String in _world.player_ids():
		var ally: Dictionary = _combat.player(pid)
		if pid != _pid and not ally.is_empty():
			lines.append("%s: %s" % [ModuleRegistry.get_module("character").sheet(pid).identity.name,
				"caiu!" if ally.down else "vida %s de %s" % [CharacterRules.hearts_text(ceili(ally.hp)), CharacterRules.hearts_text(ally.max_hp)]])
	var species: String = _companions.active(_pid)
	if species != "":
		lines.append("%s Nv %d" % [DataRegistry.get_def("companions", species).name, int(_companions.bonded(_pid, species).level)])
	var active: bool = p.get("power", "") != ""
	var rest: float = p.get("power_rest", 0.0)
	(_power.get_child(0) as Label).text = "%ds" % ceili(rest) if rest > 0.0 else "Poder"
	_power.self_modulate = Color("ffcb54") if active else (Color(0.4, 0.4, 0.45) if rest > 0.0 else Color.WHITE)
	var spec: String = _combat.specs.equipped(_pid)[0]
	_tech.visible = spec != "" and _combat.specs.level(_pid, spec) >= 2
	if _tech.visible:
		var tech_rest: float = p.get("tech_rest", 0.0)
		var ready: bool = tech_rest <= 0.0 and p.get("alcoholism", 0.0) >= float(Specs.def(spec).technique.cost)
		(_tech.get_child(0) as Label).text = "%ds" % ceili(tech_rest) if tech_rest > 0.0 else "Técnica"
		_tech.self_modulate = Color.WHITE if ready else Color(0.4, 0.4, 0.45)
	if active:
		lines.append("%s %ds" % [RacePowers.def(p.power).name, ceili(minf(p.power_left, RacePowers.time_of(p)))])
	if p.get("after", "") != "":
		lines.append("%s %ds" % [RacePowers.def(p.after).after.name, ceili(p.after_left)])
	for pick: Array in _combat.blessings.picks:
		var info := Blessings.info(pick)
		lines.append(info.name if Blessings.is_perk(pick) else info.gain)
	_brega.refresh(_world.player_ids().any(func(pid: String) -> bool: return _combat.player(pid).get("copied", false)))
	for effect: Dictionary in _alchemy.effects(_pid):
		lines.append("%s %ds" % [effect.name, ceili(float(effect.left))])
	_effects.text = "\n".join(lines)


func _show_defeat() -> void:
	_touch.hide()
	_close_dialogue()
	defeat_panel = ColorRect.new()
	(defeat_panel as ColorRect).color = Color(0.08, 0.05, 0.12, 0.8)
	_hud.add_child(defeat_panel)
	defeat_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	defeat_panel.add_child(column)
	var title := _label("Você caiu!", column)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note := _label("Nada se perdeu, fora a pose.", column)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_recover_button = _menu_button("Acordar na vila", column, recover)
	_recover_button.custom_minimum_size.x = 300
	_recover_button.grab_focus()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH


## Com um aliado de pé, o caído espera ajuda antes de poder se levantar sozinho.
func _draw_defeat() -> void:
	var wait: float = _combat.rise_wait(_pid)
	_recover_button.disabled = wait > 0.0
	if wait < 0.0:
		_recover_button.text = "Acordar na vila"
	else:
		_recover_button.text = "Levantar" if wait == 0.0 else "Espere ajuda: %d s" % ceili(wait)


func _menu_button(text: String, parent: Node, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("hover", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.add_theme_stylebox_override("disabled", load("res://assets/ui/botao_desativado.tres"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## TouchScreenButton aceita um dedo no analógico e outro no botão ao mesmo tempo.
func _touch_button(art: String, action: String, text: String) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = load("res://assets/ui/%s.png" % art)
	b.scale = Vector2(1.75, 1.75)
	b.action = action
	_touch.add_child(b)
	var l := _label(text, b)
	l.add_theme_font_size_override("font_size", 8)
	l.position = Vector2(-8, 32)
	l.size.x = 48
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _layout_touch() -> void:
	var view := get_viewport_rect().size
	var margin := SafeArea.margins(view)
	var corner := view - Vector2(margin.z, margin.w)
	(_touch.get_child(0) as Node2D).position = corner - Vector2(76, 88)
	(_touch.get_child(1) as Node2D).position = corner - Vector2(156, 88)
	_swap.position = corner - Vector2(69, 168)
	_power.position = corner - Vector2(156, 172)
	_tech.position = corner - Vector2(236, 88)
	# Poções no alto à direita, com a bolsa na ponta.
	for i in _potion_buttons.size():
		_potion_buttons[i].position = Vector2(corner.x - 278 + i * 46, margin.y + 8)
	_bag.position = Vector2(corner.x - 44, margin.y + 8)


func _label(text: String, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("f4e7c9"))
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _show_dialogue(view: Dictionary) -> void:
	_close_dialogue()
	_hint.text = ""
	_touch.hide()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	panel.custom_minimum_size.x = 560
	_hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_label(DataRegistry.get_def("npcs", view.npc).name, box).add_theme_color_override("font_color", Color("ffcb54"))
	var text := _label(view.text, box)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 536
	for i: int in view.options.size():
		var b := _menu_button(view.options[i], box, choose.bind(i))
		if i == 0:
			b.grab_focus()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -8 - SafeArea.margins(get_viewport_rect().size).w
	dialogue = panel


func _close_dialogue() -> void:
	if dialogue != null:
		dialogue.queue_free()
		dialogue = null
		_touch.show()
