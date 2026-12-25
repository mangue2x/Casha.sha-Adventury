extends TestCase
## Módulo 11: donos das armas, moedas, balcão da ferraria e ofício de ferreiro.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _forge() -> GameModule:
	return _mod("forge")


func _sheet(pid: String) -> Dictionary:
	return _mod("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem novo, na porta da ferraria.
func _enter(coins := 0) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_mod("character").add_coins(pid, coins)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func test_catalogue_is_complete() -> void:
	var groups := {}
	for w in DataRegistry.list_defs("weapons"):
		groups[w.group] = groups.get(w.group, 0) + 1
		check(w.get("permanent", false) or DataRegistry.has_def("recipes", "receita_" + w.id), w.id + " sem receita")
	check_eq(groups, {"vila": 27, "medieval": 6, "magica": 6, "tecnologica": 6, "comica": 12, "chefe": 4, "inicial": 1,
		"iniciante": 51, "base": 16, "disparador": 12, "improvisada": 16, "especial": 16, "regional": 18, "bebida": 11})
	var slots := DataRegistry.list_defs("forge_rarities").map(func(r: Dictionary) -> Array: return [int(r.slots), int(r.coins)])
	check_eq(slots, [[0, 200], [1, 500], [2, 1000], [3, 3000]], "espaços e preços aprovados")
	for price: Array in [["espada", 50], ["adaga", 80], ["machado", 180], ["arco", 120], ["besta", 200], ["cajado", 250]]:
		check_eq(int(DataRegistry.get_def("weapons", price[0]).price), price[1], price[0])
	for boss: String in ["renato", "rita", "malucaca"]:
		for rank: String in ["D", "C", "B", "A", "S"]:
			check_eq(DataRegistry.list_defs("materials").filter(func(m: Dictionary) -> bool:
				return m.get("boss", "") == boss and rank in m.get("ranks", [])).size(), 1, boss + " " + rank)


func test_new_character_owns_only_the_fists() -> void:
	var pid := _enter()
	var owned: Array = _forge().weapons(pid)
	check_eq(owned.map(func(w: Dictionary) -> String: return w.def_id), ["punhos"])
	check_eq(_mod("combat").loadout(pid).weapons, [owned[0].instance_id, owned[0].instance_id])
	check_eq(_send(pid, "combat.equip", {"weapon": "lancador", "slot": 0}).get("error"), "not_owned")
	# Um espaço apontando para nada volta a ter os punhos.
	_sheet(pid).equipment.weapons[0] = "itm_0000000000000000"
	var slots: Array = _mod("combat").loadout(pid).weapons
	check_eq(slots[0], owned[0].instance_id)
	_leave()


func test_old_campaign_keeps_every_weapon() -> void:
	var old := Schema.new_player_save("cmp_0000000000000001", "plr_0000000000000001")
	old.inventory.erase("weapons")
	old.identity = {"name": "Tonho", "lineage": "clt", "weapon_specialty": "martelo"}
	old.equipment = {"weapons": ["rifle", "panela"], "active": 1, "specs": ["brasa", ""]}
	var r := SaveMigrations.migrate(Schema.KIND_PLAYER, 2, old)
	check(r.ok, str(r))
	var owned: Array = r.data.inventory.weapons
	check_eq(owned.size(), 27)
	check(owned.all(func(w: Dictionary) -> bool: return w.origin == "herdada" and DataRegistry.has_def("weapons", w.def_id)), "origem")
	var models: Array = r.data.equipment.weapons.map(func(id: String) -> String:
		return owned.filter(func(w: Dictionary) -> bool: return w.instance_id == id)[0].def_id)
	check_eq([models, r.data.equipment.active, r.data.equipment.specs], [["rifle", "panela"], 1, ["brasa", ""]])
	_mod("character").load_sheet(r.data)
	check_eq(_mod("combat").weapon("plr_0000000000000001").id, "panela")
	var kept: Array = _forge().weapons("plr_0000000000000001").map(func(w: Dictionary) -> String: return w.def_id)
	kept.sort()
	check_eq(kept, ["panela", "punhos", "rifle"], "ficam as duas equipadas")
	check_eq(_forge().trade.chest("plr_0000000000000001").size(), 25, "o resto vai para o baú, sem perder nenhuma")
	var blank := SaveMigrations.migrate(Schema.KIND_PLAYER, 2, Schema.new_player_save("cmp_0000000000000001", "plr_0000000000000002"))
	check(blank.ok and blank.data.inventory.weapons.is_empty(), "ficha sem ritual ganhou armas")


func test_buying_needs_place_coins_and_level() -> void:
	var pid := _enter(50)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.mercado)
	check_eq(_send(pid, "forge.buy", {"id": "espada_de_treinamento"}).get("error"), "too_far")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	check(_send(pid, "forge.buy", {"id": "espada_de_treinamento"}).ok, "não comprou")
	check_eq([_mod("shops").coins(pid), _forge().weapons(pid).size(), _forge().weapons(pid)[-1].origin], [35, 2, "compra"])
	check(_send(pid, "forge.buy", {"id": "ferro_bruto"}).ok, "não vendeu minério")
	check_eq([_mod("shops").coins(pid), _mod("alchemy").count(pid, "ferro_bruto")], [5, 1])
	check_eq(_send(pid, "forge.buy", {"id": "faixas_de_treinamento"}).get("error"), "not_enough_coins")
	check_eq(_mod("shops").coins(pid), 5, "cobrou sem vender")
	_mod("character").add_coins(pid, 5000)
	check_eq(_send(pid, "forge.buy", {"id": "rifle_do_recruta"}).get("error"), "level_too_low")
	check_eq(_send(pid, "forge.buy", {"id": "martelo_obelisco"}).get("error"), "not_for_sale")
	check_eq(_send(pid, "forge.buy", {"id": "aco_da_vila"}).get("error"), "not_for_sale")
	check_eq(_send(pid, "forge.buy", {"id": ["x"]}).get("error"), "not_for_sale")
	_leave()


func test_crafting_spends_once_and_teaches() -> void:
	var pid := _enter()
	var recipe := DataRegistry.get_def("recipes", "receita_espada_de_treinamento")
	check_eq(_send(pid, "forge.craft", {"recipe": recipe.id}).get("error"), "not_enough_items")
	for item: String in recipe.materials:
		_mod("alchemy").add_item(pid, item, int(recipe.materials[item]))
	check_eq(_send(pid, "forge.craft", {"recipe": recipe.id}).get("error"), "not_enough_coins")
	for item: String in recipe.materials:
		check_eq(_mod("alchemy").count(pid, item), int(recipe.materials[item]), "gastou material sem fabricar")
	_mod("character").add_coins(pid, int(recipe.coins))
	var r := _send(pid, "forge.craft", {"recipe": recipe.id})
	check(r.ok, str(r))
	check_eq([r.changes.weapon.maker, r.changes.weapon.origin, _mod("shops").coins(pid)], ["Zefa", "fabrica", 0])
	check_eq(int(_forge().smith(pid).xp), int(recipe.xp))
	check_eq(_send(pid, "forge.craft", {"recipe": "receita_katana_vento"}).get("error"), "unknown_recipe")
	check_eq(int(_sheet(pid).progression.xp), 0, "o ofício não dá nível de aventura")
	_leave()


func test_refining_needs_the_trade_level() -> void:
	var pid := _enter(100)
	_mod("alchemy").add_item(pid, "ferro_bruto", 5)
	check_eq(_send(pid, "forge.refine", {"item": "aco_da_vila"}).get("error"), "smith_level_too_low")
	_forge().smith(pid).level = 3
	check(_send(pid, "forge.refine", {"item": "aco_da_vila"}).ok, "não refinou")
	check_eq([_mod("alchemy").count(pid, "ferro_bruto"), _mod("alchemy").count(pid, "aco_da_vila")], [2, 1])
	check_eq(_send(pid, "forge.refine", {"item": "aco_da_vila"}).get("error"), "not_enough_items")
	check_eq(_send(pid, "forge.refine", {"item": "ferro_bruto"}).get("error"), "unknown_recipe")
	_leave()


func test_smith_levels_stop_at_twenty() -> void:
	var pid := _enter()
	check_eq(_forge().grant_smith_xp(pid, 30), 1, "nível 1 pede 30")
	_forge().grant_smith_xp(pid, 100000)
	check_eq([int(_forge().smith(pid).level), int(_forge().smith(pid).xp)], [20, 0])
	check_eq(_forge().best_rarity(pid).id, "comum", "a raridade vem da missão, não do nível")
	_forge().reward(pid, {"rarity": "epica"})
	check_eq(_forge().best_rarity(pid).id, "epica")
	_leave()


func test_smith_quests_unlock_rarities() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	var first := DataRegistry.get_def("quests", "primeira_forja")
	var second := DataRegistry.get_def("quests", "metal_e_essencia")
	check(quests.is_open(pid, first) and not quests.is_open(pid, second), "ordem")
	quests._quests_of(pid)["primeira_forja"] = {"step": 1, "done": false}
	EventBus.weapon_forged.emit(pid, {"def_id": "espada"})
	check_eq(quests.current_step(pid, "primeira_forja").id, "mostrar_forja")
	quests._advance(pid, "primeira_forja")
	check(quests.is_done(pid, "primeira_forja"), "não terminou")
	check_eq(_mod("shops").coins(pid), 80, "recompensa em moedas")
	check(not quests.is_open(pid, second), "abriu sem o nível de ferreiro")
	_forge().smith(pid).level = 20
	check(quests.is_open(pid, second), "não abriu no nível pedido")
	quests._quests_of(pid)["duas_almas"] = {"step": 0, "done": false}
	EventBus.weapon_forged.emit(pid, {"def_id": "espada"})
	EventBus.weapon_forged.emit(pid, {"def_id": "espada", "rarity": "comum"})
	check_eq(int(quests._quests_of(pid).duas_almas.get("count", 0)), 0, "só rara conta")
	EventBus.weapon_forged.emit(pid, {"def_id": "espada", "rarity": "epica"})
	check_eq(int(quests._quests_of(pid).duas_almas.get("count", 0)), 1)
	quests._quests_of(pid)["obra_prima"] = {"step": 0, "done": false}
	EventBus.expedition_ranked.emit(pid, "ruinas_fumaca", "A")
	check_eq(quests.current_step(pid, "obra_prima").id, "rank_s")
	EventBus.expedition_ranked.emit(pid, "ruinas_fumaca", "S")
	check_eq(quests.current_step(pid, "obra_prima").id, "ultima_licao")
	check_eq([_mod("alchemy").count(pid, "fragmento_manto"), _mod("alchemy").count(pid, "nucleo_nebuloso")], [1, 1])
	quests._advance(pid, "obra_prima")
	check_eq(_forge().best_rarity(pid).id, "lendaria")
	_leave()


func test_creatures_leave_coins_and_ore() -> void:
	var pid := _enter()
	_mod("world").travel_to("arredores")
	var combat := _mod("combat")
	combat.tick(0.0)
	_forge().rng.seed = 3
	for i in 40:
		var e: Dictionary = combat.enemies[combat.spawn_enemy("slime", Vector2(100, 100))]
		e.hitters[pid] = true
		_forge()._on_entity_defeated(e.id, pid)
	var coins: int = _mod("shops").coins(pid)
	check(coins >= 45 and coins <= 80, "40 slimes: %d moedas" % coins)
	check(_mod("alchemy").count(pid, "ferro_bruto") in range(8, 30), "minério: %d" % _mod("alchemy").count(pid, "ferro_bruto"))
	check_eq(_mod("alchemy").count(pid, "cristal_sombrio"), 0, "material de região que ainda não abriu")
	_leave()


func test_expedition_teaches_a_scroll_recipe() -> void:
	var pid := _enter()
	EventBus.expedition_completed.emit(pid, "ruinas_antigas")
	var known: Array = _forge().smith(pid).recipes
	check_eq(known.size(), 1)
	for i in 30:
		EventBus.expedition_completed.emit(pid, "ruinas_antigas")
	check_eq(known.size(), _forge().scrolls("vila_inicial").size())
	_leave()


func test_smith_and_weapons_survive_the_save() -> void:
	var pid := _enter()
	_forge().grant_smith_xp(pid, 50)
	var w: Dictionary = _forge().add_weapon(pid, "adaga", "compra")
	check_eq(SaveManager.write("user://_selftest/ferreiro.json", Schema.KIND_PLAYER, _sheet(pid)), OK)
	var r := SaveManager.read("user://_selftest/ferreiro.json", Schema.KIND_PLAYER)
	check(r.ok, str(r))
	_mod("character").load_sheet(r.data)
	check_eq([_forge().smith_level(pid), int(_forge().smith(pid).xp)], [2, 20])
	check_eq(_forge().find(pid, w.instance_id).def_id, "adaga")
	_leave()


func test_counter_shows_every_tab() -> void:
	var pid: String = GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_mod("character").add_coins(pid, 60)
	_forge().add_weapon(pid, "adaga", "compra")
	var panel := ForgePanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	for id: String in panel.tabs:
		panel.show_tab(id)
		check(panel.tabs[id].call().size() > 0 or id == "Reparar", "aba vazia: " + id)  # só as fundidas se gastam
		panel.turn(1)
	panel.show_tab("Comprar")
	panel.select("espada_de_treinamento")
	var piece: Dictionary = panel._buy_pieces().filter(func(p: Dictionary) -> bool: return p.id == "espada_de_treinamento")[0]
	panel.press(piece)
	check_eq(_mod("shops").coins(pid), 60, "comprou sem confirmar")
	panel.press(piece)
	check_eq(_mod("shops").coins(pid), 45, "não comprou: " + panel.message)
	panel.free()
	_leave()
	_mod("character").unload_all()
