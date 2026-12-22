extends GameModule
## Módulo 05 — Alquimia e inventário.
## O host guarda os itens, as cinco poções e os efeitos ativos de cada
## jogador. O combate lê mods() e perde o escudo por absorb().

const SLOTS := 5
## Vaga do efeito da comida, que não conta como elixir.
const FOOD_SLOT := SLOTS
## Vaga do elixir comprado pronto. Conta no limite de elixires ativos.
const READY_SLOT := SLOTS + 1
## Categorias de data/ que cabem na bolsa. Os ids não se repetem entre elas.
const ITEM_KINDS := ["ingredients", "fish", "foods", "tools", "materials"]
const NAME_MAX := 18
const GATHER_RANGE := 26.0
const FLASKS := ["redondo", "alto", "quadrado"]
const COLORS := ["e2583e", "3f8fd6", "58ad4a", "8a5bb8", "f0c341", "6fc7bd", "ee7fae", "a9744a"]
## Modificadores que não crescem com a potência.
const FLAT_MODS := ["infuse", "slow_s"]
## Poções de partida: nome, frasco, cor, essência, catalisador.
const STARTERS := [
	["Brasa na Goela", "redondo", 0, "raiz_carmim", "brasa"],
	["Água de Moringa", "quadrado", 1, "concha_azul", "ambar"],
	["Pé de Vento", "alto", 5, "sal_de_vento", "sereno"],
	["Casca de Siri", "quadrado", 7, "cogumelo_ambar", "ambar"],
	["Gambiarra", "redondo", 4, "semente_faisca", "brasa"],
]

var rng := RandomNumberGenerator.new()

var _cooldowns: Dictionary = {}  # player_id -> segundos restantes por poção
var _gathered: Dictionary = {}   # célula -> segundos até nascer de novo
var _map: VillageMap = null


func _init() -> void:
	id = "alchemy"
	agent = 5
	title = "Alquimia e inventário"
	version = "0.5.0"
	status = Status.WIP
	dependencies = ["core", "character"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("alchemy.edit", _on_edit)
	GameSession.register_handler("alchemy.brew", _on_brew)
	GameSession.register_handler("alchemy.drink", _on_drink)
	GameSession.register_handler("alchemy.gather", _on_gather)
	GameSession.register_handler("alchemy.eat", _on_eat)
	GameSession.register_handler("alchemy.favorite", _on_favorite)
	GameSession.register_handler("alchemy.expand", _on_expand)
	EventBus.player_defeated.connect(clear_effects)


# --- Inventário


## As cinco poções do jogador. Na primeira vez entrega o kit inicial.
func potions(player_id: String) -> Array:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty():
		return []
	var inventory: Dictionary = sheet.inventory
	if inventory.shortcuts.is_empty():
		for s: Array in STARTERS:
			inventory.shortcuts.append({"name": s[0], "flask": s[1], "color": s[2], "primary": s[3],
				"secondary": "", "catalyst": s[4], "doses": int(_rules().doses)})
		for ingredient in DataRegistry.list_ids("ingredients"):
			add_item(player_id, ingredient, int(_rules().start_items))
	return inventory.shortcuts


## Categoria do item, ou "" se ele não existe.
static func item_kind(def_id: String) -> String:
	for kind: String in ITEM_KINDS:
		if DataRegistry.has_def(kind, def_id):
			return kind
	return ""


static func item_def(def_id: String) -> Dictionary:
	return DataRegistry.get_def(item_kind(def_id), def_id)


static func item_icon(def_id: String) -> Texture2D:
	var path := "ingredients/" + def_id
	match item_kind(def_id):
		"fish":
			path = "vila/pesca/" + def_id
		"foods":
			path = "foods/" + def_id
		"materials":
			path = "materials/" + def_id
		"tools":
			path = item_def(def_id).icon
	return load("res://assets/%s.png" % path)


func count(player_id: String, def_id: String) -> int:
	for item: Dictionary in _items(player_id):
		if item.def_id == def_id:
			return int(item.qty)
	return 0


## Quanto deste item cabe na bolsa do jogador.
func stack_limit(player_id: String, def_id: String) -> int:
	var own := int(item_def(def_id).get("max", 0))
	if own > 0:
		return own
	var level := bag_level(player_id)
	return int(_rules().max_stack if level == 0 else _rules().bag_steps[level - 1].stack)


## Ampliações da bolsa já compradas. Fichas antigas valem zero.
func bag_level(player_id: String) -> int:
	return clampi(int(_character().sheet(player_id).get("inventory", {}).get("bag", 0)), 0, _rules().bag_steps.size())


## A próxima ampliação, {stack, coins}, ou {} se a bolsa já está no máximo.
func next_bag(player_id: String) -> Dictionary:
	var level := bag_level(player_id)
	return _rules().bag_steps[level] if level < _rules().bag_steps.size() else {}


## `level` é a ampliação que o jogador viu: dois toques não compram duas.
func _on_expand(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not "bolsa" in DataRegistry.get_def("places", _world().near_place(pid)).get("services", []):
		return Intent.fail("too_far")
	var step := next_bag(pid)
	var seen: Variant = intent.payload.get("level")
	if step.is_empty() or typeof(seen) not in [TYPE_INT, TYPE_FLOAT] or int(seen) != bag_level(pid):
		return Intent.fail("old_offer")
	if not _character().spend_coins(pid, int(step.coins)):
		return Intent.fail("not_enough_coins")
	_character().sheet(pid).inventory["bag"] = bag_level(pid) + 1
	EventBus.inventory_changed.emit(pid)
	return Intent.ok({"player_id": pid, "stack": int(step.stack), "coins": int(step.coins)})


## Só o host chama. Retorna quanto coube na pilha.
func add_item(player_id: String, def_id: String, amount: int) -> int:
	if amount <= 0 or item_kind(def_id) == "":
		return 0
	var limit := stack_limit(player_id, def_id)
	for item: Dictionary in _items(player_id):
		if item.def_id == def_id:
			var added := clampi(limit - int(item.qty), 0, amount)
			item.qty = int(item.qty) + added
			EventBus.inventory_changed.emit(player_id)
			return added
	_items(player_id).append({"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": def_id, "qty": mini(amount, limit)})
	EventBus.inventory_changed.emit(player_id)
	return mini(amount, limit)


func _items(player_id: String) -> Array:
	return _character().sheet(player_id).get("inventory", {}).get("items", [])


## Gasta ingredientes de uma vez. Falha sem mexer em nada se faltar.
func spend(player_id: String, def_id: String, amount: int) -> bool:
	if amount < 1 or count(player_id, def_id) < amount:
		return false
	_take(player_id, def_id, amount)
	EventBus.inventory_changed.emit(player_id)
	return true


## Custo com vários itens: {item: quantidade}.
func can_pay(player_id: String, price: Dictionary) -> bool:
	return price.keys().all(func(item: String) -> bool: return count(player_id, item) >= int(price[item]))


## Só o host chama, depois de can_pay().
func pay(player_id: String, price: Dictionary) -> void:
	for item: String in price:
		_take(player_id, item, int(price[item]))
	EventBus.inventory_changed.emit(player_id)


func _take(player_id: String, def_id: String, amount: int) -> void:
	var items := _items(player_id)
	for item: Dictionary in items:
		if item.def_id == def_id:
			item.qty = int(item.qty) - amount
			if item.qty <= 0:
				items.erase(item)
			return


# --- Receitas


## Combinação formada por dois ingredientes. "" se a segunda essência não existe.
func combo_for(primary: String, secondary: String) -> String:
	if secondary == "":
		return ""
	var pair := [DataRegistry.get_def("ingredients", primary).element, DataRegistry.get_def("ingredients", secondary).element]
	pair.sort()
	var chaos: Array = []
	for combo in DataRegistry.list_defs("combos"):
		var elements: Array = combo.elements.duplicate()
		elements.sort()
		if elements == pair:
			return combo.id
		if elements.is_empty():
			chaos.append(combo.id)
	return chaos[("%s+%s" % pair).hash() % chaos.size()]


## Quanto cada ingrediente custa para preparar: {ingrediente: quantidade}.
func cost(primary: String, secondary: String) -> Dictionary:
	var total := int(_rules().brew_cost)
	return {primary: total} if secondary == "" else {primary: total - 1, secondary: 1}


## Tudo que a poção faz nas mãos deste jogador.
func recipe_info(player_id: String, potion: Dictionary) -> Dictionary:
	var rules := _rules()
	var base := DataRegistry.get_def("ingredients", potion.primary)
	var catalyst := DataRegistry.get_def("catalysts", potion.catalyst)
	var combo_id := combo_for(potion.primary, potion.secondary)
	var combo := DataRegistry.get_def("combos", combo_id)
	var identity: Dictionary = _character().sheet(player_id).get("identity", {})
	var affinity: bool = identity.get("affinity", "") == base.element
	var bonus := int(identity.get("bonus", {}).get("affinity_pct", 0)) + (int(rules.element_affinity_pct) if affinity else 0)
	var power := float(catalyst.power) * (100 + bonus) / 100.0
	if combo_id == "":
		power *= float(rules.pure_mult)
	var stats: Dictionary = _character().stats(player_id)
	power *= stats.elixir_power
	var total := {}
	for source: Dictionary in [base.mods, combo.get("mods", {})]:
		for key: String in source:
			var value := float(source[key])
			total[key] = float(total.get(key, 0.0)) + (value if key in FLAT_MODS else value * power)
	var healing: float = 1.0 + _character().trait_of(player_id, "heal_given_pct") / 100.0
	if total.has("regen_pct"):
		total.regen_pct *= healing
	var rarity := "comum"
	if combo_id != "":
		rarity = "incomum" if combo.elements.is_empty() else ("epica" if affinity else "rara")
	return {
		"element": base.element, "combo": combo_id, "power": power, "rarity": rarity, "mods": total,
		"burst": combo.get("burst", {}), "heal_pct": float(combo.get("heal_pct", 0)) * power * healing,
		"visual": combo.get("visual", ""),
		"duration": float(rules.duration_s) * float(catalyst.duration) * stats.elixir_duration,
		"cooldown": float(rules.cooldown_s) * float(catalyst.cooldown),
	}


func grimoire(player_id: String) -> Dictionary:
	var book: Dictionary = _character().sheet(player_id).get("grimoire", {})
	for key in ["recipes", "history", "favorites"]:
		if not book.has(key):
			book[key] = []
	return book


func knows(player_id: String, combo_id: String) -> bool:
	return combo_id == "" or combo_id in grimoire(player_id).recipes


# --- Efeitos ativos


func effects(player_id: String) -> Array:
	return _character().sheet(player_id).get("active_effects", [])


## Soma dos modificadores ativos.
func mods(player_id: String) -> Dictionary:
	var total := {}
	for effect: Dictionary in effects(player_id):
		for key: String in effect.mods:
			total[key] = float(total.get(key, 0.0)) + float(effect.mods[key])
	return total


## Elemento que o elixir mais recente dá à arma, ou "".
func infusion(player_id: String) -> String:
	var element := ""
	for effect: Dictionary in effects(player_id):
		if float(effect.mods.get("infuse", 0)) > 0.0:
			element = effect.element
	return element


func has_visual(player_id: String, visual: String) -> bool:
	return effects(player_id).any(func(e: Dictionary) -> bool: return e.visual == visual)


## O escudo recebe o dano primeiro. Retorna o que passou.
func absorb(player_id: String, amount: float) -> float:
	for effect: Dictionary in effects(player_id):
		var blocked := minf(float(effect.shield), amount)
		effect.shield = float(effect.shield) - blocked
		amount -= blocked
	return amount


func clear_effects(player_id: String) -> void:
	for effect: Dictionary in effects(player_id).duplicate():
		_end_effect(player_id, effect)


func _end_effect(player_id: String, effect: Dictionary) -> void:
	effects(player_id).erase(effect)
	_apply_speed(player_id)
	EventBus.effect_expired.emit(player_id, effect.id)


## Os bônus temporários somam com o do personagem, em vez de multiplicar.
func _apply_speed(player_id: String) -> void:
	_world().set_boost(player_id, 1.0 + _combat().speed_pct(player_id) / 100.0 / _character().stats(player_id).speed)


func cooldown_left(player_id: String, slot: int) -> float:
	return _cooldowns[player_id][slot] if _cooldowns.has(player_id) else 0.0


func net_state() -> Dictionary:
	return {"cooldowns": _cooldowns, "gathered": _gathered}


func net_apply(state: Dictionary) -> void:
	_cooldowns = state.cooldowns
	_gathered = state.gathered


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	if _world().map != _map:
		_map = _world().map
		_gathered.clear()
	if _map == null:
		return
	var dt := maxf(delta, 0.0)
	for cell: Vector2i in _gathered.keys():
		_gathered[cell] -= dt
		if _gathered[cell] <= 0.0:
			_gathered.erase(cell)
	for pid: String in _world().player_ids():
		if _cooldowns.has(pid):
			for i: int in _cooldowns[pid].size():
				_cooldowns[pid][i] = maxf(0.0, _cooldowns[pid][i] - dt)
		for effect: Dictionary in effects(pid).duplicate():
			effect.left = float(effect.left) - dt
			if effect.left <= 0.0:
				_end_effect(pid, effect)
		_apply_speed(pid)


# --- Coleta


func is_grown(cell: Vector2i) -> bool:
	return not _gathered.has(cell)


## Recurso pronto ao alcance do jogador: {cell, item}. Vazio se não houver.
func near_resource(player_id: String) -> Dictionary:
	var actor: Dictionary = _world().actor(player_id)
	if actor.is_empty() or _world().map == null:
		return {}
	var best := {}
	var best_distance := GATHER_RANGE
	for cell: Vector2i in _world().map.resources:
		var distance: float = actor.position.distance_to(VillageMap.center_of(cell))
		if distance <= best_distance and is_grown(cell):
			best = {"cell": cell, "item": _world().map.resources[cell]}
			best_distance = distance
	return best


## Ingrediente deixado por uma criatura, conforme o elemento dela. "" se nada caiu.
func drop_from(player_id: String, element: String) -> String:
	if rng.randf() * 100.0 >= float(_rules().drop_chance_pct) + _character().stats(player_id).luck_pct \
			+ _character().trait_of(player_id, "drop_pct"):
		return ""
	potions(player_id)  # garante o kit inicial antes do primeiro item
	for ingredient in DataRegistry.list_defs("ingredients"):
		if ingredient.element == element and add_item(player_id, ingredient.id, 1) > 0:
			return ingredient.id
	return ""


# --- Intenções


func _slot_of(intent: Dictionary) -> int:
	var raw: Variant = intent.payload.get("slot")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) < 0 or int(raw) >= potions(intent.player_id).size():
		return -1
	return int(raw)


## Muda só a aparência: nome, frasco e cor. Não gasta nada.
func _on_edit(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var slot := _slot_of(intent)
	if slot < 0:
		return Intent.fail("bad_slot")
	var potion: Dictionary = potions(intent.player_id)[slot]
	var p: Dictionary = intent.payload
	var color: Variant = p.get("color", potion.color)
	if typeof(color) not in [TYPE_INT, TYPE_FLOAT] or int(color) < 0 or int(color) >= COLORS.size():
		return Intent.fail("bad_color")
	var flask := str(p.get("flask", potion.flask))
	if flask not in FLASKS:
		return Intent.fail("bad_flask")
	var name := clean_name(str(p.get("name", potion.name)))
	if name == "":
		return Intent.fail("bad_name")
	potion.name = name
	potion.flask = flask
	potion.color = int(color)
	return Intent.ok({"player_id": intent.player_id, "slot": slot, "potion": potion.duplicate(true)})


static func clean_name(raw: String) -> String:
	var name := ""
	for i in raw.length():
		if raw.unicode_at(i) >= 32:
			name += raw[i]
	return name.strip_edges().left(NAME_MAX).strip_edges()


## Prepara a poção: gasta ingredientes, troca a receita e enche o frasco.
func _on_brew(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var slot := _slot_of(intent)
	if slot < 0:
		return Intent.fail("bad_slot")
	var potion: Dictionary = potions(pid)[slot]
	var primary := str(intent.payload.get("primary", potion.primary))
	var secondary := str(intent.payload.get("secondary", potion.secondary))
	var catalyst := str(intent.payload.get("catalyst", potion.catalyst))
	if not DataRegistry.has_def("ingredients", primary) or not DataRegistry.has_def("catalysts", catalyst) \
			or (secondary != "" and not DataRegistry.has_def("ingredients", secondary)):
		return Intent.fail("unknown_ingredient")
	if primary == secondary:
		return Intent.fail("same_ingredient")
	if primary == potion.primary and secondary == potion.secondary and catalyst == potion.catalyst \
			and int(potion.doses) >= int(_rules().doses):
		return Intent.fail("already_full")
	var price := cost(primary, secondary)
	for ingredient: String in price:
		if count(pid, ingredient) < price[ingredient]:
			return Intent.fail("not_enough_ingredients")
	for ingredient: String in price:
		_take(pid, ingredient, price[ingredient])
	potion.primary = primary
	potion.secondary = secondary
	potion.catalyst = catalyst
	potion.doses = int(_rules().doses)
	var combo := combo_for(primary, secondary)
	var discovered := not knows(pid, combo)
	var book := grimoire(pid)
	if discovered:
		book.recipes.append(combo)
	book.history.append([primary, secondary, combo])
	while book.history.size() > int(_rules().history_size):
		book.history.pop_front()
	EventBus.inventory_changed.emit(pid)
	return Intent.ok({"player_id": pid, "slot": slot, "potion": potion.duplicate(true), "combo": combo, "discovered": discovered})


func _on_drink(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if _world().actor(pid).frozen:
		return Intent.fail("down")
	var slot := _slot_of(intent)
	if slot < 0:
		return Intent.fail("bad_slot")
	var potion: Dictionary = potions(pid)[slot]
	if cooldown_left(pid, slot) > 0.0:
		return Intent.fail("cooldown")
	if int(potion.doses) <= 0:
		return Intent.fail("empty")
	var running: Array = effects(pid).filter(func(e: Dictionary) -> bool: return int(e.slot) == slot)
	var elixirs: Array = effects(pid).filter(func(e: Dictionary) -> bool: return int(e.slot) != FOOD_SLOT)
	if running.is_empty() and elixirs.size() >= int(_rules().max_active):
		return Intent.fail("too_many_effects")
	for old: Dictionary in running:
		_end_effect(pid, old)
	var info := recipe_info(pid, potion)
	potion.doses = int(potion.doses) - 1
	_rest(pid, slot, info.cooldown)
	var shield: float = _combat().max_hp(pid) * float(info.mods.get("shield_pct", 0.0)) / 100.0
	var effect := {"id": info.combo if info.combo != "" else info.element, "slot": slot, "name": potion.name,
		"element": info.element, "mods": info.mods, "visual": info.visual, "shield": shield, "left": info.duration}
	effects(pid).append(effect)
	_apply_speed(pid)
	_combat().potion_impact(pid, info)
	EventBus.effect_started.emit(pid, effect.id, info.duration)
	EventBus.inventory_changed.emit(pid)
	return Intent.ok({"player_id": pid, "slot": slot, "effect": effect.duplicate(true)})


func _rest(player_id: String, slot: int, time: float) -> void:
	if not _cooldowns.has(player_id):
		var fresh: Array[float] = []
		fresh.resize(READY_SLOT + 1)
		fresh.fill(0.0)
		_cooldowns[player_id] = fresh
	_cooldowns[player_id][slot] = time


## Por que o elixir pronto não pode ser tomado agora, ou "".
func ready_error(player_id: String) -> String:
	if cooldown_left(player_id, READY_SLOT) > 0.0:
		return "cooldown"
	var others: Array = effects(player_id).filter(func(e: Dictionary) -> bool: return int(e.slot) not in [FOOD_SLOT, READY_SLOT])
	return "too_many_effects" if others.size() >= int(_rules().max_active) else ""


## Comida: cura na hora e dá um efeito leve e demorado. A nova troca a anterior.
## Elixir comprado pronto: mesmo pedido, mas ocupa vaga de elixir e tem descanso.
func _on_eat(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if _world().actor(pid).frozen:
		return Intent.fail("down")
	var food := DataRegistry.get_def("foods", str(intent.payload.get("food", "")))
	if food.is_empty():
		return Intent.fail("unknown_food")
	var elixir: bool = food.get("elixir", false)
	var err := ready_error(pid) if elixir else ""
	if err != "":
		return Intent.fail(err)
	if not spend(pid, food.id, 1):
		return Intent.fail("not_enough_items")
	var slot := READY_SLOT if elixir else FOOD_SLOT
	for old: Dictionary in effects(pid).duplicate():
		if int(old.slot) == slot:
			_end_effect(pid, old)
	var element := ""
	if food.mods.has("infuse"):
		element = str(_character().sheet(pid).identity.get("affinity", ""))
	if elixir:
		_rest(pid, slot, float(_rules().cooldown_s))
	effects(pid).append({"id": food.id, "slot": slot, "name": food.name, "element": element, "mods": food.mods.duplicate(),
		"visual": "", "shield": _combat().max_hp(pid) * float(food.mods.get("shield_pct", 0.0)) / 100.0, "left": float(food.duration_s)})
	_apply_speed(pid)
	if not _combat().player(pid).is_empty():
		_combat().heal(pid, _combat().max_hp(pid) * float(food.heal_pct) / 100.0)
	EventBus.effect_started.emit(pid, food.id, float(food.duration_s))
	return Intent.ok({"player_id": pid, "food": food.id})


func _on_gather(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if _world().actor(pid).get("frozen", false):
		return Intent.fail("down")
	var found := near_resource(pid)
	if found.is_empty():
		return Intent.fail("too_far")
	potions(pid)
	var added := add_item(pid, found.item, int(_rules().gather_amount))
	if added == 0:
		return Intent.fail("full")
	_gathered[found.cell] = float(_rules().regrow_s)
	return Intent.ok({"player_id": pid, "item": found.item, "amount": added})


func _on_favorite(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var combo := str(intent.payload.get("combo", ""))
	var book := grimoire(intent.player_id)
	if combo == "" or combo not in book.recipes:
		return Intent.fail("unknown_recipe")
	if combo in book.favorites:
		book.favorites.erase(combo)
	else:
		book.favorites.append(combo)
	return Intent.ok({"player_id": intent.player_id, "favorites": book.favorites.duplicate()})


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "alquimia")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var ids := {}
	for kind: String in ITEM_KINDS:
		for item_id in DataRegistry.list_ids(kind):
			if ids.has(item_id):
				errs.append("item %s repetido em %s e %s" % [item_id, ids[item_id], kind])
			ids[item_id] = kind
			if kind != "ingredients" and item_icon(item_id) == null:
				errs.append("item %s sem ícone" % item_id)
	for i in DataRegistry.list_defs("ingredients"):
		if not DataRegistry.has_def("elements", i.element):
			errs.append("ingrediente %s com elemento inexistente" % i.id)
		if not ResourceLoader.exists("res://assets/ingredients/%s.png" % i.id):
			errs.append("ingrediente %s sem sprite" % i.id)
	for c in DataRegistry.list_defs("combos"):
		if c.elements.size() not in [0, 2]:
			errs.append("combinação %s precisa de dois elementos" % c.id)
		for element: String in c.elements:
			if not DataRegistry.has_def("elements", element):
				errs.append("combinação %s com elemento inexistente" % c.id)
	for s: Array in STARTERS:
		if not DataRegistry.has_def("ingredients", s[3]) or not DataRegistry.has_def("catalysts", s[4]) or s[1] not in FLASKS:
			errs.append("poção inicial inválida: %s" % s[0])
	for flask: String in FLASKS:
		if not ResourceLoader.exists("res://assets/potions/frascos/%s_vidro.png" % flask):
			errs.append("frasco %s sem sprite" % flask)
	return errs
