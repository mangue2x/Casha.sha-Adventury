class_name PlayerTrade
extends RefCounted
## Módulo 11 — troca de armas, materiais e moedas entre dois jogadores da sala.
## O host guarda as trocas, confere cada oferta e só mexe nas fichas quando os
## dois confirmam a mesma versão. Nada sai da bolsa antes disso.
## A arma troca de bolsa sem mudar: mesmo id, mesmo autor, mesma maestria.

const REACH := 40.0
const INVITE_MS := 30000
const MAX_ENTRIES := 7

var _forge: GameModule
## {id, state, from, to, offers: {jogador: oferta}, ready: {jogador: bool}, rev}
## state: convite, aberta, feita ou cancelada. Vazio se nunca houve troca.
## Cada dupla tem a sua, e ninguém está em duas abertas. O cliente só conhece a dele.
var deals: Array = []
## A troca mais recente da sala.
var deal: Dictionary:
	get:
		return {} if deals.is_empty() else deals[-1]
	set(value):
		deals = [] if value.is_empty() else [value]
var _last_id := 0
var _invited_at: Dictionary = {}  # id da troca: quando foi o convite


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
	return _find(func(d: Dictionary) -> bool: return d.state == "aberta" and player_id in [d.from, d.to])


## O que este jogador precisa saber: a troca aberta, o convite mais novo ou o fim da última.
func deal_of(player_id: String) -> Dictionary:
	for state: String in ["aberta", "convite"]:
		var d := _find(func(o: Dictionary) -> bool: return o.state == state and player_id in [o.from, o.to])
		if not d.is_empty():
			return d
	return _find(func(d: Dictionary) -> bool: return player_id in [d.from, d.to])


## Quem chamou este jogador para trocar por último, ou "".
func invited_by(player_id: String) -> String:
	return _find(func(d: Dictionary) -> bool: return d.state == "convite" and d.to == player_id).get("from", "")


func _find(fits: Callable) -> Dictionary:
	for i in range(deals.size() - 1, -1, -1):
		if fits.call(deals[i]):
			return deals[i]
	return {}


static func other(d: Dictionary, player_id: String) -> String:
	return d.to if d.from == player_id else d.from


## Com quem dá para trocar na vila, ou "": quem já chamou este jogador, senão o mais perto.
func partner_near(player_id: String) -> String:
	var caller := invited_by(player_id)
	if caller != "" and _apart(player_id, caller) <= REACH:
		return caller
	var best := ""
	for pid: String in _forge._world().player_ids():
		if _apart(player_id, pid) <= REACH and (best == "" or _apart(player_id, pid) < _apart(player_id, best)):
			best = pid
	return best


## Distância entre dois jogadores que podem trocar. INF quando não podem.
func _apart(a: String, b: String) -> float:
	var world: GameModule = _forge._world()
	if a == b or world.map == null or world.map.area != "vila" or world.actor(a).is_empty() or world.actor(b).is_empty() \
			or not _forge._character().has_character(b):
		return INF
	return world.actor(a).position.distance_to(world.actor(b).position)


## Só o host: encerra o convite vencido e a troca de quem saiu da vila.
func refresh() -> void:
	var world: GameModule = _forge._world()
	for d: Dictionary in deals:
		if d.state not in ["convite", "aberta"]:
			continue
		var gone: bool = world.map == null or world.map.area != "vila" or world.actor(d.from).is_empty() or world.actor(d.to).is_empty()
		if gone or (d.state == "convite" and Time.get_ticks_msec() - int(_invited_at.get(d.id, 0)) > INVITE_MS):
			d.state = "cancelada"


## Chamar quem já me chamou abre a troca. `with` é quem o jogador viu no botão;
## sem ele, vale quem estiver mais perto.
func _on_open(intent: Dictionary) -> Dictionary:
	refresh()
	var pid: String = intent.player_id
	if not _forge._character().has_character(pid):
		return Intent.fail("no_character")
	if not open_deal(pid).is_empty():
		return Intent.fail("already_trading")
	var asked: Variant = intent.payload.get("with", partner_near(pid))
	if not asked is String or _apart(pid, asked) > REACH:
		return Intent.fail("too_far")
	var with: String = asked
	if not open_deal(with).is_empty():
		return Intent.fail("partner_busy")
	var d := _find(func(o: Dictionary) -> bool: return o.state == "convite" and o.from == with and o.to == pid)
	if not d.is_empty():
		d.state = "aberta"
		# Quem abriu uma troca larga os outros convites, os feitos e os recebidos.
		deals = deals.filter(func(o: Dictionary) -> bool:
			return is_same(o, d) or not (pid in [o.from, o.to] or with in [o.from, o.to]))
		return Intent.ok({"player_id": pid, "with": with, "state": d.state})
	d = _find(func(o: Dictionary) -> bool: return o.state == "convite" and o.from == pid and o.to == with)
	if d.is_empty():
		# Um convite por vez, e o fim de uma troca só fica até a próxima.
		deals = deals.filter(func(o: Dictionary) -> bool:
			return o.from != pid and (o.state in ["convite", "aberta"] or not (pid == o.to or with in [o.from, o.to])))
		_last_id += 1
		d = {"id": _last_id, "state": "convite", "from": pid, "to": with, "rev": 0,
			"offers": {pid: blank_offer(), with: blank_offer()}, "ready": {pid: false, with: false}}
		deals.append(d)
	_invited_at[d.id] = Time.get_ticks_msec()
	return Intent.ok({"player_id": pid, "with": with, "state": d.state})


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
	for item: String in gets.materials:
		if _forge._alchemy().count(player_id, item) - int(gives.materials.get(item, 0)) + int(gets.materials[item]) > _forge._alchemy().stack_limit(player_id, item):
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
		_forge._character().add_coins(who, int(d.offers[giver].coins), false)
	d.state = "feita"
	ModuleRegistry.get_module("save").checkpoint()  # as duas fichas vão juntas para o disco


func _on_cancel(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var d := deal_of(pid)
	if d.get("state", "") not in ["convite", "aberta"]:
		return Intent.fail("not_trading")
	d.state = "cancelada"
	return Intent.ok({"player_id": pid})
