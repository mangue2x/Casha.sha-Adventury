extends TestCase
## Módulo 11: armas liberadas por região.


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(place := "ferraria", region := "") -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	if region != "":
		_mod("world").travel_region(region)
	_mod("character").sheet(pid).progression.level = 30
	_mod("character").add_coins(pid, 5000)
	if place != "":
		_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])
	return pid


func _send(type: String, payload := {}) -> Dictionary:
	return GameSession.submit_intent(type, payload)


func _recipe(weapon: String) -> Dictionary:
	return DataRegistry.get_def("recipes", "receita_" + weapon)


func test_thirty_then_twenty_and_the_katanas() -> void:
	check(WeaponStock.self_test().is_empty(), str(WeaponStock.self_test()))
	var count := {}
	for w in DataRegistry.list_ids("weapons"):
		var stop: String = WeaponStock.origin(w).get("stop", "reservada")
		count[stop] = count.get(stop, 0) + 1
	check_eq(count, {"vila_inicial": 41, "igarasselva": 20, "reservada": DataRegistry.list_ids("weapons").size() - 61})


## Toda classe acha arma do próprio domínio já na região inicial.
func test_every_class_has_a_first_weapon() -> void:
	for c in DataRegistry.list_defs("combat_classes"):
		check(DataRegistry.list_defs("weapons").any(func(w: Dictionary) -> bool:
			return WeaponStock.origin(w.id).get("stop", "") == "vila_inicial" and CombatClasses.in_domain(c, w)), c.id + " sem arma")


func test_each_shop_sells_its_own() -> void:
	var pid := _enter()
	check(_send("forge.buy", {"id": "espada_curta"}).ok, "não vendeu a da vila")
	for id: String in ["espada", "rapieira", "graveto_encantado", "canhao_gravitacional"]:
		check_eq(_send("forge.buy", {"id": id}).get("error"), "not_for_sale", id)
	pid = _enter("feira_igarasselva", "igarasselva")
	check(_send("forge.buy", {"id": "rapieira"}).ok, "a feira não vendeu")
	for id: String in ["espada_curta", "ferro_bruto", "cubo_de_plasma"]:
		check_eq(_send("forge.buy", {"id": id}).get("error"), "not_for_sale", id)
	check_eq(_send("forge.sell", {"weapon": _mod("forge").weapons(pid)[-1].instance_id}).get("error"), "too_far")


func test_recipes_follow_the_region() -> void:
	var pid := _enter()
	var forge := _mod("forge")
	forge.smith(pid).level = 20
	check(forge.knows(pid, _recipe("espada_curta")), "loja da vila")
	for id: String in ["espada", "rapieira", "estilingue", "espada_de_bronze", "cubo_de_plasma"]:
		check(not forge.knows(pid, _recipe(id)), "ainda não: " + id)
	_mod("quests")._on_expedition_completed(pid, "ruinas_fumaca")
	forge._on_expedition_completed(pid, "ruinas_fumaca")
	check_eq(forge.smith(pid).recipes.size(), 1)
	check(DataRegistry.get_def("recipes", forge.smith(pid).recipes[0]) in forge.scrolls("vila_inicial"), "pergaminho de outra região")
	# Quem já aprendeu uma receita reservada continua com ela.
	forge.learn(pid, "receita_espada")
	check(forge.knows(pid, _recipe("espada")), "perdeu a receita")
	_mod("transport")._journal(pid).get_or_add("stops", []).append("igarasselva")
	check(forge.knows(pid, _recipe("rapieira")), "a feira já ensina")


## Arma reservada que já era da pessoa vale como antes.
func test_owners_keep_reserved_weapons() -> void:
	var pid := _enter()
	var forge := _mod("forge")
	var w: Dictionary = forge.add_weapon(pid, "katana_vento", "compra")
	check(_send("combat.equip", {"weapon": w.instance_id, "slot": 0}).ok, "não equipou")
	check_eq(forge.find(pid, w.instance_id).def_id, "katana_vento")
	check(_send("combat.equip", {"weapon": "punhos", "slot": 0}).ok, "não soltou")
	check(_send("forge.sell", {"weapon": w.instance_id}).ok, "não vendeu")


func test_mago_leaves_one_new_weapon_each_time() -> void:
	var pid := _enter("", "igarasselva")
	var forge := _mod("forge")
	var pool: Array = WeaponStock.from("igarasselva", "chefe")
	for i in 7:
		forge._on_expedition_completed(pid, "masmorra_mago")
		for w: Dictionary in forge.weapons(pid).filter(func(one: Dictionary) -> bool: return one.def_id != "punhos"):
			forge.weapons(pid).erase(w)  # guarda, para sempre haver lugar
			forge.trade.chest(pid).append(w)
	var got: Array = forge.trade.chest(pid).map(func(w: Dictionary) -> String: return w.def_id).filter(func(id: String) -> bool: return id in pool)
	got.sort()
	pool.sort()
	check_eq(got, pool, "as cinco, sem repetir")
	pid = _enter()
	forge._on_expedition_completed(pid, "ruinas_fumaca")
	check_eq(forge.weapons(pid).size(), 1, "chefe da primeira região não dá arma")


func test_creatures_drop_what_the_place_has() -> void:
	var pid := _enter("")
	var world := _mod("world")
	var combat := _mod("combat")
	world.travel_to("arredores")
	combat.tick(0.0)
	var found := {}
	for i in 600:
		var id: String = combat.enemies.keys()[0]
		combat.enemies[id].hitters = {pid: true} if combat.enemies[id].hitters is Dictionary else [pid]
		_mod("forge")._on_entity_defeated(id, pid)
		for cell: Vector2i in world.map.features.keys():
			if world.map.features[cell].kind == "arma":
				found[world.map.features[cell].weapon] = true
				world.map.features.erase(cell)
	check(found.size() >= 3, "quase nada caiu: %s" % found)
	for id: String in found:
		check(id in WeaponStock.from("vila_inicial", "criatura"), "não é daqui: " + id)


func test_market_panel_shows_only_its_weapons() -> void:
	_enter("feira_igarasselva", "igarasselva")
	var panel := ForgePanel.market("feira_igarasselva", "tiao")
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	var ids: Array = panel.tabs["Comprar"].call().map(func(p: Dictionary) -> String: return p.id)
	ids.sort()
	var pool: Array = WeaponStock.from("igarasselva", "loja")
	pool.sort()
	check_eq(ids, pool)
	panel.free()
