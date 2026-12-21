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
	"masmorra": "Entrar nas ruínas", "atalho": "Sair das ruínas"}
const AREA_NAMES := {"arredores": "Arredores de ", "masmorra": "Ruínas de "}
const FEATURE_ART := {"bau": "res://assets/lobby/bau.png", "fonte": "res://assets/lobby/alquimia.png"}
const WALL := preload("res://assets/lobby/parede.png")
const FACING := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const WEAPON_FRAMES := 12
const WEAPON_FPS := 16.0
const DRINK_ERRORS := {"cooldown": "Essa poção ainda está voltando.", "empty": "Frasco vazio. Prepare mais na bolsa.",
	"too_many_effects": "Só dois elixires por vez."}
const TAP_RADIUS := 18.0  # distância do toque até a criatura, no mundo

var dialogue: Control = null
var defeat_panel: Control = null
var inventory: InventoryPanel = null

var _world: GameModule = ModuleRegistry.get_module("world")
var _pid: String = GameSession.local_player_id
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _stage: Node2D
var _drawn_map: VillageMap
var _view: CombatView
var _marker: Sprite2D
var _objects: Node2D
var _player: AnimatedSprite2D
var _held: Sprite2D
var _camera := Camera2D.new()
var _portals: Array[Sprite2D] = []
var _hud := CanvasLayer.new()
var _stick := TouchStick.new()
var _touch := Node2D.new()
var _hint: Label
var _info: Label
var _hp_bar: TextureProgressBar
var _xp_bar: TextureProgressBar
var _swap: TouchScreenButton
var _swap_icon: Sprite2D
var _potion_buttons: Array[TouchScreenButton] = []
var _bag: TouchScreenButton
var _effects: Label
var _toast: Label
var _toast_left := 0.0
var _plants: Dictionary = {}  # célula -> Sprite2D
var _copies: Array[AnimatedSprite2D] = []
var _companions: GameModule = ModuleRegistry.get_module("companions")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _gates: Dictionary = {}     # célula -> Sprite2D da passagem fechada
var _features: Dictionary = {}  # célula -> Sprite2D
var _follower_nodes: Dictionary = {}  # player_id -> Sprite2D
var _objective: Label
var _masks: Dictionary = {}
var _sent_dir := Vector2.ZERO
var _sent_run := false
var _time := 0.0


func _ready() -> void:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var campaign: Dictionary = ModuleRegistry.get_module("save").campaign
	_world.enter_village(_pid, sheet.identity.region, int(campaign.seed))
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
	_build_objects(ModuleRegistry.get_module("character").sheet(_pid).identity)
	_view = CombatView.new()
	_view.bodies = _objects
	_stage.add_child(_view)


func _exit_tree() -> void:
	if _world.map != null:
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
	_send_input()
	_world.tick(delta)
	_alchemy.tick(delta)
	_combat.tick(delta)
	_companions.tick(delta)
	if _world.map != _drawn_map or _world.map.exits.size() != _portals.size():
		_build_stage()
	for portal in _portals:
		portal.frame = int(_time * 6) % 4
	_view.refresh(delta)
	_draw_player()
	_draw_hud()
	if _combat.player(_pid).get("down", false):
		_hint.text = ""
		if defeat_panel == null:
			_show_defeat()
		return
	if dialogue != null or inventory != null:
		return
	var target := _target()
	_hint.text = "" if target.is_empty() else "E / Usar: " + str(target.label)
	if Input.is_action_just_pressed("dodge") and _world.actor(_pid).dodge_cooldown <= 0.0:
		GameSession.submit_intent("world.dodge")
	if Input.is_action_just_pressed("swap_weapon"):
		GameSession.submit_intent("combat.swap")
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
	if target.id == "primordial":
		var bond := GameSession.submit_intent("companions.bond")
		if bond.ok:
			toast("%s agora anda com você!" % DataRegistry.get_def("companions", bond.changes.species).name)
		return
	if target.id == "uso":
		var used := GameSession.submit_intent("combat.use")
		if used.ok and used.changes.kind == "fonte":
			toast("Vida recuperada!")
		elif used.ok:
			var names := PackedStringArray()
			for item: String in used.changes.items:
				names.append("+%d %s" % [used.changes.items[item], DataRegistry.get_def("ingredients", item).name])
			toast(", ".join(names))
		return
	if target.id == "coleta":
		var found := GameSession.submit_intent("alchemy.gather")
		if found.ok:
			toast("+%d %s" % [found.changes.amount, DataRegistry.get_def("ingredients", found.changes.item).name])
		elif found.error == "full":
			toast("Sua bolsa não cabe mais disso.")
		return
	if target.id in _world.map.exits:
		GameSession.submit_intent("world.travel", {"to": target.id})
		return
	var r := GameSession.submit_intent("quests.talk", {"npc": target.id})
	if r.ok:
		_show_dialogue(r.changes)


func open_inventory() -> void:
	if inventory != null or dialogue != null or defeat_panel != null:
		return
	_hint.text = ""
	_touch.hide()
	inventory = InventoryPanel.new()
	inventory.closed.connect(func() -> void:
		inventory = null
		_touch.show())
	_hud.add_child(inventory)


func drink(slot: int) -> void:
	var r := GameSession.submit_intent("alchemy.drink", {"slot": slot})
	if r.ok:
		var combo: String = r.changes.effect.id
		toast(r.changes.effect.name + (": " + str(DataRegistry.get_def("combos", combo).name) if DataRegistry.has_def("combos", combo) else ""))
	elif DRINK_ERRORS.has(r.error):
		toast(DRINK_ERRORS[r.error])


## Aviso curto no alto da tela.
func toast(text: String) -> void:
	_toast.text = text
	_toast_left = 2.0


func choose(option: int) -> void:
	var r := GameSession.submit_intent("quests.choose", {"option": option})
	if r.ok and not r.changes.ended:
		_show_dialogue(r.changes)
		return
	_close_dialogue()
	ModuleRegistry.get_module("save").checkpoint()


func recover() -> void:
	if GameSession.submit_intent("combat.recover").ok:
		defeat_panel.queue_free()
		defeat_panel = null
		_touch.show()


## Tocar numa criatura faz dela o alvo prioritário; tocar nela de novo desfaz.
## Toques no vazio não contam, porque os botões da direita também passam por aqui.
func _unhandled_input(event: InputEvent) -> void:
	if inventory != null and event.is_action_pressed("ui_cancel"):
		inventory.close()
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if dialogue != null or defeat_panel != null or inventory != null or event.position.x < get_viewport_rect().size.x * _stick.width_ratio:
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
	ModuleRegistry.get_module("save").checkpoint()
	get_tree().change_scene_to_file(LOBBY_SCENE)


## Só envia quando a direção muda; o host repete o último valor.
func _send_input() -> void:
	var dir := Vector2.ZERO
	var run := false
	if dialogue == null and defeat_panel == null and inventory == null:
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
	for npc: String in _world.map.npcs:
		if _world.is_near_npc(_pid, npc):
			return {"id": npc, "label": DataRegistry.get_def("npcs", npc).name}
	var exit: String = _world.near_exit(_pid)
	if exit != "":
		return {"id": exit, "label": EXIT_LABELS[exit]}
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
	_player.position = a.position
	_camera.position = a.position
	var dodging: bool = a.dodge_left > 0.0
	var moving: bool = dodging or a.dir != Vector2.ZERO
	var p: Dictionary = _combat.player(_pid)
	var attacking: bool = p.get("attack_left", 0.0) > 0.0
	var facing: String = a.facing
	if attacking:
		facing = CharacterSpriteBuilder.direction_from_vector(p.attack_dir, facing)
	if p.get("down", false):
		_player.play("queda_down")
	elif attacking and not dodging:
		_player.play("atacar_" + facing)
	else:
		_player.play(("walk_" if moving else "idle_") + facing)
	_draw_weapon(p, facing, dodging)
	var target: Dictionary = _combat.enemies.get(p.get("target", ""), {})
	_marker.visible = not target.is_empty() and target.state != _combat.State.DEFEATED
	if _marker.visible:
		_marker.position = target.pos + Vector2(0, -24)
	_player.speed_scale = 2.0 if dodging else (1.4 if a.run else 1.0)
	_player.modulate.a = 0.6 if dodging else (0.35 if _alchemy.has_visual(_pid, "fantasma") else 1.0)
	_player.scale = Vector2.ONE * (1.7 if _alchemy.has_visual(_pid, "gigante") else 1.0)
	var copies: bool = _alchemy.has_visual(_pid, "copias")
	for i in _copies.size():
		var copy := _copies[i]
		copy.visible = copies
		if copies:
			copy.position = a.position + Vector2.from_angle(_time * 1.5 + TAU * i / _copies.size()) * 26.0
			copy.play(_player.animation)
	_draw_features()
	_draw_followers()
	for cell: Vector2i in _plants:
		_plants[cell].visible = _alchemy.is_grown(cell)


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


## Arma na mão fora da vila. No ataque, a animação começa no quadro do golpe,
## porque o dano já foi aplicado pelo host.
func _draw_weapon(p: Dictionary, facing: String, dodging: bool) -> void:
	_held.visible = _world.map.area != "vila" and not dodging and not p.get("down", false)
	if not _held.visible:
		return
	var weapon: Dictionary = _combat.weapon(_pid)
	var frame := int(weapon.strike_frame) + int(p.get("since_attack", 10.0) * WEAPON_FPS)
	var dir: Vector2 = FACING[facing]
	if frame < WEAPON_FRAMES:
		dir = p.attack_dir
	else:
		frame = 0
	_held.texture = load("res://assets/weapons/ataque/%s.png" % weapon.sprite)
	_held.frame = frame
	_held.rotation = dir.angle()
	# O desenho aponta para a direita; à esquerda ele é virado para não ficar de ponta-cabeça.
	_held.flip_v = dir.x < 0.0
	_held.show_behind_parent = dir.y < -0.5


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


func _build_objects(identity: Dictionary) -> void:
	_objects = Node2D.new()
	_objects.y_sort_enabled = true
	_stage.add_child(_objects)
	var folder := "res://assets/tilesets/%s/" % _world.map.region_id
	for corner: Vector2i in _world.map.houses:
		_add_prop(load(folder + "casa.png"), corner, 3)
	for corner: Vector2i in _world.map.trees:
		_add_prop(load(folder + "arvore.png"), corner, 2)
	_portals.clear()
	for cell: Vector2i in _world.map.exits.values():
		var portal := Sprite2D.new()
		portal.texture = PORTAL
		portal.hframes = 4
		portal.offset = Vector2(0, -24)
		portal.position = VillageMap.center_of(cell)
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
	_player = AnimatedSprite2D.new()
	_player.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	CharacterSpriteBuilder.merge(_player.sprite_frames,
		CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity)))
	_player.offset = Vector2(0, -6)
	_objects.add_child(_player)
	_copies.clear()
	for i in 3:
		var copy := AnimatedSprite2D.new()
		copy.sprite_frames = _player.sprite_frames
		copy.offset = _player.offset
		copy.modulate.a = 0.6
		_objects.add_child(copy)
		_copies.append(copy)
	_held = Sprite2D.new()
	_held.texture = load("res://assets/weapons/ataque/espada.png")
	_held.hframes = WEAPON_FRAMES
	_held.centered = false
	_held.offset = Vector2(-10, -16)  # o cabo fica na mão
	_held.position = Vector2(0, -5)
	_player.add_child(_held)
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
	_stick.width_ratio = 0.5
	_hud.add_child(_stick)
	var margin := SafeArea.margins(get_viewport_rect().size)
	var corner := Vector2(margin.x + 8, margin.y + 8)
	_info = _label("", _hud)
	_info.position = corner
	_hp_bar = _bar("vida", corner + Vector2(0, 38))
	_xp_bar = _bar("xp", corner + Vector2(0, 54))
	_effects = _label("", _hud)
	_effects.position = corner + Vector2(0, 92)
	_objective = _label("", _hud)
	_objective.position = corner + Vector2(0, 70)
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
	_objective.text = _quests.objective(_pid)
	_info.text = "%s  Nv %d\n%s" % [sheet.identity.name, level, place]
	var p: Dictionary = _combat.player(_pid)
	_hp_bar.value = p.get("hp", 1.0) / float(p.get("max_hp", 1))
	_xp_bar.value = float(sheet.progression.xp) / CharacterRules.xp_to_next(level)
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
	var species: String = _companions.active(_pid)
	if species != "":
		lines.append("%s Nv %d" % [DataRegistry.get_def("companions", species).name, int(_companions.bonded(_pid, species).level)])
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
	_menu_button("Acordar na vila", column, recover).grab_focus()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH


func _menu_button(text: String, parent: Node, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("hover", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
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
