extends GameModule
## Módulo 11 — Ferraria e Fusão Alcoólica.
## Dono das armas de cada jogador. Cada arma é uma instância em
## inventory.weapons ({instance_id, def_id, origin, ...}) e os dois espaços de
## equipment.weapons guardam instance_id. A profissão fica em progression.smith.
## Tudo aqui é conferido e aplicado pelo host.

const PLACE := "ferraria"
const FISTS := "punhos"

var rng := RandomNumberGenerator.new()
var fusion := Fusion.new(self)
var trade := SmithTrade.new(self)
var deals := PlayerTrade.new(self)


func _init() -> void:
	id = "forge"
	agent = 11
	title = "Ferraria e Fusão Alcoólica"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("forge.buy", _on_buy)
	GameSession.register_handler("forge.craft", _on_craft)
	GameSession.register_handler("forge.refine", _on_refine)
	fusion.setup()
	trade.setup()
	deals.setup()
	EventBus.entity_defeated.connect(_on_entity_defeated)
	EventBus.expedition_completed.connect(_on_expedition_completed)
	EventBus.expedition_ranked.connect(_on_expedition_ranked)


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "ferraria")


# --- Armas do jogador


## Armas do jogador, na ordem em que chegaram.
func weapons(player_id: String) -> Array:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty():
		return []
	if _character().has_character(player_id):
		prepare(sheet)
	return sheet.inventory.get_or_add("weapons", [])


## Arma por instance_id. Aceita também o id do catálogo: vale a primeira que
## o jogador tiver daquele modelo.
func find(player_id: String, weapon_id: String) -> Dictionary:
	var model := {}
	for w: Dictionary in weapons(player_id):
		if w.instance_id == weapon_id:
			return w
		if model.is_empty() and w.def_id == weapon_id:
			model = w
	return model


## Garante os punhos, que são de todos para sempre, e dois espaços com armas que
## existem mesmo na bolsa. Espaço vazio ou perdido fica com os punhos.
func prepare(sheet: Dictionary) -> void:
	var owned: Array = sheet.inventory.get_or_add("weapons", [])
	var equipment: Dictionary = sheet.equipment
	var fists := ""
	for w: Dictionary in owned:
		if w.def_id == FISTS:
			fists = w.instance_id
			break
	if fists == "":
		owned.append(_new_weapon(FISTS, "inicial"))
		fists = owned[-1].instance_id
	if not equipment.has("weapons"):
		equipment["weapons"] = [fists, fists]
		equipment["active"] = 0
	_trim(sheet)
	for slot in 2:
		if not owned.any(func(w: Dictionary) -> bool: return w.instance_id == equipment.weapons[slot]):
			equipment.weapons[slot] = fists
	_arm(sheet, fists)
	if Jokenpo.owns(sheet):  # um espaço para a arma comum, o outro é da postura
		if equipment.weapons[Jokenpo.SLOT] != fists and equipment.weapons[1 - Jokenpo.SLOT] == fists:
			equipment.weapons[1 - Jokenpo.SLOT] = equipment.weapons[Jokenpo.SLOT]
		equipment.weapons[Jokenpo.SLOT] = fists


## Cada personagem anda com duas armas, fora os punhos. O que passar disso, como nas
## campanhas antigas, vai para o baú: nada se perde, mesmo com o baú cheio. Ficam a
## arma que está na forja, a da mão, a do outro espaço e depois as mais novas, as
## que a pessoa já consegue usar antes das outras.
func _trim(sheet: Dictionary) -> void:
	var owned: Array = sheet.inventory.weapons
	var limit := Jokenpo.max_weapons(sheet, int(rules().max_weapons))
	if owned.size() <= limit + 1:
		return
	var real := owned.filter(func(w: Dictionary) -> bool: return w.def_id != FISTS)
	var slots: Array = sheet.equipment.weapons
	var active := int(sheet.equipment.get("active", 0))
	var order: Array = [sheet.inventory.get("forging", {}).get("weapon", ""), slots[active], slots[1 - active]]
	for usable: bool in [true, false]:
		for i in range(real.size() - 1, -1, -1):
			if _can_use(sheet, real[i]) == usable:
				order.append(real[i].instance_id)
	var keep: Array = []
	for id: String in order:
		if keep.size() < limit and id not in keep and real.any(func(w: Dictionary) -> bool: return w.instance_id == id):
			keep.append(id)
	for w: Dictionary in real:
		if w.instance_id not in keep:
			owned.erase(w)
			sheet.inventory.get_or_add("stored", []).append(w)


## A primeira arma que o jogador já consegue usar vai sozinha para a mão, uma vez
## só: depois disso vale a escolha dele, até a de voltar aos punhos. Havendo mais
## de uma, a da classe de combate vem antes. Quem é dos punhos fica com ela no
## outro espaço.
func _arm(sheet: Dictionary, fists: String) -> void:
	var equipment: Dictionary = sheet.equipment
	if equipment.get("armed", false):
		return
	if equipment.weapons[0] != fists or equipment.weapons[1] != fists:
		equipment["armed"] = true
		return
	var progression: Dictionary = sheet.get("progression", {})
	var usable: Array = sheet.inventory.weapons.filter(func(w: Dictionary) -> bool:
		return w.def_id != FISTS and int(stats(w).min_level) <= int(progression.get("level", 1)))
	if usable.is_empty():
		return
	var domain := CombatClasses.def(str(progression.get("combat_class", "")))
	var fitting := usable.filter(func(w: Dictionary) -> bool: return CombatClasses.in_domain(domain, stats(w)))
	var slot := int(equipment.get("active", 0))
	if CombatClasses.in_domain(domain, DataRegistry.get_def("weapons", FISTS)):
		slot = 1 - slot
	equipment.weapons[slot] = (usable if fitting.is_empty() else fitting)[0].instance_id
	equipment["armed"] = true


## Parada do mapa atual, que diz quais armas podem aparecer.
func stop_here() -> String:
	return ModuleRegistry.get_module("transport").stop_of(_world().map.region_id)


## Põe na mão uma arma do modelo pedido, criando-a se faltar. Só para o campo de
## treino, que devolve a ficha inteira na saída.
func lend(player_id: String, def_id: String) -> void:
	var sheet: Dictionary = _character().sheet(player_id)
	var w := find(player_id, def_id)
	if w.is_empty():
		w = _new_weapon(def_id, "treino")
		sheet.inventory.weapons.append(w)
	sheet.equipment.weapons[int(sheet.equipment.get("active", 0))] = w.instance_id


func _new_weapon(def_id: String, origin: String) -> Dictionary:
	return {"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": def_id, "origin": origin}


## Só o host chama. Entrega uma arma nova e retorna a instância.
func add_weapon(player_id: String, def_id: String, origin: String, extra := {}) -> Dictionary:
	var w := _new_weapon(def_id, origin)
	w.merge(extra)
	take(player_id, w)
	return w


## Só o host chama. Entrega uma arma longe do chão: compra, fabricação, prêmio. Com
## as duas mãos ocupadas, ela troca com a da mão, que vai para o baú; se não der
## para trocar, quem vai para o baú é ela. Retorna a que foi guardada, ou {}.
func take(player_id: String, w: Dictionary) -> Dictionary:
	var out := {}
	if has_room(player_id):
		weapons(player_id).append(w)
		settle(player_id, w)
	else:
		out = w if swap_error(player_id, w) != "" else swap_held(player_id, w)
		trade.chest(player_id).append(out)
	Trophies.dress(player_id)
	return out


func most_weapons(player_id: String) -> int:
	return Jokenpo.max_weapons(_character().sheet(player_id), int(rules().max_weapons))


func has_room(player_id: String) -> bool:
	return weapons(player_id).size() - 1 < most_weapons(player_id)  # os punhos não ocupam lugar


## Cabe mais uma arma, com o jogador ou no baú?
func can_take(player_id: String) -> bool:
	return has_room(player_id) or trade.chest(player_id).size() < int(rules().max_stored)


## Uma arma recém-chegada ocupa um espaço vazio, isto é, com os punhos ou com a mesma
## arma do outro, de quem guardou os punhos: primeiro o
## que não está na mão. Os punhos na mão de quem é da classe deles não saem.
func settle(player_id: String, w: Dictionary) -> void:
	var sheet: Dictionary = _character().sheet(player_id)
	prepare(sheet)
	var slots: Array = sheet.equipment.weapons
	if w.instance_id in slots or not _can_use(sheet, w):
		return
	var fists: String = find(player_id, FISTS).instance_id
	var active := int(sheet.equipment.active)
	if Jokenpo.owns(sheet):
		slots[1 - Jokenpo.SLOT] = w.instance_id
		return
	if slots[1 - active] == fists or slots[0] == slots[1]:
		slots[1 - active] = w.instance_id
	elif slots[active] == fists and not CombatClasses.in_domain(
			CombatClasses.def(str(sheet.progression.get("combat_class", ""))), DataRegistry.get_def("weapons", FISTS)):
		slots[active] = w.instance_id


## Quem pega uma arma do chão quer usá-la. Se ela não ganhou um espaço, é porque os
## punhos estão na mão de quem é da classe deles: aí eles dão o lugar.
func _grip(player_id: String, w: Dictionary) -> void:
	var sheet: Dictionary = _character().sheet(player_id)
	var slots: Array = sheet.equipment.weapons
	var active := int(sheet.equipment.active)
	if w.instance_id not in slots and _can_use(sheet, w) and find(player_id, slots[active]).def_id == FISTS:
		slots[active] = w.instance_id


func _can_use(sheet: Dictionary, w: Dictionary) -> bool:
	return int(stats(w).min_level) <= int(sheet.get("progression", {}).get("level", 1))


## Por que a arma da mão não pode dar lugar a esta agora, ou "".
func swap_error(player_id: String, w: Dictionary) -> String:
	if not _can_use(_character().sheet(player_id), w):
		return "level_too_low"
	if _combat().domain.has_sword(player_id):
		return "sword_out"  # a Espada do Inferno cobre a arma de verdade
	var out := outgoing(player_id)
	return "in_forge" if fusion.pending(player_id).get("weapon", "") == out.instance_id else ""


## A arma que sai numa troca, com as duas ocupadas: a da mão. Com os punhos na mão,
## sai a que está solta na bolsa, primeiro uma que a pessoa ainda não tem nível para
## segurar; a do outro espaço fica.
func outgoing(player_id: String) -> Dictionary:
	var hand: Dictionary = _combat().held(player_id)
	if not hand.is_empty() and hand.def_id != FISTS:
		return hand
	var sheet: Dictionary = _character().sheet(player_id)
	var loose := weapons(player_id).filter(func(w: Dictionary) -> bool:
		return w.def_id != FISTS and w.instance_id not in sheet.equipment.weapons)
	for w: Dictionary in loose:
		if not _can_use(sheet, w):
			return w
	# Sem nenhuma solta (dois pares de punhos na bolsa), sai a última que chegou.
	if not loose.is_empty():
		return loose[0]
	var real := weapons(player_id).filter(func(w: Dictionary) -> bool: return w.def_id != FISTS)
	return weapons(player_id)[-1] if real.is_empty() else real[-1]


## Só o host chama, depois de swap_error(). Põe `w` no lugar da arma que sai e
## retorna a que saiu, que ainda precisa ir para algum lugar.
func swap_held(player_id: String, w: Dictionary) -> Dictionary:
	var out := outgoing(player_id)
	var owned := weapons(player_id)
	owned[owned.find(out)] = w
	var slots: Array = _character().sheet(player_id).equipment.weapons
	for slot in 2:
		if slots[slot] == out.instance_id:
			slots[slot] = w.instance_id
	settle(player_id, w)
	Trophies.dress(player_id)
	return out


## Só o host chama. Pega uma arma do chão. Com lugar, ela entra; sem lugar, troca
## com a da mão, que fica no chão só para o dono. Retorna {error} ou {left}, com o
## nome da que ficou.
func pick_up(player_id: String, feature: Dictionary) -> Dictionary:
	var loose: bool = feature.has("instance")  # uma arma que já tem dono
	var w: Dictionary = feature.instance if loose else _new_weapon(feature.weapon, "achada")
	var left := ""
	if has_room(player_id):
		take(player_id, w)
		_grip(player_id, w)
	else:
		var err := swap_error(player_id, w)
		var spot: Vector2i = _world().drop_spot(player_id)
		if err == "" and not loose and spot == _world().NOWHERE:
			err = "no_room"
		if err != "":
			return {"error": err}
		var out := swap_held(player_id, w)
		_grip(player_id, w)
		left = stats(out).name
		if loose:  # as duas só trocam de lugar
			feature.weapon = out.def_id
			feature.instance = out
			return {"left": left}
		_world().drop(player_id, spot, out)
	if loose:
		feature.used = true
	else:
		feature.taken.append(player_id)
	return {"left": left}


func is_equipped(player_id: String, instance_id: String) -> bool:
	return instance_id in _character().sheet(player_id).equipment.get("weapons", [])


## Valores de combate: o modelo do catálogo com o que é próprio desta arma.
func stats(w: Dictionary) -> Dictionary:
	var def := DataRegistry.get_def("weapons", w.def_id)
	var honor := Trophies.look_of(w)
	if not w.get("fused", false):
		var plain := {} if honor.is_empty() else {"look": honor}
		if SmithTrade.plus_of(w) > 0:
			plain.merge({"name": def.name + SmithTrade.mark(w), "damage": float(def.damage) * SmithTrade.boost_mult(w)})
		return def if plain.is_empty() else def.merged(plain, true)
	var own := {"instance_id": w.instance_id, "name": w.name + SmithTrade.mark(w), "damage": float(w.damage) * SmithTrade.boost_mult(w), "fused": true, "skills": w.skills,
		"mastery": int(w.mastery), "look": w.get("look", {}), "rank": w.rank}
	if not honor.is_empty():
		own.look = own.look.merged(honor, true)
		own.look.erase("modelo")  # o troféu é da forma do chefe
	if SmithTrade.is_broken(w):
		own.damage *= float(rules().broken_mult)
	if w.element != "":
		own["element"] = w.element
	return def.merged(own, true)


# --- Profissão


## Ofício de ferreiro: {level, xp, rarities, recipes, made}. Não depende do
## nível de aventura.
func smith(player_id: String) -> Dictionary:
	var progression: Dictionary = _character().sheet(player_id).get("progression", {})
	return progression.get_or_add("smith", {"level": 1, "xp": 0, "rarities": ["comum"], "recipes": [], "made": 0})


func smith_level(player_id: String) -> int:
	return int(smith(player_id).level)


## Experiência que falta juntar neste nível, ou 0 no nível máximo.
static func smith_goal(level: int) -> int:
	return 0 if level >= int(rules().max_level) else int(rules().xp_base) + int(rules().xp_step) * level


## Só o host chama. Retorna quantos níveis subiu.
func grant_smith_xp(player_id: String, amount: int) -> int:
	var s := smith(player_id)
	var before := int(s.level)
	s.xp = int(s.xp) + maxi(0, amount)
	while smith_goal(int(s.level)) > 0 and int(s.xp) >= smith_goal(int(s.level)):
		s.xp = int(s.xp) - smith_goal(int(s.level))
		s.level = int(s.level) + 1
	if smith_goal(int(s.level)) == 0:
		s.xp = 0
	return int(s.level) - before


## A maior raridade liberada: é sempre a que o ferreiro usa.
func best_rarity(player_id: String) -> Dictionary:
	var best := DataRegistry.get_def("forge_rarities", "comum")
	for r in DataRegistry.list_defs("forge_rarities"):
		if r.id in smith(player_id).rarities and int(r.order) > int(best.order):
			best = r
	return best


## Receita aprendida por pergaminho, por uma missão já cumprida ou pelo nível do ofício.
func knows(player_id: String, recipe: Dictionary) -> bool:
	return recipe.id in smith(player_id).recipes \
		or (recipe.source == "nivel" and smith_level(player_id) >= int(recipe.smith_level) and _sold_to(player_id, recipe.weapon)) \
		or (recipe.has("quest") and ModuleRegistry.get_module("quests").is_done(player_id, recipe.quest))


## O ofício ensina sozinho só as armas das lojas aonde o jogador já chegou.
func _sold_to(player_id: String, def_id: String) -> bool:
	return WeaponStock.shop(def_id) != "" \
		and ModuleRegistry.get_module("transport").visited(player_id, WeaponStock.origin(def_id).stop)


func learn(player_id: String, recipe_id: String) -> bool:
	if not DataRegistry.has_def("recipes", recipe_id) or recipe_id in smith(player_id).recipes:
		return false
	smith(player_id).recipes.append(recipe_id)
	return true


## Parte de ferreiro da recompensa de uma missão.
func reward(player_id: String, rewards: Dictionary) -> void:
	_character().add_coins(player_id, int(rewards.get("coins", 0)))
	grant_smith_xp(player_id, int(rewards.get("smith_xp", 0)))
	for recipe_id: String in rewards.get("recipes", []):
		learn(player_id, recipe_id)
	var rarity := str(rewards.get("rarity", ""))
	if rarity != "" and rarity not in smith(player_id).rarities:
		smith(player_id).rarities.append(rarity)


## Quem forja para o jogador: o ferreiro mais experiente do grupo. No empate,
## ele mesmo.
func master_for(player_id: String) -> String:
	var best := player_id
	for pid: String in _world().player_ids():
		if _character().has_character(pid) and smith_level(pid) > smith_level(best):
			best = pid
	return best


## Registra uma arma feita: experiência para quem forjou e metade para quem
## pediu, se for outra pessoa. Retorna os níveis que o ferreiro subiu.
func made(player_id: String, smith_id: String, weapon: Dictionary, xp: int) -> int:
	if not _character().has_character(smith_id):
		smith_id = player_id  # o amigo que forjava saiu da sala
	smith(smith_id).made = int(smith(smith_id).made) + 1
	var levels := grant_smith_xp(smith_id, xp)
	EventBus.weapon_forged.emit(smith_id, weapon)
	if smith_id != player_id:
		grant_smith_xp(player_id, int(xp / 2.0))
		EventBus.weapon_forged.emit(player_id, weapon)
	EventBus.forge_used.emit(player_id)
	return levels


# --- Balcão


## "" se o jogador está no balcão da ferraria, ou o código do erro.
func _counter_error(player_id: String) -> String:
	if not _character().has_character(player_id):
		return "no_character"
	return "" if _world().near_place(player_id) == PLACE else "too_far"


func _on_buy(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var place: String = _world().near_place(pid)
	if place != PLACE and place not in WeaponStock.shops():
		return Intent.fail("too_far")
	var def_id := str(intent.payload.get("id", ""))
	var weapon := DataRegistry.get_def("weapons", def_id)
	var price := int(weapon.get("price", DataRegistry.get_def("materials", def_id).get("buy", 0)))
	if price < 1 or place != (PLACE if weapon.is_empty() else WeaponStock.shop(def_id)):
		return Intent.fail("not_for_sale")
	if weapon.is_empty():
		if _alchemy().count(pid, def_id) >= _alchemy().stack_limit(pid, def_id):
			return Intent.fail("full")
	elif int(_character().sheet(pid).progression.level) < int(weapon.min_level):
		return Intent.fail("level_too_low")
	elif not can_take(pid):
		return Intent.fail("no_room")
	if not _character().spend_coins(pid, price):
		return Intent.fail("not_enough_coins")
	var stored := {}
	if weapon.is_empty():
		_alchemy().add_item(pid, def_id, 1)
	else:
		stored = take(pid, _new_weapon(def_id, "compra"))
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "id": def_id, "coins": price, "stored": "" if stored.is_empty() else stats(stored).name})


func _on_craft(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err := _counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var recipe := DataRegistry.get_def("recipes", str(intent.payload.get("recipe", "")))
	var master := master_for(pid)
	if recipe.is_empty() or not (knows(master, recipe) or knows(pid, recipe)):
		return Intent.fail("unknown_recipe")
	if smith_level(master) < int(recipe.smith_level):
		return Intent.fail("smith_level_too_low")
	if not can_take(pid):
		return Intent.fail("no_room")
	err = _pay(pid, recipe.materials, int(recipe.coins))
	if err != "":
		return Intent.fail(err)
	var w := _new_weapon(recipe.weapon, "fabrica")
	w.merge({"maker": _character().sheet(master).identity.name, "maker_id": master, "made_at": int(Time.get_unix_time_from_system())})
	var stored := take(pid, w)
	var levels := made(pid, master, w, int(recipe.xp))
	return Intent.ok({"player_id": pid, "weapon": w.duplicate(true), "xp": int(recipe.xp), "levels": levels,
		"stored": "" if stored.is_empty() else stats(stored).name})


func _on_refine(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err := _counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var item := str(intent.payload.get("item", ""))
	var refine: Dictionary = DataRegistry.get_def("materials", item).get("refine", {})
	if refine.is_empty():
		return Intent.fail("unknown_recipe")
	if smith_level(master_for(pid)) < int(refine.smith_level):
		return Intent.fail("smith_level_too_low")
	if _alchemy().count(pid, item) >= _alchemy().stack_limit(pid, item):
		return Intent.fail("full")
	err = _pay(pid, {refine.from: refine.amount}, int(refine.coins))
	if err != "":
		return Intent.fail(err)
	_alchemy().add_item(pid, item, 1)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "item": item})


## Cobra materiais e moedas de uma vez. Se faltar algo, não gasta nada.
func _pay(player_id: String, materials: Dictionary, coins: int) -> String:
	if not _alchemy().can_pay(player_id, materials):
		return "not_enough_items"
	if not _character().spend_coins(player_id, coins):
		return "not_enough_coins"
	_alchemy().pay(player_id, materials)
	return ""


# --- O que as criaturas deixam


func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = _combat().enemies.get(target_id, {})
	if enemy.is_empty() or int(enemy.def.xp) <= 0 or _world().map == null:
		return
	var purse := DataRegistry.get_def("balance", "moedas")
	var elite: bool = enemy.def.get("elite", false)
	for pid: String in enemy.hitters:
		if not _character().has_character(pid):
			continue
		var coins: float = float(enemy.def.xp) * int(enemy.level) * float(purse.per_xp) * (float(purse.elite_mult) if elite else 1.0) * _combat().difficulty().coins
		var amount := int(coins) + int(rng.randf() < fmod(coins, 1.0))
		if amount > 0:
			_show_loot(pid, enemy.pos + Vector2(0, 8), "moedas", _combat().perks.give_coins(pid, amount, true))
		for m in DataRegistry.list_defs("materials"):
			if not m.available or not m.has("drop_pct") or m.region not in ["", _world().map.region_id]:
				continue
			if not elite and rng.randf() * 100.0 >= float(m.drop_pct) * float(enemy.share):
				continue
			var ore: int = _combat().perks.materials(2 if elite else 1)
			if _alchemy().add_item(pid, m.id, ore) > 0:
				_show_loot(pid, enemy.pos + Vector2(0, -8), m.id, ore)
	var drop := WeaponStock.rule(stop_here(), "criatura")
	if _world().map.area == drop.get("area", "") and rng.randf() * 100.0 < float(drop.pct) * float(enemy.share):
		var fitting: Array = drop.weapons.filter(func(id: String) -> bool: return _combat().fits_party(id))
		if not fitting.is_empty():
			_world().scatter(VillageMap.cell_of(enemy.pos), [{"kind": "arma", "weapon": fitting[rng.randi_range(0, fitting.size() - 1)]}])


func _show_loot(player_id: String, pos: Vector2, item: String, amount: int) -> void:
	_combat().events.append({"type": "loot", "pos": pos, "player": player_id, "item": item, "amount": amount,
		"crit": false, "element": ""})


## Cada expedição vencida ensina uma receita que falte, das armas que se acham
## naquela parada. O chefe de uma região também deixa uma arma que a pessoa não tem.
func _on_expedition_completed(player_id: String, expedition_id: String) -> void:
	if not _character().has_character(player_id):
		return
	var stop: String = ModuleRegistry.get_module("transport").stop_of(DataRegistry.get_def("expeditions", expedition_id).get("region", "ardor"))
	_boss_weapon(player_id, WeaponStock.rule(stop, "chefe"), expedition_id)
	var missing := scrolls(stop).filter(func(r: Dictionary) -> bool: return not knows(player_id, r))
	if missing.is_empty():
		return
	var recipe: Dictionary = missing[rng.randi_range(0, missing.size() - 1)]
	learn(player_id, recipe.id)
	_combat().notice(_world().actor(player_id).get("position", Vector2.ZERO) + Vector2(0, -14),
		"Pergaminho: %s!" % DataRegistry.get_def("weapons", recipe.weapon).name)


## Receitas que chegam por pergaminho numa parada.
func scrolls(stop: String) -> Array:
	var found: Array = WeaponStock.from(stop, "criatura") + WeaponStock.from(stop, "bau") + WeaponStock.from(stop, "chefe")
	return DataRegistry.list_defs("recipes").filter(func(r: Dictionary) -> bool:
		return r.weapon in found and r.materials.keys().all(func(id: String) -> bool: return DataRegistry.get_def("materials", id).available))


func _boss_weapon(player_id: String, rule: Dictionary, expedition_id: String) -> void:
	if rule.get("expedition", "") != expedition_id:
		return
	var had: Array = (weapons(player_id) + trade.chest(player_id)).map(func(w: Dictionary) -> String: return w.def_id)
	var missing: Array = rule.weapons.filter(func(id: String) -> bool: return id not in had)
	if missing.is_empty():
		return
	var at: Vector2 = _world().actor(player_id).get("position", Vector2.ZERO) + Vector2(0, -26)
	var w := _new_weapon(missing[rng.randi_range(0, missing.size() - 1)], "chefe")
	var name: String = DataRegistry.get_def("weapons", w.def_id).name
	var spot: Vector2i = _world().drop_spot(player_id)
	if not has_room(player_id) and spot != _world().NOWHERE and _can_use(_character().sheet(player_id), w):
		_world().drop(player_id, spot, w)  # quem já tem duas escolhe se troca
		_combat().notice(at, "%s caiu no chão!" % name)
		return
	_combat().notice(at, "%s é sua!" % name if take(player_id, w).is_empty() else "%s foi para o baú!" % name)


## Entrada para a nota da expedição: quem calcula o rank emite
## EventBus.expedition_ranked e cada chefe vencido deixa o material
## daquele rank. A dificuldade muda a quantidade.
func _on_expedition_ranked(player_id: String, expedition_id: String, rank: String) -> void:
	boss_reward(player_id, str(DataRegistry.get_def("expeditions", expedition_id).get("boss", "")), rank, _combat().perks.materials(1))


## Entrega o material do chefe para o rank. Retorna o id, ou "" se não houver.
func boss_reward(player_id: String, boss: String, rank: String, amount := 1) -> String:
	for m in DataRegistry.list_defs("materials"):
		if m.get("boss", "") == boss and rank in m.get("ranks", []) and _alchemy().add_item(player_id, m.id, amount) > 0:
			EventBus.forge_used.emit(player_id)
			return m.id
	return ""


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


## Sem dependência declarada: é o combate que depende daqui.
func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func self_test() -> PackedStringArray:
	var errs := trade.self_test()
	for m in DataRegistry.list_defs("materials"):
		if not ResourceLoader.exists("res://assets/materials/%s.png" % m.id):
			errs.append("material %s sem ícone" % m.id)
		if m.has("refine") and not DataRegistry.has_def("materials", m.refine.from):
			errs.append("material %s refina algo que não existe" % m.id)
		if m.has("boss") and not DataRegistry.has_def("enemies", m.boss):
			errs.append("material %s de um chefe que não existe" % m.id)
		if m.region != "" and not DataRegistry.has_def("regions", m.region):
			errs.append("material %s de uma região que não existe" % m.id)
	for r in DataRegistry.list_defs("recipes"):
		if not DataRegistry.has_def("weapons", r.weapon):
			errs.append("receita %s de uma arma que não existe" % r.id)
		if r.has("quest") and not DataRegistry.has_def("quests", r.quest):
			errs.append("receita %s de uma missão que não existe" % r.id)
		for item: String in r.materials:
			if _alchemy().item_kind(item) not in ["materials", "seals"]:
				errs.append("receita %s pede %s, que não existe" % [r.id, item])
	errs.append_array(fusion.self_test())
	errs.append_array(WeaponStock.self_test())
	return errs
