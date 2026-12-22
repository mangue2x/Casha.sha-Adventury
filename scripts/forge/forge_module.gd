extends GameModule
## Módulo 05 — Ferraria: armas do jogador, fabricação, aprimoramento, desmonte e
## venda.
## As armas ficam em equipment.owned, {id da arma: nível de aprimoramento}. As de
## nível 1 já vêm com o personagem; as outras se fabricam com materiais, que caem
## das criaturas e dos baús. Os números ficam em balance.json, em "ferraria".

const DOOR_KIND := "ferraria"

var rng := RandomNumberGenerator.new()


func _init() -> void:
	id = "forge"
	agent = 5
	title = "Ferraria"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy", "combat"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("forge.craft", _on_craft)
	GameSession.register_handler("forge.upgrade", _on_upgrade)
	GameSession.register_handler("forge.dismantle", _on_dismantle)
	GameSession.register_handler("forge.sell", _on_sell)
	EventBus.entity_defeated.connect(_on_entity_defeated)
	EventBus.intent_applied.connect(_on_intent_applied)


# --- Armas do jogador


## Armas do jogador. Fichas de antes da ferraria ficam com tudo que o nível delas
## já liberava; personagens novos começam com as de nível 1.
func owned(player_id: String) -> Dictionary:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty():
		return {}
	var equipment: Dictionary = sheet.equipment
	if not equipment.has("owned"):
		equipment["owned"] = {}
		var level := int(sheet.get("progression", {}).get("level", 1))
		for w in DataRegistry.list_defs("weapons"):
			if int(w.min_level) <= level or w.id in equipment.get("weapons", []):
				equipment.owned[w.id] = 0
	return equipment.owned


func owns(player_id: String, weapon_id: String) -> bool:
	return owned(player_id).has(weapon_id)


## Aprimoramentos da arma, de 0 a max_level.
func level(player_id: String, weapon_id: String) -> int:
	return int(owned(player_id).get(weapon_id, 0))


## Multiplicador de dano do aprimoramento.
func damage_mult(player_id: String, weapon_id: String) -> float:
	return 1.0 + level(player_id, weapon_id) * float(_rules().damage_pct) / 100.0


## A arma como ela bate nas mãos deste jogador, com nome e dano do aprimoramento.
func improved(player_id: String, w: Dictionary) -> Dictionary:
	var plus := level(player_id, w.id)
	if plus == 0:
		return w
	return w.merged({"damage": float(w.damage) * damage_mult(player_id, w.id), "name": "%s +%d" % [w.name, plus]}, true)


# --- Preços


## {materiais: {item: quantidade}, coins, level}: o que custa fabricar.
func craft_cost(weapon_id: String) -> Dictionary:
	var w := DataRegistry.get_def("weapons", weapon_id)
	var tier := int(w.min_level)
	var items := {"sucata": 2 + tier * 2, _body_of(w): 1 + tier}
	if tier >= int(_rules().rune_from):
		items["fragmento_runico"] = tier - int(_rules().rune_from) + 1
	return {"items": items, "coins": tier * int(_rules().craft_coins), "level": tier}


## O mesmo para o próximo aprimoramento. Vazio no nível máximo.
func upgrade_cost(player_id: String, weapon_id: String) -> Dictionary:
	var next := level(player_id, weapon_id) + 1
	if next > int(_rules().max_level):
		return {}
	var w := DataRegistry.get_def("weapons", weapon_id)
	var items := {"sucata": next * 2, _body_of(w): next}
	if next >= int(_rules().rune_from):
		items["fragmento_runico"] = next - int(_rules().rune_from) + 1
	return {"items": items, "coins": next * int(_rules().upgrade_coins), "level": int(w.min_level) + (next - 1) * 2}


## Metade do material da arma e dos aprimoramentos dela, sem os fragmentos.
func salvage(player_id: String, weapon_id: String) -> Dictionary:
	var plus := level(player_id, weapon_id)
	var tier := int(DataRegistry.get_def("weapons", weapon_id).min_level)
	return {"sucata": 1 + tier + plus * (plus + 1) / 2,
		_body_of(DataRegistry.get_def("weapons", weapon_id)): maxi(1, int(tier / 2.0) + int(plus * (plus + 1) / 4.0))}


func sell_price(player_id: String, weapon_id: String) -> int:
	var tier := int(DataRegistry.get_def("weapons", weapon_id).min_level)
	return tier * int(_rules().sell_coins) + level(player_id, weapon_id) * int(_rules().upgrade_coins) / 2


## Material principal: armas de cabo pedem madeira; as outras, ferro.
func _body_of(w: Dictionary) -> String:
	return "madeira_de_lei" if w.category in _rules().wooden else "ferro_das_ruinas"


# --- Intenções


## "" quando o jogador está na ferraria e a arma existe; senão, o erro.
func _check(player_id: String, weapon_id: String) -> String:
	if not _character().has_character(player_id):
		return "no_character"
	if DataRegistry.get_def("places", _world().near_place(player_id)).get("kind", "") != DOOR_KIND:
		return "too_far"
	return "" if DataRegistry.has_def("weapons", weapon_id) else "unknown_weapon"


## Cobra tudo de uma vez, ou nada. Retorna "" ou o erro.
func _charge(player_id: String, price: Dictionary) -> String:
	if int(_character().sheet(player_id).progression.level) < int(price.level):
		return "level_too_low"
	if not _alchemy().can_pay(player_id, price.items):
		return "not_enough_items"
	if not _character().spend_coins(player_id, int(price.coins)):
		return "not_enough_coins"
	_alchemy().pay(player_id, price.items)
	return ""


func _on_craft(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var weapon_id := str(intent.payload.get("weapon", ""))
	var err := _check(pid, weapon_id)
	if err == "" and owns(pid, weapon_id):
		err = "already_owned"
	if err == "":
		err = _charge(pid, craft_cost(weapon_id))
	if err != "":
		return Intent.fail(err)
	owned(pid)[weapon_id] = 0
	return Intent.ok({"player_id": pid, "weapon": weapon_id})


func _on_upgrade(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var weapon_id := str(intent.payload.get("weapon", ""))
	var err := _check(pid, weapon_id)
	if err == "" and not owns(pid, weapon_id):
		err = "not_owned"
	if err == "":
		var price := upgrade_cost(pid, weapon_id)
		err = "max_level" if price.is_empty() else _charge(pid, price)
	if err != "":
		return Intent.fail(err)
	owned(pid)[weapon_id] = level(pid, weapon_id) + 1
	return Intent.ok({"player_id": pid, "weapon": weapon_id, "level": level(pid, weapon_id)})


## Arma que pode sair da coleção: é do jogador e não está em uso.
func _check_spare(player_id: String, weapon_id: String) -> String:
	var err := _check(player_id, weapon_id)
	if err == "" and not owns(player_id, weapon_id):
		err = "not_owned"
	if err == "" and weapon_id in _combat().loadout(player_id).weapons:
		err = "in_use"
	return err


func _on_dismantle(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var weapon_id := str(intent.payload.get("weapon", ""))
	var err := _check_spare(pid, weapon_id)
	if err != "":
		return Intent.fail(err)
	var items := salvage(pid, weapon_id)
	owned(pid).erase(weapon_id)
	for item: String in items:
		_alchemy().add_item(pid, item, items[item])
	return Intent.ok({"player_id": pid, "weapon": weapon_id, "items": items})


func _on_sell(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var weapon_id := str(intent.payload.get("weapon", ""))
	var err := _check_spare(pid, weapon_id)
	if err != "":
		return Intent.fail(err)
	var earned := sell_price(pid, weapon_id)
	owned(pid).erase(weapon_id)
	_character().add_coins(pid, earned)
	return Intent.ok({"player_id": pid, "weapon": weapon_id, "coins": earned})


# --- Materiais


## Quem ajudou a vencer a criatura pode achar material nela.
func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = _combat().enemies.get(target_id, {})
	if not GameSession.is_authority() or enemy.is_empty() or _world().map == null or int(enemy.def.xp) <= 0:
		return
	for pid: String in enemy.hitters:
		if not _character().has_character(pid):
			continue
		for m in DataRegistry.list_defs("materials"):
			if _world().map.area in m.areas and int(enemy.def.xp) >= int(m.min_xp) and rng.randf() * 100.0 < float(m.chance_pct):
				_give(pid, m.id, 1, enemy.pos)


## O baú é do grupo: todos levam o material dele.
func _on_intent_applied(intent: Dictionary, result: Dictionary) -> void:
	if intent.type != "combat.use" or not GameSession.is_authority() or result.get("changes", {}).get("kind", "") != "bau":
		return
	for m in DataRegistry.list_defs("materials"):
		if int(m.chest) > 0 and rng.randf() * 100.0 < float(m.chest_pct):
			for pid: String in _world().player_ids():
				_give(pid, m.id, int(m.chest), _world().actor(pid).position)


func _give(player_id: String, item: String, amount: int, at: Vector2) -> void:
	_alchemy().potions(player_id)  # garante o kit inicial antes do primeiro item
	if _alchemy().add_item(player_id, item, amount) > 0:
		_combat().events.append({"type": "loot", "pos": at + Vector2(0, -10), "player": player_id, "item": item, "amount": amount,
			"crit": false, "element": ""})


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "ferraria")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for w in DataRegistry.list_defs("weapons"):
		var price := craft_cost(w.id)
		for item: String in price.items:
			if not DataRegistry.has_def("materials", item):
				errs.append("%s pede material inexistente: %s" % [w.id, item])
	for category: String in _rules().wooden:
		if not DataRegistry.get_def("balance", "maestria").names.has(category):
			errs.append("ferraria: categoria inexistente %s" % category)
	return errs
