extends TestCase
## Módulos 04, 08 e 09: descoberta de regiões, mapa-múndi e a missão da viagem.

const ISLAND := "igarasselva"
const NEEDS := ["ruinas_fumaca", "masmorra_fios", "templo_gosma"]


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _parent() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_child(-1)


func _enter() -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	return pid


func _clear(pid: String) -> void:
	for id: String in NEEDS:
		_mod("quests")._on_expedition_completed(pid, id)


func _travel(pid: String, stop: String) -> void:
	var world := _mod("world")
	for id: String in world.map.places:
		if DataRegistry.get_def("places", id).kind == "terminal":
			world.actor(pid).position = VillageMap.center_of(world.map.places[id])
	check(GameSession.submit_intent("transport.board", {"to": stop}).ok, "viagem negada")


func test_every_island_is_drawn_and_described() -> void:
	for stop: Dictionary in DataRegistry.list_defs("routes"):
		check(ResourceLoader.exists("res://assets/mapa/ilha_%s.png" % stop.id), "sem ilha: " + str(stop.id))
		check(WorldMap.BOARD.encloses(Rect2(WorldMap.at(stop) - WorldMap.ISLE / 2.0, WorldMap.ISLE)), "ilha fora do papel: " + str(stop.id))
		check_eq(stop.open, stop.has("areas"), "mapa da ilha: " + str(stop.id))
		if stop.open:
			check(ResourceLoader.exists("res://assets/mapa/grande_%s.png" % stop.id), "sem mapa grande: " + str(stop.id))
		for area: Dictionary in stop.get("areas", []):
			check(WorldMap.KINDS.has(area.kind), "tipo de " + str(area.id))
			check(not area.has("expedition") or DataRegistry.has_def("expeditions", area.expedition), "expedição de " + str(area.id))
	for art: String in ["pergaminho", "nuvem_0", "nuvem_1", "onibus"]:
		check(ResourceLoader.exists("res://assets/mapa/%s.png" % art), "sem arte: " + art)


func test_discovery_is_written_once_in_the_memories() -> void:
	var pid := _enter()
	_clear(pid)
	for stop: String in [ISLAND, "vila_inicial", ISLAND]:
		_travel(pid, stop)
	var found: Array = _mod("character").sheet(pid).journal.memories.filter(func(m: Dictionary) -> bool: return m.id == "descoberta_" + ISLAND)
	check_eq(found.size(), 1)
	_mod("world").leave()


func test_the_trip_quest_follows_the_road() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	var quest := DataRegistry.get_def("quests", "passagem")
	check(not quests.is_open(pid, quest), "abriu antes de Pé na Estrada")
	for other: String in DataRegistry.list_ids("quests"):
		if other != "passagem":
			quests._quests_of(pid)[other] = {"step": 0, "done": true}
	check(quests.is_open(pid, quest), "não abriu")
	check_eq(quests._quest_action(pid, "seu_tonho", "aceitar"), "")
	var step: Dictionary = quest.steps[0]
	check_eq(quests.step_text(pid, quest), step.text)
	var entry: Dictionary = quests.tracked(pid)[0]
	check_eq([MapMarkers.quest_stop(entry), MapMarkers.quest_place(entry)], [ISLAND, "vila"])
	check_eq(MapMarkers._quest_area(entry, pid), "masmorra")
	_clear(pid)
	check_eq(quests.step_text(pid, quest), step.ready)
	check_eq(MapMarkers._quest_cells(entry, quest, pid), MapMarkers._terminal_cells(_mod("world").map))
	_travel(pid, ISLAND)
	check_eq(quests.current_step(pid, "passagem").id, "passagem_volta")
	check_eq(MapMarkers.quest_stop(quests.tracked(pid)[0]), "vila_inicial")
	check_eq(quests._quest_action(pid, "seu_tonho", "concluir"), "")
	check(quests.is_done(pid, "passagem"), "não terminou")
	# Quem já conhecia a ilha não precisa viajar de novo para contar.
	quests._quests_of(pid).erase("passagem")
	check_eq(quests._quest_action(pid, "seu_tonho", "aceitar"), "")
	check_eq(quests.current_step(pid, "passagem").id, "passagem_volta")
	_mod("world").leave()


func test_map_has_three_tabs() -> void:
	var pid := _enter()
	var panel := MapPanel.new()
	_parent().add_child(panel)
	check(panel._page.visible and not panel._atlas.visible, "não abriu no mapa local")
	var atlas := panel._atlas
	panel.show_tab("mundo")
	check(atlas.visible and not panel._page.visible, "aba do mundo")
	for stop in DataRegistry.list_ids("routes"):
		atlas.select(stop)
	atlas.select(ISLAND)
	panel.show_tab("ilha")
	check_eq(atlas.selected, "vila_inicial", "mostrou a ilha que ninguém visitou")
	check_eq(atlas.place, "vila")
	for area: Dictionary in atlas._areas():
		atlas.select_place(area.id)
	_clear(pid)
	_travel(pid, ISLAND)
	atlas._process(0.1)
	panel.show_tab("mundo")
	atlas.select(ISLAND)
	atlas.island_opened.emit()
	check_eq([panel.tab, atlas.selected, atlas._spot()], ["ilha", ISLAND, "vila"])
	panel.show_tab("local")
	check(panel._page.visible and "Igarasselva" in panel._title.text, panel._title.text)
	panel.free()
	_mod("world").leave()


func test_tour_visits_the_places_and_comes_home() -> void:
	var home := Vector2(100, 100)
	var points := [{"position": Vector2(300, 80), "label": "Terminal"}, {"position": Vector2(40, 200), "label": "Feira"}]
	var tour := RegionTour.create(DataRegistry.get_def("routes", ISLAND), points, home)
	_parent().add_child(tour)
	var ended := [0]
	tour.finished.connect(func() -> void: ended[0] += 1)
	for p: Dictionary in points:
		tour.advance(RegionTour.MOVE + 0.1)
		check_eq([tour.camera, tour._note.text], [p.position, p.label])
		tour.advance(RegionTour.LOOK - 0.1)
	tour.advance(RegionTour.MOVE + 0.1)
	check_eq(tour.camera, home)
	check_eq(ended[0], 0)
	tour.advance(RegionTour.LAST)
	tour.skip()
	check_eq(ended[0], 1, "terminou mais de uma vez")
