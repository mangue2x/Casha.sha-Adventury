class_name DrinkFinds
extends RefCounted
## Módulo 05 — bebidas espalhadas pelo jogo: barris, caixotes e isopores que surgem
## na vila e nas trilhas, os barris de dentro das casas, as caixas quebradas nas
## masmorras e os baús. Os números ficam em balance.json, em `achados_bebida`.
## Só o host sorteia. Cada jogador abre a própria parte: o que um pega não tira
## nada dos outros.

const KIND := "bebida"
const LOOKS := {"barril": "Abrir o barril", "caixote": "Abrir o caixote", "isopor": "Abrir o isopor"}
const ART := {"barril": "res://assets/interiores/barril.png", "caixote": "res://assets/vila/caixote.png",
	"isopor": "res://assets/vila/isopor.png"}
const GAP := 4.0     # células livres até portas, saídas, moradores e outro achado
const REACH := 44.0  # até a peça, dentro de uma casa

var rng := RandomNumberGenerator.new()

var _alchemy: GameModule
var _map: VillageMap = null
var _spots: Array[Vector2i] = []  # onde cabe um achado no mapa atual
## Região e área -> {count, wait}: quantos achados há lá e quanto falta para o
## próximo. Sair e voltar não enche de novo.
var _stock: Dictionary = {}


func _init(alchemy: GameModule) -> void:
	_alchemy = alchemy
	rng.randomize()


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "achados_bebida")


## Sorteia o rótulo: quase sempre Pitú, Itaipava ou Slova; às vezes outro comum.
func roll() -> String:
	var chances: Dictionary = rules().chances
	var at := rng.randf() * 100.0
	for seal_id: String in chances:
		at -= float(chances[seal_id])
		if at < 0.0:
			return seal_id
	var others := DataRegistry.list_defs("seals").filter(func(s: Dictionary) -> bool:
		return s.rarity == "Comum" and not chances.has(s.id))
	return others[rng.randi_range(0, others.size() - 1)].id


## Aventura nova na sala: os achados voltam ao começo.
func reset() -> void:
	_stock.clear()
	_map = null


func tick(delta: float) -> void:
	var map: VillageMap = _world().map
	if map == null:  # saiu da aventura
		reset()
		return
	if map != _map:
		_enter(map)
	for key: String in _stock:
		var stock: Dictionary = _stock[key]
		if int(stock.count) >= int(rules().areas[key.get_slice("|", 1)]):
			continue
		stock.wait -= delta
		if stock.wait > 0.0:
			continue
		stock.wait = float(rules().refill_s)
		if _map == null or key != _key(_map) or _spots.is_empty():
			stock.count += 1
		else:
			_clean()
			stock.count += int(_place())


func _enter(map: VillageMap) -> void:
	_map = map
	_spots.clear()
	if map is DungeonMap or not rules().areas.has(map.area):
		return
	_spots = _find_spots(map)
	var stock: Dictionary = _stock.get_or_add(_key(map), {"count": int(rules().areas[map.area]), "wait": float(rules().refill_s)})
	var placed := 0
	for i in int(stock.count):
		placed += int(_place())
	stock.count = placed


static func _key(map: VillageMap) -> String:
	return "%s|%s" % [map.region_id, map.area]


## Chão alcançável, fora dos caminhos e com folga em volta: nunca fecha uma passagem.
func _find_spots(map: VillageMap) -> Array[Vector2i]:
	var busy: Array[Vector2i] = [map.spawn]
	for group: Dictionary in [map.exits, map.npcs, map.places]:
		for cell: Vector2i in group.values():
			busy.append(cell)
	for spot: Dictionary in VillageMap.spots_of(map.region_id, map.area):
		busy.append(VillageMap.cell_of(Vector2(spot.base[0], spot.base[1])))
	var out: Array[Vector2i] = []
	for cell: Vector2i in map.reachable_from(map.spawn):
		if map.paths.has(cell) or map.reserved.has(cell) or map.resources.has(cell) \
				or busy.any(func(b: Vector2i) -> bool: return Vector2(cell).distance_to(b) < GAP):
			continue
		var open := true
		for y in range(-1, 2):
			for x in range(-1, 2):
				open = open and map.is_free(cell + Vector2i(x, y))
		if open:
			out.append(cell)
	return out


func _place() -> bool:
	var free := _spots.filter(func(cell: Vector2i) -> bool:
		return _map.features.keys().all(func(other: Vector2i) -> bool: return Vector2(cell).distance_to(other) >= GAP) \
			and _world().player_ids().all(func(pid: String) -> bool:
				return _world().actor(pid).position.distance_to(VillageMap.center_of(cell)) >= GAP * VillageMap.TILE))
	if free.is_empty():
		return false
	var looks := LOOKS.keys()
	_map.features[free[rng.randi_range(0, free.size() - 1)]] = {"kind": KIND,
		"look": looks[rng.randi_range(0, looks.size() - 1)], "used": false, "taken": []}
	return true


## Tira do mapa os que todos já abriram.
func _clean() -> void:
	for cell: Vector2i in _map.features.keys():
		var feature: Dictionary = _map.features[cell]
		if feature.kind == KIND and _world().player_ids().all(func(pid: String) -> bool: return pid in feature.taken):
			_map.features.erase(cell)


## Abre um achado do mapa. O primeiro a abrir faz contar o tempo do próximo.
func open(pid: String, feature: Dictionary) -> Dictionary:
	var got := _give(pid)
	if got.is_empty():
		return Intent.fail("full")
	if feature.taken.is_empty() and _map != null and _stock.has(_key(_map)):
		_stock[_key(_map)].count -= 1
	feature.taken.append(pid)
	return Intent.ok(got)


## Um barril de dentro de casa: cada pessoa espera o tempo dela.
func search(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var scenery := ModuleRegistry.get_module("scenery")
	var here: Dictionary = scenery.inside.get(pid, {})
	if here.is_empty():
		return Intent.fail("too_far")
	var id := str(intent.payload.get("id", ""))
	if not scenery.pieces(here.room, pid).any(func(i: Dictionary) -> bool:
			return i.kind == KIND and i.id == id and here.at.distance_to(Vector2(i.at[0], i.at[1])) <= REACH):
		return Intent.fail("too_far")
	var inventory: Dictionary = ModuleRegistry.get_module("character").sheet(pid).inventory
	var now := int(Time.get_unix_time_from_system())
	var since := now - int(inventory.get("searched", {}).get(id, 0))
	if since >= 0 and since < int(rules().room_s):
		return Intent.fail("not_ready")
	var got := _give(pid)
	if got.is_empty():
		return Intent.fail("full")
	inventory.get_or_add("searched", {})[id] = now
	return Intent.ok(got)


func _give(pid: String) -> Dictionary:
	var seal_id := roll()
	var amount: Array = rules().amount
	var got: int = _alchemy.receive(pid, seal_id, rng.randi_range(int(amount[0]), int(amount[1])))
	if got < 1:
		return {}
	ModuleRegistry.get_module("quests").tally(pid, "achar")
	return {"kind": KIND, "item": seal_id, "amount": got}


## Uma caixa quebrada na masmorra às vezes deixa uma bebida no chão.
func from_crate(cell: Vector2i) -> void:
	if rng.randf() * 100.0 < float(rules().crate_pct):
		_world().scatter(cell, loot())


## Bebida no chão, uma parte para cada jogador.
func loot() -> Array:
	return [{"kind": "item", "item": roll(), "amount": 1}]


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var total := 0.0
	for seal_id: String in rules().chances:
		total += float(rules().chances[seal_id])
		if not DataRegistry.has_def("seals", seal_id):
			errs.append("achado de bebida inexistente: %s" % seal_id)
	if total > 100.0:
		errs.append("as chances das bebidas passam de 100")
	for look: String in LOOKS:
		if not ResourceLoader.exists(ART[look]):
			errs.append("achado sem desenho: %s" % look)
	return errs
