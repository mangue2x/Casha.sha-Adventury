extends TestCase
## Módulo 04: o mapa ampliado de Igarasselva, os acessos temáticos e as fichas
## e campanhas de antes dele.

const ISLAND := "igarasselva"
const OLD := Vector2i(32, 20)


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _world() -> GameModule:
	return _mod("world")


func _enter(region := ISLAND, location := {}) -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("transport").trip = {}
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "taroba"})
	if not location.is_empty():
		_mod("character").sheet(pid).location = location
	_world()._known.clear()
	_world().enter_village(pid, region, 7)
	_world()._loading.clear()
	return pid


func _map() -> IslandMap:
	return IslandMap.generate(ISLAND, 7) as IslandMap


func test_every_landmark_can_be_reached() -> void:
	var m := _map()
	check_eq(m.size, Vector2i(96, 64))
	var seen := m.reachable_from(m.spawn)
	for cell: Vector2i in m.landmarks:
		check(seen.has(cell), "marco fora de alcance: %s" % m.landmarks[cell])
	for id: String in m.places:
		check(seen.has(m.places[id]), "porta fora de alcance: " + id)
	check_eq(m.landmarks.size(), 7)


## Fechar uma trilha não pode ilhar um marco que o mapa promete com duas voltas.
func test_trails_have_a_way_back() -> void:
	var m := _map()
	var ways := {
		"caminho do núcleo ao acampamento": Rect2i(12, 34, 12, 3),
		"trilha das cachoeiras aos arcos": Rect2i(33, 16, 4, 9),
		"passarelas à igreja": Rect2i(80, 26, 15, 3),
		"igreja ao núcleo": Rect2i(62, 40, 4, 8),
	}
	for name: String in ways:
		var cut := _map()
		cut._block(ways[name])
		var seen := cut.reachable_from(cut.spawn)
		for cell: Vector2i in m.landmarks:
			if not ways[name].has_point(cell):
				check(seen.has(cell), "sem retorno para %s com %s fechado" % [m.landmarks[cell], name])


func test_core_kept_its_places() -> void:
	var m := _map()
	var doors := {"terminal_igarasselva": Vector2i(6, 9), "companheiros_igarasselva": Vector2i(23, 9),
			"feira_igarasselva": Vector2i(20, 18), "arcade_igarasselva": Vector2i(6, 18), "trilha_igarasselva": Vector2i(18, 3)}
	for id: String in doors:
		check_eq(m.places.get(id), IslandMap.CORE + doors[id], id)
		check(Rect2i(IslandMap.CORE, IslandMap.CORE_SIZE).has_point(m.places[id]), "fora do núcleo: " + id)
	check(m.exits.has("arredores") and m.exits.arredores == m.places.trilha_igarasselva, "a trilha não é mais a saída")
	check_eq(IslandMap.CORE_SIZE, OLD)


func test_old_position_moves_with_the_core() -> void:
	var old := VillageMap.center_of(Vector2i(16, 11))
	var pid := _enter(ISLAND, {"region_id": ISLAND, "position": [old.x, old.y], "checkpoint_id": "vila"})
	check_eq(VillageMap.cell_of(_world().actor(pid).position), IslandMap.CORE + Vector2i(16, 11))
	_world().store_locations()
	var saved: Dictionary = _mod("character").sheet(pid).location.duplicate()
	check_eq(int(saved.map), IslandMap.EDITION)
	_world().enter_village(pid, ISLAND, 7)
	check_eq(VillageMap.cell_of(_world().actor(pid).position), IslandMap.CORE + Vector2i(16, 11))
	_world().leave()


func test_bad_position_goes_to_a_walkable_cell() -> void:
	for at: Array in [[-50, 9], [40, 40], [99999, 3], [1400, 900]]:
		var pid := _enter(ISLAND, {"region_id": ISLAND, "position": at, "checkpoint_id": "vila", "map": 2})
		check(_world().map.is_free(VillageMap.cell_of(_world().actor(pid).position)), str(at))
		_world().leave()


func test_old_discoveries_become_the_core() -> void:
	var w := _world()
	w.load_discoveries({ISLAND: {"explored": {"vila": 5, "arredores": 3}}})
	var size := IslandMap.size_of(ISLAND, "vila")
	check(MapDiscovery.parts_of(size) <= 52, "não cabe no JSON")
	check_eq(w._known[ISLAND].vila, MapDiscovery.parts_in(size, Rect2i(IslandMap.CORE, IslandMap.CORE_SIZE)))
	check_eq(w._known[ISLAND].arredores, 3)
	var out := {}
	w.store_discoveries(out)
	var again: Dictionary = JSON.parse_string(JSON.stringify(out))
	var before: int = w._known[ISLAND].vila
	w.load_discoveries(again)
	check_eq(w._known[ISLAND].vila, before, "mudou ao carregar de novo")
	w.load_discoveries({ISLAND: {"explored": {"arredores": 1}}})
	check_eq(w._known[ISLAND].get("vila", 0), 0, "a vila nunca vista apareceu")
	w._known.clear()


func test_landmarks_appear_after_discovery() -> void:
	var pid := _enter()
	var names := func() -> Array: return MapMarkers.fixed(pid).filter(func(m: Dictionary) -> bool: return m.kind == "ponto").map(
		func(m: Dictionary) -> String: return m.label)
	_world().explored = 0
	check(names.call().is_empty(), "marcos antes da descoberta")
	_world().explored = MapDiscovery.reveal(_world().map, 0, VillageMap.center_of(Vector2i(23, 16)))
	check("Gruta das Cachoeiras" in names.call(), str(names.call()))
	check("Portal 01" not in names.call(), "portal sem ver")
	_world().leave()


func _access(id: String) -> Dictionary:
	return GameSession.submit_intent("world.access", {"id": id})


## O portal abre para todos, e a estrada do ônibus até cada porta fica curta.
func test_every_gate_is_on_the_way() -> void:
	var m := _map()
	var steps := {m.spawn: 0}
	var queue: Array[Vector2i] = [m.spawn]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not steps.has(cell + side) and m.is_free(cell + side):
				steps[cell + side] = steps[cell] + 1
				queue.append(cell + side)
	var limits := {"trilha_igarasselva": 30, "porta_salao": 50, "portal_01": 70, "porta_jokenpo": 130, "igreja_mariapolus": 60}
	for id: String in limits:
		check(steps.get(m.places[id], 999) <= limits[id], "%s a %d passos" % [id, steps.get(m.places[id], 999)])
	for y in range(20, 48):  # a rua principal não tem parede invisível
		check(range(43, 53).any(func(x: int) -> bool: return m.is_free(Vector2i(x, y)) and m.is_free(Vector2i(x + 1, y))), "rua fechada na linha %d" % y)


func test_village_accesses_replace_the_towers() -> void:
	for id: String in ["torre_ludgreen", "torre_nobre", "torre_piratobas"]:
		var place := DataRegistry.get_def("places", id)
		check_eq(place.kind, "acesso")
		check(not str(place.name).contains("Torre"), "ainda é torre: " + place.name)
		var pid := _enter("ardor")
		_world().actor(pid).position = VillageMap.center_of(_world().map.places[id])
		check(_access(place.expedition).ok, "acesso fechado: " + id)
		check_eq(_world().near_exit(pid), "masmorra", id)
		check(GameSession.submit_intent("world.expedition", {"id": place.expedition, "difficulty": "chicletinho"}).ok, "expedição: " + str(place.expedition))
		check_eq(_world().map.expedition, place.expedition)
		_world().leave()


func test_scent_finds_the_ancestral_chest() -> void:
	var pid := _enter()
	var pets := _mod("pets")
	pets.adopt(pid, "caramelo")
	var scenery := _mod("scenery")
	var spot: Dictionary = scenery.def("bau_ancestral")
	var e: Dictionary = pets.entry(pid, "caramelo")
	var owner := VillageMap.center_of(Vector2i(20, 60))
	var f := {"species": "caramelo", "pos": owner, "seen": {}, "state": "", "left": false, "walked": 0.0}
	check(pets._smell_secret(pid, f, e, owner, 60.0, 0.1), "não farejou")
	check_eq(f.state, "procurando")
	check(not pets._smell_secret(pid, f, e, VillageMap.center_of(Vector2i(60, 48)), 60.0, 0.1), "farejou de longe")
	_world().actor(pid).position = scenery.base_of(spot) + Vector2(0, 14)
	check(GameSession.submit_intent("scenery.use", {"spot": "bau_ancestral"}).ok, "baú não abriu")
	check(not GameSession.submit_intent("scenery.use", {"spot": "bau_ancestral"}).ok, "baú abriu duas vezes")
	check(not pets._smell_secret(pid, f, e, owner, 60.0, 0.1), "farejou baú vazio")
	_world().leave()


func test_monkeys_warn_before_they_land() -> void:
	var floor_node := Node2D.new()
	var objects := Node2D.new()
	floor_node.add_child(objects)
	ModuleRegistry.add_child(floor_node)
	var said: Array[String] = []
	var lesson := MonkeyLesson.create(floor_node, objects, func(t: String) -> void: said.append(t))
	var on_bridge := MonkeyLesson.PLANKS.get_center()
	var run := func(dodge: bool) -> void:
		for i in 60:
			lesson.update(0.1, on_bridge + (Vector2(60, 0) if dodge and lesson.phase >= MonkeyLesson.WARN else Vector2.ZERO))
			if lesson.phase == MonkeyLesson.STAY:
				break
		for i in 40:
			lesson.update(0.1, on_bridge)
			if lesson.phase == MonkeyLesson.REST:
				break
	run.call(false)
	check(said.size() == 1 and said[0].contains("caiu em você"), str(said))
	for i in 3:
		run.call(true)
	check(said[-1].contains("pegou o ritmo"), str(said))
	said.clear()
	lesson.phase = MonkeyLesson.REST
	for i in 100:
		lesson.update(0.1, Vector2.ZERO)
	check(lesson.phase == MonkeyLesson.REST and said.is_empty(), "aula sem ninguém")
	floor_node.queue_free()
