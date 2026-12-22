class_name MapDiscovery
extends RefCounted
## Módulo 04 — o que o grupo já descobriu de um mapa. Tudo cabe num inteiro com
## um bit por parte: na masmorra, a parte é a sala; fora dela, um setor de 8 x 8
## células. Quem guarda o inteiro é o WorldModule, no anfitrião.

const SECTOR := 8
const SIGHT := Vector2i(10, 5)  # meia tela, em células

const EAGLE := "olho_aguia"  # perk que mostra as salas secretas

enum { HIDDEN, KNOWN, VISITED, CLEARED }


## Soma ao que já se sabe o que um jogador vê deste ponto.
static func reveal(map: VillageMap, explored: int, point: Vector2) -> int:
	var cell := VillageMap.cell_of(point)
	if map is DungeonMap:
		var i := room_at(map as DungeonMap, cell)
		return explored if i < 0 else explored | (1 << i)
	var low := (cell - SIGHT).clamp(Vector2i.ZERO, map.size - Vector2i.ONE) / SECTOR
	var high := (cell + SIGHT).clamp(Vector2i.ZERO, map.size - Vector2i.ONE) / SECTOR
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			explored |= 1 << (y * _columns(map) + x)
	return explored


static func is_seen(map: VillageMap, explored: int, cell: Vector2i) -> bool:
	if map is DungeonMap:
		var i := room_at(map as DungeonMap, cell)
		return i >= 0 and room_state(map as DungeonMap, explored, i) >= VISITED
	var sector := cell / SECTOR
	return (explored >> (sector.y * _columns(map) + sector.x)) & 1 == 1


## Partes já vistas e o total do mapa.
static func progress(map: VillageMap, explored: int) -> Vector2i:
	var dungeon := map as DungeonMap
	var total := dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.found).size() if dungeon != null else _columns(map) * ceili(float(map.size.y) / SECTOR)
	var seen := 0
	for i in total:
		if room_state(dungeon, explored, i) >= VISITED if dungeon != null else (explored >> i) & 1 == 1:
			seen += 1
	return Vector2i(seen, total)


## Uma sala vizinha de outra já visitada é conhecida, mas não diz o que guarda.
static func room_state(map: DungeonMap, explored: int, i: int) -> int:
	if not map.rooms[i].found:
		return KNOWN if ModuleRegistry.get_module("combat").blessings.has(EAGLE) else HIDDEN
	if map.rooms[i].cleared:
		return CLEARED
	if _visited(map, explored, i):
		return VISITED
	for other: int in map.rooms[i].links:
		if _visited(map, explored, other):
			return KNOWN
	return HIDDEN


## Sala em que a célula está, ou -1 nos corredores.
static func room_at(map: DungeonMap, cell: Vector2i) -> int:
	for i in map.rooms.size():
		if map.rooms[i].rect.has_point(cell):
			return i
	return -1


static func _visited(map: DungeonMap, explored: int, i: int) -> bool:
	return (explored >> i) & 1 == 1 or map.rooms[i].closed or map.rooms[i].cleared


static func _columns(map: VillageMap) -> int:
	return ceili(float(map.size.x) / SECTOR)
