extends TestCase
## Ferraria: armas do jogador, fabricação, aprimoramento, desmonte e materiais.

var _seq := 0


func _m(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem novo na porta da ferraria.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_m("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_m("world").enter_village(pid, "ardor", 99)
	_m("alchemy").potions(pid)
	_m("forge").owned(pid)
	_m("world").actor(pid).position = VillageMap.center_of(_m("world").map.places.ferraria)
	return pid


func _rich(pid: String) -> void:
	for m in DataRegistry.list_ids("materials"):
		_m("alchemy").add_item(pid, m, 99)
	_m("character").add_coins(pid, 1000)


func test_who_owns_what() -> void:
	var pid := _enter()
	for w in DataRegistry.list_defs("weapons"):
		check_eq(_m("forge").owns(pid, w.id), int(w.min_level) == 1, w.id)
	# Ficha de antes da ferraria: fica com tudo que o nível já liberava.
	var old := Ids.new_id(Ids.PREFIX_PLAYER)
	var sheet := Schema.new_player_save("cmp_0000000000000001", old)
	sheet.progression = {"level": 4}
	sheet.equipment = {"weapons": ["cajado_estagiario", "espada"], "active": 0}
	_m("character").load_sheet(sheet)
	check(_m("forge").owns(old, "panela") and _m("forge").owns(old, "cajado_estagiario"), "save antigo perdeu arma")
	check(not _m("forge").owns(old, "lancador"), "ganhou arma acima do nível")
	_m("world").leave()


func test_craft_rules() -> void:
	var pid := _enter()
	var progress: Dictionary = _m("character").sheet(pid).progression
	check_eq(_send(pid, "forge.craft", {"weapon": "espada"}).get("error"), "already_owned")
	check_eq(_send(pid, "forge.craft", {"weapon": "nada"}).get("error"), "unknown_weapon")
	check_eq(_send(pid, "forge.craft", {"weapon": "revolver"}).get("error"), "level_too_low")
	progress.level = 2
	check_eq(_send(pid, "combat.equip", {"weapon": "revolver", "slot": 0}).get("error"), "not_owned")
	check_eq(_send(pid, "forge.craft", {"weapon": "revolver"}).get("error"), "not_enough_items")
	for item: String in _m("forge").craft_cost("revolver").items:
		_m("alchemy").add_item(pid, item, 50)
	progress.coins = 0
	check_eq(_send(pid, "forge.craft", {"weapon": "revolver"}).get("error"), "not_enough_coins")
	check_eq(_m("alchemy").count(pid, "sucata"), 50, "cobrou material sem fabricar")
	progress.coins = 24
	check(_send(pid, "forge.craft", {"weapon": "revolver"}).ok, "não fabricou")
	check_eq(int(progress.coins), 0)
	check_eq(_m("alchemy").count(pid, "sucata"), 44)
	check(_send(pid, "combat.equip", {"weapon": "revolver", "slot": 0}).ok, "não equipou")
	_m("world").actor(pid).position = VillageMap.center_of(VillageMap.SPAWN_CELL)
	check_eq(_send(pid, "forge.craft", {"weapon": "tridente"}).get("error"), "too_far")
	_m("world").leave()


func test_upgrade_makes_the_weapon_stronger() -> void:
	var pid := _enter()
	_rich(pid)
	var progress: Dictionary = _m("character").sheet(pid).progression
	check(_send(pid, "combat.equip", {"weapon": "martelo", "slot": 0}).ok, "equipar")
	_m("character").sheet(pid).equipment.active = 0
	check(_send(pid, "forge.upgrade", {"weapon": "martelo"}).ok, "não aprimorou")
	check(is_equal_approx(_m("combat").weapon(pid).damage, 4 * 1.06), str(_m("combat").weapon(pid).damage))
	check_eq(_m("combat").weapon(pid).name, "Martelo do Mestre +1")
	check_eq(_send(pid, "forge.upgrade", {"weapon": "martelo"}).get("error"), "level_too_low")
	progress.level = 20
	for i in 4:
		check(_send(pid, "forge.upgrade", {"weapon": "martelo"}).ok, "nível %d" % (i + 2))
	check_eq(_send(pid, "forge.upgrade", {"weapon": "martelo"}).get("error"), "max_level")
	check_eq(_send(pid, "forge.upgrade", {"weapon": "panela"}).get("error"), "not_owned")
	check_eq(float(DataRegistry.get_def("weapons", "martelo").damage), 4.0, "mudou o catálogo")
	_m("world").leave()


func test_dismantle_and_sell() -> void:
	var pid := _enter()
	var used: Array = _m("combat").loadout(pid).weapons
	for type: String in ["forge.dismantle", "forge.sell"]:
		check_eq(_send(pid, type, {"weapon": used[0]}).get("error"), "in_use")
	check(_send(pid, "forge.dismantle", {"weapon": "arco"}).ok, "não desmontou")
	check_eq(_m("alchemy").count(pid, "sucata"), 2)
	check_eq(_send(pid, "forge.dismantle", {"weapon": "arco"}).get("error"), "not_owned", "desmontou duas vezes")
	var before: int = _m("shops").coins(pid)
	check(_send(pid, "forge.sell", {"weapon": "manopla"}).ok, "não vendeu")
	check_eq(_m("shops").coins(pid) - before, 4)
	check(_send(pid, "shops.sell", {"item": "sucata"}).ok, "a ferraria não comprou sucata")
	_m("world").leave()


## Fabricar para desmontar ou vender nunca pode dar lucro.
func test_no_infinite_loot() -> void:
	var pid := _enter()
	for w in DataRegistry.list_defs("weapons"):
		for plus in int(DataRegistry.get_def("balance", "ferraria").max_level) + 1:
			var spent := {}
			var coins := int(_m("forge").craft_cost(w.id).coins)
			_add(spent, _m("forge").craft_cost(w.id).items)
			for i in plus:
				_m("forge").owned(pid)[w.id] = i
				_add(spent, _m("forge").upgrade_cost(pid, w.id).items)
				coins += int(_m("forge").upgrade_cost(pid, w.id).coins)
			_m("forge").owned(pid)[w.id] = plus
			var back: Dictionary = _m("forge").salvage(pid, w.id)
			for item: String in back:
				check(int(back[item]) < int(spent.get(item, 0)), "%s +%d devolve %s demais" % [w.id, plus, item])
			check(_m("forge").sell_price(pid, w.id) < coins, "%s +%d vende caro demais" % [w.id, plus])
	_m("world").leave()


func _add(total: Dictionary, items: Dictionary) -> void:
	for item: String in items:
		total[item] = int(total.get(item, 0)) + int(items[item])


func test_materials_come_from_fights_and_chests() -> void:
	var pid := _enter()
	_m("forge").rng.seed = 7
	_m("world").travel_to("masmorra")
	var combat := _m("combat")
	combat.tick(0.0)
	combat.enemies.clear()
	for i in 12:
		var e: Dictionary = combat.enemies[combat.spawn_enemy("golem", _m("world").actor(pid).position + Vector2(30, 0))]
		e.hitters[pid] = true
		combat._defeat_enemy(e, pid, "espadas")
	check_eq(_m("alchemy").count(pid, "fragmento_runico"), 12)
	check(_m("alchemy").count(pid, "ferro_das_ruinas") > 0 and _m("alchemy").count(pid, "sucata") > 0, "não caiu material")
	var iron: int = _m("alchemy").count(pid, "ferro_das_ruinas")
	EventBus.intent_applied.emit({"type": "combat.use", "player_id": pid}, {"ok": true, "changes": {"kind": "bau"}})
	check_eq(_m("alchemy").count(pid, "ferro_das_ruinas"), iron + 2)
	combat.events.clear()
	combat.enemies.clear()
	_m("world").leave()
	combat.tick(0.0)


func test_counter_buttons_work() -> void:
	var character := _m("character")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_m("save").campaign = {"seed": 12, "participants": []}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_m("save").campaign = {}
	character.sheet(pid).progression.level = 5
	_rich(pid)
	_m("world").actor(pid).position = VillageMap.center_of(_m("world").map.places.ferraria)
	scene.interact()
	var panel: CounterPanel = scene.inventory
	var before: int = _m("forge").owned(pid).size()
	for tab: String in panel.tabs:
		panel.show_tab(tab)
		var rows: Array = panel.tabs[tab].call()
		check(not rows.is_empty(), tab + " vazia")
		if rows[-1].has("action"):
			rows[-1].action.call()
			check(panel.message != "" and panel.message != "Não deu certo.", tab + " não funcionou")
	# Uma fabricada, uma desmontada, uma vendida.
	check_eq(_m("forge").owned(pid).size(), before - 1)
	panel.show_tab("Armas")
	panel.turn(1)
	check_eq(panel.page, 1)
	panel.close()
	scene.free()
	character.unload_all()
