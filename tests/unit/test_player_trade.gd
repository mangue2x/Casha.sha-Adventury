extends TestCase
## Módulo 11: troca entre dois jogadores. Nada some, nada se duplica.

var _seq := 0
var _a := ""
var _b := ""


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _deals() -> PlayerTrade:
	return _mod("forge").deals


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _offer(pid: String, weapons := [], materials := {}, coins: Variant = 0) -> Dictionary:
	return _send(pid, "trade.offer", {"weapons": weapons, "materials": materials, "coins": coins})


func _confirm(pid: String) -> Dictionary:
	return _send(pid, "trade.confirm", {"rev": _deals().deal.get("rev", 0)})


func _player(name: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": name, "lineage": "clt"})
	_mod("combat").loadout(pid)["armed"] = true  # a primeira arma fica na bolsa
	_mod("character").add_coins(pid, 100)
	_mod("alchemy").add_item(pid, "ferro_bruto", 5)
	return pid


## Dois jogadores lado a lado na vila.
func _enter() -> void:
	_deals().deal = {}
	_a = _player("Zefa")
	_b = _player("Tonho")
	_mod("world").enter_village(_a, "ardor", 5)
	check(_send(_b, "world.enter").ok, "o amigo não entrou")
	_mod("world").actor(_b).position = _mod("world").actor(_a).position + Vector2(12, 0)


func _open() -> void:
	_enter()
	check_eq(_send(_a, "trade.open").get("changes", {}).get("state"), "convite")
	check_eq(_send(_b, "trade.open").get("changes", {}).get("state"), "aberta")


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_deals().deal = {}


func _fused(pid: String) -> Dictionary:
	return _mod("forge").add_weapon(pid, "espada", "fusao", {"fused": true, "name": "Relíquia", "rarity": "rara", "element": "fogo",
		"skills": ["absorcao"], "rank": "A", "quality": 15.0, "damage": 5.0, "durability": 77.0, "max_durability": 460, "mastery": 31,
		"look": {"cor": "cor_fogo"}, "maker": "Zefa", "maker_id": _a, "made_at": 1797000000})


func _holdings() -> Array:
	var out: Array = []
	for pid: String in [_a, _b]:
		out.append([_mod("forge").weapons(pid).duplicate(true), _mod("alchemy").count(pid, "ferro_bruto"), _mod("shops").coins(pid)])
	return out


func test_trade_moves_everything_once_and_keeps_the_weapon() -> void:
	_open()
	var w := _fused(_a)
	var copy := w.duplicate(true)
	check(_offer(_a, [w.instance_id], {"ferro_bruto": 2}).ok, "oferta de a")
	check(_offer(_b, [], {}, 60).ok, "oferta de b")
	check_eq(_mod("shops").coins(_b), 100, "a oferta não pode cobrar antes da hora")
	check_eq(_confirm(_a).get("changes", {}).get("state"), "aberta")
	check_eq(_mod("forge").find(_a, w.instance_id), copy, "saiu antes de os dois confirmarem")
	check_eq(_confirm(_b).get("changes", {}).get("state"), "feita")
	check_eq([_mod("forge").find(_a, w.instance_id), _mod("forge").find(_b, w.instance_id)], [{}, copy], "a arma mudou no caminho")
	check_eq([_mod("alchemy").count(_a, "ferro_bruto"), _mod("alchemy").count(_b, "ferro_bruto")], [3, 7])
	check_eq([_mod("shops").coins(_a), _mod("shops").coins(_b)], [160, 40])
	for pid: String in [_a, _b]:
		check_eq(_confirm(pid).get("error"), "not_trading", "a troca valeu duas vezes")
	check_eq(_mod("shops").coins(_a), 160)
	_leave()


func test_changing_an_offer_undoes_the_confirmations() -> void:
	_open()
	_offer(_a, [], {}, 10)
	var old: int = _deals().deal.rev
	check(_confirm(_b).ok, "confirmar")
	_offer(_a, [], {}, 1)
	check_eq(_deals().deal.ready, {_a: false, _b: false})
	check_eq(_send(_b, "trade.confirm", {"rev": old}).get("error"), "offer_changed", "confirmou o que não viu")
	check_eq(_send(_b, "trade.confirm").get("error"), "offer_changed")
	_offer(_a)
	check_eq(_confirm(_a).get("error"), "empty_trade")
	_leave()


func test_bad_offers_are_refused() -> void:
	_open()
	var before := _holdings()
	var mine: Array = [_mod("forge").add_weapon(_a, "adaga", "compra")]
	check(_send(_a, "combat.equip", {"weapon": mine[0].instance_id, "slot": 0}).ok, "não equipou")
	var theirs: Dictionary = _mod("forge").add_weapon(_b, "rifle", "compra")
	before = _holdings()
	check_eq(_offer(_a, [_mod("forge").find(_a, "punhos").instance_id]).get("error"), "permanent")
	check_eq(_offer(_a, [theirs.instance_id]).get("error"), "not_owned")
	check_eq(_offer(_b, [theirs.instance_id, theirs.instance_id]).get("error"), "bad_offer")
	check_eq(_offer(_a, [], {"ferro_bruto": 6}).get("error"), "not_enough_items")
	check_eq(_offer(_a, [], {"ferro_bruto": -3}).get("error"), "bad_offer")
	check_eq(_offer(_a, [], {"tilapia": 1}).get("error"), "bad_offer")
	check_eq(_offer(_a, [], {}, 101).get("error"), "not_enough_coins")
	check_eq(_offer(_a, [], {}, -5).get("error"), "bad_offer")
	check_eq(_offer(_a, [], {}, "10").get("error"), "bad_offer")
	check_eq(_send(_a, "trade.offer", {"weapons": 3}).get("error"), "bad_offer")
	check_eq(_send(_a, "trade.offer", {"weapons": [{}], "materials": {}}).get("error"), "bad_offer")
	check_eq(_holdings(), before)
	_leave()


## O que foi oferecido some antes da confirmação: ninguém perde nada.
func test_last_check_protects_both_sides() -> void:
	_open()
	var w := _fused(_a)
	_offer(_a, [w.instance_id])
	_offer(_b, [], {}, 100)
	_confirm(_a)
	_mod("forge").weapons(_a).erase(w)
	var before := _holdings()
	check_eq(_confirm(_b).get("error"), "not_owned")
	check_eq([_holdings(), _deals().deal.ready], [before, {_a: false, _b: false}])
	_mod("forge").weapons(_a).append(w)
	_mod("character").spend_coins(_b, 1)
	before = _holdings()
	_confirm(_a)
	check_eq(_confirm(_b).get("error"), "not_enough_coins")
	check_eq(_holdings(), before)
	# Sem espaço do outro lado.
	_offer(_b)
	while _mod("forge").has_room(_b):
		_mod("forge").add_weapon(_b, "adaga", "compra")
	before = _holdings()
	_confirm(_a)
	check_eq(_confirm(_b).get("error"), "no_room")
	check_eq(_holdings(), before)
	_leave()


## Com duas armas só, a troca vale para a que está na mão, uma pela outra.
func test_full_hands_trade_one_for_one() -> void:
	_open()
	for pid: String in [_a, _b]:
		_mod("character").sheet(pid).progression.level = 20
	var mine: Array = [_mod("forge").add_weapon(_a, "espada", "compra"), _mod("forge").add_weapon(_a, "adaga", "compra")]
	var theirs: Array = [_mod("forge").add_weapon(_b, "rifle", "compra"), _mod("forge").add_weapon(_b, "martelo", "compra")]
	_send(_a, "combat.equip", {"weapon": mine[0].instance_id, "slot": 0})
	check(_offer(_a, [mine[0].instance_id]).ok and _offer(_b, [theirs[1].instance_id]).ok, "não ofereceu")
	_confirm(_a)
	check(_confirm(_b).ok, "não trocou")
	for pair: Array in [[_a, [mine[1], theirs[1]]], [_b, [theirs[0], mine[0]]]]:
		var ids: Array = _mod("forge").weapons(pair[0]).slice(1).map(func(w: Dictionary) -> String: return w.instance_id)
		check_eq(ids, pair[1].map(func(w: Dictionary) -> String: return w.instance_id))
		check(ids.all(func(id: String) -> bool: return _mod("forge").is_equipped(pair[0], id)), "não ocupou o espaço vazio")
	_leave()


func test_trade_needs_both_near_in_the_village() -> void:
	_enter()
	check_eq(_offer(_a).get("error"), "not_trading")
	_mod("world").actor(_b).position += Vector2(200, 0)
	check_eq(_send(_a, "trade.open").get("error"), "too_far")
	_mod("world").actor(_b).position -= Vector2(200, 0)
	_send(_a, "trade.open")
	_send(_a, "trade.open")
	check_eq([_deals().deal.state, _deals().invited_by(_b)], ["convite", _a], "chamar duas vezes não aceita sozinho")
	_send(_b, "trade.open")
	check_eq(_send(_a, "trade.open").get("error"), "already_trading")
	var stranger := _player("Biu")
	check_eq(_offer(stranger, [], {}, 5).get("error"), "not_trading")
	check_eq(_send(stranger, "trade.cancel").get("error"), "not_trading")
	check(_send(_b, "trade.cancel").ok, "desistir")
	check_eq(_offer(_a, [], {}, 5).get("error"), "not_trading")
	# Quem sai da sala encerra a troca.
	_send(_a, "trade.open")
	_send(_b, "trade.open")
	_offer(_a, [], {}, 50)
	_mod("world").remove_actor(_a)
	_deals().refresh()
	check_eq([_deals().deal.state, _mod("shops").coins(_a)], ["cancelada", 100])
	_leave()


## Quatro jogadores: duas trocas ao mesmo tempo, e uma não mexe na outra.
func test_two_pairs_trade_at_once() -> void:
	_enter()
	var c := _player("Bia")
	var d := _player("Caco")
	for pid: String in [c, d]:
		check(_send(pid, "world.enter").ok, "não entrou")
	var at: Vector2 = _mod("world").actor(_a).position
	_mod("world").actor(c).position = at + Vector2(20, 0)
	_mod("world").actor(d).position = at + Vector2(6, 0)
	check_eq(_deals().partner_near(_a), d, "não achou o mais perto")
	_send(c, "trade.open", {"with": _a})
	check_eq(_deals().partner_near(_a), c, "quem convidou vem antes")
	_send(_a, "trade.open", {"with": _b})
	check_eq(_send(_b, "trade.open", {"with": _a}).get("changes", {}).get("state"), "aberta")
	check_eq([_deals().invited_by(_a), _deals().deal_of(c)], ["", {}], "o convite de fora ficou preso")
	check_eq(_send(c, "trade.open", {"with": _a}).get("error"), "partner_busy")
	_send(c, "trade.open", {"with": d})
	check_eq(_send(d, "trade.open", {"with": c}).get("changes", {}).get("state"), "aberta")
	_offer(_a, [], {}, 30)
	_offer(c, [], {}, 5)
	for pid: String in [c, d, _a, _b]:
		check(_send(pid, "trade.confirm", {"rev": _deals().open_deal(pid).get("rev", 0)}).ok, "confirmar")
	check_eq([_a, _b, c, d].map(func(pid: String) -> int: return _mod("shops").coins(pid)), [70, 130, 95, 105])
	check_eq([_a, _b, c, d].map(func(pid: String) -> String: return _deals().deal_of(pid).state), ["feita", "feita", "feita", "feita"])
	check_eq(_send(_a, "trade.open", {"with": 3}).get("error"), "too_far")
	check_eq(_send(_a, "trade.open", {"with": _a}).get("error"), "too_far")
	_leave()


func test_the_table_draws_and_sends_offers() -> void:
	_open()
	var local: String = GameSession.local_player_id
	GameSession.local_player_id = _a
	GameSession._last_seq.erase(_a)  # a tela numera os pedidos do zero
	var w := _fused(_a)
	var panel := TradePanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	panel.add_weapon(w.instance_id)
	panel.add_material("ferro_bruto", 1)
	panel.add_material("ferro_bruto", 1)
	panel.add_material("ferro_bruto", -1)
	panel.add_coins(100)
	panel.add_coins(100)
	check_eq(_deals().deal.offers[_a], {"weapons": [w.instance_id], "materials": {"ferro_bruto": 1}, "coins": 100})
	panel._process(0.0)
	panel.confirm()
	check(_deals().deal.ready[_a], "não confirmou: " + panel.message)
	check(_confirm(_b).ok, "b")
	panel._process(0.0)
	check(panel.is_queued_for_deletion(), "a mesa ficou aberta")
	GameSession.local_player_id = local
	_leave()
