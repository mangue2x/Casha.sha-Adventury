extends TestCase
## Módulos 04, 08 e 09: descobertas, marcadores, minimapa e mapa expandido.

const REGIONS := ["ardor", "ludegreens", "piratobas"]
const QUEST := "ultimo_cuscuz"

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _world() -> GameModule:
	return _mod("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _join(pid: String, name: String) -> void:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": name, "lineage": "crianca"})


func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_join(pid, "Zefa")
	_only_cuscuz(pid)
	_world().load_discoveries({})
	_world().enter_village(pid, "ardor", 5)
	_run()
	return pid


## As outras missões ficam concluídas, para só O Último Cuscuz ter marcadores.
func _only_cuscuz(pid: String) -> void:
	var quests := {}
	for id in DataRegistry.list_ids("quests"):
		if id != QUEST:
			quests[id] = {"step": 0, "done": true}
	_mod("character").sheet(pid).journal["quests"] = quests


func _run() -> void:
	for id: String in ["world", "alchemy", "combat", "companions"]:
		_mod(id).tick(0.05)


func _leave() -> void:
	_world().leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func _put(pid: String, cell: Vector2i) -> void:
	_world().actor(pid).position = VillageMap.center_of(cell)
	_run()


func _dungeon() -> DungeonMap:
	return _world().map as DungeonMap


func _index(kind: String) -> int:
	for i in _dungeon().rooms.size():
		if _dungeon().rooms[i].kind == kind:
			return i
	return -1


func _state(i: int) -> int:
	return MapDiscovery.room_state(_dungeon(), _world().explored, i)


func _step(pid: String, step: int) -> void:
	_begin(pid, QUEST, step)


func _begin(pid: String, quest: String, step: int) -> void:
	_mod("character").sheet(pid).journal.quests[quest] = {"step": step, "done": false}


func _cells(markers: Array, kind: String) -> Array:
	return markers.filter(func(m: Dictionary) -> bool: return m.kind == kind).map(func(m: Dictionary) -> Vector2i: return m.cell)


## A cena de exploração com o jogador local, sem campanha em disco.
func _scene() -> Node:
	var pid: String = GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	_mod("save").campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_mod("save").campaign = {}
	scene._process(0.016)
	return scene


# --- Coordenadas


func test_projection_converts_both_ways() -> void:
	var p := MapProjection.new(VillageMap.SIZE, Rect2(2, 2, 96, 64))
	check_eq(p.scale, 2.0)
	check_eq(p.from_cell(Vector2i.ZERO), Rect2(2, 2, 2, 2))
	check_eq(p.from_cell(Vector2i(47, 31)), Rect2(96, 64, 2, 2))
	check_eq(p.from_world(VillageMap.center_of(Vector2i(10, 5))), Vector2(23, 13))
	for cell: Vector2i in [Vector2i.ZERO, Vector2i(24, 8), Vector2i(47, 31)]:
		check_eq(VillageMap.cell_of(p.to_world(p.from_world(VillageMap.center_of(cell)))), cell)


func test_projection_centers_any_map_size() -> void:
	var p := MapProjection.new(Vector2i(20, 20), Rect2(0, 0, 96, 64))
	check_eq(p.scale, 3.0)
	check_eq(p.from_cell(Vector2i.ZERO).position, Vector2(18, 2))


# --- Descobertas


func test_dungeon_starts_hidden_and_opens_room_by_room() -> void:
	var pid := _enter()
	_world().travel_to("masmorra")
	_run()
	var start: Dictionary = _dungeon().rooms[0]
	for i in _dungeon().rooms.size():
		var expected := MapDiscovery.VISITED if i == 0 else (MapDiscovery.KNOWN if i in start.links else MapDiscovery.HIDDEN)
		check_eq(_state(i), expected, "sala %d" % i)
	check_eq(MapDiscovery.progress(_dungeon(), _world().explored), Vector2i(1, _dungeon().rooms.size()))
	var next: int = start.links[0]
	_put(pid, _dungeon().rooms[next].rect.position)
	check_eq(_state(next), MapDiscovery.VISITED)
	for i: int in _dungeon().rooms[next].links:
		check(_state(i) != MapDiscovery.HIDDEN, "vizinha continuou oculta")
	_dungeon().open_room(_dungeon().rooms[next])
	check_eq(_state(next), MapDiscovery.CLEARED)
	_leave()


func test_new_expedition_forgets_the_last_one() -> void:
	var pid := _enter()
	_world().travel_to("masmorra")
	for room in _dungeon().rooms:
		_put(pid, room.rect.position)
	check_eq(MapDiscovery.progress(_dungeon(), _world().explored).x, _dungeon().rooms.size())
	_world().travel_to("masmorra")
	_run()
	check_eq(MapDiscovery.progress(_dungeon(), _world().explored).x, 1, "guardou a masmorra anterior")
	_leave()


func test_regions_stay_known_and_survive_the_save() -> void:
	var pid := _enter()
	_world().travel_to("arredores")
	_run()
	var first: int = _world().explored
	_put(pid, _world().map.exits.masmorra)
	var seen: int = _world().explored
	check(seen != first and (seen & first) == first, "andar não revelou o mapa")
	_world().travel_to("vila")
	_run()
	_world().travel_to("arredores")
	check_eq(_world().explored & seen, seen, "esqueceu os arredores")
	var regions := {"outra": {"nota": 1}, "ardor": {"nota": 2}}
	_world().store_discoveries(regions)
	check_eq(regions.outra, {"nota": 1}, "mexeu em outra região")
	check_eq(int(regions.ardor.nota), 2, "apagou dados da região")
	check(not regions.ardor.explored.has("masmorra"), "guardou a masmorra")
	_world().leave()
	_world().load_discoveries(JSON.parse_string(JSON.stringify(regions)))
	_world().enter_village(pid, "ardor", 5)
	_world().travel_to("arredores")
	check_eq(_world().explored & seen, seen, "perdeu no save")
	_leave()


func test_old_or_broken_saves_open_with_an_empty_map() -> void:
	var pid := _enter()
	for regions: Variant in [{}, {"ardor": {}}, {"ardor": {"explored": "x"}}, {"ardor": 3}, {"ardor": {"explored": {"vila": "x"}}}, null]:
		_world().load_discoveries(regions)
		_world().enter_village(pid, "ardor", 5)
		check_eq(_world().explored, 0, str(regions))
	_leave()


func test_campaign_file_keeps_discoveries() -> void:
	var r: Dictionary = _mod("save").new_campaign()
	check(r.ok, "campanha")
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefinha"})
	var pid := GameSession.local_player_id
	_world().enter_village(pid, "ardor", 5)
	_run()
	var seen: int = _world().explored
	check(seen != 0, "nada descoberto")
	_mod("save").checkpoint()
	_world().leave()
	_mod("save").close_campaign()
	_world().enter_village(pid, "ardor", 5)
	check_eq(_world().explored, 0, "vazou para fora da campanha")
	_world().leave()
	check(_mod("save").open_campaign(r.campaign.campaign_id).ok, "não reabriu")
	_world().enter_village(pid, "ardor", 5)
	check_eq(_world().explored, seen)
	_world().leave()
	_mod("save").close_campaign()
	_mod("combat").tick(0.0)


func test_friend_receives_the_same_discoveries() -> void:
	var pid := _enter()
	_world().travel_to("masmorra")
	_run()
	var i := _index("tesouro")
	_put(pid, _dungeon().rooms[i].rect.position)
	var area: Dictionary = bytes_to_var(var_to_bytes(_world().net_area()))
	var seen: int = _world().explored
	_world().leave()
	_world().apply_area(area)
	check_eq(_world().explored, seen)
	check_eq(_state(i), MapDiscovery.VISITED)
	_world().apply_area({})
	_leave()


# --- Desenho


func test_links_match_the_real_corridors() -> void:
	for region: String in REGIONS:
		for s in 40:
			var m := DungeonMap.generate(region, s) as DungeonMap
			var cells := {}
			for room in m.rooms:
				m._fill(cells, room.rect)
				for cell: Vector2i in room.holes:
					cells.erase(cell)
			for a in m.rooms.size():
				for b: int in m.rooms[a].links:
					check(a in m.rooms[b].links, "ligação de um lado só")
					if a < b:
						for part in DungeonMap.corridor(m.rooms[a], m.rooms[b]):
							m._fill(cells, part)
			check(cells == m.plaza, "%s seed %d: mapa diferente do chão" % [region, s])


func test_dungeon_picture_hides_and_colors_rooms() -> void:
	for s in 30:
		var m := DungeonMap.generate("ardor", s) as DungeonMap
		var image := MapArt.terrain(m, 1)
		var colors := {MapDiscovery.HIDDEN: Color(0, 0, 0, 0), MapDiscovery.KNOWN: MapArt.ROOM_KNOWN,
			MapDiscovery.VISITED: MapArt.ROOM_VISITED}
		for i in m.rooms.size():
			var center: Vector2i = m.rooms[i].rect.get_center()
			check(_same(image, center, colors[MapDiscovery.room_state(m, 1, i)]), "seed %d sala %d" % [s, i])
		m.open_room(m.rooms[0])
		check(_same(MapArt.terrain(m, 1), m.rooms[0].rect.get_center(), MapArt.ROOM_CLEARED), "sala vencida")


## As imagens guardam 8 bits por cor.
func _same(image: Image, cell: Vector2i, color: Color) -> bool:
	return image.get_pixelv(cell).to_rgba32() == color.to_rgba32()


func test_closed_doors_are_painted() -> void:
	var m := DungeonMap.generate("ardor", 3) as DungeonMap
	var door: Vector2i = m.rooms[0].doors[0]
	check(not _same(MapArt.terrain(m, 1), door, MapArt.DOOR_CLOSED), "porta aberta em vermelho")
	m.close_room(m.rooms[0])
	check(_same(MapArt.terrain(m, 1), door, MapArt.DOOR_CLOSED), "porta fechada não aparece")
	m.open_room(m.rooms[0])
	check(not _same(MapArt.terrain(m, 1), door, MapArt.DOOR_CLOSED), "porta reaberta em vermelho")


func test_open_picture_shows_the_land() -> void:
	var m := VillageMap.generate("ardor", 5)
	var image := MapArt.terrain(m, -1)
	var land := MapArt.palette("ardor")
	check(_same(image, VillageMap.PLAZA.position, land.plaza), "praça")
	check(_same(image, m.houses[0] + Vector2i(1, 1), land.house), "casa")
	var inside := m.trees.filter(func(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0)
	check(_same(image, inside[0], land.tree), "árvore")
	check(_same(image, m.water.keys()[0], land.water), "lago")
	check(not _same(MapArt.terrain(m, 0), VillageMap.PLAZA.position, land.plaza), "sem diferença no que falta explorar")


func test_each_region_uses_its_own_colors() -> void:
	for region: String in REGIONS:
		var land := MapArt.palette(region)
		for part: String in land:
			for other: String in land:
				var gap: Color = land[part] - land[other]
				check(part == other or absf(gap.r) + absf(gap.g) + absf(gap.b) > 0.08, "%s: %s parece %s" % [region, part, other])
	check(MapArt.palette("ardor").grass != MapArt.palette("ludegreens").grass, "regiões iguais")


func test_every_marker_has_icon_and_name() -> void:
	for kind: String in MapArt.ICONS:
		check(MapArt.icon(kind) != null, kind)
		check(MapArt.NAMES.has(kind), kind + " sem nome")
		check_eq(MapArt.ICONS[kind][1].size(), 7, kind)
		for row: String in MapArt.ICONS[kind][1]:
			check_eq(row.length(), 7, kind)
	check(MapArt.icon("jogador", "left") != MapArt.icon("jogador", "right"), "seta não gira")


# --- Marcadores


func test_special_rooms_show_only_after_the_visit() -> void:
	var pid := _enter()
	var found := {}
	for turn in 12:
		_world().travel_to("masmorra")
		_run()
		check_eq(_cells(MapMarkers.fixed(pid), "entrada"), [_world().map.exits.arredores])
		for pair: Array in [["tesouro", "bau"], ["descanso", "fonte"], ["elite", "elite"], ["chefe", "chefe"]]:
			var i := _index(pair[0])
			if i < 0:
				continue
			check(_cells(MapMarkers.fixed(pid), pair[1]).is_empty(), "%s entregou a sala" % pair[1])
			_world().explored |= 1 << i
			check_eq(_cells(MapMarkers.fixed(pid), pair[1]).size(), 1, pair[1])
			found[pair[1]] = true
	check_eq(found.size(), 4)
	_leave()


func test_used_chest_and_beaten_boss_change_markers() -> void:
	var pid := _enter()
	_world().travel_to("masmorra")
	_run()
	_world().explored = -1
	var chest: Vector2i = _dungeon().rooms[_index("tesouro")].rect.get_center()
	_dungeon().features[chest].used = true
	check(chest not in _cells(MapMarkers.fixed(pid), "bau"), "baú vazio continua marcado")
	check(_cells(MapMarkers.fixed(pid), "atalho").is_empty(), "atalho antes da hora")
	_dungeon().open_room(_dungeon().rooms[_index("chefe")])
	var markers := MapMarkers.fixed(pid)
	check(_cells(markers, "chefe").is_empty(), "chefe vencido continua marcado")
	check_eq(_cells(markers, "atalho"), [_dungeon().exits.atalho])
	check_eq(_cells(markers, "bau").size(), 1, "baú do chefe")
	_leave()


func test_village_places_and_future_kinds() -> void:
	var pid := _enter()
	_world().explored = -1
	var markers := MapMarkers.fixed(pid)
	check_eq(_cells(markers, "portal"), [VillageMap.PORTAL_CELL])
	check_eq(_cells(markers, "saida"), [VillageMap.GATE_CELL])
	check(VillageMap.NPC_CELLS.seu_tonho in _cells(markers, "morador"), "sem Seu Tonho")
	check(_cells(markers, "comerciante").is_empty() and _cells(markers, "ponto").is_empty(), "inventou lugar")
	_world().map.landmarks = {Vector2i(5, 5): "Torre de teste"}
	check_eq(_cells(MapMarkers.fixed(pid), "ponto"), [Vector2i(5, 5)])
	check_eq(MapMarkers.npc_kind({"role": "comerciante"}), "comerciante")
	_world().explored = 0
	check(_cells(MapMarkers.fixed(pid), "morador").is_empty(), "mostrou o que não foi descoberto")
	_leave()


func test_route_between_areas() -> void:
	check_eq(MapMarkers.next_area("vila", "masmorra"), "arredores")
	check_eq(MapMarkers.next_area("arredores", "masmorra"), "masmorra")
	check_eq(MapMarkers.next_area("masmorra", "vila"), "arredores")
	check_eq(MapMarkers.next_area("vila", "lugar_nenhum"), "")


func test_quest_markers_follow_every_step() -> void:
	var pid := _enter()
	var zefinha: Vector2i = VillageMap.NPC_CELLS.dona_zefinha
	var alchemy := _mod("alchemy")
	alchemy.potions(pid)
	check_eq(_cells(MapMarkers.fixed(pid), "disponivel"), [zefinha])
	_step(pid, 0)
	alchemy.spend(pid, "raiz_carmim", alchemy.count(pid, "raiz_carmim"))
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [VillageMap.GATE_CELL], "raízes ficam fora")
	alchemy.add_item(pid, "raiz_carmim", 3)
	check_eq(_cells(MapMarkers.fixed(pid), "entrega"), [zefinha], "pronta para entregar")
	check_eq(_mod("quests").current_step(pid, QUEST).id, "raizes", "o mapa avançou a missão")
	_step(pid, 1)
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [VillageMap.GATE_CELL], "chefe fica nas ruínas")

	_world().travel_to("arredores")
	_run()
	var wild: VillageMap = _world().map
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [wild.exits.masmorra])
	_step(pid, 0)
	check_eq(_cells(MapMarkers.fixed(pid), "entrega"), [wild.exits.vila], "volta para entregar")
	alchemy.spend(pid, "raiz_carmim", 3)
	for cell: Vector2i in _cells(MapMarkers.fixed(pid), "objetivo"):
		check_eq(wild.resources.get(cell), "raiz_carmim")
	check(not _cells(MapMarkers.fixed(pid), "objetivo").is_empty(), "raízes sem marcador")
	_step(pid, 2)
	_run()
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [(wild as WildMap).beside_ruins(3.0)], "Brask")
	_step(pid, 3)
	check_eq(_cells(MapMarkers.fixed(pid), "entrega"), [wild.exits.vila], "retorno")

	_world().travel_to("masmorra")
	_run()
	check_eq(_cells(MapMarkers.fixed(pid), "entrega"), [_world().map.exits.arredores], "retorno das ruínas")
	_step(pid, 1)
	var boss := _index("chefe")
	check(_cells(MapMarkers.fixed(pid), "objetivo").is_empty(), "revelou a sala do chefe")
	_world().explored |= 1 << int(_dungeon().rooms[boss].links[0])
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [_dungeon().rooms[boss].rect.get_center()])
	_mod("character").sheet(pid).journal.quests[QUEST].done = true
	for kind: String in ["disponivel", "objetivo", "entrega", "secundaria"]:
		check(_cells(MapMarkers.fixed(pid), kind).is_empty(), "missão terminada com marcador")
	_leave()


func test_village_quests_point_to_doors_people_and_lake() -> void:
	var pid := _enter()
	var map: VillageMap = _world().map
	_begin(pid, "boas_vindas", 0)
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [map.npcs.seu_tonho], "a luta da praça abre com Seu Toin")
	_only_cuscuz(pid)
	_mod("character").sheet(pid).journal.quests[QUEST] = {"step": 0, "done": true}
	_begin(pid, "linha_e_anzol", 1)
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), map.fishing.map(func(s: Array) -> Vector2i: return s[0]), "pesca")
	_begin(pid, "linha_e_anzol", 0)
	_mod("character").sheet(pid).journal.quests.linha_e_anzol.done = true
	_begin(pid, "pe_na_estrada", 0)
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [VillageMap.GATE_CELL], "ir aos arredores")
	_leave()


func test_expedition_floors_start_hidden_and_show_the_stairs() -> void:
	var pid := _enter()
	_step(pid, 1)
	_world().start_expedition("ruinas_fumaca", 7)
	_run()
	check_eq(MapDiscovery.progress(_dungeon(), _world().explored).x, 1, "entrada")
	for room in _dungeon().rooms:
		_put(pid, room.rect.position)
	check(_cells(MapMarkers.fixed(pid), "objetivo").is_empty(), "o chefe da missão não está nas expedições")
	var panel := MapPanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	check_eq(panel._title.text, "Ruínas da Fumaça, andar 1")
	check(panel._legend_kinds.has("escada") and not panel._legend_kinds.has("atalho"), "legenda")
	panel.free()
	_world().map.exits["descer"] = _dungeon().rooms[0].rect.get_center()
	check_eq(_cells(MapMarkers.fixed(pid), "escada").size(), 1, "escada sem marcador")
	_world()._open_floor("ruinas_fumaca", 2)
	_run()
	check_eq(MapDiscovery.progress(_dungeon(), _world().explored).x, 1, "guardou o andar de cima")
	check(_world().net_area().explored == _world().explored and _world().net_area().floor == 2, "o amigo não recebe o andar")
	_leave()


func test_each_player_has_their_own_objective() -> void:
	var pid := _enter()
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	_join(friend, "Tonho")
	_only_cuscuz(friend)
	_world().add_actor(friend)
	_step(pid, 1)
	check_eq(_cells(MapMarkers.fixed(pid), "objetivo"), [VillageMap.GATE_CELL])
	check_eq(_cells(MapMarkers.fixed(friend), "disponivel"), [VillageMap.NPC_CELLS.dona_zefinha])
	check(_cells(MapMarkers.fixed(friend), "objetivo").is_empty(), "misturou as missões")
	_leave()


func test_side_quests_are_blue() -> void:
	check_eq(MapMarkers.quest_kind({"state": "ativa", "main": true}), "objetivo")
	check_eq(MapMarkers.quest_kind({"state": "ativa", "main": false}), "secundaria")
	check_eq(MapMarkers.quest_kind({"state": "pronta", "main": false}), "entrega")
	check_eq(MapMarkers.quest_kind({"state": "disponivel", "main": true}), "disponivel")


func test_people_markers_follow_position_and_falls() -> void:
	var pid := _enter()
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	_join(friend, "Tonho")
	_world().add_actor(friend)
	_run()
	_send(pid, "world.input", {"dir": [-1, 0]})
	var people := MapMarkers.people(pid)
	check_eq(people.map(func(m: Dictionary) -> String: return m.kind), ["aliado", "jogador"])
	check_eq(people[1].facing, "left")
	check_eq(people[1].position, _world().actor(pid).position)
	_mod("combat").player(friend).down = true
	check_eq(MapMarkers.people(pid)[0].kind, "caido")
	_leave()


# --- Tela


func test_minimap_follows_the_player_and_the_area() -> void:
	var scene := _scene()
	var pid: String = GameSession.local_player_id
	var mini: Minimap = scene.minimap
	mini.refresh(1.0)
	var before: Vector2 = mini.view.people[-1].point
	_world().actor(pid).position += Vector2(64, 0)
	mini.refresh(0.016)
	check_eq(mini.view.people[-1].point - before, Vector2(4, 0), "4 células na vila, que é maior")
	check("Vila" in mini.caption.text, mini.caption.text)
	var picture := mini.view.ground
	mini.refresh(1.0)
	check(mini.view.ground == picture, "refez o terreno sem motivo")
	_world().travel_to("arredores")
	scene._process(0.016)
	mini.refresh(1.0)
	check("Arredores" in mini.caption.text, mini.caption.text)
	check(mini.view.ground != picture, "terreno antigo")
	_world().travel_to("masmorra")
	scene._process(0.016)
	mini.refresh(1.0)
	check("1/%d" % _dungeon().rooms.size() in mini.caption.text, mini.caption.text)
	check_eq(mini.view.current_room, 0)
	picture = mini.view.ground
	_dungeon().close_room(_dungeon().rooms[0])
	mini.refresh(0.001)
	check(mini.view.ground != picture, "a sala fechou e o mapa não mostrou na hora")
	scene.free()
	_mod("character").unload_all()


func test_minimap_does_not_cover_the_controls() -> void:
	var scene := _scene()
	var mini: Minimap = scene.minimap
	var area := Rect2(mini.position, mini.size)
	check_eq(mini.size, Vector2(100, 90))
	check(scene.get_viewport_rect().encloses(area), "fora da tela: %s" % area)
	for b: TouchScreenButton in scene._touch.get_children():
		var l: Label = b.get_child(0)
		var used := Rect2(b.position, b.texture_normal.get_size() * b.scale)
		used = used.merge(Rect2(b.position + l.position * b.scale, l.get_combined_minimum_size() * b.scale))
		check(not used.intersects(area), "%s cobre %s em %s" % [area, b.action, used])
	for c: Control in [scene._info, scene._hearts, scene._alcoholism, scene._xp_bar, scene._objective, scene._effects]:
		check(c.position.x + maxf(c.size.x, 250.0) <= area.position.x, "cobre os indicadores")
	# Com recortes na tela, continua entre as poções e os botões de ação.
	var view := Vector2(780, 360)
	var margin := Vector4(47, 0, 47, 21)
	var spot := Minimap.spot(view, margin)
	check(spot.x + Minimap.SIZE.x <= view.x - margin.z, "entrou no recorte")
	check(spot.y + Minimap.SIZE.y <= view.y - margin.w - 172, "cobre o poder")
	scene.free()
	_mod("character").unload_all()


func test_map_opens_with_key_and_touch_and_closes() -> void:
	var scene := _scene()
	check(InputMap.has_action("map"), "sem tecla")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	scene._unhandled_input(key)
	check(scene.map_panel != null, "M não abriu")
	check(not scene.minimap.visible, "minimapa por cima do mapa")
	check("Primeira Latinha" in scene.map_panel.mission.text, scene.map_panel.mission.text)
	scene.open_inventory()
	check(scene.inventory == null, "bolsa por cima do mapa")
	scene._unhandled_input(key)
	check(scene.map_panel == null and scene.minimap.visible, "M não fechou")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	scene.minimap._gui_input(touch)
	check(scene.map_panel != null, "toque não abriu")
	scene.map_panel.close()
	check(scene.map_panel == null, "não fechou")
	scene.free()
	_mod("character").unload_all()


func test_big_map_pauses_only_when_alone() -> void:
	var scene := _scene()
	var pid: String = GameSession.local_player_id
	GameSession.set_mode(GameSession.Mode.SOLO)
	scene.open_map()
	_world().actor(pid).dodge_cooldown = 0.5
	scene._process(0.1)
	check_eq(_world().actor(pid).dodge_cooldown, 0.5, "sozinho deveria pausar")
	var mode := GameSession.mode
	GameSession.mode = GameSession.Mode.HOST
	scene._process(0.1)
	check(_world().actor(pid).dodge_cooldown < 0.45, "parou a sessão do grupo")
	_mod("combat").player(pid).down = true
	scene._process(0.016)
	check(scene.map_panel == null and scene.defeat_panel != null, "mapa por cima da queda")
	GameSession.mode = mode
	scene.free()
	_mod("character").unload_all()


# --- Sinais de missão


func test_signs_show_the_current_mission_and_the_others() -> void:
	var pid := _enter()
	var book: Dictionary = _mod("quests")._quests_of(pid)
	for id: String in DataRegistry.list_ids("quests"):
		book[id] = {"step": 0, "done": true}
	book["linha_e_anzol"] = {"step": 2, "done": false}  # falar com o pescador
	book.erase("primeira_forja")                        # o Ferreiro tem uma nova
	_run()
	var calls := MapMarkers.calls(pid)
	check_eq(calls.map(func(c: Dictionary) -> Array: return [c.npc, c.kind]), [["pescador", "atual"], ["ferreiro", "disponivel"]])
	check_eq(MapMarkers.faces(pid), {"pescador": "atual", "ferreiro": "disponivel"})
	check_eq(MapMarkers.fixed(pid).filter(func(m: Dictionary) -> bool: return m.get("now", false)).map(func(m: Dictionary) -> Vector2i: return m.cell),
		[_world().map.npcs.pescador], "o minimapa aponta outro lugar")
	book["linha_e_anzol"].done = true
	check_eq(MapMarkers.calls(pid).map(func(c: Dictionary) -> Array: return [c.npc, c.kind]), [["ferreiro", "atual"]], "a próxima vira a atual")
	_leave()


func test_signs_lead_to_the_door_and_the_way_out() -> void:
	var pid := _enter()
	var book: Dictionary = _mod("quests")._quests_of(pid)
	for id: String in DataRegistry.list_ids("quests"):
		book[id] = {"step": 0, "done": true}
	book["ultimo_romantico"] = {"step": 1, "done": false}  # Valdir fica no salão do bar
	_run()
	check_eq(MapMarkers.calls(pid).map(func(c: Dictionary) -> Vector2i: return c.cell), [_world().map.places[BarSite.PLACE]], "porta do bar")
	check_eq(RoomPanel.behind("salao_bora", MapMarkers.faces(pid)), "atual", "porta do salão")
	check_eq(RoomPanel.behind("salao_mata", MapMarkers.faces(pid)), "")
	book["ultimo_romantico"].done = true
	book["pe_na_estrada"] = {"step": 1, "done": false}
	check_eq(MapMarkers.calls(pid).map(func(c: Dictionary) -> Vector2i: return c.cell), [VillageMap.GATE_CELL], "saída da vila")
	_leave()


func test_arrow_points_only_while_far() -> void:
	var pid := _enter()
	_step(pid, 2 if DataRegistry.get_def("quests", QUEST).steps.size() < 4 else 3)
	_run()
	var marks := QuestMarks.new()
	var aim := Node2D.new()
	aim.hide()
	var home := VillageMap.center_of(_world().map.npcs.dona_zefinha)
	_world().actor(pid).position = home + Vector2(200, 0)
	marks.refresh(0.0, pid, {}, aim, true, 0.0)
	check(marks.way.is_equal_approx(Vector2.LEFT), "seta para %s" % marks.way)
	_world().actor(pid).position = home + Vector2(40, 0)
	marks.refresh(0.0, pid, {}, aim, true, 0.0)
	check_eq(marks.way, Vector2.ZERO, "perto, basta a exclamação")
	marks.free()
	aim.free()
	_leave()
