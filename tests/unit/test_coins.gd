extends TestCase
## Dinheiro: saldo na tela, reforço de armas, ofertas do mercado, troca dos
## elixires e prêmio conforme a nota.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _coins(pid: String) -> int:
	return _mod("shops").coins(pid)


## Personagem novo com moedas, na porta de um lugar da vila.
func _enter(coins: int, place := "ferraria", pid := "") -> String:
	if pid == "":
		pid = Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("combat").loadout(pid)["armed"] = true
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])
	_mod("character").add_coins(pid, coins)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func test_purse_sums_gains_and_ignores_a_new_campaign() -> void:
	CoinPurse.watch("a", 100, 0)
	check_eq(CoinPurse.shown_change(0), 0, "abrir não é ganho")
	CoinPurse.watch("a", 110, 10)
	CoinPurse.watch("a", 115, 500)
	check_eq(CoinPurse.shown_change(600), 15, "ganhos seguidos se somam")
	CoinPurse.watch("a", 95, 700)
	check_eq(CoinPurse.shown_change(800), -20, "o gasto não se mistura ao ganho")
	check_eq(CoinPurse.shown_change(700 + CoinPurse.SHOW_MS), 0, "some depois do prazo")
	CoinPurse.watch("b", 5000, 5000)
	check_eq(CoinPurse.shown_change(5000), 0, "outra campanha não é ganho")


func test_boost_charges_once_and_raises_damage() -> void:
	var pid := _enter(80)
	var forge := _mod("forge")
	var w: Dictionary = forge.add_weapon(pid, "adaga", "compra")
	var base := float(DataRegistry.get_def("weapons", "adaga").damage)
	var ask := {"weapon": w.instance_id, "plus": 0}
	check_eq(_send(pid, "forge.boost", ask).get("error"), "not_enough_items")
	check_eq(_coins(pid), 80, "cobrou sem reforçar")
	_mod("alchemy").add_item(pid, "ferro_bruto", 3)
	check(_send(pid, "forge.boost", ask).ok, "não reforçou")
	check_eq([_coins(pid), _mod("alchemy").count(pid, "ferro_bruto"), SmithTrade.plus_of(w)], [0, 2, 1])
	check(is_equal_approx(forge.stats(w).damage, base * 1.05), "dano %s" % forge.stats(w).damage)
	check(str(forge.stats(w).name).ends_with(" +1"), forge.stats(w).name)
	check_eq(DataRegistry.get_def("weapons", "adaga").damage, base, "mudou o catálogo")
	_mod("character").add_coins(pid, 1000)
	check_eq(_send(pid, "forge.boost", ask).get("error"), "old_offer", "toque repetido")
	check_eq(_send(pid, "forge.boost", {"weapon": forge.find(pid, "punhos").instance_id, "plus": 0}).get("error"), "permanent")
	w["plus"] = SmithTrade.boosts().size()
	check_eq(_send(pid, "forge.boost", {"weapon": w.instance_id, "plus": w.plus}).get("error"), "max_boost")
	check_eq(SmithTrade.sell_price(w), SmithTrade.sell_price({"def_id": "adaga", "origin": "compra"}), "o reforço não vira lucro")
	_leave()


func test_fusion_keeps_the_boost() -> void:
	var pid := _enter(0)
	var w: Dictionary = _mod("forge").add_weapon(pid, "espada", "compra", {"plus": 2})
	var job := {"weapon": w.instance_id, "rarity": "comum", "element": "", "skills": [], "name": "Teste", "maker": "Zefa", "smith": pid}
	var made: Dictionary = _mod("forge").fusion._transform(pid, job, {"rank": "C", "quality": 5.0})
	check_eq(SmithTrade.plus_of(made), 2)
	check(is_equal_approx(_mod("forge").stats(made).damage, float(made.damage) * 1.1), "dano da fundida")
	_leave()


func test_market_deals_sell_one_each_and_change_with_trips() -> void:
	var pid := _enter(5000, "mercado")
	var homes := _mod("homes")
	var list: Array = homes.deals(pid)
	check_eq(list.size(), 3)
	check_eq(homes.deals(pid), list, "a banca muda sozinha")
	check(HomesDeals.pool(homes).all(func(m: Dictionary) -> bool: return int(m.get("tier", 0)) < 3), "material de nota S à venda")
	var item: String = list[0].id
	check(_send(pid, "homes.deal", {"item": item, "n": 0}).ok, "não vendeu")
	check_eq([_coins(pid), _mod("alchemy").count(pid, item)], [5000 - homes.deal_price(list[0]), 1])
	check_eq(_send(pid, "homes.deal", {"item": item, "n": 0}).get("error"), "old_offer", "vendeu duas")
	check_eq(_send(pid, "homes.deal", {"item": "nucleo_nebuloso", "n": 0}).get("error"), "not_sold_here")
	for i in 20:
		_mod("quests")._on_expedition_completed(pid, "ruinas_antigas")
		check(homes.deals(pid).all(func(d: Dictionary) -> bool: return not homes.deal_taken(pid, d.id)), "a banca nova veio vazia")
	check_eq(_send(pid, "homes.deal", {"item": homes.deals(pid)[0].id, "n": 0}).get("error"), "old_offer")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	check_eq(_send(pid, "homes.deal", {"item": homes.deals(pid)[0].id, "n": 20}).get("error"), "too_far")
	_leave()


## Só atalho para a função estática do módulo.
class HomesDeals:
	static func pool(homes: GameModule) -> Array:
		return homes.deal_pool()


func test_swapping_the_offer_costs_more_each_time() -> void:
	var pid := _enter(160, "ferraria", GameSession.local_player_id)
	_mod("world").travel_to("masmorra")
	_mod("combat").tick(0.0)
	var gifts: Blessings = _mod("combat").blessings
	check_eq(_send(pid, "combat.swap_offer", {"price": 50}).get("error"), "no_offer")
	gifts._open()
	gifts.offer.votes["outro"] = 1
	var before: Array = gifts.offer.options.map(func(o: Array) -> String: return o[0])
	check(_send(pid, "combat.swap_offer", {"price": gifts.offer.swap}).ok, "não trocou")
	check(gifts.offer.options.all(func(o: Array) -> bool: return o[0] not in before), "repetiu um elixir que saiu")
	check_eq([_coins(pid), gifts.offer.swap, gifts.offer.votes], [110, 100, {}])
	check_eq(_send(pid, "combat.swap_offer", {"price": 50}).get("error"), "old_offer", "toque repetido")
	check(_send(pid, "combat.swap_offer", {"price": 100}).ok, "segunda troca")
	check_eq(_send(pid, "combat.swap_offer", {"price": 200}).get("error"), "not_enough_coins")
	check_eq(_coins(pid), 10)
	gifts.reset()
	check_eq(gifts.swap_price(), 50, "a próxima expedição começa do preço baixo")
	_leave()


func test_better_rank_pays_more() -> void:
	var prize: Dictionary = DataRegistry.get_def("balance", "ranque").prize
	var last := INF
	for rank: String in ["S", "A", "B", "C", "D"]:
		check(float(prize[rank]) < last and float(prize[rank]) > 0.0, rank)
		last = float(prize[rank])


## Os painéis com saldo desenham e mostram as abas novas.
func test_panels_show_the_new_uses() -> void:
	var pid := _enter(500, "mercado", GameSession.local_player_id)
	_mod("forge").add_weapon(pid, "adaga", "compra")
	var market := StorePanel.market("mercado", "Ofertas")
	market.refresh()
	check_eq(market.tab, "Ofertas")
	check_eq(market._deals().size(), 3)
	check(market._page.get_children().any(func(c: Node) -> bool: return c is CoinPurse), "mercado sem saldo")
	market.free()
	var forge := ForgePanel.new()
	forge.tab = "Reforçar"
	forge.refresh()
	check_eq(forge._boost_pieces().size(), 1, "os punhos não entram")
	forge.free()
	_leave()
