extends GameModule
## Módulo 04 — o que as casas guardam: pistas anotadas, plantas identificadas,
## itens no baú, troféu em exposição, encomendas e a sala em que o personagem
## estava. Cada peça de data/rooms.json diz o serviço que oferece; o host só
## atende quem está na porta de um lugar com esse serviço.
##
## A ficha guarda em sheet.home, um campo opcional: {notes, plants, chest,
## trophy, orders, room}. Fichas antigas não têm o campo e valem como vazias.

const STORED_KINDS := ["ingredients", "fish", "foods", "materials"]


func _init() -> void:
	id = "homes"
	agent = 4
	title = "Interiores e o que eles guardam"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy", "arcade", "quests", "scenery"]


func setup() -> void:
	GameSession.register_handler("homes.note", _on_note)
	GameSession.register_handler("homes.study", _on_study)
	GameSession.register_handler("homes.store", _on_store)
	GameSession.register_handler("homes.buy", _on_buy)
	GameSession.register_handler("homes.deal", _on_deal)
	GameSession.register_handler("homes.order", _on_order)
	GameSession.register_handler("homes.trophy", _on_trophy)


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "homes")


# --- Consultas


## Só leitura; vazio em fichas antigas.
func book(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("home", {})


func _write(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get_or_add("home", {})


## Este lugar oferece o serviço? "mercado" vale também para "mercado:Vender".
static func offers(place: String, service: String) -> bool:
	for room in DataRegistry.list_defs("rooms"):
		if room.get("place", room.id) == place:
			for item: Dictionary in room.items:
				if str(item.get("service", "")).get_slice(":", 0) == service:
					return true
	return false


## O jogador está na porta (ou dentro) de um lugar com o serviço.
func at(player_id: String, service: String) -> bool:
	return offers(_world().near_place(player_id), service)


func knows(player_id: String, note: String) -> bool:
	return note in book(player_id).get("notes", [])


func studied(player_id: String, plant: String) -> bool:
	return plant in book(player_id).get("plants", [])


## Quanto de um item está no baú.
func stored(player_id: String, item: String) -> int:
	return int(book(player_id).get("chest", {}).get(item, 0))


## A encomenda da vez: a lista de data/orders.json dá a volta.
func order_of(player_id: String) -> Dictionary:
	var list := DataRegistry.list_defs("orders")
	return list[int(book(player_id).get("orders", 0)) % list.size()]


## Troféus que o personagem já conquistou: {id, name, text, cup}.
func trophies(player_id: String) -> Array:
	var out: Array = []
	for e in DataRegistry.list_defs("expeditions"):
		var times: int = _quests().expeditions_done(player_id, e.id)
		if times > 0:
			out.append({"id": "expedicao:" + e.id, "name": e.name, "text": "Concluída %d vez%s." % [times, "" if times == 1 else "es"], "cup": 3})
	for g in DataRegistry.list_defs("arcade_games"):
		var medal: int = _arcade().medal(player_id, g.id)
		if medal > 0:
			out.append({"id": "arcade:" + g.id, "name": g.name, "text": "Medalha de %s no arcade." % str(_arcade().MEDALS[medal]).to_lower(), "cup": medal})
	return out


## O troféu à mostra, ou {} se não há nenhum válido.
func shown_trophy(player_id: String) -> Dictionary:
	var chosen := str(book(player_id).get("trophy", ""))
	for t: Dictionary in trophies(player_id):
		if t.id == chosen:
			return t
	return {}


## Sala em que o personagem estava ao salvar, se ela ainda existe e a porta está
## ao alcance. Qualquer outra coisa deixa o personagem na rua, no lugar seguro.
func room_to_resume(player_id: String) -> String:
	var room := str(book(player_id).get("room", ""))
	if not DataRegistry.has_def("rooms", room) or _world().near_place(player_id) != _scenery().place_of(room) \
			or not ModuleRegistry.get_module("bell").is_open(player_id, room):
		return ""
	return room


## Só o host chama: guarda ou limpa a sala atual na ficha.
func remember_room(player_id: String, room: String) -> void:
	if not _character().has_character(player_id) or str(book(player_id).get("room", "")) == room:
		return
	if room == "":
		_write(player_id).erase("room")
	else:
		_write(player_id)["room"] = room


# --- Pedidos


static func _amount(payload: Dictionary) -> int:
	var raw: Variant = payload.get("amount", 1)
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(raw) or raw != int(raw):
		return 0
	return int(raw)


## Anota uma pista achada numa peça da casa. Vale uma vez.
func _on_note(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var note := str(intent.payload.get("id", ""))
	if not DataRegistry.has_def("notes", note) or not _character().has_character(pid):
		return Intent.fail("bad_note")
	if _world().near_place(pid) != _scenery().place_of(DataRegistry.get_def("notes", note).room):
		return Intent.fail("too_far")
	var fresh := not knows(pid, note)
	if fresh:
		_write(pid).get_or_add("notes", []).append(note)
	return Intent.ok({"id": note, "fresh": fresh})


## Identifica uma planta que o jogador tem na bolsa, sem gastar.
func _on_study(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var plant := str(intent.payload.get("id", ""))
	if not DataRegistry.has_def("ingredients", plant) or not _character().has_character(pid):
		return Intent.fail("bad_plant")
	if not at(pid, "plantas"):
		return Intent.fail("too_far")
	if _alchemy().count(pid, plant) < 1:
		return Intent.fail("not_enough_items")
	if not studied(pid, plant):
		_write(pid).get_or_add("plants", []).append(plant)
	return Intent.ok({"id": plant})


## Move uma parte da pilha entre a bolsa e o baú. Se não couber tudo, nada sai
## do lugar.
func _on_store(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not at(pid, "bau"):
		return Intent.fail("too_far")
	var item := str(intent.payload.get("item", ""))
	var amount := _amount(intent.payload)
	if _alchemy().item_kind(item) not in STORED_KINDS:
		return Intent.fail("bad_item")
	if amount < 1:
		return Intent.fail("bad_amount")
	var keep: bool = intent.payload.get("keep") == true
	var here: int = _alchemy().count(pid, item)
	if (here if keep else stored(pid, item)) < amount:
		return Intent.fail("not_enough_items")
	if keep and stored(pid, item) + amount > int(rules().chest_stack):
		return Intent.fail("no_room")
	if not keep and here + amount > _alchemy().stack_limit(pid, item):
		return Intent.fail("full")
	var chest: Dictionary = _write(pid).get_or_add("chest", {})
	if keep:
		_alchemy().spend(pid, item, amount)
		chest[item] = int(chest.get(item, 0)) + amount
	else:
		chest[item] = int(chest[item]) - amount
		if chest[item] <= 0:
			chest.erase(item)
		_alchemy().add_item(pid, item, amount)
	return Intent.ok({"item": item, "amount": amount, "keep": keep})


## O que este lugar vende, pelas categorias de `sells`.
static func goods(place: String) -> Array:
	var out: Array = []
	var shop := DataRegistry.get_def("places", place)
	var only: Array = shop.get("sells_only", [])  # o que a terra dá; vazio é tudo
	for kind: String in shop.get("sells", []):
		out += DataRegistry.list_defs(kind).filter(func(d: Dictionary) -> bool:
			return price_of(d) > 0 and d.get("available", true) and (only.is_empty() or only.has(d.id)))
	return out


## Preço no balcão. O do selo é o do catálogo, igual ao do Bora Bora.
static func price_of(d: Dictionary) -> int:
	return int(d.price) if d.has("catalyst") else int(d.get("buy", 0))


## Quanto entra na bolsa a cada unidade: o selo vem com as cargas de um atalho.
func pack(item: String) -> int:
	return ModuleRegistry.get_module("bora").CHARGES if _alchemy().item_kind(item) == "seals" else 1


func _on_buy(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var item := str(intent.payload.get("item", ""))
	var amount := _amount(intent.payload)
	if not goods(_world().near_place(pid)).any(func(d: Dictionary) -> bool: return d.id == item):
		return Intent.fail("not_sold_here")
	if amount < 1:
		return Intent.fail("bad_amount")
	if _alchemy().count(pid, item) + amount * pack(item) > _alchemy().stack_limit(pid, item):
		return Intent.fail("full")
	var price := amount * price_of(_alchemy().item_def(item))
	if not _character().spend_coins(pid, price):
		return Intent.fail("not_enough_coins")
	_alchemy().add_item(pid, item, amount * pack(item))
	if _alchemy().item_kind(item) == "seals":
		_alchemy().register(pid, item)
	return Intent.ok({"item": item, "amount": amount, "coins": price})


# --- Ofertas do mercado: três materiais raros, que mudam a cada expedição vencida


## Expedições que o jogador já venceu, de todas.
func trips(player_id: String) -> int:
	var total := 0
	for times: Variant in _character().sheet(player_id).get("journal", {}).get("expeditions", {}).values():
		total += int(times)
	return total


## O que pode entrar na banca. O material da nota S fica só para quem tira S.
static func deal_pool() -> Array:
	return DataRegistry.list_defs("materials").filter(func(m: Dictionary) -> bool:
		return m.available and (m.kind == "refinado" or (m.kind == "chefe" and int(m.tier) <= int(rules().deal_tier))))


## O sorteio sai do personagem e da contagem: todos os aparelhos veem o mesmo.
func deals(player_id: String) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s:%d" % [player_id, trips(player_id)])
	var pool := deal_pool()
	var out: Array = []
	while out.size() < int(rules().deals) and not pool.is_empty():
		out.append(pool.pop_at(dice.randi_range(0, pool.size() - 1)))
	return out


static func deal_price(d: Dictionary) -> int:
	return int(d.price) * int(rules().deal_mult)


func deal_taken(player_id: String, item: String) -> bool:
	var bought: Dictionary = book(player_id).get("deals", {})
	return int(bought.get("n", -1)) == trips(player_id) and item in bought.get("taken", [])


## `n` é a banca que o jogador viu.
func _on_deal(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not DataRegistry.get_def("places", _world().near_place(pid)).get("deals", false):
		return Intent.fail("too_far")
	var item := str(intent.payload.get("item", ""))
	var seen: Variant = intent.payload.get("n")
	if typeof(seen) not in [TYPE_INT, TYPE_FLOAT] or int(seen) != trips(pid) or deal_taken(pid, item):
		return Intent.fail("old_offer")
	var found := deals(pid).filter(func(d: Dictionary) -> bool: return d.id == item)
	if found.is_empty():
		return Intent.fail("not_sold_here")
	if _alchemy().count(pid, item) >= _alchemy().stack_limit(pid, item):
		return Intent.fail("full")
	var price := deal_price(found[0])
	if not _character().spend_coins(pid, price):
		return Intent.fail("not_enough_coins")
	_alchemy().add_item(pid, item, 1)
	if int(book(pid).get("deals", {}).get("n", -1)) != trips(pid):
		_write(pid)["deals"] = {"n": trips(pid), "taken": []}
	_write(pid).deals.taken.append(item)
	return Intent.ok({"item": item, "amount": 1, "coins": price})


## Entrega a encomenda da vez. `n` é a que o jogador viu: dois toques não
## entregam duas.
func _on_order(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not at(pid, "encomendas"):
		return Intent.fail("too_far")
	var done := int(book(pid).get("orders", 0))
	var seen: Variant = intent.payload.get("n")
	if typeof(seen) not in [TYPE_INT, TYPE_FLOAT] or int(seen) != done:
		return Intent.fail("old_order")
	var order := order_of(pid)
	if not _alchemy().can_pay(pid, order.wants):
		return Intent.fail("not_enough_items")
	_alchemy().pay(pid, order.wants)
	_character().add_coins(pid, int(order.coins))
	_write(pid)["orders"] = done + 1
	return Intent.ok({"id": order.id, "coins": int(order.coins)})


func _on_trophy(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var chosen := str(intent.payload.get("id", ""))
	if not at(pid, "trofeu"):
		return Intent.fail("too_far")
	if chosen != "" and not trophies(pid).any(func(t: Dictionary) -> bool: return t.id == chosen):
		return Intent.fail("locked")
	_write(pid)["trophy"] = chosen
	return Intent.ok({"id": chosen})


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _arcade() -> GameModule:
	return ModuleRegistry.get_module("arcade")


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for n in DataRegistry.list_defs("notes"):
		if not DataRegistry.has_def("rooms", n.room):
			errs.append("pista %s numa sala que não existe" % n.id)
		elif not DataRegistry.get_def("rooms", n.room).items.any(func(i: Dictionary) -> bool: return i.get("note", "") == n.id):
			errs.append("pista %s sem peça na sala" % n.id)
	for o in DataRegistry.list_defs("orders"):
		var worth := 0
		for item: String in o.wants:
			if not DataRegistry.has_def("fish", item):
				errs.append("encomenda %s pede %s, que não é peixe" % [o.id, item])
			worth += int(o.wants[item]) * int(DataRegistry.get_def("fish", item).get("price", 0))
		if int(o.coins) <= worth:
			errs.append("encomenda %s paga menos que o balcão" % o.id)
	for p in DataRegistry.list_defs("places"):
		for d: Dictionary in goods(p.id):
			if not d.has("catalyst") and int(d.get("price", 0)) >= int(d.buy):
				errs.append("%s vende %s pelo preço de compra" % [p.id, d.id])
	return errs
