extends TestCase
## Módulo 09: as alas do Salão da Casha (data/lobby_wings.json).


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _hall() -> Node:
	GameSession.set_mode(GameSession.Mode.SOLO)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", GameSession.local_player_id))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	if not scene.lobby:
		scene.enter_lobby()
	return scene


func _end(scene: Node) -> void:
	scene.free()
	_mod("character").unload_all()


func _piece(scene: Node, kind: String) -> Dictionary:
	return scene.wing.def.pieces.filter(func(p: Dictionary) -> bool: return p.get("kind", "") == kind)[0]


func test_wings_data() -> void:
	check_eq(Array(LobbyWing.self_test()), [])
	for d in DataRegistry.list_defs("lobby_wings"):
		var wing := LobbyWing.open(d.id)
		check(not wing.blocked(LobbyWing.START), "chega dentro de uma peça em " + d.id)
		check(not wing.blocked(LobbyWing.EXIT), "saída tapada em " + d.id)


## Toda peça e a saída se alcançam andando, sem atravessar nada.
func test_every_piece_can_be_reached() -> void:
	for d in DataRegistry.list_defs("lobby_wings"):
		var wing := LobbyWing.open(d.id)
		var seen := {LobbyWing.START: true}
		var line: Array[Vector2] = [LobbyWing.START]
		var names := {}
		while not line.is_empty():
			var here: Vector2 = line.pop_back()
			var target := wing.nearby(here)
			if target.has("piece"):
				names[target.piece.at] = true
			for step: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
				var next := here + step
				if not seen.has(next) and Rect2(40, 54, 561, 263).has_point(next) and not wing.blocked(next):
					seen[next] = true
					line.append(next)
		for p: Dictionary in d.pieces:
			check(not p.has("kind") or names.has(p.at), "não se alcança %s em %s" % [p.get("name", ""), d.id])


func test_doors_go_and_come_back() -> void:
	var scene := _hall()
	for d in DataRegistry.list_defs("lobby_wings"):
		scene.player_pos = LobbyWing.door_of(d) + Vector2(0, 16)
		check(not scene._is_blocked(scene.player_pos), "porta tapada: " + d.id)
		check_eq(scene.nearby().get("wing", ""), d.id)
		scene.interact()
		check(scene.wing != null and scene.wing.id == d.id, "não entrou: " + d.id)
		scene.player_pos = LobbyWing.EXIT
		scene.interact()
		check(scene.wing == null and scene.lobby, "não voltou: " + d.id)
	scene.player_pos = scene.PORTAL_POS + Vector2(0, 30)
	check_eq(scene.nearby().id, "portal", "o portal continua no lugar")
	for s: Dictionary in scene.STATIONS:
		scene.player_pos = s.pos + Vector2(0, 24)
		check_eq(scene.nearby().get("id", ""), s.id, "estação tapada")
	_end(scene)


func test_dummy_uses_the_weapon_in_hand() -> void:
	var scene := _hall()
	scene.go_to_wing("patio")
	var wing: LobbyWing = scene.wing
	var dummy := _piece(scene, "boneco")
	_mod("combat")._players.clear()  # sobra de outro teste
	var now: Dictionary = _mod("combat").practice(GameSession.local_player_id)
	check(_mod("combat").player(GameSession.local_player_id).is_empty(), "o treino deixou alguém em combate")
	var before := JSON.stringify(_mod("character").sheet(GameSession.local_player_id))
	check_eq(wing.strike(dummy, 1.0), now.damage)
	check_eq(wing.strike(dummy, 1.0), 0.0, "bateu antes da hora")
	wing.tick(now.interval + 0.01)
	check_eq(wing.strike(dummy, 0.0), now.damage * now.crit_mult, "sem crítico")
	check_eq(wing.hits, 2)
	check(wing.per_second() > 0.0, "sem dano por segundo")
	wing.tick(LobbyWing.COMBO_S + 0.1)
	wing.strike(dummy, 1.0)
	check_eq(wing.hits, 1, "a conta não recomeçou")
	check_eq(JSON.stringify(_mod("character").sheet(GameSession.local_player_id)), before, "o treino mexeu na ficha")
	_end(scene)


func test_bench_and_pages() -> void:
	var scene := _hall()
	scene.go_to_wing("patio")
	var bench := _piece(scene, "banco")
	scene.player_pos = LobbyWing.at(bench) + Vector2(0, 10)
	scene.interact()
	check_eq(scene.wing.seat, bench)
	scene.interact()
	check(scene.wing.seat.is_empty() and not scene.wing.blocked(scene.player_pos), "levantou dentro do banco")
	scene.go_to_wing("memoria")
	for kind: String in ["trofeus", "biblioteca", "armas", "conquistas", "primordial"]:
		var piece := _piece(scene, kind)
		scene.player_pos = LobbyWing.at(piece) + Vector2(0, 12)
		scene.interact()
		check(scene.popup != null and scene.popup.get_child(0) is PagePanel, "não abriu: " + kind)
		scene.close_popup()
	_end(scene)


func test_exhibits_follow_the_sheet() -> void:
	var scene := _hall()
	var pid := GameSession.local_player_id
	var won := func(kind: String) -> int:
		return LobbyExhibit.rows(kind, pid).filter(func(r: Array) -> bool: return r[2]).size()
	for kind: String in ["trofeus", "armas", "primordial"]:
		check_eq(won.call(kind), 0, "ficha nova com " + kind)
	_mod("character").sheet(pid).get_or_add("companions", {}).get_or_add("bonded", {})["brask"] = {"instance_id": "x", "level": 3, "xp": 0}
	check_eq(won.call("primordial"), 1)
	_mod("forge").add_weapon(pid, "chicote_fios_negros", "teste")
	check_eq(won.call("armas"), 1)
	_mod("character").sheet(pid).journal["fish"] = {DataRegistry.list_ids("fish")[0]: 2}
	check(str(LobbyExhibit.rows("biblioteca", pid)[0][0]).begins_with("Peixes  1/"), "o peixe não entrou na biblioteca")
	_end(scene)


## No salão, o portal e as estações seguram quem anda, e o botão alcança todos.
func test_hall_portal_and_stations_are_solid() -> void:
	var scene := _hall()
	check(scene._is_blocked(scene.PORTAL_POS), "dá para atravessar o portal")
	check(not scene._is_blocked(scene.player_pos), "começa dentro de uma peça")
	var seen := {scene.player_pos: true}
	var line: Array[Vector2] = [scene.player_pos]
	var found := {}
	while not line.is_empty():
		var here: Vector2 = line.pop_back()
		scene.player_pos = here
		var target: Dictionary = scene.nearby()
		found[target.get("wing", target.get("id", ""))] = true
		for step: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			var next := here + step
			if not seen.has(next) and Rect2(40, 54, 561, 263).has_point(next) and not scene._is_blocked(next):
				seen[next] = true
				line.append(next)
	for s: Dictionary in scene.STATIONS:
		check(scene._is_blocked(s.pos), "dá para atravessar " + str(s.id))
		check(found.has(s.id), "não se alcança " + str(s.id))
	check(found.has("portal"), "não se alcança o portal")
	for d in DataRegistry.list_defs("lobby_wings"):
		check(found.has(d.id), "não se alcança a porta de " + d.id)
		check(not scene._is_blocked(LobbyWing.door_of(d) + Vector2(0, 16)), "volta para dentro de uma peça")
	_end(scene)
