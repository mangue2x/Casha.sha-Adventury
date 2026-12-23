extends GameModule
## Módulo 05 — Balcões da vila: vender e cozinhar.
## Cada lugar de data/places.json diz o que compra (`buys`, categorias de item) e
## se tem fogão (`cooks`). O host confere a porta, o item e o preço.


func _init() -> void:
	id = "shops"
	agent = 5
	title = "Balcões da vila"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy"]


func setup() -> void:
	GameSession.register_handler("shops.sell", _on_sell)
	GameSession.register_handler("shops.cook", _on_cook)


func coins(player_id: String) -> int:
	return int(_character().sheet(player_id).get("progression", {}).get("coins", 0)) \
		- int(ModuleRegistry.get_module("combat").player(player_id).get("robbed", 0))


## Lugar onde o jogador está, na porta. Vazio longe das portas.
func _place_of(player_id: String) -> Dictionary:
	return DataRegistry.get_def("places", _world().near_place(player_id))


func _on_sell(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var item := str(intent.payload.get("item", ""))
	if _alchemy().item_kind(item) not in _place_of(pid).get("buys", []):
		return Intent.fail("not_bought_here")
	var raw: Variant = intent.payload.get("amount", 1)
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) < 1:
		return Intent.fail("bad_amount")
	if not _alchemy().spend(pid, item, int(raw)):
		return Intent.fail("not_enough_items")
	var earned := int(raw) * int(_alchemy().item_def(item).price)
	_character().add_coins(pid, earned)
	return Intent.ok({"player_id": pid, "item": item, "amount": int(raw), "coins": earned})


func _on_cook(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _place_of(pid).get("cooks", false):
		return Intent.fail("too_far")
	var food := DataRegistry.get_def("foods", str(intent.payload.get("food", "")))
	if food.is_empty() or food.cost.is_empty():
		return Intent.fail("unknown_food")
	if not _alchemy().can_pay(pid, food.cost):
		return Intent.fail("not_enough_items")
	if _alchemy().add_item(pid, food.id, 1) == 0:
		return Intent.fail("full")
	_alchemy().pay(pid, food.cost)
	return Intent.ok({"player_id": pid, "food": food.id})


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for f in DataRegistry.list_defs("foods"):
		for item: String in f.cost:
			if _alchemy().item_def(item).is_empty():
				errs.append("comida %s pede %s, que não existe" % [f.id, item])
	for place in DataRegistry.list_defs("places"):
		for kind: String in place.get("buys", []):
			for item in DataRegistry.list_defs(kind):
				if int(item.get("price", 0)) < 1:
					errs.append("%s compra %s, que não tem preço" % [place.id, item.id])
	return errs
