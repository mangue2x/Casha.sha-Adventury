extends TestCase
## Módulo 11: cada personagem anda com duas armas. Pegar outra troca pela da mão,
## que fica no chão só para o dono. Também o botão de Atacar que vira Usar.

var _seq := 0
var _pid := ""


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _forge() -> GameModule:
	return _mod("forge")


func _combat() -> GameModule:
	return _mod("combat")


func _world() -> GameModule:
	return _mod("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(weapons: Array) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("character").sheet(pid).progression.level = 5
	for id: String in weapons:
		_forge().add_weapon(pid, id, "compra")
	return pid


## Herói na vila com espada na mão e adaga no outro espaço.
func _enter() -> void:
	_pid = _hero(["espada", "adaga"])
	_world().enter_village(_pid, "ardor", 5)
	_combat().tick(0.0)


## Um amigo no mesmo lugar, só com os punhos.
func _friend() -> String:
	var friend := _hero([])
	_send(friend, "world.enter")
	_combat().tick(0.0)
	_world().actor(friend).position = _world().actor(_pid).position
	return friend


func _leave() -> void:
	_world().leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


func _put(weapon: String) -> Dictionary:
	var f := {"kind": "arma", "weapon": weapon, "used": false, "taken": []}
	_world().map.features[VillageMap.cell_of(_world().actor(_pid).position)] = f
	return f


func _models(pid := _pid) -> Array:
	return _forge().weapons(pid).map(func(w: Dictionary) -> String: return w.def_id)


func _loose() -> Array:
	return _world().map.features.values().filter(func(f: Dictionary) -> bool: return f.has("instance") and not f.used)


func test_second_weapon_fills_the_empty_slot() -> void:
	_enter()
	check_eq(_models(), ["punhos", "espada", "adaga"])
	check_eq(_combat().held(_pid).def_id, "espada")
	check(_forge().is_equipped(_pid, _forge().find(_pid, "adaga").instance_id), "a segunda não ocupou o espaço")
	_leave()


func test_third_weapon_swaps_with_the_hand_and_can_go_back() -> void:
	_enter()
	var sword: Dictionary = _combat().held(_pid)
	sword["mastery"] = 9
	_put("martelo")
	var r := _send(_pid, "combat.use")
	check(r.ok, str(r))
	check_eq(r.changes.left, DataRegistry.get_def("weapons", "espada").name)
	check_eq([_models(), _combat().held(_pid).def_id], [["punhos", "martelo", "adaga"], "martelo"])
	check_eq([_loose().size(), _loose()[0].instance], [1, sword])
	check(_send(_pid, "combat.use").ok, "não voltou atrás")
	check_eq([_combat().held(_pid), _models()], [sword, ["punhos", "espada", "adaga"]])
	check_eq([_loose().size(), _loose()[0].weapon], [1, "martelo"], "a troca duplicou ou sumiu com uma arma")
	_leave()


func test_the_other_slot_never_leaves() -> void:
	_enter()
	_send(_pid, "combat.swap")
	_put("martelo")
	check(_send(_pid, "combat.use").ok, "não trocou")
	check_eq(_models(), ["punhos", "espada", "martelo"], "quem sai é a da mão")
	_leave()


## A arma largada é uma só: o amigo não vê e não pega.
func test_friend_cannot_take_the_dropped_weapon() -> void:
	_enter()
	var friend := _friend()
	_put("martelo").taken.append(friend)
	check(_send(_pid, "combat.use").ok, "não trocou")
	check(_world().near_feature(friend).is_empty(), "o amigo enxerga a arma")
	check(not _send(friend, "combat.use").ok, "o amigo pegou")
	check_eq(_models(friend), ["punhos"])
	_leave()


## A parte de cada um continua valendo depois de o outro trocar.
func test_shared_loot_still_serves_the_friend() -> void:
	_enter()
	var friend := _friend()
	_put("martelo")
	check(_send(_pid, "combat.use").ok and _send(friend, "combat.use").ok, "alguém ficou sem")
	check_eq(_models(friend), ["punhos", "martelo"])
	_leave()


func test_refused_swaps_change_nothing() -> void:
	_enter()
	var f := _put("cetro_dos_primordiais")
	check_eq(_send(_pid, "combat.use").get("error"), "level_too_low")
	f.weapon = "martelo"
	_mod("character").sheet(_pid).inventory["forging"] = {"weapon": _combat().held(_pid).instance_id}
	check_eq(_send(_pid, "combat.use").get("error"), "in_forge")
	_mod("character").sheet(_pid).inventory.erase("forging")
	check_eq([_models(), f.taken, _loose()], [["punhos", "espada", "adaga"], [], []])
	_leave()


## Duas armas acima do nível não prendem a pessoa nos punhos.
func test_locked_weapons_give_way_to_a_usable_one() -> void:
	_pid = _hero(["cetro_dos_primordiais", "cetro_dos_primordiais"])
	_world().enter_village(_pid, "ardor", 5)
	_combat().tick(0.0)
	_put("martelo")
	check(_send(_pid, "combat.use").ok, "ficou sem poder pegar")
	check_eq([_models().size(), _combat().loadout(_pid).weapons.has(_forge().find(_pid, "martelo").instance_id)], [3, true])
	check_eq(_loose()[0].weapon, "cetro_dos_primordiais")
	_leave()


## Na loja não há chão: a da mão vai para o baú, e de lá volta trocando.
func test_shop_and_chest_swap_with_the_hand() -> void:
	_enter()
	_mod("character").add_coins(_pid, 100)
	_world().actor(_pid).position = VillageMap.center_of(_world().map.places.ferraria)
	var sword: Dictionary = _combat().held(_pid)
	var r := _send(_pid, "forge.buy", {"id": "espada_de_treinamento"})
	check(r.ok, str(r))
	check_eq([_models(), _forge().trade.chest(_pid)], [["punhos", "espada_de_treinamento", "adaga"], [sword]])
	_world().actor(_pid).position = VillageMap.center_of(_world().map.places.armazem)
	check(_send(_pid, "forge.store", {"weapon": sword.instance_id, "keep": false}).ok, "não tirou do baú")
	check_eq([_combat().held(_pid), _forge().trade.chest(_pid).size()], [sword, 1])
	_leave()


## Campanha antiga com uma forja pela metade: a arma base fica na bolsa.
func test_old_save_keeps_the_weapon_in_the_forge() -> void:
	var pid := _hero([])
	var sheet: Dictionary = _mod("character").sheet(pid)
	var ids: Array = []
	for i in 6:
		ids.append(Ids.new_id(Ids.PREFIX_ITEM))
		sheet.inventory.weapons.append({"instance_id": ids[i], "def_id": "espada", "origin": "compra"})
	sheet.equipment.merge({"weapons": [ids[0], ids[1]], "active": 1, "armed": true}, true)
	sheet.inventory["forging"] = {"weapon": ids[3]}
	var kept: Array = _forge().weapons(pid).filter(func(w: Dictionary) -> bool: return w.def_id != "punhos").map(
		func(w: Dictionary) -> String: return w.instance_id)
	check_eq(kept, [ids[1], ids[3]])
	check_eq(_forge().trade.chest(pid).size(), 4)
	check_eq(_combat().held(pid).instance_id, ids[1])
	_mod("character").unload_all()


func test_attack_button_becomes_use_only_when_safe() -> void:
	_pid = GameSession.local_player_id
	GameSession.set_mode(GameSession.Mode.SOLO)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	GameSession.submit_intent("combat.set_class", {"id": ""})
	_mod("save").campaign = {"seed": 12, "participants": []}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_mod("save").campaign = {}
	scene._process(0.016)
	var button: TouchScreenButton = scene._action
	var item := {"id": "uso", "label": "Pegar"}
	check(not scene._touch.get_children().any(func(b: Node) -> bool: return b != button and b.action == "interact" and b.visible), "sobrou um botão Usar")
	_combat().enemies.clear()
	scene._show_action("attack")
	scene._calm = 0.0
	scene._refresh_action(item, 0.1)
	check_eq(button.action, "attack", "virou Usar cedo demais")
	scene._refresh_action(item, 0.4)
	check_eq([button.action, (button.get_child(0) as Label).text], ["interact", "Pegar"])
	var foe := {"state": _combat().State.PREPARE, "pos": _world().actor(_pid).position}
	_combat().enemies["teste"] = foe
	scene._refresh_action(item, 1.0)
	check_eq(button.action, "attack", "um item impediu o ataque")
	scene._refresh_action({"id": "ajudar", "label": "Levantar"}, 0.0)
	check_eq(button.action, "interact", "não deixou levantar o amigo na briga")
	foe.state = _combat().State.DEFEATED
	scene._refresh_action({"id": "treino", "label": "Treinar"}, 1.0)
	check_eq(button.action, "attack", "no boneco, o botão bate")
	_combat().enemies.erase("teste")
	scene._draw_hud()
	check(not scene._swap_sign.visible, "só com os punhos não há o que trocar")
	_forge().add_weapon(_pid, "espada", "compra")
	scene._draw_hud()
	check(scene._swap_sign.visible, "faltou o ícone de troca")
	scene.free()
	_mod("character").unload_all()
