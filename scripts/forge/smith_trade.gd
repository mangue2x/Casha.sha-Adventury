class_name SmithTrade
extends RefCounted
## Módulo 11 — o que acontece com uma arma depois de pronta: desgaste, reparo,
## venda, desmontagem e baú. Só o host aplica. Preços e proporções ficam em
## data/balance.json (ferraria) e data/forge_rarities.json.

## Lugar da vila com acesso ao baú. O salão também tem um.
const CHEST_PLACE := "armazem"
## Origens que não rendem nada na venda nem na desmontagem: vieram de graça.
const FREE_ORIGINS := ["inicial", "herdada"]

var _forge: GameModule


func _init(forge: GameModule) -> void:
	_forge = forge


func setup() -> void:
	GameSession.register_handler("forge.repair", _on_repair)
	GameSession.register_handler("forge.boost", _on_boost)
	GameSession.register_handler("forge.sell", _on_sell)
	GameSession.register_handler("forge.dismantle", _on_dismantle)
	GameSession.register_handler("forge.store", _on_store)


static func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "ferraria")


# --- Durabilidade: só as armas fundidas se gastam


static func is_broken(w: Dictionary) -> bool:
	return w.get("fused", false) and float(w.durability) <= 0.0


static func is_low(w: Dictionary) -> bool:
	return w.get("fused", false) and float(w.durability) <= float(w.max_durability) * float(_rules().low_pct) / 100.0


## "Inteira", "Usada", "Gasta" ou "Quebrada". Vazio nas armas que não se gastam.
static func condition(w: Dictionary) -> String:
	if not w.get("fused", false):
		return ""
	if is_broken(w):
		return "Quebrada"
	if is_low(w):
		return "Gasta"
	return "Usada" if float(w.durability) < float(w.max_durability) else "Inteira"


## Pontos que um ataque gasta. Armas rápidas gastam menos por golpe, para não
## quebrarem muito antes das lentas.
static func wear_of(w: Dictionary) -> float:
	var interval := float(DataRegistry.get_def("weapons", w.def_id).interval)
	return float(_rules().wear) * minf(1.0, interval / float(_rules().wear_pace_s))


## Gasto de um ataque. Retorna o aviso, quando a arma muda de estado.
static func wear(w: Dictionary) -> String:
	if not w.get("fused", false) or is_broken(w):
		return ""
	var before := condition(w)
	w.durability = maxf(0.0, float(w.durability) - wear_of(w))
	var now := condition(w)
	if now == before or now == "Usada":
		return ""
	return "Arma quebrada!" if now == "Quebrada" else "Arma quase quebrando!"


## Moedas para deixar a arma inteira; 0 se não há o que consertar.
static func repair_cost(w: Dictionary) -> int:
	if not w.get("fused", false):
		return 0
	var missing := float(w.max_durability) - float(w.durability)
	return ceili(missing * float(DataRegistry.get_def("forge_rarities", w.rarity).repair))


# --- Reforço: moedas e metal por mais dano, em qualquer arma menos as permanentes


## Um passo por nível: {coins, materials}.
static func boosts() -> Array:
	return _rules().boosts


static func plus_of(w: Dictionary) -> int:
	return clampi(int(w.get("plus", 0)), 0, boosts().size())


static func can_boost(w: Dictionary) -> bool:
	return not DataRegistry.get_def("weapons", w.def_id).get("permanent", false)


## O próximo passo, ou {} no máximo.
static func next_boost(w: Dictionary) -> Dictionary:
	return {} if plus_of(w) >= boosts().size() else boosts()[plus_of(w)]


static func boost_pct(plus: int) -> int:
	return plus * int(_rules().boost_pct)


static func boost_mult(w: Dictionary) -> float:
	return 1.0 + boost_pct(plus_of(w)) / 100.0


## " +2" no nome da arma reforçada.
static func mark(w: Dictionary) -> String:
	return " +%d" % plus_of(w) if plus_of(w) > 0 else ""


## `plus` é o reforço que o jogador viu: dois toques não compram dois.
func _on_boost(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var w := exact(_forge.weapons(pid), intent.payload.get("weapon"))
	if w.is_empty():
		return Intent.fail("not_owned")
	if not can_boost(w):
		return Intent.fail("permanent")
	if _forge.fusion.pending(pid).get("weapon", "") == w.instance_id:
		return Intent.fail("in_forge")
	var step := next_boost(w)
	if step.is_empty():
		return Intent.fail("max_boost")
	var seen: Variant = intent.payload.get("plus")
	if typeof(seen) not in [TYPE_INT, TYPE_FLOAT] or int(seen) != plus_of(w):
		return Intent.fail("old_offer")
	err = _forge._pay(pid, step.materials, int(step.coins))
	if err != "":
		return Intent.fail(err)
	w["plus"] = plus_of(w) + 1
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "weapon": w.duplicate(true), "coins": int(step.coins)})


# --- Valor


static func recipe_of(def_id: String) -> Dictionary:
	return DataRegistry.get_def("recipes", "receita_" + def_id)


## Moedas que a ferraria paga. As fundidas têm preço fixo por raridade; as
## outras, uma parte do preço de compra ou do custo de fabricar.
static func sell_price(w: Dictionary) -> int:
	if w.get("fused", false):
		return int(DataRegistry.get_def("forge_rarities", w.rarity).sell)
	if w.origin in FREE_ORIGINS:
		return 0
	var price := int(DataRegistry.get_def("weapons", w.def_id).price)
	if price < 1:
		price = int(recipe_of(w.def_id).get("coins", 0))
	return int(price * float(_rules().weapon_sell_pct) / 100.0)


## O que a desmontagem devolve: {materials, xp}. Essências e material de chefe
## da fusão não voltam.
static func scrap(w: Dictionary) -> Dictionary:
	var source := {}
	if w.get("fused", false):
		source = DataRegistry.get_def("forge_rarities", w.rarity)
	elif w.origin not in FREE_ORIGINS:
		source = recipe_of(w.def_id)
	var materials := {}
	for item: String in source.get("materials", {}):
		var amount := roundi(float(source.materials[item]) * float(_rules().dismantle_pct) / 100.0)
		if amount > 0:
			materials[item] = amount
	return {"materials": materials, "xp": int(float(source.get("xp", 0)) * float(_rules().dismantle_xp_pct) / 100.0)}


# --- Pedidos


## Por que o jogador não pode se desfazer desta arma, ou "". Vale para vender,
## desmontar, guardar e trocar. Só a da mão fica presa: a do outro espaço pode sair.
func release_error(player_id: String, w: Dictionary) -> String:
	if w.is_empty():
		return "not_owned"
	if DataRegistry.get_def("weapons", w.def_id).get("permanent", false):
		return "permanent"
	if _forge.fusion.pending(player_id).get("weapon", "") == w.instance_id:
		return "in_forge"
	return "equipped" if _forge._combat().held(player_id).get("instance_id", "") == w.instance_id else ""


## A arma do pedido, só pelo instance_id: aqui o modelo não basta.
static func exact(list: Array, instance_id: Variant) -> Dictionary:
	for w: Dictionary in list:
		if typeof(instance_id) == TYPE_STRING and w.instance_id == instance_id:
			return w
	return {}


## Armas guardadas no baú.
func chest(player_id: String) -> Array:
	var sheet: Dictionary = _forge._character().sheet(player_id)
	return [] if sheet.is_empty() else sheet.inventory.get_or_add("stored", [])


## Vender e desmontar valem para as armas da bolsa e para as do baú, sem precisar
## buscar uma por uma.
func _holder(player_id: String, instance_id: Variant) -> Array:
	return chest(player_id) if not exact(chest(player_id), instance_id).is_empty() else _forge.weapons(player_id)


func _on_repair(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var w := exact(_forge.weapons(pid), intent.payload.get("weapon"))
	if w.is_empty():
		return Intent.fail("not_owned")
	var price := repair_cost(w)
	if price < 1:
		return Intent.fail("not_worn")
	if not _forge._character().spend_coins(pid, price):
		return Intent.fail("not_enough_coins")
	w.durability = w.max_durability
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "weapon": w.duplicate(true), "coins": price})


func _on_sell(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var list := _holder(pid, intent.payload.get("weapon"))
	var w := exact(list, intent.payload.get("weapon"))
	err = release_error(pid, w)
	if err != "":
		return Intent.fail(err)
	var price := sell_price(w)
	if price < 1:
		return Intent.fail("worthless")
	list.erase(w)
	_forge._character().add_coins(pid, price)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "weapon": w.instance_id, "coins": price})


func _on_dismantle(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var list := _holder(pid, intent.payload.get("weapon"))
	var w := exact(list, intent.payload.get("weapon"))
	err = release_error(pid, w)
	if err != "":
		return Intent.fail(err)
	var back := scrap(w)
	if back.materials.is_empty():
		return Intent.fail("worthless")
	for item: String in back.materials:
		if _forge._alchemy().count(pid, item) + int(back.materials[item]) > _forge._alchemy().stack_limit(pid, item):
			return Intent.fail("full")
	list.erase(w)
	for item: String in back.materials:
		_forge._alchemy().add_item(pid, item, int(back.materials[item]))
	var levels: int = _forge.grant_smith_xp(pid, int(back.xp))
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "weapon": w.instance_id, "materials": back.materials, "xp": back.xp, "levels": levels})


## Guarda no baú (`keep` verdadeiro) ou traz de volta. Quem já anda com duas armas
## troca a que tirou pela da mão, que fica no baú.
func _on_store(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _forge._character().has_character(pid):
		return Intent.fail("no_character")
	var world: GameModule = _forge._world()
	if not world.actor(pid).is_empty() and not ModuleRegistry.get_module("homes").at(pid, "bau"):
		return Intent.fail("too_far")
	var keep: bool = intent.payload.get("keep") == true
	var from: Array = _forge.weapons(pid) if keep else chest(pid)
	var to: Array = chest(pid) if keep else _forge.weapons(pid)
	var w := exact(from, intent.payload.get("weapon"))
	var err := "not_owned" if w.is_empty() else (release_error(pid, w) if keep else "")
	if err != "":
		return Intent.fail(err)
	if keep and to.size() >= int(_rules().max_stored):
		return Intent.fail("no_room")
	err = "" if keep or _forge.has_room(pid) else _forge.swap_error(pid, w)
	if err != "":
		return Intent.fail(err)
	from.erase(w)
	var stored := {}
	if keep:
		to.append(w)
	else:
		stored = _forge.take(pid, w)
	return Intent.ok({"player_id": pid, "weapon": w.instance_id, "keep": keep, "stored": "" if stored.is_empty() else _forge.stats(stored).name})


## Preço somado dos materiais, em `field` (price é a venda; buy, a compra).
func _worth(materials: Dictionary, field: String) -> float:
	var total := 0.0
	for item: String in materials:
		total += int(materials[item]) * float(_forge._alchemy().item_def(item)[field])
	return total


## Nenhum ciclo de comprar, fabricar, vender e desmontar pode dar lucro.
func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for m in DataRegistry.list_defs("materials"):
		if int(m.buy) > 0 and int(m.price) >= int(m.buy):
			errs.append("material %s se vende pelo preço de compra" % m.id)
		if m.has("refine"):
			var from := DataRegistry.get_def("materials", m.refine.from)
			if int(from.buy) > 0 and int(from.buy) * int(m.refine.amount) + int(m.refine.coins) <= int(m.price):
				errs.append("refinar %s dá lucro" % m.id)
	for r in DataRegistry.list_defs("recipes"):
		var w := {"def_id": r.weapon, "origin": "compra"}
		var best := maxf(sell_price(w), _worth(scrap(w).materials, "price"))
		var price := int(DataRegistry.get_def("weapons", r.weapon).price)
		if (price > 0 and best >= price) or best >= int(r.coins) + _worth(r.materials, "price"):
			errs.append("fazer ou comprar %s e se desfazer dela dá lucro" % r.weapon)
	for r in DataRegistry.list_defs("forge_rarities"):
		var w := {"fused": true, "rarity": r.id, "origin": "fusao"}
		if maxf(sell_price(w), _worth(scrap(w).materials, "price")) >= int(r.coins):
			errs.append("fundir na raridade %s e se desfazer da arma dá lucro" % r.id)
	return errs
