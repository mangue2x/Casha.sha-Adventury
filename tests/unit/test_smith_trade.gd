extends TestCase
## Módulo 11: durabilidade, reparo, venda, desmontagem e baú.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _forge() -> GameModule:
	return _mod("forge")


func _coins(pid: String) -> int:
	return _mod("shops").coins(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Uma arma de verdade no primeiro espaço: os punhos têm a regra deles.
func _equipped(pid: String) -> Dictionary:
	var w: Dictionary = _forge().add_weapon(pid, "adaga", "compra")
	_mod("combat").loadout(pid).weapons[0] = w.instance_id
	return w


func _ask(pid: String, type: String, w: Dictionary) -> Dictionary:
	return _send(pid, type, {"weapon": w.instance_id})


## Personagem novo, na porta de um lugar da vila.
func _enter(coins := 0, place := "ferraria") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("combat").loadout(pid)["armed"] = true  # a primeira arma fica na bolsa
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])
	_mod("character").add_coins(pid, coins)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _fused(pid: String, rarity := "comum", durability := 300.0) -> Dictionary:
	return _forge().add_weapon(pid, "espada", "fusao", {"fused": true, "name": "Teste", "rarity": rarity, "element": "", "skills": [],
		"rank": "C", "quality": 5.0, "damage": 4.0, "durability": durability, "max_durability": 300, "mastery": 3, "look": {},
		"maker": "Zefa", "maker_id": pid, "made_at": 0})


func test_each_attack_wears_the_weapon_down_to_a_quarter_of_the_damage() -> void:
	var pid := _enter()
	var w := _fused(pid, "comum", 60.1)
	check(_send(pid, "combat.equip", {"weapon": w.instance_id, "slot": 0}).ok, "não equipou")
	var combat := _mod("combat")
	_mod("world").travel_to("arredores")
	combat.tick(0.0)
	combat.enemies.clear()
	combat.player(pid).attacking = true
	check_eq(SmithTrade.condition(w), "Usada")
	combat.tick(0.05)
	check_eq([w.durability, SmithTrade.condition(w)], [60.1 - SmithTrade.wear_of(w), "Gasta"], "um ataque, um gasto")
	check(combat.events.any(func(e: Dictionary) -> bool: return "quase quebrando" in str(e.get("text", ""))), "sem aviso")
	check_eq(combat.weapon(pid).damage, 4.0, "gasta ainda bate inteiro")
	w.durability = 0.1
	combat.player(pid).cooldown = 0.0
	combat.tick(0.05)
	check_eq([w.durability, combat.weapon(pid).damage], [0.0, 1.0], "quebrada bate com 25%")
	var before: int = combat.player(pid).swings
	combat.player(pid).cooldown = 0.0
	combat.tick(0.05)
	check_eq([combat.player(pid).swings, w.durability], [before + 1, 0.0], "quebrada ainda ataca")
	_leave()


func test_fast_weapons_wear_less_per_attack() -> void:
	var fast := SmithTrade.wear_of({"def_id": "submetralhadora"})
	check(is_equal_approx(fast, 0.25), "submetralhadora: %s" % fast)
	check_eq(SmithTrade.wear_of({"def_id": "canhao_gravitacional"}), 1.0, "as lentas gastam no máximo um ponto")


func test_common_weapons_never_wear() -> void:
	var pid := _enter()
	var plain: Dictionary = _forge().weapons(pid)[0]
	var before := plain.duplicate(true)
	check_eq([SmithTrade.wear(plain), SmithTrade.condition(plain), SmithTrade.repair_cost(plain)], ["", "", 0])
	check_eq(plain, before)
	_leave()


func test_repair_charges_only_what_is_missing() -> void:
	var pid := _enter(10)
	var w := _fused(pid, "comum", 100.0)
	check_eq(SmithTrade.repair_cost(w), 20)
	check_eq(_ask(pid, "forge.repair", w).get("error"), "not_enough_coins")
	check_eq([w.durability, _coins(pid)], [100.0, 10])
	_mod("character").add_coins(pid, 10)
	check(_ask(pid, "forge.repair", w).ok, "não consertou")
	check_eq([int(w.durability), _coins(pid), int(w.mastery)], [300, 0, 3])
	check_eq(_ask(pid, "forge.repair", w).get("error"), "not_worn")
	check_eq(_ask(pid, "forge.repair", _forge().weapons(pid)[0]).get("error"), "not_worn")
	_mod("world").actor(pid).position = Vector2.ZERO
	w.durability = 1.0
	check_eq(_ask(pid, "forge.repair", w).get("error"), "too_far")
	_leave()


func test_sale_pays_once_and_never_for_free_or_equipped_weapons() -> void:
	var pid := _enter()
	var w := _fused(pid, "rara")
	check(_ask(pid, "forge.sell", w).ok, "não vendeu")
	check_eq([_coins(pid), _forge().find(pid, w.instance_id)], [150, {}])
	check_eq(_ask(pid, "forge.sell", w).get("error"), "not_owned", "vendeu duas vezes")
	var bought: Dictionary = _forge().add_weapon(pid, "espada", "compra")
	check(_ask(pid, "forge.sell", bought).ok, "comprada")
	check_eq(_coins(pid), 165)
	var gift: Dictionary = _forge().add_weapon(pid, "rifle", "herdada")
	check_eq(_ask(pid, "forge.sell", gift).get("error"), "worthless")
	check_eq(_ask(pid, "forge.dismantle", gift).get("error"), "worthless")
	for type: String in ["forge.sell", "forge.dismantle"]:
		check_eq(_ask(pid, type, _equipped(pid)).get("error"), "equipped", type)
		check_eq(_send(pid, type, {"weapon": "rifle"}).get("error"), "not_owned", "o modelo não basta")
		check_eq(_send(pid, type, {"weapon": 7}).get("error"), "not_owned")
	check_eq(_coins(pid), 165)
	_leave()


func test_weapon_waiting_in_the_forge_cannot_leave() -> void:
	var pid := _enter()
	var w: Dictionary = _forge().add_weapon(pid, "espada", "compra")
	_mod("character").sheet(pid).inventory["forging"] = {"weapon": w.instance_id}
	check_eq(_ask(pid, "forge.sell", w).get("error"), "in_forge")
	check_eq(_ask(pid, "forge.dismantle", w).get("error"), "in_forge")
	_leave()


func test_permanent_weapons_cannot_leave() -> void:
	var pid := _enter()
	var w: Dictionary = _forge().add_weapon(pid, "espada", "compra")
	var def := DataRegistry.get_def("weapons", "espada")
	def["permanent"] = true
	for type: String in ["forge.sell", "forge.dismantle"]:
		check_eq(_ask(pid, type, w).get("error"), "permanent", type)
	def.erase("permanent")
	_leave()


func test_dismantling_returns_part_of_the_materials_and_experience() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	var w := _fused(pid, "epica")
	var r := _ask(pid, "forge.dismantle", w)
	check(r.ok, "não desmontou")
	check_eq([alchemy.count(pid, "ferro_bruto"), alchemy.count(pid, "aco_da_vila")], [2, 1])
	check_eq([int(_forge().smith(pid).xp), _forge().find(pid, w.instance_id)], [16, {}])
	check_eq(_ask(pid, "forge.dismantle", w).get("error"), "not_owned", "desmontou duas vezes")
	# Sem espaço para o material, a arma fica.
	alchemy.add_item(pid, "ferro_bruto", 100000)
	var other: Dictionary = _forge().add_weapon(pid, "espada", "compra")
	check_eq(_ask(pid, "forge.dismantle", other).get("error"), "full")
	check(not _forge().find(pid, other.instance_id).is_empty(), "perdeu a arma")
	_leave()


func test_no_cycle_makes_a_profit() -> void:
	check_eq(_forge().trade.self_test(), PackedStringArray())


func test_smithy_buys_materials() -> void:
	var pid := _enter()
	_mod("alchemy").add_item(pid, "cristal_sombrio", 3)
	check(_send(pid, "shops.sell", {"item": "cristal_sombrio", "amount": 3}).ok, "não vendeu material")
	check_eq([_coins(pid), _mod("alchemy").count(pid, "cristal_sombrio")], [42, 0])
	_leave()


func test_chest_keeps_the_same_weapon_and_survives_saving() -> void:
	var pid := _enter(0, "armazem")
	var w := _fused(pid, "lendaria", 12.0)
	var copy := w.duplicate(true)
	check_eq(_send(pid, "forge.store", {"weapon": _equipped(pid).instance_id, "keep": true}).get("error"), "equipped")
	check(_send(pid, "forge.store", {"weapon": w.instance_id, "keep": true}).ok, "não guardou")
	check_eq([_forge().find(pid, w.instance_id), _forge().trade.chest(pid)], [{}, [copy]])
	check_eq(_send(pid, "combat.equip", {"weapon": w.instance_id, "slot": 0}).get("error"), "unknown_weapon")
	var sheet: Dictionary = JSON.parse_string(JSON.stringify(_mod("character").sheet(pid)))
	_mod("character").load_sheet(sheet)
	check(_send(pid, "forge.store", {"weapon": w.instance_id, "keep": false}).ok, "não devolveu")
	var back: Dictionary = _forge().find(pid, w.instance_id)
	check_eq([back.name, int(back.durability), int(back.mastery), back.maker], ["Teste", 12, 3, "Zefa"])
	check_eq(_forge().trade.chest(pid), [])
	check_eq(_send(pid, "forge.store", {"weapon": w.instance_id, "keep": false}).get("error"), "not_owned")
	_mod("world").actor(pid).position = Vector2.ZERO
	check_eq(_send(pid, "forge.store", {"weapon": w.instance_id, "keep": true}).get("error"), "too_far")
	_leave()
	check(_send(pid, "forge.store", {"weapon": w.instance_id, "keep": true}).ok, "o baú do salão não abriu")


func test_panels_draw_every_tab() -> void:
	var pid := _enter(500)
	var local: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._last_seq.erase(pid)  # a tela numera os pedidos do zero
	_fused(pid, "rara", 5.0)
	_mod("alchemy").add_item(pid, "ferro_bruto", 4)
	var tree := Engine.get_main_loop() as SceneTree
	var panel := ForgePanel.new()
	tree.root.get_child(-1).add_child(panel)
	for id: String in panel.tabs:
		panel.show_tab(id)
		check(panel._page.get_child_count() > 8, id + " vazia")
	panel.free()
	var chest := ForgePanel.chest_panel()
	tree.root.get_child(-1).add_child(chest)
	_mod("world").leave()
	var rows: Array = chest.tabs["Guardar"].call()
	check_eq(rows.map(func(r: Dictionary) -> bool: return r.enabled), [false, true], "os punhos não vão para o baú")
	var row: Dictionary = rows[1]
	row.action.call()
	check_eq(_forge().trade.chest(pid).size(), 1, "o botão do baú não guardou")
	chest.show_tab("Retirar")
	chest.free()
	GameSession.local_player_id = local
	_leave()
