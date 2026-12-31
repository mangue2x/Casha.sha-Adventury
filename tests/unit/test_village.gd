extends TestCase
## Módulos 04 e 08: vila, movimento, esquiva e conversas.

const REGIONS := ["ardor", "ludegreens", "piratobas"]

var _seq := 0


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Jogador com personagem, dentro da vila, sem campanha em disco.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var character := ModuleRegistry.get_module("character")
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_world().enter_village(pid, "ardor", 99)
	return pid


func test_village_is_deterministic() -> void:
	var a := VillageMap.generate("ardor", 5)
	var b := VillageMap.generate("ardor", 5)
	check_eq(a.trees, b.trees)
	check_eq(a.houses, b.houses)
	check_eq(a.blocked, b.blocked)
	check(a.trees != VillageMap.generate("ardor", 6).trees, "seeds diferentes deram a mesma vila")


func test_everything_is_reachable() -> void:
	for region: String in REGIONS:
		for s in 60:
			var m := VillageMap.generate(region, s)
			check(m.is_free(VillageMap.SPAWN_CELL), "entrada bloqueada")
			var seen := m.reachable_from(VillageMap.SPAWN_CELL)
			var where := "%s seed %d: " % [region, s]
			for t: Vector2i in [VillageMap.PORTAL_CELL + Vector2i.DOWN, VillageMap.GATE_CELL, VillageMap.PIER.position]:
				check(seen.has(t), where + "%s inalcançável" % t)
			check_eq(m.places.size(), VillageMap.places_of(region).size() + 1)  # e o Bora Bora
			for id: String in m.places:
				check(seen.has(m.places[id]), where + "porta de %s inalcançável" % id)
			for npc: String in m.npcs:
				var near := false
				for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					near = near or seen.has(m.npcs[npc] + step)
				check(near, where + "%s inalcançável" % npc)


func test_nobody_leaves_through_the_forest() -> void:
	var m := VillageMap.generate("ludegreens", 7)
	for cell: Vector2i in m.reachable_from(VillageMap.SPAWN_CELL):
		var inside := Rect2i(Vector2i.ONE, m.size - Vector2i(2, 2)).has_point(cell)
		check(inside and (cell.y >= VillageMap.GATE_TOP or cell.x > 12), "saída pela mata em %s" % cell)


func test_buildings_do_not_overlap() -> void:
	var m := VillageMap.generate("ardor", 1)
	var taken := {}
	for place: Dictionary in VillageMap.places_of("ardor"):
		var corner := VillageMap.to_cell(place.cell)
		for y: int in int(place.size[1]):
			for x: int in int(place.size[0]):
				var cell := corner + Vector2i(x, y)
				check(not taken.has(cell), "%s e %s no mesmo lugar" % [place.id, taken.get(cell)])
				check(not m.water.has(cell), "%s dentro do lago" % place.id)
				taken[cell] = place.id


func test_village_art_exists() -> void:
	for place in DataRegistry.list_defs("places"):
		if place.art not in ["casa", ""]:
			check(ResourceLoader.exists("res://assets/vila/%s.png" % place.art), "sem arte: " + str(place.id))
	for prop: Dictionary in VillageMap.generate("ardor", 1).props:
		check(ResourceLoader.exists("res://assets/vila/%s.png" % prop.art), "sem arte: " + str(prop.art))


func test_doors_answer() -> void:
	var pid := _enter()
	check_eq(_world().near_place(pid), "")
	for id: String in _world().map.places:
		_world().actor(pid).position = VillageMap.center_of(_world().map.places[id])
		check_eq(_world().near_place(pid), id)
	_world().leave()


## Um ponto salvo na vila antiga pode cair numa parede ou no meio da mata.
func test_old_position_never_traps_the_player() -> void:
	var pid := _enter()
	var character := ModuleRegistry.get_module("character")
	var seen: Dictionary = _world().map.reachable_from(VillageMap.SPAWN_CELL)
	for x in range(0, VillageMap.VILLAGE_SIZE.x, 2):
		for y in range(0, VillageMap.VILLAGE_SIZE.y, 2):
			var p := VillageMap.center_of(Vector2i(x, y))
			character.sheet(pid).location = {"region_id": "ardor", "position": [p.x, p.y], "checkpoint_id": "vila"}
			_world().add_actor(pid)
			var cell := VillageMap.cell_of(_world().actor(pid).position)
			check(seen.has(cell), "preso em %s" % cell)
	_world().leave()


func test_walk_run_and_input_validation() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	a.speed_factor = 1.0
	var start: Vector2 = a.position
	check(_send(pid, "world.input", {"dir": [0, 1]}).ok, "direção válida recusada")
	_world().tick(0.1)
	check(absf(a.position.y - start.y - 6.2) < 0.01, str(a.position - start))
	_send(pid, "world.input", {"dir": [0, 1], "run": true})
	_world().tick(5.0)
	check(a.position.y - start.y < 16.0, "delta grande virou teleporte")
	check_eq(_send(pid, "world.input", {"dir": [9, 0]}).get("error"), "dir_too_long")
	check_eq(_send(pid, "world.input", {"dir": ["a", 0]}).get("error"), "bad_dir")
	check_eq(_send(pid, "world.input").get("error"), "bad_dir")
	_world().leave()


func test_never_enters_blocked_cells() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1500:
		if i % 15 == 0:
			var dir := Vector2.from_angle(rng.randf() * TAU)
			_send(pid, "world.input", {"dir": [dir.x, dir.y], "run": true})
			_send(pid, "world.dodge")
		_world().tick(0.05)
		if not _world().map.is_free(VillageMap.cell_of(a.position)):
			check(false, "entrou em célula bloqueada: %s" % a.position)
			break
	_world().leave()


func test_dodge_moves_and_has_cooldown() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	var start: Vector2 = a.position
	check(_send(pid, "world.dodge").ok, "esquiva recusada")
	check_eq(_send(pid, "world.dodge").get("error"), "cooldown")
	for i in 10:
		_world().tick(0.1)
	check(absf(a.position.distance_to(start) - 46.0) < 0.5, "distância %s" % a.position.distance_to(start))
	check(_send(pid, "world.dodge").ok, "recarga não terminou")
	_world().leave()


func test_position_is_stored_for_saving() -> void:
	var pid := _enter()
	_world().actor(pid).position = VillageMap.center_of(Vector2i(30, 12))
	_world().leave()
	_world().enter_village(pid, "ardor", 99)
	check_eq(VillageMap.cell_of(_world().actor(pid).position), Vector2i(30, 12))
	_world().leave()


func test_dialogue_needs_distance_and_counts_once() -> void:
	var pid := _enter()
	var quests := ModuleRegistry.get_module("quests")
	check_eq(_send(pid, "quests.talk", {"npc": "seu_tonho"}).get("error"), "too_far")
	check_eq(_send(pid, "quests.talk", {"npc": "ninguem"}).get("error"), "unknown_npc")
	_world().actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.seu_tonho + Vector2i.DOWN)
	var r := _send(pid, "quests.talk", {"npc": "seu_tonho"})
	check(r.ok and "Tonho" in r.changes.text and not "{" in r.changes.text, str(r))
	check_eq(_send(pid, "quests.choose", {"option": 9}).get("error"), "bad_option")
	_send(pid, "quests.choose", {"option": 0})
	_send(pid, "quests.choose", {"option": 0})
	check_eq(quests.reputation(pid, "ardor"), 2)
	check(_send(pid, "quests.choose", {"option": 0}).changes.ended, "conversa deveria terminar")
	check_eq(_send(pid, "quests.choose", {"option": 0}).get("error"), "not_talking")
	check(_send(pid, "quests.talk", {"npc": "seu_tonho"}).ok, "não conversou de novo")
	check_eq(quests.reputation(pid, "ardor"), 2)
	_world().leave()


func test_scene_draws_and_talks() -> void:
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var pid: String = GameSession.local_player_id
	var root := (Engine.get_main_loop() as SceneTree).root
	for region: String in REGIONS:
		character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
		character.sheet(pid).identity.region = region
		save.campaign = {"seed": 12, "participants": []}
		ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
		var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
		root.get_child(-1).add_child(scene)
		save.campaign = {}  # nada desta cena vai para o disco
		scene._process(0.016)
		_world().actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.dona_zefinha + Vector2i.DOWN)
		scene.interact()
		check(scene.dialogue != null, "conversa não abriu em " + region)
		check(_speech_box(scene.dialogue.get_theme_stylebox("panel")), "a conversa não está na caixa de fala")
		for label: Label in scene.dialogue.find_children("*", "Label", true, false):
			check_eq(label.get_theme_color("font_color"), SpeechBox.INK, "letra da conversa")
		for label: Label in [scene._toast, scene._hint]:
			check_eq(label.get_theme_stylebox("normal"), SpeechBox.note, "aviso sem a faixa")
		scene.choose(0)
		scene.choose(1)
		check(scene.dialogue == null, "conversa não fechou")
		for id: String in _world().map.places:
			_world().actor(pid).position = VillageMap.center_of(_world().map.places[id])
			scene.interact()
			if id == SmithTrade.CHEST_PLACE or DataRegistry.get_def("places", id).kind in ["alquimia", "pesca", "ferraria", "terminal", "companheiros", "arcade"] or DataRegistry.has_def("rooms", id):
				check(scene.inventory != null, "o balcão de %s não abriu" % id)
				scene.inventory.close()
			else:
				check(scene.dialogue != null, "a porta de %s não respondeu" % id)
				scene._close_dialogue()
		scene._process(0.016)
		scene.free()
		check(_world().map == null, "vila continuou carregada")
	character.unload_all()


func _talk(pid: String, npc: String) -> Dictionary:
	_world().actor(pid).position = VillageMap.center_of(_world().map.npcs[npc] + Vector2i.DOWN)
	return _send(pid, "quests.talk", {"npc": npc})


func test_welcome_quests() -> void:
	var pid := _enter()
	var quests := ModuleRegistry.get_module("quests")
	_talk(pid, "seu_tonho")
	_send(pid, "quests.choose", {"option": 0})
	check(_talk(pid, "seu_tonho").changes.text.begins_with("Bom dia?"), "convite não apareceu")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "não aceitou")
	check_eq(quests.current_step(pid, "boas_vindas").get("id"), "praca")
	quests.stage_done(pid, "palco_praca")
	check_eq(quests.current_step(pid, "boas_vindas").get("id"), "relato")
	check(not quests.is_open(pid, DataRegistry.get_def("quests", "pe_na_estrada")), "a segunda abriu cedo")
	_talk(pid, "seu_tonho")
	_send(pid, "quests.choose", {"option": 0})
	check(quests.is_done(pid, "boas_vindas"), "não terminou")
	_talk(pid, "seu_tonho")
	_send(pid, "quests.choose", {"option": 0})
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "portao")
	_world().travel_to("arredores")
	check("(0/3)" in quests.objective(pid), quests.objective(pid))
	var combat := ModuleRegistry.get_module("combat")
	combat.tick(0.0)
	for i in 3:
		var id: String = combat.spawn_enemy("slime", _world().actor(pid).position + Vector2(40, 0))
		combat.companion_hit(pid, id, 1.0e6, "")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "gosmona")
	combat.tick(0.05)
	var big: Array = combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.type == "gosmona")
	check_eq(big.size(), 1, "a Gosmona não apareceu na trilha")
	var before: int = combat.enemies.size()
	combat.companion_hit(pid, big[0].id, 1.0e6, "")
	check_eq(combat.enemies.size(), before + 3, "não virou três")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "ruinas")
	var entry: Dictionary = quests.tracked(pid).filter(func(t: Dictionary) -> bool: return t.quest == "pe_na_estrada")[0]
	check_eq(MapMarkers._quest_cells(entry, DataRegistry.get_def("quests", "pe_na_estrada"), pid), [_world().map.exits.masmorra], "não aponta as ruínas")
	combat.companion_hit(pid, combat.spawn_enemy("obelisco", _world().actor(pid).position + Vector2(40, 0)), 1.0e6, "")
	for i in 200:
		combat.player(pid).grace = 1.0
		combat.tick(0.05)
		for e: Dictionary in combat.enemies.values():
			if e.type == "obelisco" and e.hp > 0 and e.attack not in ["explosao", "renascer"]:
				combat.companion_hit(pid, e.id, 1.0e6, "")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "inteiro")
	_world().travel_to("vila")
	_talk(pid, "seu_tonho")
	_send(pid, "quests.choose", {"option": 0})
	check(quests.is_done(pid, "pe_na_estrada"), "não terminou")
	check_eq(_talk(pid, "seu_tonho").changes.options.size(), 3, "sem o convite para Igarasselva")
	check_eq(_send(pid, "quests.choose", {"option": 1}).changes.options.size(), 5, "sem as perguntas sobre a vila")
	_world().leave()


## Quem já venceu o SYN Ice antes desta etapa existir não precisa vencer de novo.
func test_old_players_skip_the_first_dungeon() -> void:
	var pid := _enter()
	var quests := ModuleRegistry.get_module("quests")
	var journal: Dictionary = ModuleRegistry.get_module("character").sheet(pid).journal
	quests._quests_of(pid)["pe_na_estrada"] = {"step": 3, "done": false}
	_world().travel_to("arredores")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "ruinas", "pulou sem ter vencido")
	journal["expeditions"] = {"ruinas_antigas": 1}
	_world().travel_to("vila")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "inteiro", "pediu de novo")
	quests._quests_of(pid)["pe_na_estrada"] = {"step": 2, "done": false}
	quests._advance(pid, "pe_na_estrada")
	check_eq(quests.current_step(pid, "pe_na_estrada").get("id"), "inteiro", "não pulou ao vencer a Gosmona")
	quests._quests_of(pid)["pe_na_estrada"] = {"step": 4, "done": true}
	check(quests.is_open(pid, DataRegistry.get_def("quests", "passagem")), "quem terminou perdeu a missão seguinte")
	_world().leave()


func test_tile_masks() -> void:
	var cells := {}
	for y in 3:
		for x in 3:
			cells[Vector2i(x, y)] = true
	var scene: GDScript = load("res://scripts/ui/village_scene.gd")
	check_eq(scene.mask_for(cells, Vector2i(1, 1)), 255)
	check_eq(scene.mask_for(cells, Vector2i(0, 0)), 28)
	check_eq(scene.mask_for({Vector2i.ZERO: true, Vector2i(1, 1): true}, Vector2i.ZERO), 0)


func _speech_box(style: StyleBox) -> bool:
	return style is SpeechStyle


## As entradas das masmorras ficam nas pontas da vila, cada uma num canto.
func test_dungeon_doors_are_at_the_edges() -> void:
	var m := VillageMap.generate("ardor", 3)
	var doors: Array[Vector2i] = []
	for place: Dictionary in VillageMap.places_of("ardor").filter(func(p: Dictionary) -> bool: return p.kind == "acesso"):
		var door: Vector2i = m.places[place.id]
		var gap := mini(mini(door.x, m.size.x - 1 - door.x), mini(door.y, m.size.y - 1 - door.y))
		check(gap <= 6, "%s longe da borda: %s" % [place.id, door])
		check(m.paths.has(door), "sem estrada até " + str(place.id))
		for other in doors:
			check(door.distance_to(other) > 18.0, "duas entradas no mesmo canto")
		doors.append(door)
	check_eq(doors.size(), 3)


func _walk_into(pid: String, from: Vector2, to: Vector2) -> Vector2:
	var a: Dictionary = _world().actor(pid)
	a.position = from
	for i in 40:
		_world()._move(a, from.direction_to(to) * 3.0)
	return a.position


## O portal segura quem anda, de qualquer lado, e o botão funciona encostado nele.
func test_portals_stop_the_player() -> void:
	var pid := _enter()
	for area: String in ["vila", "arredores"]:
		if area != "vila":
			_world().travel_to(area)
		for id: String in _world().map.exits:
			if area == "vila" and id == "arredores":
				continue  # o portão da estrada fica aberto
			var middle := VillageMap.center_of(_world().map.exits[id])
			for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
				var from := middle + way * 27.0
				if not _world()._fits(from):
					continue
				var stop := _walk_into(pid, from, middle)
				check(stop.distance_to(middle) >= 3.0 and (stop - middle).dot(way) > 0.0, "atravessou %s em %s vindo de %s" % [id, area, way])
				check_eq(_world().near_exit(pid), id, "botão longe do portal")
			# Quem foi salvo em cima do portal sai andando.
			_world().actor(pid).position = middle
			for i in 20:
				_world()._move(_world().actor(pid), Vector2(0, 3))
			check(_world().actor(pid).position.distance_to(middle) > 16.0, "preso no portal " + id)
	_world().leave()


## A Vó Mulesta e o boneco seguram quem anda, ficam fora das estradas das
## masmorras, e dá para chegar perto dos dois.
func test_mulesta_and_her_dummy_leave_the_way_free() -> void:
	var pid := _enter()
	var m: VillageMap = _world().map
	var seen := m.reachable_from(VillageMap.SPAWN_CELL)
	for cell: Vector2i in [VillageMap.NPC_CELLS.vo_mulesta, Vector2i(25, 19)]:
		check(not m.paths.has(cell), "no meio da estrada: %s" % cell)
		check([Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return seen.has(cell + d)), "ninguém chega em %s" % cell)
		var middle := VillageMap.center_of(cell)
		for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			if _world()._fits(middle + way * 27.0):
				var stop := _walk_into(pid, middle + way * 27.0, middle)
				check((stop - middle).dot(way) > 3.0, "atravessou %s vindo de %s" % [cell, way])
	for place: Dictionary in VillageMap.places_of("ardor").filter(func(p: Dictionary) -> bool: return p.kind == "acesso"):
		check([Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return seen.has(m.places[place.id] + d)), "sem caminho até " + str(place.id))
	_world().leave()
