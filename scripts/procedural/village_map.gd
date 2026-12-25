class_name VillageMap
extends RefCounted
## Módulo 04 — vila inicial. O desenho da vila é fixo: praça, estabelecimentos
## (data/places.json), cercas, lago e moradores. A seed da campanha muda as
## árvores e os enfeites soltos.
## Mesma seed, região e Schema.GENERATOR_VERSION geram sempre a mesma vila.

const TILE := 16
const SIZE := Vector2i(48, 32)  # arredores e masmorras
const VILLAGE_SIZE := Vector2i(60, 40)
const PLAZA := Rect2i(24, 16, 13, 9)
const PORTAL_CELL := Vector2i(30, 4)
const SPAWN_CELL := Vector2i(30, 8)
const GATE_CELL := Vector2i(5, 10)  # saída para os arredores
const GATE_TOP := 9                 # acima disso a estrada some na mata
const NPC_CELLS := {
	"ze_latinha": Vector2i(41, 25), "damiao": Vector2i(37, 10),
	"mestre_expansoes": Vector2i(26, 21), "vo_mulesta": Vector2i(27, 19),
	"seu_tonho": Vector2i(22, 21), "dona_zefinha": Vector2i(45, 24), "ferreiro": Vector2i(14, 16),
	"alquimista": Vector2i(43, 16), "mercador": Vector2i(12, 24), "pescador": Vector2i(46, 32),
	"mestre_lutas": Vector2i(46, 8), "mestre_habilidades": Vector2i(43, 9), "silvestre": Vector2i(20, 25),
	"nalva": Vector2i(32, 16), "lourdes": Vector2i(15, 25),
	"ze_zabumba": Vector2i(33, 20), "mestre_sanfona": Vector2i(34, 20), "chico_triangulo": Vector2i(35, 20),
	"crianca": Vector2i(34, 25), "clt": Vector2i(23, 25),
}
## Quem só aparece na vila depois que alguém do grupo o encontrou.
const GUEST_CELLS := {"mendigo": Vector2i(11, 19)}
## Ruas de terra. A de pedra vai do portal à praça.
const ROADS: Array[Rect2i] = [
	Rect2i(5, 0, 2, 28), Rect2i(5, 17, 20, 2), Rect2i(36, 17, 19, 2), Rect2i(5, 26, 48, 2), Rect2i(29, 24, 3, 2),
	Rect2i(21, 12, 2, 5), Rect2i(47, 10, 2, 7), Rect2i(45, 10, 10, 2),
	Rect2i(16, 16, 1, 1), Rect2i(41, 16, 1, 1), Rect2i(52, 16, 1, 1), Rect2i(10, 24, 1, 2), Rect2i(43, 24, 2, 2),
	Rect2i(51, 24, 1, 2), Rect2i(41, 28, 2, 6), Rect2i(32, 32, 13, 2), Rect2i(11, 28, 2, 8), Rect2i(8, 34, 8, 2),
	Rect2i(8, 33, 1, 1), Rect2i(15, 33, 1, 1),
	Rect2i(16, 10, 4, 2), Rect2i(19, 12, 2, 2),  # arcade
	# Os acessos das masmorras ficam nas pontas: Fumaça a nordeste, Fios a leste e Gosma a sudoeste.
	Rect2i(53, 6, 2, 4), Rect2i(53, 26, 4, 2), Rect2i(3, 35, 5, 2),
]
const STONE_ROAD := Rect2i(29, 4, 3, 12)
const TRAINING := Rect2i(43, 5, 7, 5)
const GARDEN := Rect2i(38, 20, 4, 5)  # jardim da Tia Branca, encostado na casa
const FARM := Rect2i(23, 29, 9, 7)    # horta comunitária
const BUS_STOP := Rect2i(17, 28, 6, 3)  # vaga do ônibus, em frente ao terminal
const PIER := Rect2i(44, 32, 3, 2)
const LAKE_CENTER := Vector2(50.5, 32.9)
const LAKE_RADIUS := Vector2(6.2, 4.4)
## Pontos de pesca: [onde se fica, onde a boia cai].
const FISHING_SPOTS := [[Vector2i(46, 33), Vector2i(49, 33)], [Vector2i(45, 30), Vector2i(48, 30)],
	[Vector2i(44, 34), Vector2i(46, 34)], [Vector2i(47, 29), Vector2i(50, 30)]]
## Mata fechada em volta da vila.
const FOREST: Array[Rect2i] = [Rect2i(0, 0, 60, 3), Rect2i(0, 0, 3, 40), Rect2i(57, 0, 3, 40), Rect2i(0, 37, 60, 3),
	Rect2i(0, 0, 13, 9), Rect2i(0, 28, 5, 12), Rect2i(17, 36, 6, 4)]
const VILLAGE_TREES := 34
const DETAILS := 26

var region_id := ""
var area := "vila"
var size := SIZE
var spawn := SPAWN_CELL
var exits := {"salao": PORTAL_CELL, "arredores": GATE_CELL}
var npcs := NPC_CELLS
var enemy_cells: Array[Vector2i] = []
## Lugares das missões que mudam com o mapa: id do ponto -> célula (WildMap).
var marks := {}
var features := {}  # Vector2i -> {kind, used, ...}: baú, fonte ou Primordial
var resources := {}  # Vector2i -> id do ingrediente
var landmarks := {}  # Vector2i -> nome do ponto de interesse, para o mapa
var paths := {}  # Vector2i -> true
var plaza := {}
var water := {}
var shore := {}
var blocked := {}
var reserved := {}  # células em que nada pode ser sorteado
var fishing: Array = []  # pontos de pesca, no formato de FISHING_SPOTS
var places := {}    # id em places.json -> célula da frente da porta
var bar := {}       # o Bora Bora deste mapa: {cell, size, kind, art, path} (ver BarSite)
var houses: Array[Vector2i] = []  # canto superior esquerdo, 3x3
var trees: Array[Vector2i] = []   # canto superior esquerdo, 2x2
## Peças avulsas: {art, cell (canto superior esquerdo), size (células), frame, flat (no chão)}.
var props: Array[Dictionary] = []


static func generate(region: String, world_seed: int) -> VillageMap:
	var m := VillageMap.new()
	m.region_id = region
	m.size = VILLAGE_SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vila|%s|%d|%d" % [region, world_seed, Schema.GENERATOR_VERSION])
	m._fill(m.plaza, PLAZA)
	m._fill(m.plaza, STONE_ROAD)
	for road in ROADS:
		m._fill(m.paths, road)
	m._fill(m.paths, TRAINING)
	m._fill(m.paths, BUS_STOP)
	m._block(Rect2i(PORTAL_CELL - Vector2i(1, 1), Vector2i(3, 1)))
	m._place_buildings()
	m._add_lake(LAKE_CENTER, LAKE_RADIUS)
	m.fishing = FISHING_SPOTS
	for spot: Array in FISHING_SPOTS:
		m.reserved[spot[0]] = true
	m._furnish_village()
	m._place_spots()
	for cell: Vector2i in NPC_CELLS.values():
		m.blocked[cell] = true
	for cell: Vector2i in GUEST_CELLS.values():
		for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			m.reserved[cell + side] = true
	BarSite.place(m, world_seed)
	m._plant_forest()
	m._place_trees(rng, VILLAGE_TREES)
	m._place_details(rng)
	return m


## Põe na vila quem o grupo já encontrou.
func welcome(ids: Array) -> void:
	for id: String in ids:
		if GUEST_CELLS.has(id) and not npcs.has(id):
			npcs = npcs.duplicate()
			npcs[id] = GUEST_CELLS[id]
			blocked[npcs[id]] = true


func guests() -> Array:
	return GUEST_CELLS.keys().filter(func(id: String) -> bool: return npcs.has(id))


static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


static func center_of(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0


func is_free(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell) and not blocked.has(cell)


## Linha reta sem árvore ou parede no caminho. A água não atrapalha a visão.
func has_sight(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 4.0))
	for i in steps + 1:
		var cell := cell_of(from.lerp(to, float(i) / steps))
		if not is_free(cell) and not water.has(cell):
			return false
	return true


## Dá para encostar nesta célula andando pouco? Falso quando há uma parede no meio, mesmo
## que ela esteja perto em linha reta. As duas pontas podem ser ocupadas, como a de um baú.
func in_reach(from: Vector2i, to: Vector2i, steps := 6) -> bool:
	var seen := {from: true}
	var edge: Array[Vector2i] = [from]
	for i in steps + 1:
		var next: Array[Vector2i] = []
		for cell in edge:
			if cell == to:
				return true
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := cell + side
				if not seen.has(near) and (near == to or is_free(near)):
					seen[near] = true
					next.append(near)
		edge = next
	return false


## Células alcançáveis a pé a partir de uma célula.
## Célula livre mais próxima das ruínas a pelo menos esta distância da entrada.
func beside_ruins(distance: float) -> Vector2i:
	var ruins: Vector2i = exits.masmorra
	for cell: Vector2i in reachable_from(ruins):
		if cell.distance_to(ruins) >= distance:
			return cell
	return ruins


## Nível de uma criatura que nasce nesta célula.
func level_at(_cell: Vector2i) -> int:
	return 1


func reachable_from(start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + step
			if is_free(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


func _fill(target: Dictionary, rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			target[Vector2i(x, y)] = true


func _block(rect: Rect2i) -> void:
	_fill(blocked, rect)


## Caminho em L com duas células de largura: primeiro vertical, depois horizontal.
func _path(from: Vector2i, to: Vector2i) -> void:
	var low := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var high := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	_fill(paths, Rect2i(from.x, low.y, 2, high.y - low.y + 2))
	_fill(paths, Rect2i(low.x, to.y, high.x - low.x + 2, 2))


## Estabelecimentos de uma região. Os sem o campo region são da Vila Inicial, que
## é igual nas três regiões natais.
static func places_of(region: String, area := "vila") -> Array:
	var own := region if IslandMap.exists(region) else ""
	return DataRegistry.list_defs("places").filter(func(p: Dictionary) -> bool: return p.get("region", "") == own and p.get("area", "vila") == area)


## Constrói o que está em data/places.json e guarda a célula em frente a cada porta.
func _place_buildings() -> void:
	for place: Dictionary in places_of(region_id, area):
		var corner := to_cell(place.cell)
		var extent := to_cell(place.size)
		var solid := Rect2i(int(place.solid[0]), int(place.solid[1]), int(place.solid[2]), int(place.solid[3]))
		_block(Rect2i(corner + solid.position, solid.size))
		_fill(reserved, Rect2i(corner, extent + Vector2i(0, 1)))
		places[place.id] = corner + Vector2i(int(place.door), extent.y)
		if place.art == "casa":
			houses.append(corner)


## Pontos de interação de uma área (data/spots.json), com a mesma regra. Os sem
## o campo area são da vila.
static func spots_of(region: String, area := "vila") -> Array:
	var own := region if IslandMap.exists(region) else ""
	return DataRegistry.list_defs("spots").filter(func(s: Dictionary) -> bool: return s.region == own and s.get("area", "vila") == area)


## Põe as peças novas dos pontos de interação e guarda o lugar dos segredos.
func _place_spots() -> void:
	for spot: Dictionary in spots_of(region_id, area):
		if spot.has("art"):
			_solid_prop(spot.art, to_cell(spot.cell), to_cell(spot.size))
			_fill(reserved, Rect2i(to_cell(spot.cell), to_cell(spot.size) + Vector2i(0, 1)))
		elif spot.has("cell"):
			reserved[to_cell(spot.cell)] = true


static func to_cell(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))


func _prop(art: String, cell: Vector2i, extent := Vector2i.ONE, frame := 0, flat := false) -> void:
	props.append({"art": art, "cell": cell, "size": extent, "frame": frame, "flat": flat})


## Peça que bloqueia a linha de baixo do desenho.
func _solid_prop(art: String, cell: Vector2i, extent := Vector2i.ONE, frame := 0) -> void:
	_prop(art, cell, extent, frame)
	_block(Rect2i(cell.x, cell.y + extent.y - 1, extent.x, 1))


func _furnish_village() -> void:
	# Praça
	_prop("monumento", Vector2i(29, 18), Vector2i(3, 4))
	_block(Rect2i(29, 20, 3, 2))
	for cell: Vector2i in [Vector2i(25, 16), Vector2i(35, 16), Vector2i(25, 22), Vector2i(35, 22)]:
		_solid_prop("lanterna", cell, Vector2i(1, 2))
	_solid_prop("boneco_treino", Vector2i(25, 18), Vector2i(1, 2))  # o boneco da Vó Mulesta
	_solid_prop("banco", Vector2i(20, 21), Vector2i(2, 1))
	# Terminal: placa, banco de espera, lampião e o ônibus na vaga
	_solid_prop("viagem/rota", Vector2i(21, 23), Vector2i(2, 2))
	_solid_prop("viagem/banco", Vector2i(14, 28), Vector2i(2, 2))
	_solid_prop("viagem/poste", Vector2i(16, 28), Vector2i(1, 2))
	_prop("viagem/onibus_parado", BUS_STOP.position, BUS_STOP.size)
	_block(Rect2i(BUS_STOP.position + Vector2i(0, 1), BUS_STOP.size - Vector2i(0, 1)))
	# Portão: só os postes bloqueiam, e a mata fecha a estrada depois dele.
	_prop("portao_arredores", Vector2i(4, 8), Vector2i(4, 3))
	_block(Rect2i(4, 10, 1, 1))
	_block(Rect2i(7, 10, 1, 1))
	_block(Rect2i(5, 0, 2, GATE_TOP))
	for x: int in [3, 8, 9, 10, 11, 12]:
		_solid_prop("cerca", Vector2i(x, 10))
	# Oficinas e comércio
	_solid_prop("bigorna", Vector2i(12, 16))
	_solid_prop("detalhes", Vector2i(18, 15), Vector2i.ONE, 5)
	_solid_prop("detalhes", Vector2i(45, 15), Vector2i.ONE, 1)
	_solid_prop("detalhes", Vector2i(7, 23), Vector2i.ONE, 5)
	_solid_prop("detalhes", Vector2i(13, 23), Vector2i.ONE, 6)
	_solid_prop("detalhes", Vector2i(49, 15), Vector2i.ONE, 6)
	_solid_prop("detalhes", Vector2i(55, 15), Vector2i.ONE, 5)
	_solid_prop("detalhes", Vector2i(36, 31), Vector2i.ONE, 6)
	# Campo de treinamento
	for x: int in [44, 46, 48]:
		_solid_prop("boneco_treino", Vector2i(x, 5), Vector2i(1, 2))
	_solid_prop("suporte_armas", Vector2i(50, 7), Vector2i(2, 2))
	_fill(reserved, Rect2i(50, 7, 2, 2))
	# Jardim e hortas
	_fence(GARDEN, Vector2i(40, 24), true)
	for x: int in [39, 40, 41]:
		_prop("horta", Vector2i(x, 22), Vector2i.ONE, x - 39, true)
	_solid_prop("detalhes", Vector2i(39, 21), Vector2i.ONE, 1)
	_solid_prop("detalhes", Vector2i(41, 21), Vector2i.ONE, 1)
	_fence(FARM, Vector2i(31, 32))
	for y: int in [30, 31, 33, 34]:
		for x in range(24, 30):
			_prop("horta", Vector2i(x, y), Vector2i.ONE, (0 if y < 32 else 2) + (0 if x < 27 else 1), true)
	_solid_prop("espantalho", Vector2i(27, 31), Vector2i(1, 2))
	# Píer: anda-se por cima, mas a água continua embaixo dele.
	_prop("pesca/pier", PIER.position, PIER.size, 0, true)
	for y in range(PIER.position.y, PIER.end.y):
		for x in range(PIER.position.x, PIER.end.x):
			blocked.erase(Vector2i(x, y))
	_fill(reserved, PIER)
	for plant: Array in [[52, 29, 0], [54, 34, 1], [48, 35, 0], [46, 29, 2], [55, 30, 2], [47, 35, 2], [53, 35, 3]]:
		_prop("pesca/plantas_lago", Vector2i(plant[0], plant[1] - 1), Vector2i(1, 2), plant[2])


## Cerca em volta de uma área, com uma passagem. Encostada numa casa, o lado
## direito fica por conta da parede.
func _fence(rect: Rect2i, gate: Vector2i, against_house := false) -> void:
	_fill(reserved, rect)
	var last := rect.end - Vector2i.ONE
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var row := y == rect.position.y or y == last.y
			var column := x == rect.position.x or (x == last.x and not against_house)
			if cell == gate:
				_prop("cerca", cell, Vector2i.ONE, 3)
			elif row or column:
				_solid_prop("cerca", cell, Vector2i.ONE, 2 if row and column else (0 if row else 1))


func _add_lake(center: Vector2, radius: Vector2) -> void:
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			var d := ((Vector2(cell) - center) / radius).length()
			if d <= 1.0 and not paths.has(cell):
				water[cell] = true
				blocked[cell] = true
			if d <= 1.45:
				shore[cell] = true


func _place_trees(rng: RandomNumberGenerator, amount: int) -> void:
	var tries := 0
	var goal := trees.size() + amount
	while trees.size() < goal and tries < 1500:
		tries += 1
		var corner := Vector2i(rng.randi_range(0, size.x - 2), rng.randi_range(0, size.y - 2))
		if _tree_fits(corner):
			trees.append(corner)
			_block(Rect2i(corner + Vector2i(0, 1), Vector2i(2, 1)))


## Árvores guardam uma célula de folga do que já existe, então não fecham passagem.
func _tree_fits(corner: Vector2i) -> bool:
	for y in range(-1, 3):
		for x in range(-1, 3):
			var cell := corner + Vector2i(x, y)
			if blocked.has(cell) or paths.has(cell) or plaza.has(cell) or reserved.has(cell):
				return false
	for house in houses:
		if Rect2i(house, Vector2i(3, 3)).intersects(Rect2i(corner, Vector2i(2, 2))):
			return false
	return true


## Fecha as bordas: a mata inteira bloqueia, e as copas se cobrem em fileiras
## desencontradas. A copa pode passar da mata, mas nunca cobre uma rua.
func _plant_forest() -> void:
	var woods := {}
	for rect in FOREST:
		_fill(woods, rect)
	for cell: Vector2i in woods.keys():
		if paths.has(cell) or plaza.has(cell) or water.has(cell) or reserved.has(cell):
			woods.erase(cell)
	for y in range(-1, size.y - 1):
		for x in range(-(y & 1), size.x, 2):
			var corner := Vector2i(x, y)
			var trunk := [corner + Vector2i(0, 1), corner + Vector2i.ONE]
			if trunk.all(func(c: Vector2i) -> bool: return woods.has(c) or c.x < 0 or c.x >= size.x) \
					and not paths.has(corner) and not paths.has(corner + Vector2i(1, 0)):
				trees.append(corner)
	for cell: Vector2i in woods:
		blocked[cell] = true


## Arbustos, pedras e tocos soltos, com folga em volta para não fechar passagem.
func _place_details(rng: RandomNumberGenerator) -> void:
	var placed := 0
	for tries in 1500:
		if placed >= DETAILS:
			return
		var cell := Vector2i(rng.randi_range(1, size.x - 2), rng.randi_range(1, size.y - 2))
		var frame := rng.randi_range(0, 4)
		var clear := true
		for y in range(-1, 2):
			for x in range(-1, 2):
				var c := cell + Vector2i(x, y)
				clear = clear and not (blocked.has(c) or paths.has(c) or plaza.has(c) or reserved.has(c))
		if clear:
			_solid_prop("detalhes", cell, Vector2i.ONE, frame)
			placed += 1
