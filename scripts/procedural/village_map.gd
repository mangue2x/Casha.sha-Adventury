class_name VillageMap
extends RefCounted
## Módulo 04 — vila inicial. A praça, o portal e o lugar dos moradores são
## fixos; casas, lago e árvores variam com a seed da campanha.
## Mesma seed, região e Schema.GENERATOR_VERSION geram sempre a mesma vila.

const TILE := 16
const SIZE := Vector2i(48, 32)
const PLAZA := Rect2i(20, 13, 8, 6)
const PORTAL_CELL := Vector2i(24, 4)
const SPAWN_CELL := Vector2i(24, 8)
const GATE_CELL := Vector2i(2, 15)  # saída para os arredores
const NPC_CELLS := {"seu_tonho": Vector2i(21, 12), "dona_zefinha": Vector2i(28, 17)}
const HOUSE_SLOTS: Array[Vector2i] = [
	Vector2i(8, 6), Vector2i(36, 6), Vector2i(8, 21), Vector2i(21, 23), Vector2i(14, 11)]
const TREES := 46

var region_id := ""
var area := "vila"
var spawn := SPAWN_CELL
var exits := {"salao": PORTAL_CELL, "arredores": GATE_CELL}
var npcs := NPC_CELLS
var enemy_cells: Array[Vector2i] = []
var features := {}  # Vector2i -> {kind, used, ...}: baú, fonte ou Primordial
var resources := {}  # Vector2i -> id do ingrediente
var landmarks := {}  # Vector2i -> nome do ponto de interesse, para o mapa
var paths := {}  # Vector2i -> true
var plaza := {}
var water := {}
var shore := {}
var blocked := {}
var houses: Array[Vector2i] = []  # canto superior esquerdo, 3x3
var trees: Array[Vector2i] = []   # canto superior esquerdo, 2x2


static func generate(region: String, world_seed: int) -> VillageMap:
	var m := VillageMap.new()
	m.region_id = region
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vila|%s|%d|%d" % [region, world_seed, Schema.GENERATOR_VERSION])
	m._fill(m.plaza, PLAZA)
	m._path(PORTAL_CELL + Vector2i(0, 1), Vector2i(24, 13))
	m._path(GATE_CELL, Vector2i(PLAZA.position.x, GATE_CELL.y))
	m._place_houses(rng)
	m._add_lake(Vector2(38 + rng.randi_range(-1, 1), 24 + rng.randi_range(-1, 1)),
		Vector2(rng.randf_range(4.0, 6.0), rng.randf_range(2.6, 4.0)))
	m._block(Rect2i(PORTAL_CELL - Vector2i(1, 1), Vector2i(3, 1)))
	for cell: Vector2i in NPC_CELLS.values():
		m.blocked[cell] = true
	m._place_trees(rng, TREES)
	return m


static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


static func center_of(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0


func is_free(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SIZE).has_point(cell) and not blocked.has(cell)


## Linha reta sem árvore ou parede no caminho. A água não atrapalha a visão.
func has_sight(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 4.0))
	for i in steps + 1:
		var cell := cell_of(from.lerp(to, float(i) / steps))
		if not is_free(cell) and not water.has(cell):
			return false
	return true


## Células alcançáveis a pé a partir de uma célula.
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


func _place_houses(rng: RandomNumberGenerator) -> void:
	for slot in HOUSE_SLOTS:
		var corner := slot + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
		houses.append(corner)
		# O telhado fica na frente de quem passa atrás; só as duas linhas de baixo bloqueiam.
		_block(Rect2i(corner + Vector2i(0, 1), Vector2i(3, 2)))
		var door := corner + Vector2i(1, 3)
		var turn := door
		if door.y > PLAZA.end.y:
			# Casa ao sul da praça: o caminho contorna a parede antes de subir.
			turn = Vector2i(corner.x + 3, door.y)
			_path(door, turn)
		_path(turn, Vector2i(PLAZA.position.x if corner.x < 24 else PLAZA.end.x - 1, 15))


func _add_lake(center: Vector2, radius: Vector2) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var cell := Vector2i(x, y)
			var d := ((Vector2(cell) - center) / radius).length()
			if d <= 1.0 and not paths.has(cell):
				water[cell] = true
				blocked[cell] = true
			if d <= 1.45:
				shore[cell] = true


func _place_trees(rng: RandomNumberGenerator, amount: int) -> void:
	var tries := 0
	while trees.size() < amount and tries < 1500:
		tries += 1
		var corner := Vector2i(rng.randi_range(0, SIZE.x - 2), rng.randi_range(0, SIZE.y - 2))
		if _tree_fits(corner):
			trees.append(corner)
			_block(Rect2i(corner + Vector2i(0, 1), Vector2i(2, 1)))


## Árvores guardam uma célula de folga do que já existe, então não fecham passagem.
func _tree_fits(corner: Vector2i) -> bool:
	for y in range(-1, 3):
		for x in range(-1, 3):
			var cell := corner + Vector2i(x, y)
			if blocked.has(cell) or paths.has(cell) or plaza.has(cell):
				return false
	for house in houses:
		if Rect2i(house, Vector2i(3, 3)).intersects(Rect2i(corner, Vector2i(2, 2))):
			return false
	return true
