extends TestCase
## Módulo 04: Terminal Pelopedas Silvestre, viagens e a vila de Igarasselva.

const ISLAND := "igarasselva"
const NEEDS := ["ruinas_fumaca", "masmorra_fios", "templo_gosma"]

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	if pid == GameSession.local_player_id:  # a contagem dele é a da sessão
		return GameSession.submit_intent(type, payload)
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _person() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	return pid


## Um personagem na Vila Inicial, em frente ao terminal.
func _enter(cleared := false) -> String:
	var pid := _person()
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	_walk_to_terminal(pid)
	if cleared:
		_clear(pid)
	return pid


func _clear(pid: String) -> void:
	for id: String in NEEDS:
		_mod("quests")._on_expedition_completed(pid, id)


func _walk_to_terminal(pid: String) -> void:
	var world := _mod("world")
	for id: String in world.map.places:
		if DataRegistry.get_def("places", id).kind == "terminal":
			world.actor(pid).position = VillageMap.center_of(world.map.places[id])


func test_routes_follow_the_agreed_world() -> void:
	var routes := DataRegistry.list_defs("routes")
	routes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	check_eq(routes.map(func(r: Dictionary) -> String: return r.id), ["vila_inicial", "igarasselva", "jangamarelo", "woodlist_old_town", "tarabajira",
		"ingaratus", "consetion", "ohbela_city", "hellcity", "jangateros", "itaseaca"])
	check_eq(routes.filter(func(r: Dictionary) -> bool: return r.open).size(), 3)
	check_eq(int(DataRegistry.get_def("routes", "jangateros").stars), 4)
	check_eq(int(DataRegistry.get_def("regions", "jangateros").challenge), 4)
	for r: Dictionary in routes:
		check(ResourceLoader.exists(r.art), "sem arte: " + str(r.id))
		if DataRegistry.has_def("regions", r.region):
			check_eq(int(r.stars), int(DataRegistry.get_def("regions", r.region).challenge), r.id)
	check_eq(_mod("transport").self_test(), PackedStringArray())


func test_new_character_only_has_the_first_region() -> void:
	var pid := _enter()
	var transport := _mod("transport")
	check_eq(transport.status_of(pid, "vila_inicial"), "aqui")
	check_eq(transport.status_of(pid, ISLAND), "bloqueada")
	check_eq(transport.status_of(pid, "tarabajira"), "obras")
	check_eq(transport.missing(pid, ISLAND), NEEDS)
	check_eq(_send(pid, "transport.board", {"to": ISLAND}).error, "locked")
	check_eq(_send(pid, "transport.board", {"to": "tarabajira"}).error, "closed")
	check_eq(_send(pid, "transport.board", {"to": "vila_inicial"}).error, "already_here")
	check_eq(_send(pid, "transport.board", {"to": "lugar_nenhum"}).error, "unknown_stop")
	check_eq(_mod("world").map.region_id, "ardor")
	for id: String in NEEDS.slice(0, 2):
		_mod("quests")._on_expedition_completed(pid, id)
	check_eq(_send(pid, "transport.board", {"to": ISLAND}).error, "locked", "duas de três não bastam")
	_mod("world").leave()


func test_the_bus_only_leaves_from_the_terminal() -> void:
	var pid := _enter(true)
	_mod("world").actor(pid).position = VillageMap.center_of(VillageMap.SPAWN_CELL)
	check_eq(_send(pid, "transport.board", {"to": ISLAND}).error, "too_far")
	_mod("world").leave()
	check_eq(_send(pid, "transport.board", {"to": ISLAND}).error, "not_in_world")


func test_trip_there_and_back_keeps_the_discovery() -> void:
	var pid := _enter(true)
	var world := _mod("world")
	var transport := _mod("transport")
	check(_send(pid, "transport.board", {"to": ISLAND}).ok, "não embarcou")
	check_eq([world.map.region_id, world.map.area, transport.trip.state], [ISLAND, "vila", "viajando"])
	check_eq(transport.trip.fresh, [pid])
	check(transport.is_at_terminal(pid), "não desceu no terminal")
	world.store_locations()
	var sheet: Dictionary = _mod("character").sheet(pid)
	check_eq(sheet.journal.stops, [ISLAND])
	check_eq(transport.start_region(pid), ISLAND, "voltar ao jogo perdeu a ilha")
	check(_send(pid, "transport.board", {"to": "vila_inicial"}).ok, "não voltou")
	check_eq(world.map.region_id, sheet.identity.region)
	check(transport.is_at_terminal(pid), "não desceu no terminal da volta")
	check_eq(transport.trip.fresh, [])
	# O que foi descoberto não fecha mais, mesmo sem o registro das expedições.
	sheet.journal.expeditions.clear()
	check_eq(transport.status_of(pid, ISLAND), "aberta")
	check(_send(pid, "transport.board", {"to": ISLAND}).ok, "segunda viagem")
	check_eq(sheet.journal.stops, [ISLAND], "descoberta repetida")
	world.leave()


func test_old_saves_and_unknown_places_start_at_home() -> void:
	var pid := _person()
	var sheet: Dictionary = _mod("character").sheet(pid)
	var transport := _mod("transport")
	check(not sheet.journal.has("stops"), "a ficha nova já veio com paradas")
	check_eq(transport.start_region(pid), sheet.identity.region)
	sheet.location.region_id = ISLAND  # visitou como convidado, sem ter liberado
	check_eq(transport.start_region(pid), sheet.identity.region)
	sheet.location.region_id = "lugar_nenhum"
	check_eq(transport.start_region(pid), sheet.identity.region)


func test_discovery_survives_the_save_file() -> void:
	var pid := _enter(true)
	check(_send(pid, "transport.board", {"to": ISLAND}).ok, "viagem negada")
	_mod("world").leave()
	var path := "user://_selftest/viagem.json"
	check_eq(SaveManager.write(path, "player", _mod("character").sheet(pid)), OK)
	var read := SaveManager.read(path, "player")
	check(read.ok, "leitura")
	check_eq(Array(read.data.journal.stops), [ISLAND])


func test_later_trips_can_cost_coins() -> void:
	var pid := _enter(true)
	var route := DataRegistry.get_def("routes", ISLAND)
	var before: int = int(route.cost)
	route.cost = 40
	var progression: Dictionary = _mod("character").sheet(pid).progression
	progression["coins"] = 0
	check(_send(pid, "transport.board", {"to": ISLAND}).ok, "a primeira é de graça")
	check(_send(pid, "transport.board", {"to": "vila_inicial"}).ok, "voltar para casa é de graça")
	check_eq(_send(pid, "transport.board", {"to": ISLAND}).error, "not_enough_coins")
	progression.coins = 50
	check(_send(pid, "transport.board", {"to": ISLAND}).ok, "viagem negada")
	check_eq(int(progression.coins), 10)
	route.cost = before
	_mod("world").leave()


# --- Em grupo


## O anfitrião, com o amigo do lado, e os dois liberados.
func _enter_pair(friend_cleared := true) -> Array:
	var host := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", host))
	_send(host, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("transport").trip = {}
	_mod("world").enter_village(host, "ardor", 99)
	_walk_to_terminal(host)
	_clear(host)
	var friend := _person()
	if friend_cleared:
		_clear(friend)
	_mod("world").add_actor(friend)
	_walk_to_terminal(friend)
	return [host, friend]


func test_everyone_must_confirm() -> void:
	var pair := _enter_pair()
	var transport := _mod("transport")
	var world := _mod("world")
	check_eq(_send(pair[1], "transport.board", {"to": ISLAND}).error, "host_only")
	check(_send(pair[0], "transport.board", {"to": ISLAND}).ok, "viagem negada")
	check_eq([transport.trip.state, world.map.region_id], ["convite", "ardor"])
	check_eq(_send(pair[0], "transport.board", {"to": ISLAND}).error, "busy")
	check_eq(_send(pair[1], "transport.answer", {"id": 999999, "yes": true}).error, "no_trip")
	check_eq(_send(pair[1], "transport.answer", {"id": transport.trip.id, "yes": "sim"}).error, "bad_answer")
	check(_send(pair[1], "transport.answer", {"id": transport.trip.id, "yes": true}).ok, "resposta negada")
	check_eq([transport.trip.state, world.map.region_id], ["viajando", ISLAND])
	check_eq(world.player_ids().size(), 2)
	for pid: String in pair:
		check_eq(_mod("character").sheet(pid).journal.stops, [ISLAND])
	world.leave()


func test_refusal_and_silence_cancel_the_trip() -> void:
	var pair := _enter_pair()
	var transport := _mod("transport")
	_send(pair[0], "transport.board", {"to": ISLAND})
	check(_send(pair[1], "transport.answer", {"id": transport.trip.id, "yes": false}).ok, "resposta negada")
	check_eq([transport.trip.state, transport.trip.by], ["recusada", pair[1]])
	check(_send(pair[0], "transport.board", {"to": ISLAND}).ok, "não deu para convidar de novo")
	transport.tick(transport.ANSWER_TIME + 1.0)
	check_eq([transport.trip.state, transport.trip.by], ["recusada", ""])
	# Quem sai do mundo não segura os outros.
	_send(pair[0], "transport.board", {"to": ISLAND})
	_mod("world").remove_actor(pair[1])
	transport.tick(0.1)
	check_eq(_mod("world").map.region_id, ISLAND)
	_mod("world").leave()
	transport.refresh()
	check_eq(transport.trip, {})


func test_one_friend_without_the_requirements_holds_the_bus() -> void:
	var pair := _enter_pair(false)
	check_eq(_send(pair[0], "transport.board", {"to": ISLAND}).error, "locked")
	check_eq(_mod("transport").held_back(ISLAND), {pair[1]: NEEDS})
	check(not _mod("character").sheet(pair[1]).journal.has("stops"), "liberou sem cumprir")
	_mod("world").leave()


func test_client_gets_the_trip_and_the_same_island() -> void:
	var pid := _enter(true)
	_send(pid, "transport.board", {"to": ISLAND})
	var world := _mod("world")
	var area: Dictionary = bytes_to_var(var_to_bytes(world.net_area()))
	var trip: Dictionary = bytes_to_var(var_to_bytes(_mod("transport").trip))
	check_eq(trip, _mod("transport").trip)
	var blocked: Dictionary = world.map.blocked
	world.map = null
	check(world.apply_area(area), "o mapa não mudou")
	check_eq(world.map.region_id, ISLAND)
	check_eq(world.map.blocked, blocked)
	world.leave()


# --- Igarasselva


func test_island_is_walkable() -> void:
	var m := _map_of(ISLAND)
	check(m is IslandMap, "não é o mapa pronto")
	check(m.is_free(m.spawn), "entrada bloqueada")
	var seen := m.reachable_from(m.spawn)
	check_eq(m.places.size(), VillageMap.places_of(ISLAND).size() + 1)  # e o Bora Bora
	for id: String in m.places:
		check(seen.has(m.places[id]), "porta de %s inalcançável" % id)
	check(seen.has(m.npcs.silvestre + Vector2i.DOWN) or seen.has(m.npcs.silvestre + Vector2i.RIGHT), "Seu Silvestre inalcançável")
	for piece in (m as IslandMap).pieces:
		check(ResourceLoader.exists("res://assets/tilesets/%s/%s.png" % [ISLAND, piece.art]), "sem arte: " + str(piece.art))
	check(seen.size() > 150, "só %d células livres" % seen.size())


func _map_of(region: String) -> VillageMap:
	return _mod("world")._generate(region, "vila", 7)


func test_quests_point_to_the_bus_while_away() -> void:
	var pid := _enter(true)
	_send(pid, "transport.board", {"to": ISLAND})
	var marks := MapMarkers.fixed(pid).filter(func(m: Dictionary) -> bool: return m.kind in MapMarkers.QUEST_KINDS)
	check(not marks.is_empty(), "nenhuma missão marcada")
	var places: Dictionary = _mod("world").map.places
	for m: Dictionary in marks:  # a missão da igreja é daqui mesmo
		check(m.cell in [places.terminal_igarasselva, places.igreja_mariapolus], str(m))
	check(marks.any(func(m: Dictionary) -> bool: return m.cell == places.terminal_igarasselva), "nada aponta para o ônibus")
	check(_mod("world").explored_pct("ardor") >= 0, "exploração")
	_mod("world").leave()


# --- Telas


func test_board_and_trip_draw_without_errors() -> void:
	var host := GameSession.local_player_id
	var pair := _enter_pair()
	_mod("world").remove_actor(pair[1])
	var parent := (Engine.get_main_loop() as SceneTree).root.get_child(-1)
	var panel := TerminalPanel.new()
	parent.add_child(panel)
	check_eq(panel.selected, ISLAND, "não abriu na estrada livre")
	for stop in DataRegistry.list_ids("routes"):
		panel.select(stop)
		panel.show_tab("requisitos")
		panel.show_tab("info")
	panel.free()
	check(_send(host, "transport.board", {"to": ISLAND}).ok, "viagem negada")
	var view := TravelView.create(_mod("transport").trip, host)
	parent.add_child(view)
	view.skip()
	check(not view._skipped, "a primeira chegada não se pula")
	for i in 100:
		view._process(0.05)
	check_eq(view.phase, TravelView.DRIVE, "chegou antes de o destino carregar")
	view.land()
	for i in 120:
		view._process(0.05)
	check(view.done, "a viagem não acabou")
	view.free()
	_mod("world").leave()
