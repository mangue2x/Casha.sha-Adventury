class_name DungeonFinds
extends RefCounted
## Módulo 06 — o que as salas das expedições escondem: a parede rachada da sala
## secreta, o baú trancado e os recursos espalhados pelo chão. Os números ficam
## em balance.json, em `achados`. Só o host decide; o cliente recebe os objetos
## do mapa e as salas abertas junto com a área.

const MASTER_KEY := "chave_mestra"
const TRIES := 30

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "achados")


## Células livres em volta de uma saída. Colher vem antes de sair: com a bolsa
## cheia, um recurso encostado na saída não deixaria ninguém passar.
const EXIT_ROOM := 4.0


## Prepara um andar novo. A masmorra da campanha, sem expedição, fica como está.
func enter(map: VillageMap) -> void:
	var dungeon := map as DungeonMap
	if dungeon == null or dungeon.expedition == "" or dungeon.definition().get("arena", false):
		return
	for room in dungeon.rooms:
		if room.kind == "tesouro":
			dungeon.features[room.rect.position + Vector2i.ONE] = {"kind": "bau_trancado", "used": false}
			break
	var open := dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.found and not r.last)
	for i in int(rules().resources):
		_drop_resource(dungeon, open[_combat.rng.randi_range(0, open.size() - 1)])


## Um recurso por jogador: cada um colhe a sua parte.
func _drop_resource(map: DungeonMap, room: Dictionary) -> void:
	var inner: Rect2i = room.rect.grow(-1)
	for i in TRIES:
		var cell := inner.position + Vector2i(_combat.rng.randi_range(0, inner.size.x - 1), _combat.rng.randi_range(0, inner.size.y - 1))
		# O centro e o canto de baixo são de fontes, baús e altares.
		if cell == room.rect.get_center() or cell == room.rect.end - Vector2i(2, 2) or map.features.has(cell) \
				or map.exits.values().any(func(e: Vector2i) -> bool: return cell.distance_to(e) < EXIT_ROOM) or not map.is_free(cell) or cell.distance_to(map.spawn) < 2.0:
			continue
		var amount: Array = rules().amount
		map.features[cell] = {"kind": "recurso", "item": _roll_resource(), "used": false, "taken": [],
			"amount": _combat.rng.randi_range(int(amount[0]), int(amount[1]))}
		return


func _roll_resource() -> String:
	var ores := DataRegistry.list_defs("materials").filter(func(m: Dictionary) -> bool:
		return m.available and m.kind == "regiao" and m.region in ["", _world().map.region_id])
	if not ores.is_empty() and _combat.rng.randf() * 100.0 < float(rules().ore_pct):
		return ores[_combat.rng.randi_range(0, ores.size() - 1)].id
	var plants := DataRegistry.list_ids("ingredients")
	return plants[_combat.rng.randi_range(0, plants.size() - 1)]


func gather(pid: String, feature: Dictionary) -> Dictionary:
	var alchemy := ModuleRegistry.get_module("alchemy")
	alchemy.potions(pid)  # garante o kit inicial antes de mexer na bolsa
	var got: int = alchemy.add_item(pid, feature.item, _combat.perks.materials(int(feature.amount)))
	if got < 1:
		return Intent.fail("full")
	feature.taken.append(pid)
	return Intent.ok({"kind": "recurso", "item": feature.item, "amount": got})


## Sucata do primeiro baú aberto em cada andar de masmorra. Chamar antes de marcar o baú como usado.
func first_scrap() -> Array:
	var map := _world().map as DungeonMap
	if map == null or map.features.values().any(func(f: Dictionary) -> bool: return f.kind in ["bau", "bau_trancado"] and f.used):
		return []
	return [{"kind": "item", "item": ArmorSmith.SCRAP, "amount": int(Armor.rules().chest_scrap)}]


## Derruba a parede rachada. Uma sala de luta precisa estar vencida.
func break_wall(feature: Dictionary) -> Dictionary:
	var map: DungeonMap = _world().map
	var room: Dictionary = map.rooms[feature.room]
	var beside: Dictionary = map.rooms[room.links[0]]
	if beside.kind in DungeonMap.FIGHTS and not beside.cleared:
		return Intent.fail("fight")
	feature.used = true
	map.reveal_room(room)
	map.features[room.rect.get_center()] = {"kind": "bau", "used": false}
	for i in int(rules().secret_resources):
		_drop_resource(map, room)
	return Intent.ok({"kind": "rachadura"})


## Quanto o jogador paga para abrir o baú trancado agora. A Chave Mestra abre
## alguns de graça em cada andar.
func lock_price() -> int:
	if _combat.blessings.has(MASTER_KEY):
		var opened: int = _world().map.features.values().filter(func(f: Dictionary) -> bool: return f.get("key", false)).size()
		if opened < int(DataRegistry.get_def("perks", MASTER_KEY).params.per_floor):
			return 0
	return int(rules().lock_coins)


## Paga a tranca. "" se deu certo, ou o código do erro.
func unlock(pid: String, feature: Dictionary) -> String:
	var price := lock_price()
	if price > 0 and not ModuleRegistry.get_module("character").spend_coins(pid, price):
		return "not_enough_coins"
	feature["key"] = price == 0
	return ""


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
