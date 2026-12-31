extends TestCase
## Jangamarelo: a cidade da praia, os moradores, o Matheus e a viagem.

const CITY := "jangamarelo"
const NEEDS := ["salao_olorff", "masmorra_mago", "festa_entrosa"]
const CLOSED := ["igreja_jangamarelo", "altar_jangamarelo", "forte_jangamarelo", "jangada_jangamarelo"]


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(region := CITY) -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("transport").trip = {}
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "taroba"})
	_mod("world")._known.clear()
	_mod("world").enter_village(pid, region, 7)
	_mod("world")._loading.clear()
	return pid


func _stand(pid: String, place: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])


func test_everything_in_the_city_can_be_reached() -> void:
	var m := IslandMap.generate(CITY, 7) as IslandMap
	check_eq(m.size, Vector2i(96, 64))
	var seen := m.reachable_from(m.spawn)
	for cell: Vector2i in m.landmarks:
		check(seen.has(cell), "marco fora de alcance: %s" % m.landmarks[cell])
	for id: String in m.places:
		check(seen.has(m.places[id]), "porta fora de alcance: " + id)
	for id: String in m.npcs:
		check([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool:
			return seen.has(m.npcs[id] + d)), "morador cercado: " + id)
	for spot: Dictionary in VillageMap.spots_of(CITY):
		check(seen.has(VillageMap.cell_of(Vector2(spot.base[0], spot.base[1]) + Vector2(0, 8))) or seen.has(VillageMap.cell_of(Vector2(spot.base[0], spot.base[1]))),
				"fora de alcance: " + spot.id)
	check(m.exits.is_empty(), "a cidade não tem trilha")
	check_eq(m.enemy_cells.size(), 0)


func test_every_resident_talks_and_has_a_look() -> void:
	var m := IslandMap.generate(CITY, 7)
	check(m.npcs.size() >= 11, str(m.npcs.keys()))
	for id: String in m.npcs:
		var npc := DataRegistry.get_def("npcs", id)
		check(not npc.is_empty(), "sem ficha: " + id)
		check(ResourceLoader.exists("res://assets/characters/npcs/%s.png" % id), "sem desenho: " + id)
		if id == "silvestre":
			continue
		for node: Dictionary in npc.nodes.values():
			for option: Dictionary in node.options:
				check(option.goto == "" or npc.nodes.has(option.goto), "%s: fala perdida %s" % [id, option.goto])


func test_the_bus_goes_there_after_the_forest() -> void:
	var pid := _enter("igarasselva")
	var transport := _mod("transport")
	_stand(pid, "terminal_igarasselva")
	check_eq(transport.status_of(pid, CITY), "bloqueada")
	for id: String in NEEDS:
		_mod("quests")._on_expedition_completed(pid, id)
	check(GameSession.submit_intent("transport.board", {"to": CITY}).ok, "não embarcou")
	check_eq([_mod("world").map.region_id, _mod("world").map.area], [CITY, "vila"])
	check(transport.is_at_terminal(pid), "não desceu no terminal")
	check(GameSession.submit_intent("transport.board", {"to": "vila_inicial"}).ok, "não voltou")
	_mod("world").leave()


## O pedido de área que a cidade não tem devolve a própria cidade.
func test_there_is_no_trail() -> void:
	check_eq(_mod("world")._generate(CITY, "arredores", 7).area, "vila")
	_enter()
	_mod("world")._explore()
	check(_mod("world").explored_pct(CITY) > 0, "não contou o que foi visto")
	_mod("world").leave()


func test_matheus_buys_and_sells() -> void:
	var pid := _enter()
	_stand(pid, "matheus")
	check_eq(_mod("world").near_place(pid), "matheus")
	check(_mod("homes").offers("matheus", "mercado"), "sem balcão")
	_mod("character").sheet(pid).progression.coins = 500
	var food: String = DataRegistry.get_def("places", "matheus").sells_only[0]
	check(GameSession.submit_intent("homes.buy", {"item": food, "amount": 1}).ok, "não vendeu " + food)
	_stand(pid, "peixaria")
	check(not GameSession.submit_intent("homes.buy", {"item": food, "amount": 1}).ok, "a peixaria vendeu " + food)
	_mod("world").leave()


## As três portas guardadas para depois não prometem masmorra nenhuma.
func test_closed_doors_only_talk() -> void:
	for id: String in CLOSED:
		var place := DataRegistry.get_def("places", id)
		check(str(place.text).length() > 20, id)
		check(place.kind != "masmorra" and not DataRegistry.has_def("rooms", id), id)
	check(DataRegistry.get_def("routes", CITY).bosses.is_empty(), "ainda não há chefes")
