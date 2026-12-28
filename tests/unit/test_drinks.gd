extends TestCase
## Módulo 05: começar sem bebidas, achá-las pelo jogo e as duas missões que ensinam.

const FRIEND := "plr_00000000000000fa"

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _sheet(pid: String) -> Dictionary:
	return _mod("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _new_player(pid := Ids.new_id(Ids.PREFIX_PLAYER)) -> String:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	return pid


## Aventura nova na vila, como fora dos testes: sem o kit antigo.
func _enter() -> String:
	_mod("alchemy").with_kit = false
	_mod("alchemy").finds.reset()
	var pid := _new_player()
	_mod("world").enter_village(pid, "ardor", 5)
	_run(0.05)
	return pid


func _run(seconds: float, step := 0.05) -> void:
	for i in ceili(seconds / step):
		_mod("alchemy").tick(step)


func _leave() -> void:
	_mod("world").leave()
	_mod("alchemy").tick(0.05)
	_mod("alchemy").with_kit = true


func _finds() -> Array:
	var map: VillageMap = _mod("world").map
	return map.features.keys().filter(func(c: Vector2i) -> bool: return map.features[c].kind == DrinkFinds.KIND)


func _go(pid: String, cell: Vector2i) -> void:
	_mod("world")._actors[pid].position = VillageMap.center_of(cell) + Vector2(0, 14)


func _total(pid: String) -> int:
	var sum := 0
	for p: Dictionary in _mod("alchemy").potions(pid):
		sum += int(p.doses)
	for seal_id in DataRegistry.list_ids("seals"):
		sum += _mod("alchemy").count(pid, seal_id)
	return sum


func test_new_adventure_starts_empty() -> void:
	var pid := _enter()
	var potions: Array = _mod("alchemy").potions(pid)
	check_eq(potions.size(), 5)
	check(potions.all(Seals.is_empty), "começou com bebida")
	check_eq(_sheet(pid).inventory.items, [], "começou com itens")
	check_eq(_mod("alchemy").album(pid), [])
	check_eq(_send(pid, "alchemy.drink", {"slot": 0}).error, "no_drink")
	check_eq(_send(pid, "alchemy.edit", {"slot": 0, "name": "Nada"}).error, "no_drink")
	_leave()


func test_old_adventure_keeps_its_drinks() -> void:
	_mod("alchemy").with_kit = true
	var pid := _new_player()
	_mod("alchemy").potions(pid)
	var before: Array = _sheet(pid).inventory.shortcuts.duplicate(true)
	_mod("alchemy").with_kit = false
	check_eq(_mod("alchemy").potions(pid), before)
	_mod("alchemy").with_kit = true


func test_a_drink_goes_to_a_free_slot() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	check_eq(alchemy.receive(pid, "selo_01", 2), 2)
	var potions: Array = alchemy.potions(pid)
	check_eq([potions[0].seal, int(potions[0].doses), alchemy.count(pid, "selo_01")], ["selo_01", 2, 0])
	alchemy.receive(pid, "selo_01", 2)
	check_eq([int(potions[0].doses), alchemy.count(pid, "selo_01")], [3, 1], "a sobra vai para a bolsa")
	for seal_id: String in ["selo_07", "selo_11", "selo_17", "selo_70", "selo_83"]:
		alchemy.receive(pid, seal_id, 1)
	check_eq(alchemy.count(pid, "selo_83"), 1, "sem atalho livre, fica na bolsa")
	potions[1].doses = 0
	alchemy.receive(pid, "selo_84", 1)
	check_eq(potions[1].seal, "selo_84", "a acabada dá lugar à nova")
	potions[2].doses = 0
	potions[2].name = "Minha"
	alchemy.receive(pid, "selo_79", 1)
	check_eq(potions[2].seal, "selo_11", "a que tem apelido fica")
	_leave()


func test_a_seal_equips_and_brews_in_an_empty_slot() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	alchemy.add_item(pid, "selo_01", 1)
	check(_send(pid, "alchemy.equip", {"slot": 3, "seal": "selo_01"}).ok, "linha 114")
	check_eq(int(alchemy.potions(pid)[3].doses), 1)
	alchemy.add_item(pid, "raiz_carmim", 4)
	check_eq(_send(pid, "alchemy.brew", {"slot": 4}).error, "unknown_ingredient")
	var r := _send(pid, "alchemy.brew", {"slot": 4, "primary": "raiz_carmim", "catalyst": DataRegistry.list_ids("catalysts")[0]})
	check(r.ok, str(r.get("error", "")))
	check(alchemy.potions(pid)[4].name != "", "bebida sem nome")
	_leave()


## Curar um pouco, repor o escudo e não mudar o ganho de Alcoolismo.
func test_a_sip_heals_and_restores_shield() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	alchemy.receive(pid, "selo_01", 1)
	alchemy.receive(pid, "selo_11", 1)
	_mod("combat").tick(0.05)
	var p: Dictionary = _mod("combat")._players[pid]
	p.hp = 1.0
	p.shield = 0.0
	p.alcoholism = 0.0
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "linha 135")
	check(p.hp > 1.0, "a Pitú não curou nada")
	check(p.hp - 1.0 < p.max_hp * 0.2, "o gole curou demais")
	check_eq(p.shield, 0.0, "Pitú não é de escudo")
	var gained: float = p.alcoholism
	check(_send(pid, "alchemy.drink", {"slot": 1}).ok, "linha 140")
	check(p.shield > 0.0, "a Matuta não repôs o escudo")
	check(is_equal_approx(p.alcoholism, minf(p.max_alcoholism, gained * 2.0)), "Alcoolismo diferente por bebida")
	_leave()


func test_finds_never_block_the_way() -> void:
	for map_seed in [1, 5, 77]:
		var pid := _enter()
		_mod("world").leave()
		_mod("alchemy").tick(0.05)
		_mod("world").enter_village(pid, "ardor", map_seed)
		for area: String in ["vila", "arredores"]:
			if area == "arredores":
				_mod("world").travel_to("arredores")
			_mod("alchemy").tick(0.05)
			var map: VillageMap = _mod("world").map
			check_eq(_finds().size(), int(DrinkFinds.rules().areas[area]), "%s %d" % [area, map_seed])
			for cell: Vector2i in _finds():
				check(map.is_free(cell) and not map.paths.has(cell), "achado no caminho em %s" % cell)
				for exit: Vector2i in map.exits.values() + map.npcs.values() + map.places.values():
					check(Vector2(cell).distance_to(exit) >= DrinkFinds.GAP, "achado colado em %s" % exit)
		_leave()


## Cada um tem a sua parte, e voltar à área não enche de novo.
func test_each_player_opens_every_find() -> void:
	var pid := _enter()
	_new_player(FRIEND)
	_mod("world").add_actor(FRIEND)
	var cell: Vector2i = _finds()[0]
	for who: String in [pid, FRIEND]:
		_go(who, cell)
		_mod("combat").tick(0.05)
		var r := _send(who, "combat.use")
		check(r.ok, "%s: %s" % [who, r.get("error", "")])
		check_eq(_total(who), int(r.get("changes", {}).get("amount", -1)))
		check(not _send(who, "combat.use").ok, "abriu duas vezes")
	var full := int(DrinkFinds.rules().areas.vila)
	_mod("world").travel_to("arredores")
	_mod("alchemy").tick(0.05)
	_mod("world").travel_to("vila")
	_mod("alchemy").tick(0.05)
	check_eq(_finds().size(), full - 1, "encheu ao voltar")
	_run(float(DrinkFinds.rules().refill_s) + 2.0, 1.0)
	check_eq(_finds().size(), full, "não surgiu outro")
	_mod("world").remove_actor(FRIEND)
	_leave()


func test_common_drinks_come_first() -> void:
	var finds: DrinkFinds = _mod("alchemy").finds
	finds.rng.seed = 7
	var easy := 0
	var pitu := 0
	for i in 2000:
		var seal := Seals.def(finds.roll())
		check(DrinkFinds.rules().chances.has(seal.id) or seal.rarity == "Comum", "saiu %s" % seal.name)
		easy += int(DrinkFinds.rules().chances.has(seal.id))
		pitu += int(seal.id == "selo_01")
	check(easy > 1700 and easy < 1900, "Pitú, Itaipava e Slova saíram %d vezes" % easy)
	check(pitu > 580 and pitu < 780, "a Pitú saiu %d vezes" % pitu)


func test_barrels_inside_houses_wait_for_each_person() -> void:
	var pid := _enter()
	_mod("scenery").inside[pid] = {"room": "cozinha_zefinha", "at": Vector2(145, 90), "facing": "up", "lying": false, "game": ""}
	check(_send(pid, "alchemy.search", {"id": "cozinha_barril"}).ok, "linha 207")
	check(_total(pid) > 0, "linha 208")
	check_eq(_send(pid, "alchemy.search", {"id": "cozinha_barril"}).error, "not_ready")
	check_eq(_send(pid, "alchemy.search", {"id": "mercado_barril"}).error, "too_far")
	_sheet(pid).inventory.searched.cozinha_barril -= int(DrinkFinds.rules().room_s)
	check(_send(pid, "alchemy.search", {"id": "cozinha_barril"}).ok, "não encheu de novo")
	_mod("scenery").inside.erase(pid)
	_leave()


func _talk(pid: String, npc: String) -> Dictionary:
	_go(pid, _mod("world").map.npcs[npc])
	return _send(pid, "quests.talk", {"npc": npc})


func test_both_quests_from_start_to_end() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	var deliveries: Array[Dictionary] = []
	var record := func(who: String, reward: Dictionary) -> void:
		if who == pid:
			deliveries.append(reward)
	EventBus.quest_rewarded.connect(record)
	check_eq(quests.open_quests(pid)[0].id, "primeira_latinha")
	check(_talk(pid, "ze_latinha").ok, "Zé Latinha não falou")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "linha 227")
	check_eq(_total(pid), 1, "sem a latinha")
	check_eq(deliveries, [{"quest": "primeira_latinha", "items": {"selo_01": 1}}], "a latinha ganha um aviso")
	check_eq(_mod("alchemy").potions(pid)[0].seal, "selo_01")
	quests.stage_done(pid, "palco_latinha")
	check_eq(quests.current_step(pid, "primeira_latinha").id, "latinha_achar")
	for cell: Vector2i in _finds().slice(0, 1):
		_go(pid, cell)
		_mod("combat").tick(0.05)
		check(_send(pid, "combat.use").ok, "linha 235")
	check_eq(quests.current_step(pid, "primeira_latinha").id, "latinha_volta")
	_talk(pid, "ze_latinha")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "linha 238")
	check(quests.is_done(pid, "primeira_latinha"), "linha 239")
	_talk(pid, "damiao")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "linha 241")
	var base: Array = DataRegistry.get_def("spots", "caixa_cachaca").base
	_mod("world")._actors[pid].position = Vector2(base[0], base[1])
	check(_mod("world").map.reachable_from(_mod("world").map.spawn).has(VillageMap.cell_of(Vector2(base[0], base[1]))), "caixa fora de alcance")
	var r := _send(pid, "scenery.use", {"spot": "caixa_cachaca"})
	check(r.ok, str(r.get("error", "")))
	_talk(pid, "damiao")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "linha 248")
	check_eq(quests.current_step(pid, "caixa_de_cachaca").id, "cachaca_brinde")
	quests.tally(pid, "brindar")
	_talk(pid, "damiao")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "linha 252")
	check(quests.is_done(pid, "caixa_de_cachaca"), "linha 253")
	EventBus.quest_rewarded.disconnect(record)
	check_eq(deliveries.size(), 4, "um aviso por entrega ou conclusão")
	if deliveries.size() == 4:
		check(deliveries[1].done and deliveries[3].done, "o fim das missões ganha aviso próprio")
		check_eq(deliveries[2], {"quest": "caixa_de_cachaca", "items": {"selo_17": 2}}, "a bebida da etapa também aparece")
	_leave()


func test_toast_counts_only_with_a_drink_running() -> void:
	var pid := _enter()
	_mod("quests")._quests_of(pid)["caixa_de_cachaca"] = {"step": 2, "done": false}
	_mod("combat").enemies["teste"] = {"type": "aratu"}
	_mod("quests")._on_entity_defeated("teste", pid)
	check_eq(_mod("quests").current_step(pid, "caixa_de_cachaca").id, "cachaca_brinde", "contou sem beber")
	_mod("alchemy").receive(pid, "selo_01", 1)
	_send(pid, "alchemy.drink", {"slot": 0})
	_mod("quests")._on_entity_defeated("teste", pid)
	check_eq(_mod("quests").current_step(pid, "caixa_de_cachaca").id, "cachaca_fim", "não contou o brinde")
	_mod("combat").enemies.erase("teste")
	_leave()
