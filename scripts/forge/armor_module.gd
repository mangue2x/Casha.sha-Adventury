extends GameModule
## Módulo 11 — armaduras: vestir, tirar, comprar e esconder o capacete ou o traje. As regras
## puras ficam em Armor, o trabalho da ferraria em ArmorSmith
## e a origem de cada conjunto em ArmorSources. Tudo aqui é conferido e aplicado pelo host.

const PLACE := "ferraria"

var smith := ArmorSmith.new(self)
var sources := ArmorSources.new(self)


func _init() -> void:
	id = "armor"
	agent = 11
	title = "Armaduras"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "forge"]


func setup() -> void:
	GameSession.register_handler("armor.equip", _on_equip)
	GameSession.register_handler("armor.remove", _on_remove)
	GameSession.register_handler("armor.hide_helmet", _on_hide.bind("hide_helmet"))
	GameSession.register_handler("armor.hide", _on_hide.bind("hide_armor"))
	GameSession.register_handler("armor.buy", _on_buy)
	smith.setup()
	sources.setup()


## Só o host chama. Entrega uma peça nova, sem vestir. {} se a bolsa está cheia.
func add_piece(player_id: String, piece_id: String, origin: String) -> Dictionary:
	if not GameSession.is_authority() or Armor.def(piece_id).is_empty() or not has_room(player_id):
		return {}
	var piece := Armor.create(piece_id, player_id, origin)
	Armor.owned(_sheet(player_id)).append(piece)
	Armor.discover(_sheet(player_id), piece_id)
	return piece


## A fabricação paga já conta: a peça dela tem lugar garantido.
func has_room(player_id: String) -> bool:
	var sheet := _sheet(player_id)
	return Armor.owned(sheet).size() + int(not ArmorSmith.pending(sheet).is_empty()) < int(Armor.rules().max_pieces)


func _on_equip(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var piece := Armor.find(_sheet(pid), str(intent.payload.get("armor", "")))
	if piece.is_empty():
		return Intent.fail("not_owned")
	var slot := Armor.slot_of(piece)
	if slot == "":
		return Intent.fail("unknown_armor")
	return _wear(pid, slot, piece.instance_id)


func _on_remove(intent: Dictionary) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var slot := str(intent.payload.get("slot", ""))
	if not Armor.SLOTS.has(slot):
		return Intent.fail("bad_slot")
	return _wear(intent.player_id, slot, "")


func _wear(pid: String, slot: String, instance_id: String) -> Dictionary:
	var worn: Dictionary = _sheet(pid).equipment.armor
	worn[slot] = instance_id
	refit(pid)
	return Intent.ok({"player_id": pid, "armor": worn.duplicate()})


## Refaz os atributos do zero depois de vestir, tirar, reforçar, quebrar ou consertar.
func refit(player_id: String) -> void:
	_world().refresh_stats(player_id)
	ModuleRegistry.get_module("combat").refit(player_id)


## Só muda o desenho: a defesa continua.
func _on_hide(intent: Dictionary, what: String) -> Dictionary:
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	if not intent.payload.get("on") is bool:
		return Intent.fail("bad_payload")
	_sheet(intent.player_id).equipment[what] = intent.payload.on
	return Intent.ok({"player_id": intent.player_id, "on": intent.payload.on})


func _on_buy(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if _world().near_place(pid) != PLACE:
		return Intent.fail("too_far")
	var d := Armor.def(str(intent.payload.get("id", "")))
	if d.is_empty() or d.price < 1:
		return Intent.fail("not_for_sale")
	if not has_room(pid):
		return Intent.fail("armor_full")
	if not _character().spend_coins(pid, d.price):
		return Intent.fail("not_enough_coins")
	add_piece(pid, d.id, "compra")
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "id": d.id, "coins": d.price})


func _sheet(player_id: String) -> Dictionary:
	return _character().sheet(player_id)


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func self_test() -> PackedStringArray:
	var errs := smith.self_test() + sources.self_test()
	for kit in DataRegistry.list_defs("armors"):
		for slot: String in Armor.SLOTS:
			if Armor.def("%s_%s" % [kit.id, slot]).is_empty():
				errs.append("conjunto %s sem %s" % [kit.id, slot])
			for kind: String in ["", "_mov", "_acao"]:
				if not ResourceLoader.exists("res://armaduras/%s/%s%s.png" % [kit.id, slot, kind]):
					errs.append("conjunto %s sem a arte %s%s" % [kit.id, slot, kind])
	return errs
