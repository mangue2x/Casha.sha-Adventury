extends TestCase
## Bora Bora: remessas, compra no host, lugar em cada mapa aberto e o salão.

const CID := "cmp_00000000000000b0"
const SEEDS := 30
const AREAS := ["vila", "arredores"]

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem com moedas dentro do bar da vila.
func _customer(coins := 1000) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save(CID, pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	if _mod("world").map == null:
		_mod("world").enter_village(pid, "ardor", 99)
	else:
		_mod("world").add_actor(pid)
	_mod("alchemy").potions(pid)
	_mod("character").sheet(pid).progression["coins"] = coins
	_mod("combat").tick(0.0)
	return pid


func _go(pid: String, seller: String) -> void:
	var world := _mod("world")
	world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
	var at: Vector2 = _mod("bora").counter_of(seller)
	check(_send(pid, "scenery.room", {"room": BarSite.PLACE, "x": at.x, "y": at.y, "facing": "up"}).ok, "não entrou no bar")


func _open(pid: String, seller: String) -> Dictionary:
	_go(pid, seller)
	return _send(pid, "bora.visit", {"seller": seller}).get("changes", {})


func _buy(pid: String, visit: Dictionary, seal: String, request := "", amount: Variant = 1) -> Dictionary:
	return _send(pid, "bora.buy", {"visit": visit.id, "seal": seal, "amount": amount, "request": request if request != "" else "r%d" % _seq})


func _finish() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("scenery").clear()
	_mod("bora").visits.clear()
	_mod("bora")._loose = {"day": 0, "shelves": {}}
	_mod("save").campaign = {}
	_mod("character").unload_all()


func _count(ids: Array, rarity: String, collection := "") -> int:
	return ids.filter(func(id: String) -> bool:
		var s := Seals.def(id)
		return s.rarity == rarity and collection in ["", s.collection]).size()


func test_ronaldo_brings_twelve_different_seals() -> void:
	var offers: Array = DataRegistry.get_def("sellers", "ronaldo").offers
	for turn in 40:
		var ids: Array = _mod("bora").pick(offers, "teste", turn)
		var unique := {}
		for id: String in ids:
			unique[id] = true
		check_eq(unique.size(), 12, "dia %d" % turn)
		check_eq([_count(ids, "Comum"), _count(ids, "Incomum"), _count(ids, "Raro")], [6, 4, 2])
		check_eq([_count(ids, "Comum", "Engenhos"), _count(ids, "Incomum", "Engenhos"), _count(ids, "Raro", "Engenhos")], [4, 3, 1])


func test_every_queue_runs_out_before_repeating() -> void:
	var everything := {}
	for def in DataRegistry.list_defs("sellers"):
		for offers: Array in ([def.offers] if def.offers is Array else def.offers.values()):
			for offer: Array in offers:
				var line: Array = _mod("bora").queue(offer[0], offer[1], "fila")
				var seen: Array = []
				for turn in ceili(line.size() / float(offer[2])):
					for id: String in _mod("bora").pick([offer], "fila", turn):
						if seen.size() < line.size():
							check(id not in seen, "%s repetiu %s antes do fim" % [def.id, id])
							seen.append(id)
						everything[id] = true
				check_eq(seen.size(), line.size(), "%s não mostrou a fila inteira" % def.id)
	check_eq(everything.size(), 95, "algum rótulo nunca aparece")


func test_only_cleitinho_sells_the_rare_collection() -> void:
	var offers: Array = DataRegistry.get_def("sellers", "cleitinho").offers
	var ids: Array = _mod("bora").pick(offers, "x", 3)
	check_eq([_count(ids, "Épico"), _count(ids, "Lendário")], [4, 1])
	check_eq(DataRegistry.list_defs("seals").filter(func(s: Dictionary) -> bool: return s.rarity in Seals.PREMIUM).size(), 22)
	for seal in DataRegistry.list_defs("seals"):
		check_eq(seal.sellers == ["Cleitinho"], seal.rarity in Seals.PREMIUM, seal.id)
	for def in DataRegistry.list_defs("sellers"):
		for lists: Array in ([def.offers] if def.offers is Array else def.offers.values()):
			for offer: Array in lists:
				check_eq(offer[0] in Seals.PREMIUM, def.id == "cleitinho", str(offer))
	for place in DataRegistry.list_defs("places"):
		check("seals" not in place.get("buys", []), "%s recompra selos" % place.id)


func test_shelf_stays_the_same_until_the_next_expedition() -> void:
	var made := CampaignStore.create(Ids.new_id(Ids.PREFIX_PLAYER), 77)
	_mod("save").campaign = made.campaign
	var pid := _customer()
	var visit := _open(pid, "ronaldo")
	var seal: String = visit.goods[0][0]
	var before: int = visit.goods[0][1]
	check_eq(before, int(DataRegistry.get_def("sellers", "ronaldo").stock[Seals.def(seal).rarity]))
	check(_buy(pid, visit, seal).ok, "não vendeu")
	check(_send(pid, "bora.leave").ok, "pedido recusado")
	check_eq(_open(pid, "ronaldo").goods[0], [seal, before - 1], "reabrir repôs o estoque")
	# Gravada e relida do disco, a remessa é a mesma.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_mod("save").campaign))
	_mod("save").campaign = saved
	check_eq(_open(pid, "ronaldo").goods[0], [seal, before - 1], "fechar o jogo repôs o estoque")
	# Dois jogadores na mesma expedição valem um dia só.
	var first: Array = _open(pid, "ronaldo").goods
	_mod("bora")._last_trip = 0
	EventBus.expedition_completed.emit(pid, "teste_do_bar")
	EventBus.expedition_completed.emit(_customer(), "teste_do_bar")
	check_eq(_mod("bora").day(), 1)
	var second: Array = _open(pid, "ronaldo").goods
	check(first.map(func(g: Array) -> String: return g[0]) != second.map(func(g: Array) -> String: return g[0]), "a remessa não mudou")
	check_eq(second.size(), 12)
	_finish()


func test_goods_go_from_cheap_to_expensive() -> void:
	var pid := _customer()
	for seller: String in ["ronaldo", "cleitinho"]:
		var goods: Array = _open(pid, seller).goods
		for i in goods.size() - 1:
			var a := Seals.def(goods[i][0])
			var b := Seals.def(goods[i + 1][0])
			check(a.price < b.price or (a.price == b.price and a.id < b.id), "%s fora de ordem" % a.id)
	_finish()


func test_buying_gives_three_charges_and_the_label() -> void:
	var pid := _customer(500)
	var visit := _open(pid, "ronaldo")
	var seal: String = visit.goods[0][0]
	var had: int = _mod("alchemy").count(pid, seal)
	var r := _buy(pid, visit, seal)
	check(r.ok, str(r))
	check_eq(_mod("alchemy").count(pid, seal), had + 3)
	check_eq(_mod("shops").coins(pid), 500 - int(Seals.def(seal).price))
	check(seal in _mod("alchemy").album(pid), "não entrou no álbum")
	_finish()


func test_refused_orders_cost_nothing() -> void:
	var pid := _customer(0)
	var visit := _open(pid, "ronaldo")
	var seal: String = visit.goods[0][0]
	check_eq(_buy(pid, visit, seal).get("error"), "not_enough_coins")
	_mod("character").sheet(pid).progression.coins = 5000
	for amount: Variant in [0, -1, 1.5, "1", null, 1000]:
		check_eq(_buy(pid, visit, seal, "", amount).get("error"), "bad_amount", str(amount))
	check_eq(_buy(pid, visit, seal, "", 9).get("error"), "sold_out")
	check_eq(_buy(pid, visit, "selo_99").get("error"), "not_sold_here")
	var hidden: String = _open(pid, "cleitinho").goods[0][0]
	visit = _open(pid, "ronaldo")
	check_eq(_buy(pid, visit, hidden).get("error"), "not_sold_here", "Ronaldo vendeu um épico")
	check_eq(_buy(pid, {"id": "outra"}, seal).get("error"), "closed")
	check_eq(_send(pid, "bora.buy", {"visit": visit.id, "seal": seal, "amount": 1}).get("error"), "bad_request")
	_mod("alchemy").add_item(pid, seal, 97)
	check_eq(_buy(pid, visit, seal).get("error"), "full")
	check_eq(_mod("shops").coins(pid), 5000, "cobrou um pedido recusado")
	check_eq(_mod("alchemy").count(pid, seal), 97)
	check_eq(_mod("bora").goods("ronaldo"), visit.goods, "um pedido recusado mexeu no estoque")
	_finish()


func test_the_same_request_is_charged_once() -> void:
	var pid := _customer()
	var visit := _open(pid, "ronaldo")
	var seal: String = visit.goods[0][0]
	check(_buy(pid, visit, seal, "pedido").ok, "pedido recusado")
	var coins: int = _mod("shops").coins(pid)
	check_eq(_buy(pid, visit, seal, "pedido").get("error"), "repeated")
	check_eq(_mod("shops").coins(pid), coins)
	_finish()


func test_two_players_and_one_last_unit() -> void:
	var a := _customer()
	var b := _customer()
	var va := _open(a, "cleitinho")
	var vb := _open(b, "cleitinho")
	check_eq(va.goods, vb.goods, "cada um viu um estoque")
	var seal: String = va.goods[0][0]
	check(_buy(b, vb, seal).ok, "pedido recusado")
	check_eq(_buy(a, va, seal).get("error"), "sold_out")
	check_eq(_mod("shops").coins(a), 1000)
	_mod("bora").tick(0.0)
	check_eq(_mod("bora").visits[a].goods[0], [seal, 0], "o outro não viu que acabou")
	_finish()


func test_the_counter_closes_for_who_leaves_or_falls() -> void:
	var a := _customer()
	var b := _customer()
	_open(a, "ronaldo")
	_open(b, "ronaldo")
	check(_send(a, "scenery.room", {"room": BarSite.PLACE, "x": 290, "y": 130}).ok, "pedido recusado")
	_mod("bora").tick(0.0)
	check(not _mod("bora").visits.has(a), "atendeu de longe")
	check(_mod("bora").visits.has(b), "fechou para os dois")
	check_eq(_send(a, "bora.visit", {"seller": "ronaldo"}).get("error"), "too_far")
	_mod("combat").player(b).down = true
	check_eq(_mod("bora").refusal(b, "ronaldo"), "down")
	_mod("bora").tick(0.0)
	check(not _mod("bora").visits.has(b), "atendeu quem caiu")
	check_eq(_send(a, "bora.visit", {"seller": "jose_delivery"}).get("error"), "too_far", "José atendeu na vila")
	check_eq(_send(a, "bora.visit", {"seller": "ninguem"}).get("error"), "unknown_seller")
	_finish()


## Regiões com mapa aberto: todas as do registro, mesmo as de estrada em obras.
func _maps(from_seed: int) -> Array:
	var out: Array = []
	for region in DataRegistry.list_defs("regions"):
		for area: String in AREAS:
			out.append(_mod("world")._generate(region.id, area, from_seed))
	return out


func test_every_open_map_has_a_bar_within_reach() -> void:
	for s in SEEDS:
		for map: VillageMap in _maps(s):
			var where := "%s %s seed %d" % [map.region_id, map.area, s]
			if not map.places.has(BarSite.PLACE):
				check(false, where + ": sem bar")
				continue
			var door: Vector2i = map.places[BarSite.PLACE]
			var seen := map.reachable_from(map.spawn)
			check(seen.has(door), where + ": porta inalcançável")
			for id: String in map.exits:
				check(seen.has(map.exits[id]) or map.region_id == "igarasselva", where + ": %s cortado" % id)
			for id: String in map.places:
				check(seen.has(map.places[id]), where + ": %s cortado" % id)
			for npc: Vector2i in map.npcs.values():
				check([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return seen.has(npc + d)), where + ": morador cercado")
			for spot: Array in map.fishing:
				check(seen.has(spot[0]), where + ": pesca cortada")
			for cell: Vector2i in map.enemy_cells:
				check(cell.distance_to(door) >= 4.0, where + ": criatura na porta")
			var body := Rect2i(map.bar.cell, map.bar.size)
			for cell: Vector2i in map.trees:
				check(not body.intersects(Rect2i(cell, Vector2i(2, 2))), where + ": árvore em cima do bar")
			check(map.bar.art == "" or ResourceLoader.exists("res://assets/vila/%s.png" % map.bar.art), "sem arte: " + str(map.bar.art))


func test_fixed_maps_use_their_marker() -> void:
	for mark in DataRegistry.list_defs("bars"):
		var region: String = "ardor" if mark.id == "vila" else mark.id.rsplit("_", true, 1)[0]
		var area: String = "vila" if mark.id == "vila" else mark.id.rsplit("_", true, 1)[1]
		for s in 5:
			var map: VillageMap = _mod("world")._generate(region, area, s)
			check_eq(map.bar.cell, VillageMap.to_cell(mark.cell), "%s saiu do marcador" % mark.id)
			check_eq(map.bar.kind, mark.kind)


## Anda de verdade, com a colisão do jogo, da chegada até a porta.
func test_a_player_can_walk_to_the_bar() -> void:
	var pid := _customer()
	var world := _mod("world")
	for region: String in ["ardor", "ludegreens", "piratobas", "igarasselva"]:
		for area: String in AREAS:
			for s in (6 if area == "arredores" else 1):
				world.map = world._generate(region, area, s)
				world.add_actor(pid)
				world.actor(pid).position = VillageMap.center_of(world.map.spawn)
				for cell: Vector2i in _route(world.map, world.map.spawn, world.map.places[BarSite.PLACE]):
					var goal := VillageMap.center_of(cell)
					world.actor(pid).position = world.slide(world.actor(pid).position, goal - world.actor(pid).position)
				check_eq(world.near_place(pid), BarSite.PLACE, "%s %s seed %d: não chegou" % [region, area, s])
	_finish()


func _route(map: VillageMap, from: Vector2i, to: Vector2i) -> Array:
	var came := {from: from}
	var line: Array = [from]
	while not line.is_empty() and not came.has(to):
		var cell: Vector2i = line.pop_front()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if map.is_free(cell + d) and not came.has(cell + d):
				came[cell + d] = cell
				line.append(cell + d)
	var out: Array = []
	while came.has(to) and to != from:
		out.push_front(to)
		to = came[to]
	return out


func test_the_room_has_a_way_out_and_space_for_two() -> void:
	var room := DataRegistry.get_def("rooms", BarSite.PLACE)
	check(room.items.any(func(i: Dictionary) -> bool: return i.kind == "saida"), "sem saída à vista")
	check(room.floor[3] >= 32, "corredor estreito")
	for seller: String in ["ronaldo", "cleitinho"]:
		check(_mod("bora").counter_of(seller) != Vector2.INF, seller)
	for item: Dictionary in room.items:
		check(not item.has("art") or ResourceLoader.exists(item.art), str(item))


func test_nobody_is_hurt_inside() -> void:
	var pid := _customer()
	_go(pid, "ronaldo")
	var hp: float = _mod("combat").player(pid).hp
	_mod("combat")._hurt_player(pid, 5, 50.0, "")
	check_eq(_mod("combat").player(pid).hp, hp, "apanhou dentro do bar")
	check(_mod("combat")._nearest_player(Vector2.ZERO).get("id", "") != pid, "foi visto dentro do bar")
	_finish()


func test_the_counter_opens_and_sells() -> void:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save(CID, pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("combat").tick(0.0)
	_mod("character").sheet(pid).progression["coins"] = 100
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[BarSite.PLACE])
	var at: Vector2 = _mod("bora").counter_of("ronaldo")
	GameSession.submit_intent("scenery.room", {"room": BarSite.PLACE, "x": at.x, "y": at.y})
	var tree: SceneTree = Engine.get_main_loop()
	var panel := BoraPanel.create("ronaldo")
	tree.root.add_child.call_deferred(panel)
	await tree.process_frame
	await tree.process_frame
	check(panel.visit != "", "não atendeu: " + panel.message)
	panel.browse()
	var seal := panel.selected
	panel.compare()
	panel.compare()
	panel.buy()
	check_eq(_mod("shops").coins(pid), 100, "cobrou no primeiro toque")
	panel.buy()
	check_eq(_mod("shops").coins(pid), 100 - int(Seals.def(seal).price))
	panel.close()
	await tree.process_frame
	check(not _mod("bora").visits.has(pid), "o balcão ficou aberto")
	_finish()
