class_name ArmorSmith
extends RefCounted
## Módulo 11 — as armaduras na ferraria: moldes, fabricação, reforço, desgaste,
## reparo, desmontagem, favoritas e aparência. Só o host aplica. Valores em
## data/balance.json (armaduras) e receitas em data/armors.json. A fabricação paga
## e ainda não terminada fica em inventory.armor_forging e sobrevive a fechar o jogo.

const SCRAP := "sucata"
const PENDING := "armor_forging"
## Raridade da coleção -> raridade que o ofício precisa ter liberado.
const TRADE_RARITY := {"comum": "comum", "raro": "rara", "epico": "epica", "lendario": "lendaria"}

var _armor: GameModule
var _started := {}  # player_id -> ms em que o minigame começou nesta sessão


func _init(armor: GameModule) -> void:
	_armor = armor


func setup() -> void:
	GameSession.register_handler("armor.craft", _on_craft)
	GameSession.register_handler("armor.finish", _on_finish)
	GameSession.register_handler("armor.boost", _on_boost)
	GameSession.register_handler("armor.repair", _on_repair)
	GameSession.register_handler("armor.scrap", _on_scrap)
	GameSession.register_handler("armor.favorite", _on_favorite)
	GameSession.register_handler("armor.restyle", _on_restyle)


# --- Fabricação


static func pending(sheet: Dictionary) -> Dictionary:
	return sheet.get("inventory", {}).get(PENDING, {})


static func cost(piece_id: String) -> Dictionary:
	var d := Armor.def(piece_id)
	return {SCRAP: int(d.scrap), str(d.material): int(d.amount)}


static func quality_pct(rank: String) -> int:
	return int(Armor.rules().quality_pct.get(rank, 0))


## O ofício deste jogador já trabalha com a raridade do conjunto?
func reaches(player_id: String, rarity: String) -> bool:
	return int(_forge().best_rarity(player_id).order) >= Fusion.order_of(TRADE_RARITY[rarity])


## Por que esta peça não pode ser feita agora, sem olhar o preço, ou "".
func craft_error(player_id: String, piece_id: String) -> String:
	var d := Armor.def(piece_id)
	if d.is_empty():
		return "unknown_armor"
	var sheet := _sheet(player_id)
	if not pending(sheet).is_empty():
		return "already_forging"
	var master: String = _forge().master_for(player_id)
	if not Armor.has_mold(sheet, d.set) and not Armor.has_mold(_sheet(master), d.set):
		return "no_mold"
	if not reaches(master, d.rarity):
		return "rarity_locked"
	return "" if _armor.has_room(player_id) else "armor_full"


## Cobra tudo de uma vez. Assistida, a peça sai na hora com qualidade C; senão, o
## minigame decide a qualidade no fim.
func _on_craft(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge()._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var piece_id := str(intent.payload.get("id", ""))
	err = craft_error(pid, piece_id)
	if err != "":
		return Intent.fail(err)
	err = _forge()._pay(pid, cost(piece_id), int(Armor.def(piece_id).coins))
	if err != "":
		return Intent.fail(err)
	var master: String = _forge().master_for(pid)
	var job := {"id": Ids.new_id(Ids.PREFIX_ITEM), "armor": piece_id, "seed": _forge().rng.randi_range(1, 1000000),
		"smith": master, "maker": _sheet(master).identity.name}
	if intent.payload.get("assisted", false) is bool and intent.payload.get("assisted", false):
		return _deliver(pid, job, str(Armor.rules().assisted_rank))
	_sheet(pid).inventory[PENDING] = job
	_started[pid] = Time.get_ticks_msec()
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "forging": job.duplicate(true)})


## `job` é o id da fabricação: um pedido repetido não entrega duas peças.
func _on_finish(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var job := pending(_sheet(pid))
	if job.is_empty() or str(intent.payload.get("job", "")) != str(job.id):
		return Intent.fail("not_forging")
	if _started.has(pid) and Time.get_ticks_msec() - int(_started[pid]) < (ForgeGame.TOTAL - Fusion.HASTE) * 1000.0:
		return Intent.fail("too_soon")
	var score := ForgeGame.replay(int(job.seed), intent.payload.get("trace"))
	if score < 0.0:
		return Intent.fail("bad_trace")
	_sheet(pid).inventory.erase(PENDING)
	_started.erase(pid)
	var out := _deliver(pid, job, Fusion.grade(score).rank)
	out.changes["score"] = roundi(score)
	return out


func _deliver(pid: String, job: Dictionary, rank: String) -> Dictionary:
	var piece: Dictionary = _armor.add_piece(pid, job.armor, "fabrica")
	piece.merge({"quality": rank, "maker": job.maker, "maker_id": job.smith}, true)
	piece.max_integrity = 100 + quality_pct(rank)
	piece.integrity = piece.max_integrity
	var xp := int(Armor.rules().craft_xp[Armor.def(job.armor).rarity])
	var master := str(job.smith)
	if not _character().has_character(master):
		master = pid  # o amigo que forjava saiu da sala
	var levels: int = _forge().grant_smith_xp(master, xp)
	if master != pid:
		_forge().grant_smith_xp(pid, int(xp / 2.0))
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "piece": piece.duplicate(true), "xp": xp, "levels": levels})


# --- Reforço


static func boost_cost() -> Dictionary:
	return Armor.rules().boost


## `refine` é o reforço que o jogador viu: dois toques não compram dois.
func _on_boost(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge()._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var piece := _asked(intent)
	if piece.is_empty():
		return Intent.fail("not_owned")
	if int(piece.refine) >= int(Armor.rules().max_refine):
		return Intent.fail("max_boost")
	var seen: Variant = intent.payload.get("refine")
	if typeof(seen) not in [TYPE_INT, TYPE_FLOAT] or int(seen) != int(piece.refine):
		return Intent.fail("old_offer")
	err = _forge()._pay(pid, {SCRAP: int(boost_cost().scrap)}, int(boost_cost().coins))
	if err != "":
		return Intent.fail(err)
	piece.refine = int(piece.refine) + 1
	_refit(pid)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "piece": piece.duplicate(true)})


# --- Desgaste e reparo


## Um golpe que tirou vida gasta 1 de integridade de uma peça vestida, em rodízio.
## Só o host chama. Retorna o aviso para mostrar, ou "".
func wear(player_id: String) -> String:
	var sheet := _sheet(player_id)
	var worn := Armor.worn(sheet)
	var whole: Array = Armor.SLOTS.keys().filter(func(slot: String) -> bool:
		return worn.has(slot) and int(worn[slot].integrity) > 0)
	if whole.is_empty():
		return ""
	# A última peça gasta fica na ficha: sair e voltar não recomeça o rodízio.
	var last := Armor.SLOTS.keys().find(str(sheet.equipment.get("armor_worn", "")))
	var slot: String = whole[0]
	for s: String in whole:
		if Armor.SLOTS.keys().find(s) > last:
			slot = s
			break
	sheet.equipment["armor_worn"] = slot
	var piece: Dictionary = worn[slot]
	var before := Armor.is_low(piece)
	piece.integrity = int(piece.integrity) - 1
	if int(piece.integrity) <= 0:
		_refit(player_id)
		return "%s sem defesa: conserte na ferraria!" % Armor.SLOTS[slot]
	return "%s quase quebrando!" % Armor.SLOTS[slot] if Armor.is_low(piece) and not before else ""


## Moedas para deixar a peça inteira: a parte perdida vezes uma parte do preço de fabricação.
static func repair_cost(piece: Dictionary) -> int:
	var top := int(piece.max_integrity)
	var lost := top - clampi(int(piece.integrity), 0, top)
	var d := Armor.def(piece.def_id)
	return 0 if lost == 0 or d.is_empty() else ceili(float(lost) / top * float(Armor.rules().repair_pct) / 100.0 * int(d.coins))


static func repair_all_cost(sheet: Dictionary) -> int:
	return Armor.owned(sheet).reduce(func(sum: int, p: Dictionary) -> int: return sum + repair_cost(p), 0)


## `armor` conserta uma peça; `all`, todas de uma vez, ou nenhuma se faltar moeda.
func _on_repair(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge()._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var pieces: Array = Armor.owned(_sheet(pid))
	if not (intent.payload.get("all") is bool and intent.payload.all):
		var one := _asked(intent)
		if one.is_empty():
			return Intent.fail("not_owned")
		pieces = [one]
	pieces = pieces.filter(func(p: Dictionary) -> bool: return repair_cost(p) > 0)
	if pieces.is_empty():
		return Intent.fail("whole")
	var price: int = pieces.reduce(func(sum: int, p: Dictionary) -> int: return sum + repair_cost(p), 0)
	err = _forge()._pay(pid, {}, price)
	if err != "":
		return Intent.fail(err)
	for p: Dictionary in pieces:
		p.integrity = int(p.max_integrity)
	_refit(pid)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "amount": pieces.size(), "coins": price})


# --- Desmontar


static func scrap_back(piece: Dictionary) -> int:
	return int(int(Armor.def(piece.def_id).get("scrap", 0)) / 2.0)


## Por que esta peça não pode ser desmontada, ou "".
static func release_error(sheet: Dictionary, piece: Dictionary) -> String:
	if piece.instance_id in sheet.equipment.armor.values():
		return "worn"
	if piece.get("favorite", false):
		return "favorite"
	return "worthless" if scrap_back(piece) == 0 else ""


func _on_scrap(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge()._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var piece := _asked(intent)
	if piece.is_empty():
		return Intent.fail("not_owned")
	err = release_error(_sheet(pid), piece)
	if err != "":
		return Intent.fail(err)
	var back := scrap_back(piece)
	if _alchemy().count(pid, SCRAP) + back > _alchemy().stack_limit(pid, SCRAP):
		return Intent.fail("full")
	Armor.owned(_sheet(pid)).erase(piece)
	_alchemy().add_item(pid, SCRAP, back)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "scrap": back})


# --- Favoritas e aparência


func _on_favorite(intent: Dictionary) -> Dictionary:
	var piece := _asked(intent)
	if piece.is_empty():
		return Intent.fail("not_owned")
	if not intent.payload.get("on") is bool:
		return Intent.fail("bad_payload")
	piece["favorite"] = intent.payload.on
	return Intent.ok({"player_id": intent.player_id, "on": intent.payload.on})


## Aparência de um espaço: um conjunto já descoberto nele, ou "" para a da peça vestida.
func _on_restyle(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var slot := str(intent.payload.get("slot", ""))
	if not Armor.SLOTS.has(slot):
		return Intent.fail("bad_slot")
	var set_id := str(intent.payload.get("set", ""))
	var sheet := _sheet(pid)
	if set_id != "" and "%s_%s" % [set_id, slot] not in sheet.inventory.armor_looks:
		return Intent.fail("bad_look")
	sheet.equipment.armor_look[slot] = set_id
	return Intent.ok({"player_id": pid, "slot": slot, "set": set_id})


func _asked(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return {}
	return Armor.find(_sheet(intent.player_id), str(intent.payload.get("armor", "")))


func _refit(player_id: String) -> void:
	_armor.refit(player_id)


func _sheet(player_id: String) -> Dictionary:
	return _character().sheet(player_id)


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for kit in DataRegistry.list_defs("armors"):
		if not DataRegistry.has_def("materials", kit.material):
			errs.append("conjunto %s pede %s, que não existe" % [kit.id, kit.material])
		if not Armor.rules().craft_xp.has(kit.rarity) or Fusion.order_of(TRADE_RARITY.get(kit.rarity, "")) < 0:
			errs.append("conjunto %s de raridade desconhecida" % kit.id)
	return errs
