class_name IslandMap
extends VillageMap
## Módulo 04 — mapa de desenho pronto, feito de um chão pintado e de peças soltas:
## a vila (assets/tilesets/<região>/vila.json) e a trilha da mata (trilha.json).
## O desenho não usa a seed: é igual para todos. As construções com porta ficam em
## data/places.json, com o campo region; as criaturas e a coleta da trilha, em
## data/trails.json.

const FILE := "res://assets/tilesets/%s/%s.json"
const GROUNDS := {"vila": "chao", "arredores": "trilha_chao"}
## Peças desenhadas com o dobro dos pontos (tools/sprites/gen_texturas_igarasselva.py).
const HD := ["arvore0", "arvore1", "arvore2", "arvore3", "arvore4", "arvore5", "ipe", "moita", "toco", "cogumelo"]
const DOOR := "trilha"   # tipo do lugar da vila que abre a trilha
const EARTH := "2"
const STONE := "6"
const SAND := "7"
const WATER := ["3", "4"]
const WOODS := "5"   # mata fechada do desenho ampliado
## Onde o núcleo antigo, de 32x20, ficou no mapa ampliado. Fichas salvas antes
## dele guardam a posição sem o campo map.
const CORE := Vector2i(30, 38)
const CORE_SIZE := Vector2i(32, 20)
const EDITION := 2
## Parte de cada peça que bloqueia, em pixels a partir do canto dela. As
## construções já bloqueiam por places.json.
const SOLID := {"arvore": Rect2(17, 52, 18, 12), "banco": Rect2(2, 16, 28, 14), "poste": Rect2(12, 22, 8, 10),
	"rota": Rect2(4, 18, 24, 7), "moita": Rect2(4, 18, 24, 12), "bau": Rect2(4, 12, 24, 18)}
## Peças que se mexem: {quadros, quadros por segundo}.
const MOVING := {"cachoeira": [4, 8], "cachoeira_alta": [4, 8], "fogueira": [3, 7]}
const FLAT := ["ponte", "travessia", "cachoeira", "cachoeira_alta"]   # nunca cobrem ninguém
const BRIDGES := {"ponte": Vector2(32, 28), "travessia": Vector2(32, 32)}
const ARCH := "portal"   # na vila, o arco animado que abre a trilha
const GATE := "masmorra"  # tipo do lugar da vila que é a entrada de uma masmorra
const BUS_CELL := CORE + Vector2i(3, 10)   # canto da vaga do ônibus, 6x3
const DRIVER_CELL := CORE + Vector2i(10, 9)
const KEEPER_CELL := CORE + Vector2i(26, 9)
const PASSENGER_CELL := CORE + Vector2i(14, 12)
## Personagens com missões pessoais que moram aqui, por enquanto.
const PEOPLE := {"taroba": CORE + Vector2i(14, 4), "peludinho": CORE + Vector2i(17, 7),
	"mariapolus": CORE + Vector2i(36, 2), "ratao": CORE + Vector2i(24, 12)}

## Mata das bordas da trilha.
const TRAIL_EDGES: Array[Rect2i] = [Rect2i(0, 0, 32, 3), Rect2i(0, 0, 3, 20), Rect2i(29, 0, 3, 20), Rect2i(0, 19, 32, 1),
	Rect2i(13, 3, 5, 1)]  # a última é atrás do bar
const TRAIL_ENTRY := Vector2i(15, 18)
const TRAIL_CLEARANCE := 6.0   # distância mínima, em células, das saídas até as criaturas
const TRAIL_SPACING := 4.0

## Peças do desenho: {art, position (canto, em pixels)}.
var pieces: Array[Dictionary] = []
## Paredes de construção, só para a cor do mapa: Vector2i -> true.
var roofs := {}
var lights: Array = []   # [x, y, cor, alcance]

static var _files := {}   # arquivo -> conteúdo lido


static func exists(region: String) -> bool:
	return FileAccess.file_exists(FILE % [region, "vila"])


## Definição da trilha da mata de uma região (data/trails.json), ou vazio.
static func trail_of(region: String) -> Dictionary:
	return DataRegistry.get_def("trails", region)


## Nome de uma área de ilha, para a tela e o carregamento, ou "" na vila.
static func area_name(region: String, area: String) -> String:
	return str(trail_of(region).name) if exists(region) and area == "arredores" else ""


## Entrada de uma expedição na vila da ilha (data/places.json), ou "".
static func gate_of(region: String, expedition: String) -> String:
	for place: Dictionary in places_of(region):
		if place.kind == GATE and expedition in place.expeditions:
			return place.id
	return ""


## Textura de uma peça solta, na medida do mundo.
static func texture_of(folder: String, piece: String) -> Texture2D:
	return Hd.sheet(folder + piece + ".png") if piece in HD or is_sharp(folder.trim_suffix("/").get_file()) else load(folder + piece + ".png")


## Todas as peças desta região têm o dobro dos pontos?
static func is_sharp(region: String) -> bool:
	return exists(region) and _read(region, "vila").get("hd", false)


## A região tem trilha de caça ligada à vila?
static func has_trail(region: String) -> bool:
	return FileAccess.file_exists(FILE % [region, "trilha"])


static func _read(region: String, file: String) -> Dictionary:
	var path := FILE % [region, file]
	if not _files.has(path):
		_files[path] = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _files[path]


## Tamanho de uma área, sem montar o mapa.
static func size_of(region: String, area: String) -> Vector2i:
	return to_cell(_read(region, "vila" if area == "vila" else "trilha").size)


static func generate(region: String, world_seed: int) -> VillageMap:
	var m := IslandMap.new()
	m.region_id = region
	m._draw("vila")
	var plan := _read(region, "vila")
	if plan.has("people"):
		m._settle(plan)
		BarSite.place(m, world_seed)
		return m
	m.npcs = {"silvestre": DRIVER_CELL, "jurema": KEEPER_CELL, "tiao": PASSENGER_CELL}.merged(PEOPLE)
	m._place_buildings()
	m._place_spots()
	m._prop("viagem/onibus_parado", BUS_CELL, Vector2i(6, 3))
	m._block(Rect2i(BUS_CELL, Vector2i(6, 3)))
	m.blocked[DRIVER_CELL] = true
	m.blocked[KEEPER_CELL] = true
	m.blocked[PASSENGER_CELL] = true
	for cell: Vector2i in PEOPLE.values():
		m.blocked[cell] = true
	m.spawn = DRIVER_CELL + Vector2i(1, 1)
	for id: String in m.places:
		if DataRegistry.get_def("places", id).kind == DOOR:
			m.exits["arredores"] = m.places[id]
	BarSite.place(m, world_seed)
	return m


## Vila que traz no próprio desenho os moradores, o ônibus, a chegada e a pesca.
func _settle(plan: Dictionary) -> void:
	npcs = {}
	for id: String in plan.people:
		npcs[id] = to_cell(plan.people[id])
		blocked[npcs[id]] = true
	_place_buildings()
	_place_spots()
	var bus := to_cell(plan.bus)
	_prop("viagem/onibus_parado", bus, Vector2i(6, 3))
	_block(Rect2i(bus, Vector2i(6, 3)))
	spawn = to_cell(plan.spawn)
	fishing = plan.get("fishing", []).map(func(spot: Array) -> Array: return [to_cell(spot[0]), to_cell(spot[1])])
	for spot: Array in fishing:
		reserved[spot[0]] = true


## A trilha da mata: caça, ervas e o bar. O desenho é fixo; as criaturas e as
## plantas mudam de lugar com a seed.
static func generate_trail(region: String, world_seed: int) -> VillageMap:
	var m := IslandMap.new()
	m.region_id = region
	m.area = "arredores"
	m._draw("trilha")
	m.npcs = {}
	for rect in TRAIL_EDGES:
		m._block(rect)
	m._place_buildings()
	m._place_spots()
	m.spawn = TRAIL_ENTRY + Vector2i(0, -2)
	m.exits = {"vila": TRAIL_ENTRY}
	BarSite.place(m, world_seed)
	m._populate(world_seed)
	return m


## Quanto mais longe da vila, mais forte a criatura.
func level_at(cell: Vector2i) -> int:
	var levels: Array = trail_of(region_id).get("levels", [1, 1])
	return roundi(remap(cell.y, size.y, 0, float(levels[0]), float(levels[1])))


func _populate(world_seed: int) -> void:
	var trail := trail_of(region_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trilha|%s|%d|%d" % [region_id, world_seed, Schema.WORLD_SEED_SALT])
	var open: Array = reachable_from(spawn).keys()
	var doors: Array = exits.values() + places.values()  # nada espera na porta do bar
	for tries in 2000:
		var cell: Vector2i = open[rng.randi_range(0, open.size() - 1)]
		if enemy_cells.size() < int(trail.enemy_count) and _is_away(cell, doors, TRAIL_CLEARANCE) \
				and _is_away(cell, enemy_cells, TRAIL_SPACING):
			enemy_cells.append(cell)
	var kinds: Array = trail.resources
	for tries in 4000:
		var cell: Vector2i = open[rng.randi_range(0, open.size() - 1)]
		if resources.size() < int(trail.resource_count) and not paths.has(cell) and not reserved.has(cell) \
				and _is_away(cell, doors, TRAIL_SPACING) and _is_away(cell, resources.keys(), 3.0):
			resources[cell] = kinds[resources.size() % kinds.size()]


static func _is_away(cell: Vector2i, others: Array, distance: float) -> bool:
	return others.all(func(c: Vector2i) -> bool: return c.distance_to(cell) >= distance)


## Lê o chão e as peças de um desenho.
func _draw(file: String) -> void:
	var data := _read(region_id, file)
	size = to_cell(data.size)
	exits = {}
	for y in size.y:
		for x in size.x:
			var tile: String = data.tiles[y][x]
			if tile == EARTH:
				paths[Vector2i(x, y)] = true
			elif tile in WATER:
				water[Vector2i(x, y)] = true
				blocked[Vector2i(x, y)] = true
			elif tile == WOODS:
				blocked[Vector2i(x, y)] = true
			elif tile == STONE:
				plaza[Vector2i(x, y)] = true
			elif tile == SAND:
				shore[Vector2i(x, y)] = true
			if data.has("solid") and data.solid[y][x] != "0":
				blocked[Vector2i(x, y)] = true
				if data.solid[y][x] == "2":
					roofs[Vector2i(x, y)] = true
	lights = data.get("lights", [])
	for mark: Array in data.get("landmarks", []):
		landmarks[Vector2i(int(mark[0]), int(mark[1]))] = mark[2]
	for piece: Array in data.pieces:
		pieces.append({"art": piece[0], "position": Vector2(piece[1], piece[2])})
		if BRIDGES.has(piece[0]):
			_open_bridge(Rect2(Vector2(piece[1], piece[2]), BRIDGES[piece[0]]))
	if data.has("solid"):
		return  # o desenho já diz onde não se anda
	for piece in pieces:
		_block_piece(piece)


## A ponte cobre a água: por cima dela se anda.
func _open_bridge(area: Rect2) -> void:
	for y in range(floori(area.position.y / TILE), floori(area.end.y / TILE)):
		for x in range(floori(area.position.x / TILE), ceili(area.end.x / TILE)):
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
