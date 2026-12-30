class_name WildMap
extends VillageMap
## Módulo 04 — arredores da vila: trilha, lagos, árvores e pontos de criaturas.
## Usa as mesmas regras de VillageMap; muda a cada região e seed.

const ENTRY_CELL := Vector2i(45, 15)
const WILD_TREES := 70
const ENEMIES := 12
const ENTRY_CLEARANCE := 11.0  # distância mínima, em células, entre a entrada e as criaturas
const BAR_CLEARANCE := 4.0  # nada espera na porta do bar
const ENEMY_SPACING := 5.0
const RESOURCES := 16
const RESOURCE_SPACING := 4.0
const LAIR := "giz_toca"  # onde a gosma que roubou o giz espera, no fim da trilha
const LAIR_AT := 0.85
const BIG_LAIR := "gosmona"  # e a gosma gigante de Pé na Estrada, no meio dela
const BIG_AT := 0.5


static func generate(region: String, world_seed: int) -> VillageMap:
	var m := WildMap.new()
	m.region_id = region
	m.area = "arredores"
	m.spawn = ENTRY_CELL + Vector2i(-2, 0)
	m.exits = {"vila": ENTRY_CELL}
	m.npcs = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("arredores|%s|%d|%d" % [region, world_seed, Schema.WORLD_SEED_SALT])
	var from := ENTRY_CELL
	var trail: Array[Vector2i] = [from]
	for x: int in [34, 22, 10]:
		var to := Vector2i(x, rng.randi_range(5, SIZE.y - 7))
		m._path(Vector2i(to.x, from.y), to)
		m._path(from, Vector2i(to.x, from.y))
		m._walk(trail, Vector2i(to.x, from.y))
		m._walk(trail, to)
		from = to
	m.exits["masmorra"] = from  # as ruínas ficam no fim da trilha
	for x: int in [15, 28]:
		m._add_lake(Vector2(x, 7 if rng.randf() < 0.5 else 25),
			Vector2(rng.randf_range(2.5, 4.0), rng.randf_range(2.0, 3.2)))
	for spot: Dictionary in spots_of(region, "arredores"):
		if spot.has("trail"):
			m.marks[spot.id] = trail[int(float(spot.trail) * (trail.size() - 1))]
	m.marks[LAIR] = trail[int(LAIR_AT * (trail.size() - 1))]
	m.marks[BIG_LAIR] = trail[int(BIG_AT * (trail.size() - 1))]
	BarSite.place(m, world_seed)
	m._place_trees(rng, WILD_TREES)
	m._place_enemies(rng)
	m._place_resources(world_seed)
	return m


## Anota, célula por célula, o meio da trilha até `to`.
func _walk(trail: Array[Vector2i], to: Vector2i) -> void:
	while trail[-1] != to:
		var left := to - trail[-1]
		trail.append(trail[-1] + (Vector2i(signi(left.x), 0) if left.x != 0 else Vector2i(0, signi(left.y))))


## O nível das criaturas sobe conforme a trilha se afasta da vila.
func level_at(cell: Vector2i) -> int:
	return 1 + int((ENTRY_CELL.x - cell.x) / 16.0)


func _place_enemies(rng: RandomNumberGenerator) -> void:
	var open: Array = reachable_from(spawn).keys()
	var tries := 0
	while enemy_cells.size() < ENEMIES and tries < 2000:
		tries += 1
		var cell: Vector2i = open[rng.randi_range(0, open.size() - 1)]
		if cell.distance_to(ENTRY_CELL) < ENTRY_CLEARANCE or cell.distance_to(places.get(BarSite.PLACE, ENTRY_CELL)) < BAR_CLEARANCE:
			continue
		if enemy_cells.all(func(c: Vector2i) -> bool: return c.distance_to(cell) >= ENEMY_SPACING):
			enemy_cells.append(cell)


## Sorteio próprio, para não mudar o resto do mapa. Todo ingrediente aparece ao
## menos uma vez; os que sobram repetem a lista embaralhada.
func _place_resources(world_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("recursos|%s|%d|%d" % [region_id, world_seed, Schema.WORLD_SEED_SALT])
	var kinds := Array(DataRegistry.list_ids("ingredients"))
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kind: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = kind
	var open: Array = reachable_from(spawn).keys()
	var tries := 0
	while resources.size() < RESOURCES and tries < 4000:
		tries += 1
		var cell: Vector2i = open[rng.randi_range(0, open.size() - 1)]
		if paths.has(cell) or exits.values().any(func(c: Vector2i) -> bool: return c.distance_to(cell) < RESOURCE_SPACING):
			continue
		if resources.keys().all(func(c: Vector2i) -> bool: return c.distance_to(cell) >= RESOURCE_SPACING):
			resources[cell] = kinds[resources.size() % kinds.size()]
