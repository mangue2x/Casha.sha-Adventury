extends TestCase
## Pesca, venda de peixe, fogareiro e a missão da vara.

var _seq := 0


func _m(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(rod := true) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_m("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_m("world").enter_village(pid, "ardor", 99)
	_m("alchemy").potions(pid)
	if rod:
		_m("alchemy").add_item(pid, "vara_de_pesca", 1)
	_m("fishing").tick(0.0)
	return pid


func _stand(pid: String, cell: Vector2i) -> void:
	_m("world").actor(pid).position = VillageMap.center_of(cell)


func _until(pid: String, phase: String) -> bool:
	for i in 400:
		if _m("fishing").casts.get(pid, {}).get("phase", "") == phase:
			return true
		_m("fishing").tick(0.05)
	return false


func test_spots_are_reachable_and_on_water() -> void:
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		for s in 20:
			var m := VillageMap.generate(region, s)
			var seen := m.reachable_from(VillageMap.SPAWN_CELL)
			check(m.fishing.size() >= 3, "poucos pontos")
			for spot: Array in m.fishing:
				check(seen.has(spot[0]), "%s %d: ponto %s inalcançável" % [region, s, spot[0]])
				check(m.water.has(spot[1]) and not m.is_free(spot[1]), "boia fora da água em %s" % spot[1])
	check(WildMap.generate("ardor", 1).fishing.is_empty(), "ponto de pesca nos arredores")


func test_cast_rules() -> void:
	var pid := _enter(false)
	check_eq(_send(pid, "fishing.cast").get("error"), "too_far")
	_stand(pid, VillageMap.FISHING_SPOTS[0][0])
	check_eq(_send(pid, "fishing.cast").get("error"), "no_rod")
	check_eq(_send(pid, "fishing.pull").get("error"), "not_fishing")
	_m("alchemy").add_item(pid, "vara_de_pesca", 1)
	check(_send(pid, "fishing.cast").ok, "não lançou")
	check_eq(_send(pid, "fishing.cast").get("error"), "already_fishing")
	_send(pid, "world.input", {"dir": [0, 1]})
	_m("fishing").tick(0.05)
	check(_m("fishing").casts.is_empty(), "andar deveria largar a vara")
	_m("world").leave()


func test_catch_goes_to_bag_and_record() -> void:
	var pid := _enter()
	var fishing := _m("fishing")
	_stand(pid, VillageMap.FISHING_SPOTS[1][0])
	_send(pid, "fishing.cast")
	check(_until(pid, "fisgar"), "nenhum peixe mordeu")
	check_eq(fishing.net_state()[pid][3], "", "a rede contou a espécie antes da hora")
	var r := _send(pid, "fishing.pull")
	check(r.ok and DataRegistry.has_def("fish", r.changes.fish), str(r))
	check_eq(_m("alchemy").count(pid, r.changes.fish), 1)
	check_eq(int(fishing.record(pid)[r.changes.fish]), 1)
	check_eq(_send(pid, "fishing.pull").get("error"), "not_now", "puxou duas vezes")
	check(_until(pid, "mostrar"), "não mostrou o peixe")
	check(fishing.casts[pid].fresh, "espécie nova sem aviso")
	var copy: Dictionary = fishing.net_state()
	fishing.net_apply(copy)
	check_eq(fishing.net_state(), copy)
	_m("world").leave()


func test_pull_too_early_or_too_late() -> void:
	var pid := _enter()
	_stand(pid, VillageMap.FISHING_SPOTS[2][0])
	_send(pid, "fishing.cast")
	check(_until(pid, "esperar"), "não esperou")
	check_eq(_send(pid, "fishing.pull").changes.fish, "")
	check(_until(pid, ""), "não terminou")
	_send(pid, "fishing.cast")
	check(_until(pid, "escapou"), "o peixe esperou para sempre")
	check(_m("fishing").record(pid).is_empty(), "registrou peixe que escapou")
	_m("world").leave()


func test_chances_follow_weight() -> void:
	var fishing: GDScript = load("res://scripts/fishing/fishing_module.gd")
	var seen := {}
	for i in 1000:
		var id: String = fishing.roll(i / 1000.0)
		seen[id] = int(seen.get(id, 0)) + 1
	check_eq(seen.size(), 5)
	check(seen.piabinha > seen.tilapia and seen.tilapia > seen.cara_dourado and seen.cara_dourado > seen.traira_sombria \
		and seen.traira_sombria > seen.peixe_luminoso, str(seen))


func test_rods_and_baits() -> void:
	var pid := _enter(false)
	var alchemy := _m("alchemy")
	var fishing := _m("fishing")
	_m("character").add_coins(pid, 1000)
	_stand(pid, _m("world").map.places.cabana_pesca)
	check_eq(_send(pid, "homes.buy", {"item": "vara_encantada", "amount": 2}).get("error"), "full", "duas varas iguais")
	for item: String in ["vara_reforcada", "vara_encantada", "isca_comum", "isca_especial"]:
		check(_send(pid, "homes.buy", {"item": item, "amount": 1}).ok, item)
	check_eq(_send(pid, "homes.buy", {"item": "vara_encantada", "amount": 1}).get("error"), "full")
	var used := []
	for i in 3:
		_stand(pid, _m("world").map.fishing[0][0])
		var r := _send(pid, "fishing.cast")
		check(r.ok, str(r))
		used.append(r.changes.bait)
		if i == 0:
			check_eq(fishing.casts[pid].gear, {"wait_pct": -65.0, "window_pct": 40.0, "luck_pct": 150.0})
		fishing.casts.clear()
	check_eq(used, ["isca_especial", "isca_comum", ""], "a melhor isca vai primeiro")
	check_eq(alchemy.count(pid, "isca_especial") + alchemy.count(pid, "isca_comum"), 0)
	var rare := [0, 0]
	for i in 1000:
		for k in 2:
			if DataRegistry.get_def("fish", fishing.roll(i / 1000.0, k * 150.0)).rarity != "comum":
				rare[k] += 1
	check(rare[1] > rare[0] * 1.6, str(rare))
	_m("world").leave()


func test_sell_cook_and_eat() -> void:
	var pid := _enter()
	var alchemy := _m("alchemy")
	alchemy.add_item(pid, "piabinha", 5)
	check_eq(_send(pid, "shops.sell", {"item": "piabinha"}).get("error"), "not_bought_here", "vendeu longe do balcão")
	check_eq(_send(pid, "shops.cook", {"food": "piabinha_frita"}).get("error"), "too_far")
	_stand(pid, _m("world").map.places.cabana_pesca)
	var before: int = _m("shops").coins(pid)
	check(_send(pid, "shops.sell", {"item": "piabinha", "amount": 2}).ok, "não vendeu")
	check_eq(_m("shops").coins(pid) - before, 4)
	for bad: Variant in [0, -3, "2", 99]:
		check(not _send(pid, "shops.sell", {"item": "piabinha", "amount": bad}).ok, "aceitou %s" % bad)
	check_eq(_send(pid, "shops.sell", {"item": "raiz_carmim"}).get("error"), "not_bought_here")
	check_eq(_send(pid, "shops.sell", {"item": "vara_de_pesca"}).get("error"), "not_bought_here")
	check(_send(pid, "shops.cook", {"food": "piabinha_frita"}).ok, "não cozinhou")
	check_eq(alchemy.count(pid, "piabinha"), 1)
	check_eq(_send(pid, "shops.cook", {"food": "piabinha_frita"}).get("error"), "not_enough_items")
	_m("combat").tick(0.0)
	_m("combat").player(pid).hp = 1.0
	check(_send(pid, "alchemy.eat", {"food": "piabinha_frita"}).ok, "não comeu")
	check(_m("combat").player(pid).hp > 1.0, "não curou")
	check_eq(alchemy.mods(pid).speed_pct, 5.0)
	check_eq(_send(pid, "alchemy.eat", {"food": "piabinha_frita"}).get("error"), "not_enough_items")
	# A comida não ocupa a vaga dos elixires, e a nova troca a anterior.
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok and _send(pid, "alchemy.drink", {"slot": 1}).ok, "comida ocupou vaga")
	alchemy.add_item(pid, "cara_assado", 1)
	_send(pid, "alchemy.eat", {"food": "cara_assado"})
	check_eq(alchemy.effects(pid).filter(func(e: Dictionary) -> bool: return e.slot == alchemy.FOOD_SLOT).size(), 1)
	_m("world").leave()


func test_rod_quest() -> void:
	var pid := _enter(false)
	var quests := _m("quests")
	var cell: Vector2i = VillageMap.NPC_CELLS.pescador
	_stand(pid, cell + Vector2i.LEFT)
	_send(pid, "quests.talk", {"npc": "pescador"})
	_send(pid, "quests.choose", {"option": 1})
	_send(pid, "quests.talk", {"npc": "pescador"})
	check(_send(pid, "quests.choose", {"option": 0}).ok, "não aceitou")
	_send(pid, "quests.talk", {"npc": "pescador"})
	check(_send(pid, "quests.choose", {"option": 0}).ok, "não entregou as folhas")
	check(_m("fishing").has_rod(pid), "não ganhou a vara")
	check_eq(quests.current_step(pid, "linha_e_anzol").get("id"), "primeiro_peixe")
	_stand(pid, VillageMap.FISHING_SPOTS[0][0])
	_send(pid, "fishing.cast")
	_until(pid, "fisgar")
	_send(pid, "fishing.pull")
	check_eq(quests.current_step(pid, "linha_e_anzol").get("id"), "historia")
	_send(pid, "quests.talk", {"npc": "pescador"})
	_send(pid, "quests.choose", {"option": 0})
	check(quests.is_done(pid, "linha_e_anzol"), "não terminou")
	check(quests.is_open(pid, DataRegistry.get_def("quests", "peixada")), "a peixada não abriu")
	_m("world").leave()


func test_scene_fishes_and_opens_the_counter() -> void:
	var character := _m("character")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_m("save").campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_m("save").campaign = {}
	_m("alchemy").add_item(pid, "vara_de_pesca", 1)
	_m("alchemy").add_item(pid, "tilapia", 2)
	_stand(pid, VillageMap.FISHING_SPOTS[0][0])
	scene._process(0.016)
	check_eq(scene._target().id, "pesca", "o pescador ficou na frente do ponto")
	scene.interact()
	for i in 400:
		scene._process(0.05)
		if scene._target().label == "Puxar agora!":
			break
	scene.interact()
	check(not _m("fishing").record(pid).is_empty(), "a cena não pescou")
	for i in 60:
		scene._process(0.05)
	check(_m("fishing").casts.is_empty() and scene._fishing_view._rigs.is_empty(), "sobrou vara na tela")
	scene.open_inventory()
	scene.inventory.show_tab("peixes")
	scene.inventory.show_tab("comidas")
	scene.inventory.close()
	_stand(pid, _m("world").map.places.cabana_pesca)
	scene.interact()
	check(scene.inventory is RoomPanel, "a oficina não abriu")
	var room: RoomPanel = scene.inventory
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("service", "") == "vender_peixe")[0])
	check(room.child is CounterPanel, "o balcão não abriu")
	var before: int = _m("shops").coins(pid)
	room.child.tabs["Vender"].call()[-1].action.call()
	check(_m("shops").coins(pid) > before, "o botão não vendeu")
	room.close()
	room.leave()
	check(scene.inventory == null, "não voltou para a rua")
	scene.free()
	character.unload_all()
