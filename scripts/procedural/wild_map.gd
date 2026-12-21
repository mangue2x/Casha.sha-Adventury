class_name WildMap
extends VillageMap
## Módulo 04 — arredores da vila: trilha, lagos, árvores e pontos de criaturas.
## Usa as mesmas regras de VillageMap; muda a cada região e seed.

const ENTRY_CELL := Vector2i(45, 15)
const WILD_TREES := 70
const ENEMIES := 12
const ENTRY_CLEARANCE := 11.0  # distância mínima, em células, entre a entrada e as criaturas
const ENEMY_SPACING := 5.0


static func generate(region: String, world_seed: int) -> VillageMap:
	var m := WildMap.new()
	m.region_id = region
	m.area = "arredores"
	m.spawn = ENTRY_CELL + Vector2i(-2, 0)
	m.exits = {"vila": ENTRY_CELL}
	m.npcs = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("arredores|%s|%d|%d" % [region, world_seed, Schema.GENERATOR_VERSION])
	var from := ENTRY_CELL
	for x: int in [34, 22, 10]:
		var to := Vector2i(x, rng.randi_range(5, SIZE.y - 7))
		m._path(Vector2i(to.x, from.y), to)
		m._path(from, Vector2i(to.x, from.y))
		from = to
	for x: int in [15, 28]:
		m._add_lake(Vector2(x, 7 if rng.randf() < 0.5 else 25),
			Vector2(rng.randf_range(2.5, 4.0), rng.randf_range(2.0, 3.2)))
	m._place_trees(rng, WILD_TREES)
	m._place_enemies(rng)
	return m


func _place_enemies(rng: RandomNumberGenerator) -> void:
	var open: Array = reachable_from(spawn).keys()
	var tries := 0
	while enemy_cells.size() < ENEMIES and tries < 2000:
		tries += 1
		var cell: Vector2i = open[rng.randi_range(0, open.size() - 1)]
		if cell.distance_to(ENTRY_CELL) < ENTRY_CLEARANCE:
			continue
		if enemy_cells.all(func(c: Vector2i) -> bool: return c.distance_to(cell) >= ENEMY_SPACING):
			enemy_cells.append(cell)
