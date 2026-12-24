class_name ArmorSources
extends RefCounted
## Módulo 11 — de onde vêm as armaduras. Cada conjunto tem uma fonte (`source`, em
## data/armors.json). A primeira conquista dá o molde, para sempre, e uma peça à
## escolha; cada repetição dá 1 material do conjunto. Tudo é por jogador e só o
## host aplica. Fica em inventory: armor_molds, armor_choices (conjuntos com a peça
## ainda por escolher) e armor_hunt ({conjunto: quanto já fez}).

var _armor: GameModule


func _init(armor: GameModule) -> void:
	_armor = armor


func setup() -> void:
	EventBus.expedition_completed.connect(func(pid: String, expedition: String) -> void: _happened([pid], "expedicao", expedition))
	EventBus.entity_defeated.connect(_on_entity_defeated)
	GameSession.register_handler("armor.choose", _on_choose)


## Quantas vezes é preciso repetir a fonte para ganhar o molde.
static func needed(set_id: String) -> int:
	return int(DataRegistry.get_def("armors", set_id).get("source", {}).get("amount", 1))


static func progress(sheet: Dictionary, set_id: String) -> int:
	return needed(set_id) if Armor.has_mold(sheet, set_id) else int(sheet.inventory.armor_hunt.get(set_id, 0))


## Um passo na fonte deste conjunto: conta para o molde ou, com ele, dá o material.
func earned(player_id: String, set_id: String) -> void:
	if not _character().has_character(player_id):
		return
	var kit := DataRegistry.get_def("armors", set_id)
	var bag: Dictionary = _character().sheet(player_id).inventory
	if Armor.has_mold(_character().sheet(player_id), set_id):
		var got: int = _alchemy().add_item(player_id, kit.material, 1)
		var name: String = DataRegistry.get_def("materials", kit.material).name
		_tell(player_id, "+1 %s" % name if got > 0 else "Não cabe mais %s na bolsa." % name)
	else:
		bag.armor_hunt[set_id] = int(bag.armor_hunt.get(set_id, 0)) + 1
		if int(bag.armor_hunt[set_id]) < needed(set_id):
			_tell(player_id, "%s: %d de %d" % [kit.name, int(bag.armor_hunt[set_id]), needed(set_id)])
		else:
			bag.armor_hunt.erase(set_id)
			bag.armor_molds.append(set_id)
			bag.armor_choices.append(set_id)
			_tell(player_id, "Molde: %s! Escolha uma peça no Diário." % kit.name)
	EventBus.forge_used.emit(player_id)  # salva


## Peixes que a próxima troca leva, dos mais baratos para os mais caros. {} se faltam.
func fish_price(player_id: String) -> Dictionary:
	var left := int(DataRegistry.get_def("armors", "aratu").source.fish)
	var kinds := DataRegistry.list_defs("fish")
	kinds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.price) < int(b.price))
	var out := {}
	for f: Dictionary in kinds:
		var amount := mini(left, _alchemy().count(player_id, f.id))
		if amount > 0:
			out[f.id] = amount
			left -= amount
	return out if left == 0 else {}


## A troca do Pescador. Falso, sem levar nada, se faltam peixes ou espaço.
func trade_fish(player_id: String) -> bool:
	var price := fish_price(player_id)
	var material: String = DataRegistry.get_def("armors", "aratu").material
	if price.is_empty() or _alchemy().count(player_id, material) >= _alchemy().stack_limit(player_id, material):
		return false
	_alchemy().pay(player_id, price)
	earned(player_id, "aratu")
	return true


## Um baú de masmorra aberto vale para o grupo todo.
func chest_opened(map: DungeonMap, cell: Vector2i) -> void:
	for room: Dictionary in map.rooms:
		if room.rect.has_point(cell):
			if room.kind == "chefe":
				_happened(_world().player_ids(), "bau_final", map.expedition if map.expedition != "" else "ruinas_antigas")
			elif room.kind == "secreta":
				_happened(_world().player_ids(), "bau_secreto", _stop())
			return


## Um achado das trilhas ou da vila, que cada personagem abre uma vez só.
func spot_opened(player_id: String, spot_id: String) -> void:
	for kit in DataRegistry.list_defs("armors"):
		if spot_id in kit.get("source", {}).get("spots", []):
			earned(player_id, kit.id)


func quest_done(player_id: String, quest_id: String) -> void:
	_happened([player_id], "missao", quest_id)


func _happened(players: Array, how: String, target: String) -> void:
	for kit in DataRegistry.list_defs("armors"):
		var source: Dictionary = kit.get("source", {})
		if source.get("how", "") == how and source.target == target:
			for pid: String in players:
				earned(pid, kit.id)


## Chefe não conta como elite: ele já tem a fonte dele.
func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = _combat().enemies.get(target_id, {})
	if enemy.is_empty() or _world().map == null or _combat().training.on():
		return
	if enemy.rank == "elite" or (enemy.rank == "" and not enemy.elite.is_empty()):
		_happened(enemy.hitters.keys(), "elite", _stop())


## A peça que vem com o molde. Sem espaço, a escolha continua esperando.
func _on_choose(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var set_id := str(intent.payload.get("set", ""))
	var slot := str(intent.payload.get("slot", ""))
	var waiting: Array = _character().sheet(pid).inventory.armor_choices
	if set_id not in waiting:
		return Intent.fail("no_choice")
	if not Armor.SLOTS.has(slot):
		return Intent.fail("bad_slot")
	var piece: Dictionary = _armor.add_piece(pid, "%s_%s" % [set_id, slot], "conquista")
	if piece.is_empty():
		return Intent.fail("armor_full")
	waiting.erase(set_id)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "piece": piece.duplicate(true)})


## Parada do mapa em que o grupo está.
func _stop() -> String:
	return ModuleRegistry.get_module("transport").stop_of(_world().map.region_id)


func _tell(player_id: String, text: String) -> void:
	_combat().notice(_world().actor(player_id).get("position", Vector2.ZERO) + Vector2(0, -38), text)


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var kinds := {"expedicao": "expeditions", "bau_final": "expeditions", "missao": "quests", "elite": "routes", "bau_secreto": "routes"}
	for kit in DataRegistry.list_defs("armors"):
		var source: Dictionary = kit.get("source", {})
		if source.is_empty():
			if kit.id not in Armor.OPEN_MOLDS:
				errs.append("conjunto %s sem fonte" % kit.id)
			continue
		if source.how != "peixes" and not DataRegistry.has_def(kinds.get(source.how, ""), source.target):
			errs.append("conjunto %s com fonte que não existe" % kit.id)
		for spot: String in source.get("spots", []):
			if not DataRegistry.has_def("spots", spot):
				errs.append("conjunto %s com baú que não existe: %s" % [kit.id, spot])
	return errs
