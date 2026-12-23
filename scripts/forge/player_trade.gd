class_name PlayerTrade
extends RefCounted
## Módulo 11 — troca de armas, materiais e moedas entre dois jogadores da sala.
## O host guarda a troca, confere cada oferta e só mexe nas fichas quando os
## dois confirmam a mesma versão. Nada sai da bolsa antes disso.
## A arma troca de bolsa sem mudar: mesmo id, mesmo autor, mesma maestria.

const REACH := 40.0
const INVITE_MS := 30000
const MAX_ENTRIES := 7

var _forge: GameModule
## {id, state, from, to, offers: {jogador: oferta}, ready: {jogador: bool}, rev}
## state: convite, aberta, feita ou cancelada. Vazio se nunca houve troca.
var deal: Dictionary = {}
var _invited_at := 0


func _init(forge: GameModule) -> void:
	_forge = forge


func setup() -> void:
	GameSession.register_handler("trade.open", _on_open)
	GameSession.register_handler("trade.offer", _on_offer)
	GameSession.register_handler("trade.confirm", _on_confirm)
	GameSession.register_handler("trade.cancel", _on_cancel)


static func blank_offer() -> Dictionary:
	return {"weapons": [], "materials": {}, "coins": 0}


## Troca aberta de que o jogador participa. Vazio se não houver.
func open_deal(player_id: String) -> Dictionary:
	return deal if deal.get("state", "") == "aberta" and player_id in [deal.from, deal.to] else {}


## Quem chamou este jogador para trocar, ou "".
func invited_by(player_id: String) -> String:
	return deal.from if deal.get("state", "") == "convite" and deal.to == player_id else ""


static func other(d: Dictionary, player_id: String) -> String:
	return d.to if d.from == player_id else d.from


## Outro jogador ao alcance na vila, ou "".
func partner_near(player_id: String) -> String:
	var world: GameModule = _forge._world()
	if world.map == null or world.map.area != "vila" or world.actor(player_id).is_empty():
		return ""
	for pid: String in world.player_ids():
		if pid != player_id and _forge._character().has_character(pid) \
				and world.actor(pid).position.distance_to(world.actor(player_id).position) <= REACH:
			return pid
	return ""


## Só o host: encerra o convite vencido e a troca de quem saiu da vila.
func refresh() -> void:
	if deal.get("state", "") not in ["convite", "aberta"]:
		return
	var world: GameModule = _forge._world()
	var gone: bool = world.map == null or world.map.area != "vila" or world.actor(deal.from).is_empty() or world.actor(deal.to).is_empty()
	if gone or (deal.state == "convite" and Time.get_ticks_msec() - _invited_at > INVITE_MS):
		deal.state = "cancelada"


## Chamar quem já me chamou abre a troca.
func _on_open(intent: Dictionary) -> Dictionary:
	refresh()
	var pid: String = intent.player_id
	if not _forge._character().has_character(pid):
		return Intent.fail("no_character")
	if deal.get("state", "") == "aberta":
		return Intent.fail("already_trading")
	var with := partner_near(pid)
	if with == "":
		return Intent.fail("too_far")
	if invited_by(pid) == with:
		deal.state = "aberta"
	elif deal.get("state", "") == "convite" and deal.from == pid:
		_invited_at = Time.get_ticks_msec()
	else:
		_invited_at = Time.get_ticks_msec()
		deal = {"id": int(deal.get("id", 0)) + 1, "state": "convite", "from": pid, "to": with, "rev": 0,
			"offers": {pid: blank_offer(), with: blank_offer()}, "ready": {pid: false, with: false}}
	return Intent.ok({"player_id": pid, "with": with, "state": deal.state})


## A oferta vem inteira. Qualquer mudança desfaz as duas confirmações.
func _on_offer(intent: Dictionary) -> Dictionary:
	refresh()
	var pid: String = intent.player_id
	var d := open_deal(pid)
	if d.is_empty():
		return Intent.fail("not_trading")
	var offer := _clean(intent.payload)
	var err := "bad_offer" if offer.is_empty() else offer_error(pid, offer)
	if err != "":
		return Intent.fail(err)
	d.offers[pid] = offer
	d.rev = int(d.rev) + 1
	d.ready = {d.from: false, d.to: false}
	return Intent.ok({"player_id": pid, "rev": d.rev})


## Oferta só com os tipos certos, ou vazio se o pedido não serve.
static func _clean(raw: Dictionary) -> Dictionary:
	var coins: Variant = raw.get("coins", 0)
	if not raw.get("weapons") is Array or not raw.get("materials") is Dictionary or typeof(coins) not in [TYPE_INT, TYPE_FLOAT] or int(coins) < 0:
		return {}
	var out := blank_offer()
	out.coins = int(coins)
	for id: Variant in raw.weapons:
		if not id is String or id in out.weapons:
			return {}
		out.weapons.append(id)
	for item: Variant in raw.materials:
		var amount: Variant = raw.materials[item]
		if not item is String or typeof(amount) not in [TYPE_INT, TYPE_FLOAT] or int(amount) < 1:
			return {}
		out.materials[item] = int(amount)
	return {} if out.weapons.size() + out.materials.size() > MAX_ENTRIES else out


## Por que o jogador não pode entregar isto agora, ou "".
func offer_error(player_id: String, offer: Dictionary) -> String:
	for id: String in offer.weapons:
		var err: String = _forge.trade.release_error(player_id, SmithTrade.exact(_forge.weapons(player_id), id))
		if err not in ["", "equipped"]:  # com duas armas só, a troca também vale para a que está em uso
			return err
	for item: String in offer.materials:
		if not DataRegistry.has_def("materials", item):
			return "bad_offer"
	if not _forge._alchemy().can_pay(player_id, offer.materials):
		return "not_enough_items"
	return "not_enough_coins" if int(offer.coins) > ModuleRegistry.get_module("shops").coins(player_id) else ""


## Por que o que o jogador recebe não cabe, ou "".
func _room_error(player_id: String, gives: Dictionary, gets: Dictionary) -> String:
	if _forge.weapons(player_id).size() - 1 - gives.weapons.size() + gets.weapons.size() > int(DataRegistry.get_def("balance", "ferraria").max_weapons):
		return "no_room"
	var limit := int(DataRegistry.get_def("balance", "alquimia").max_stack)
	for item: String in gets.materials:
		if _forge._alchemy().count(player_id, item) - int(gives.materials.get(item, 0)) + int(gets.materials[item]) > limit:
			return "full"
	return ""


## `rev` é a versão que o jogador viu: ninguém confirma uma oferta que mudou.
func _on_confirm(intent: Dictionary) -> Dictionary:
	refresh()
	var pid: String = intent.player_id
	var d := open_deal(pid)
	if d.is_empty():
		return Intent.fail("not_trading")
	var rev: Variant = intent.payload.get("rev")
	if typeof(rev) not in [TYPE_INT, TYPE_FLOAT] or int(rev) != int(d.rev):
		return Intent.fail("offer_changed")
	if d.offers.values().all(func(o: Dictionary) -> bool: return o == blank_offer()):
		return Intent.fail("empty_trade")
	d.ready[pid] = true
	if not d.ready[other(d, pid)]:
		return Intent.ok({"player_id": pid, "state": d.state})
	var err := ""
	for who: String in [d.from, d.to]:
		if err == "":
			err = offer_error(who, d.offers[who])
		if err == "":
			err = _room_error(who, d.offers[who], d.offers[other(d, who)])
	if err != "":
		d.ready = {d.from: false, d.to: false}
		return Intent.fail(err)
	_execute(d)
	return Intent.ok({"player_id": pid, "state": d.state})


## Tudo já foi conferido: primeiro sai dos dois, depois entra nos dois.
func _execute(d: Dictionary) -> void:
	var moving := {}
	for who: String in [d.from, d.to]:
		var offer: Dictionary = d.offers[who]
		moving[who] = offer.weapons.map(func(id: String) -> Dictionary: return SmithTrade.exact(_forge.weapons(who), id))
		for w: Dictionary in moving[who]:
			_forge.weapons(who).erase(w)
		_forge._alchemy().pay(who, offer.materials)
		_forge._character().spend_coins(who, int(offer.coins))
	for who: String in [d.from, d.to]:
		var giver := other(d, who)
		for w: Dictionary in moving[giver]:
			_forge.weapons(who).append(w)
			_forge.settle(who, w)
		Trophies.dress(who)  # o visual de troféu não muda de dono
		for item: String in d.offers[giver].materials:
			_forge._alchemy().add_item(who, item, int(d.offers[giver].materials[item]))
		_forge._character().add_coins(who, int(d.offers[giver].coins))
	d.state = "feita"
	ModuleRegistry.get_module("save").checkpoint()  # as duas fichas vão juntas para o disco


func _on_cancel(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if deal.get("state", "") not in ["convite", "aberta"] or pid not in [deal.from, deal.to]:
		return Intent.fail("not_trading")
	deal.state = "cancelada"
	return Intent.ok({"player_id": pid})
