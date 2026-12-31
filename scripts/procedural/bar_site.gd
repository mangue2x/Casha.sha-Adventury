class_name BarSite
extends RefCounted
## Módulo 04 — lugar do Bora Bora em cada mapa aberto. Os mapas de desenho fixo
## têm um marcador em data/bars.json; os outros ganham uma área reservada junto do
## caminho principal, antes das árvores. Onde o bar não cabe, entra o quiosque.

const PLACE := "bora_bora"
## Tamanho em células, linhas de cima que não bloqueiam (o telhado) e coluna da porta.
const KINDS := {"bar": {"size": Vector2i(5, 4), "roof": 1, "door": 2}, "quiosque": {"size": Vector2i(3, 3), "roof": 1, "door": 1}}
## Fachada de cada região; as outras usam o telhado de palha.
const FRONTS := {"igarasselva": "folhas", "woodlist_old_town": "cobre"}
const CORNER := 2       # células que podem ficar presas atrás da parede
const NEAR_SPAWN := 14.0  # até onde o bar procura lugar, contado da entrada
const RETURN_CLEARANCE := Vector2i(3, 4)


## Põe o bar no mapa: bloqueia as paredes, reserva a frente e guarda a porta em
## map.places. Quem chama ainda não sorteou árvores nem criaturas.
static func place(map: VillageMap, from_seed: int) -> void:
	var mark := DataRegistry.get_def("bars", mark_id(map))
	if not mark.is_empty() and _fits(map, VillageMap.to_cell(mark.cell), mark.kind):
		_build(map, VillageMap.to_cell(mark.cell), mark.kind)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bora|%s|%s|%d|%d" % [map.region_id, map.area, from_seed, Schema.WORLD_SEED_SALT])
	for on_route: bool in [true, false]:
		for kind: String in KINDS:
			var spots := _spots(map, kind, on_route)
			var close := mini(spots.size(), 8)
			while close > 0:  # sorteia entre os oito mais perto; o que não serve sai da lista
				var pick := rng.randi_range(0, close - 1)
				if _fits(map, spots[pick], kind):
					_build(map, spots[pick], kind)
					return
				spots.remove_at(pick)
				close = mini(spots.size(), 8)
	GameLog.error("world", "Bora Bora sem lugar em %s, %s" % [map.region_id, map.area])


static func mark_id(map: VillageMap) -> String:
	return "%s_%s" % [map.region_id, map.area] if IslandMap.exists(map.region_id) else map.area


## Cantos possíveis, do mais perto da entrada para o mais longe.
static func _spots(map: VillageMap, kind: String, on_route: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(1, map.size.y - 5):
		for x in range(1, map.size.x - 5):
			var corner := Vector2i(x, y)
			var door := door_of(corner, kind)
			if on_route and door.distance_squared_to(map.spawn) > NEAR_SPAWN * NEAR_SPAWN:
				continue
			if on_route and not (map.paths.has(door) or map.paths.has(door + Vector2i.DOWN) or map.plaza.has(door + Vector2i.DOWN)):
				continue
			if _is_clear(map, corner, kind):
				out.append(corner)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return door_of(a, kind).distance_squared_to(map.spawn) < door_of(b, kind).distance_squared_to(map.spawn))
	return out


static func door_of(corner: Vector2i, kind: String) -> Vector2i:
	return corner + Vector2i(KINDS[kind].door, KINDS[kind].size.y)


## Nada por baixo da construção nem na frente dela.
static func _is_clear(map: VillageMap, corner: Vector2i, kind: String) -> bool:
	var extent: Vector2i = KINDS[kind].size
	if map.area == "arredores" and map.exits.has("vila"):
		var entry: Vector2i = map.exits.vila
		var approach := Rect2i(entry - RETURN_CLEARANCE, RETURN_CLEARANCE * 2 + Vector2i.ONE)
		if Rect2i(corner, extent + Vector2i.DOWN).intersects(approach):
			return false  # o telhado e a porta do bar ficam fora da entrada e da área do portal
	for y in extent.y + 1:
		for x in extent.x:
			var cell := corner + Vector2i(x, y)
			if y == extent.y:
				if not map.is_free(cell):
					return false
			elif y >= KINDS[kind].roof and (not map.is_free(cell) or map.paths.has(cell) or map.plaza.has(cell) or map.reserved.has(cell)):
				return false
	return true


## Cabe sem cortar o caminho de ninguém: tudo que se alcançava a pé continua ao
## alcance, e a porta também. Só um cantinho atrás do bar pode se perder.
static func _fits(map: VillageMap, corner: Vector2i, kind: String) -> bool:
	if not _is_clear(map, corner, kind):
		return false
	var walls := {}
	map._fill(walls, solid_of(corner, kind))
	if walls.has(map.spawn):
		return false
	map.blocked.merge(walls)
	var seen := map.reachable_from(map.spawn)
	var fits: bool = seen.has(door_of(corner, kind))
	# O que ficasse cortado encostaria na parede: basta olhar em volta dela.
	var around := solid_of(corner, kind).grow(1)
	for y in range(around.position.y, around.end.y):
		for x in range(around.position.x, around.end.x):
			var cell := Vector2i(x, y)
			if fits and map.is_free(cell) and not seen.has(cell) and map.reachable_from(cell).size() > CORNER:
				fits = false
	for cell: Vector2i in walls:
		map.blocked.erase(cell)
	return fits


static func solid_of(corner: Vector2i, kind: String) -> Rect2i:
	var roof: int = KINDS[kind].roof
	return Rect2i(corner + Vector2i(0, roof), KINDS[kind].size - Vector2i(0, roof))


static func _build(map: VillageMap, corner: Vector2i, kind: String) -> void:
	var extent: Vector2i = KINDS[kind].size
	map._block(solid_of(corner, kind))
	map._fill(map.reserved, Rect2i(corner, extent + Vector2i(0, 1)))
	map.places[PLACE] = door_of(corner, kind)
	var front: String = FRONTS.get(map.region_id, "palha")
	map.bar = {"cell": corner, "size": extent, "kind": kind, "art": "" if DataRegistry.get_def("bars", mark_id(map)).get("drawn", false) else "bora/" + front + ("_quiosque" if kind == "quiosque" else "")}
	_join(map, map.places[PLACE])


## Abre um caminho de terra da porta até a rua mais próxima, por onde se anda.
static func _join(map: VillageMap, door: Vector2i) -> void:
	map.bar["path"] = []
	var came := {door: door}
	var queue: Array[Vector2i] = [door]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if map.paths.has(cell) or map.plaza.has(cell):
			while cell != door:
				cell = came[cell]
				map.paths[cell] = true
				map.reserved[cell] = true
				map.bar.path.append(cell)
			return
		for step: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			if map.is_free(cell + step) and not came.has(cell + step):
				came[cell + step] = cell
				queue.append(cell + step)
