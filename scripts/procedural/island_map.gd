class_name IslandMap
extends VillageMap
## Módulo 04 — vila de desenho pronto, feita de um chão pintado e de peças soltas
## (assets/tilesets/<região>/vila.json). Não usa a seed: é igual para todos. As
## construções com porta ficam em data/places.json, com o campo region.

const FILE := "res://assets/tilesets/%s/vila.json"
const EARTH := "2"
const WATER := ["3", "4"]
## Parte de cada peça que bloqueia, em pixels a partir do canto dela. As
## construções já bloqueiam por places.json.
const SOLID := {"arvore": Rect2(17, 52, 18, 12), "banco": Rect2(2, 16, 28, 14), "poste": Rect2(12, 22, 8, 10),
	"rota": Rect2(4, 18, 24, 7), "moita": Rect2(4, 18, 24, 12)}
const BRIDGE := "ponte"
## Mata das bordas. As copas cobrem estas células, então ninguém passa por elas.
const EDGES: Array[Rect2i] = [Rect2i(0, 0, 15, 3), Rect2i(17, 0, 15, 3), Rect2i(15, 0, 2, 2), Rect2i(0, 0, 3, 20),
	Rect2i(29, 0, 3, 20), Rect2i(0, 19, 32, 1)]
const BUS_CELL := Vector2i(3, 10)   # canto da vaga do ônibus, 6x3
const DRIVER_CELL := Vector2i(10, 9)
const KEEPER_CELL := Vector2i(26, 9)
const PASSENGER_CELL := Vector2i(12, 12)

## Peças do desenho: {art, position (canto, em pixels)}.
var pieces: Array[Dictionary] = []


static func exists(region: String) -> bool:
	return FileAccess.file_exists(FILE % region)


static func generate(region: String, _world_seed: int) -> VillageMap:
	var m := IslandMap.new()
	m.region_id = region
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE % region))
	m.size = to_cell(data.size)
	m.exits = {}
	m.npcs = {"silvestre": DRIVER_CELL, "jurema": KEEPER_CELL, "tiao": PASSENGER_CELL}
	for y in m.size.y:
		for x in m.size.x:
			var tile: String = data.tiles[y][x]
			if tile == EARTH:
				m.paths[Vector2i(x, y)] = true
			elif tile in WATER:
				m.water[Vector2i(x, y)] = true
				m.blocked[Vector2i(x, y)] = true
	for piece: Array in data.pieces:
		m.pieces.append({"art": piece[0], "position": Vector2(piece[1], piece[2])})
		if piece[0] == BRIDGE:
			m._open_bridge(Vector2(piece[1], piece[2]))
	for piece in m.pieces:
		m._block_piece(piece)
	for rect in EDGES:
		m._block(rect)
	m._place_buildings()
	m._place_spots()
	m._prop("viagem/onibus_parado", BUS_CELL, Vector2i(6, 3))
	m._block(Rect2i(BUS_CELL, Vector2i(6, 3)))
	m.blocked[DRIVER_CELL] = true
	m.blocked[KEEPER_CELL] = true
	m.blocked[PASSENGER_CELL] = true
	m.spawn = DRIVER_CELL + Vector2i(1, 1)
	return m


## A ponte cobre a água: por cima dela se anda.
func _open_bridge(corner: Vector2) -> void:
	for y in range(floori(corner.y / TILE), floori((corner.y + 28.0) / TILE)):
		for x in range(floori(corner.x / TILE), ceili((corner.x + 32.0) / TILE)):
			water.erase(Vector2i(x, y))
			blocked.erase(Vector2i(x, y))


func _block_piece(piece: Dictionary) -> void:
	var solid: Rect2 = SOLID.get(str(piece.art).rstrip("0123456789"), Rect2())
	if not solid.has_area():
		return
	var area := Rect2(piece.position + solid.position, solid.size)
	for y in range(floori(area.position.y / TILE), ceili(area.end.y / TILE)):
		for x in range(floori(area.position.x / TILE), ceili(area.end.x / TILE)):
			var cell := Vector2i(x, y)
			# Só conta a célula em que a peça ocupa uma boa parte.
			if area.intersection(Rect2(Vector2(cell * TILE), Vector2(TILE, TILE))).get_area() >= 48.0:
				blocked[cell] = true
