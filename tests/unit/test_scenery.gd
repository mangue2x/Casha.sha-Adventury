extends TestCase
## Módulo 04: interações do cenário.


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter() -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("scenery").tick(0.0)
	return pid


func _go(pid: String, spot: String) -> void:
	var actor: Dictionary = _mod("world").actor(pid)
	actor.dir = Vector2.ZERO
	actor.position = _mod("scenery").base_of(_mod("scenery").def(spot)) + Vector2(0, 8)


func _use(spot: String) -> Dictionary:
	return GameSession.submit_intent("scenery.use", {"spot": spot})


## Quem entra num cômodo é visto pelo amigo, e só vale perto da porta.
func test_friends_share_a_room() -> void:
	var pid := _enter()
	var scenery := _mod("scenery")
	var world := _mod("world")
	for room: String in ["arcade", "casa_zefinha"]:
		var here := {"room": room, "x": 9999, "y": 90.0, "facing": "left", "lying": false, "game": "pescaria"}
		world.actor(pid).position = VillageMap.center_of(world.map.spawn)
		check(not GameSession.submit_intent("scenery.room", here).ok, "entrou de longe: " + room)
		world.actor(pid).position = VillageMap.center_of(world.map.places[room])
		check(GameSession.submit_intent("scenery.room", here).ok, "não entrou: " + room)
		check_eq(scenery.guests("plr_outro", room), [pid])
		check_eq(scenery.guests(pid, room), [], "vejo a mim mesmo")
		check(scenery.inside[pid].at.x < 304.0, "saiu pela parede")
		var state: Dictionary = bytes_to_var(var_to_bytes(scenery.net_state()))
		scenery.net_apply(state)
		check_eq(scenery.net_state().inside, state.inside)
		scenery.tick(0.1)
		check(scenery.inside.has(pid), "sumiu sem sair")
		for bad: Dictionary in [{"x": "a"}, {"y": NAN}, {"room": "nada"}]:
			check(not GameSession.submit_intent("scenery.room", here.merged(bad, true)).ok, str(bad))
		if room == "arcade":
			check(GameSession.submit_intent("scenery.room", {"room": ""}).ok and scenery.inside.is_empty(), "não saiu")
	world.actor(pid).position = VillageMap.center_of(world.map.spawn)
	scenery.tick(0.1)
	check(scenery.inside.is_empty(), "ficou no cômodo depois de ir embora")


func test_every_spot_can_be_reached() -> void:
	check(_mod("scenery").self_test().is_empty(), str(_mod("scenery").self_test()))
	for s in [1, 7, 99]:
		for region: String in ["", "igarasselva", "trilha"]:
			var map: VillageMap = IslandMap.generate_trail("igarasselva", s) if region == "trilha" \
				else (IslandMap.generate(region, s) if region != "" else VillageMap.generate("ardor", s))
			var seen := {map.spawn: true}
			var queue: Array[Vector2i] = [map.spawn]
			while not queue.is_empty():
				var at: Vector2i = queue.pop_front()
				for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var next: Vector2i = at + d
					if not seen.has(next) and not map.blocked.has(next) and Rect2i(Vector2i.ZERO, map.size).has_point(next):
						seen[next] = true
						queue.append(next)
			for place: String in map.places:
				check(seen.has(map.places[place]), "porta fora de alcance: %s, semente %d" % [place, s])
			for spot: Dictionary in VillageMap.spots_of(map.region_id, map.area):
				if not spot.has("room"):
					var base: Vector2 = _mod("scenery").base_of(spot)
					check(seen.keys().any(func(c: Vector2i) -> bool: return VillageMap.center_of(c).distance_to(base) <= 22.0),
						"fora de alcance: %s, semente %d" % [spot.id, s])


func test_sit_rest_and_stand() -> void:
	var pid := _enter()
	check(not _use("banco_praca").ok or _mod("world").actor(pid).position.distance_to(Vector2(336, 352)) <= 26.0, "sentou de longe")
	_mod("scenery").clear()
	for spot: String in ["banco_praca", "rede_vila"]:
		_go(pid, spot)
		check(_use(spot).ok, spot)
		_mod("scenery").tick(0.1)
		check(_mod("scenery").poses.has(pid), "não ficou: %s" % spot)
		_mod("world").actor(pid).dir = Vector2.RIGHT
		_mod("scenery").tick(0.1)
		check(not _mod("scenery").poses.has(pid), "andar não levantou: %s" % spot)
	_go(pid, "banco_praca")
	_use("banco_praca")
	check_eq(_use("banco_praca").changes.kind, "levantar")


func test_lamps_and_fruit() -> void:
	var pid := _enter()
	_go(pid, "lampiao_1")
	_use("lampiao_1")
	check(not _mod("scenery").dark.has("lampiao_1"), "não acendeu de manhã")
	_use("lampiao_1")
	check(_mod("scenery").dark.has("lampiao_1"), "não apagou")
	_go(pid, "cajueiro_1")
	var item: String = _mod("scenery").def("cajueiro_1").item
	var before: int = _mod("alchemy").count(pid, item)
	check(_use("cajueiro_1").ok, "colher")
	check_eq(_mod("alchemy").count(pid, item), before + 1)
	check(not _use("cajueiro_1").ok, "colheu duas vezes")
	_mod("scenery").tick(float(_mod("scenery").rules().fruit_s) + 1.0)
	check(_use("cajueiro_1").ok, "a fruta não voltou")


func test_lamps_follow_the_night() -> void:
	var pid := _enter()
	var scenery := _mod("scenery")
	var sky := _mod("sky")
	var before: float = sky.minutes()
	sky._book()["minutes"] = 12 * 60.0
	scenery.tick(0.1)
	check(scenery.dark.has("lampiao_1") and scenery.label(pid, scenery.def("lampiao_1")) == "Acender o lampião", "aceso ao meio-dia")
	_go(pid, "lampiao_1")
	_use("lampiao_1")
	scenery.tick(0.1)
	check(not scenery.dark.has("lampiao_1") and scenery.dark.has("lampiao_2"), "não acendeu só um")
	sky._book()["minutes"] = 21 * 60.0
	scenery.tick(0.1)
	check(scenery.dark.is_empty(), "apagado à noite")
	_use("lampiao_1")
	scenery.tick(0.1)
	check(scenery.dark.has("lampiao_1"), "não deixou apagar")
	check(scenery.text_of(scenery.def("poco_vila")) in scenery.def("poco_vila").night, "o poço não sabe que é noite")
	sky._book()["minutes"] = 12 * 60.0
	check(scenery.text_of(scenery.def("poco_vila")) in scenery.def("poco_vila").lines, "o poço não sabe que é dia")
	sky._book()["minutes"] = before


func test_every_touch_has_a_sound() -> void:
	for spot in DataRegistry.list_defs("spots"):
		if spot.kind not in ["mapa", "pessoa", "pulsos"]:  # os três abrem uma tela própria
			check(TouchSounds.has(spot.kind), "%s sem som" % spot.kind)
	for kind: String in ["porta", "carinho"]:
		check(TouchSounds.has(kind), "%s sem som" % kind)


func test_secrets_pay_once() -> void:
	var pid := _enter()
	var coins := int(_mod("character").sheet(pid).progression.get("coins", 0))
	_go(pid, "ficha_perdida")
	check(_use("ficha_perdida").ok, "segredo")
	check(not _use("ficha_perdida").ok, "segredo duas vezes")
	check_eq(int(_mod("character").sheet(pid).progression.get("coins", 0)), coins + 15)
	check(not _use("gaveta_zefinha").ok, "gaveta de longe")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.casa_zefinha)
	check(_use("gaveta_zefinha").ok, "gaveta")
	check(not _use("nada").ok, "ponto que não existe")


func test_knock_and_network_copy() -> void:
	var pid := _enter()
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.casa_zefinha)
	check(GameSession.submit_intent("scenery.knock").ok, "bater")
	_mod("combat").events.clear()
	_mod("scenery").tick(0.1)
	check(_mod("combat").events.any(func(e: Dictionary) -> bool: return e.get("text", "") == "Toc, toc!"), "ninguém ouviu a batida")
	_go(pid, "banco_praca")
	_use("banco_praca")
	_mod("scenery").dark["lampiao_2"] = true
	_mod("scenery").picked["cajueiro_2"] = 9.0
	var state: Dictionary = _mod("scenery").net_state()
	_mod("scenery").clear()
	_mod("scenery").net_apply(state)
	check_eq(_mod("scenery").poses[pid].spot, "banco_praca")
	check(_mod("scenery").dark.has("lampiao_2") and _mod("scenery").picked.has("cajueiro_2"), "cópia incompleta")
	_mod("scenery").clear()


func test_rooms_match_places() -> void:
	for room in DataRegistry.list_defs("rooms"):
		check(ResourceLoader.exists(room.art), room.art)
		for item: Dictionary in room.items:
			check(not item.has("art") or ResourceLoader.exists(item.art), str(item))
			var at := Vector2(item.at[0], item.at[1])
			check(_mod("scenery").clamp_to_floor(room.id, at).distance_to(at) <= 26.0, "peça longe do chão em %s: %s" % [room.id, item])
		for d: Dictionary in room.get("decor", []):
			check(ResourceLoader.exists(d.art) and d.get("on", "movel") in ["piso", "parede", "movel", "frente"], str(d))
