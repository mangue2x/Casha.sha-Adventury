class_name ExpeditionArt
extends RefCounted
## Módulo 09 — cenário das expedições: piso, paredes, luzes e saídas.
## Cada masmorra tem as mesmas peças na sua pasta, então trocar a arte é só
## trocar os arquivos.

const FOLDER := "res://assets/masmorras/%s/%s.png"
const ORDER := "res://assets/tilesets/ardor/manifest.json"  # a ordem dos encaixes é igual em todos
const SPARE_ROW := 6  # linha do piso com três variações do meio
const PILLAR := Color(1.5, 1.45, 1.6)
const NEIGHBORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


static func piece(map: DungeonMap, name: String) -> Texture2D:
	return load(FOLDER % [map.definition().art, name])


static func build_ground(map: DungeonMap, parent: Node) -> void:
	var back := ColorRect.new()
	back.color = Color("120d1c")
	back.size = Vector2(map.size * VillageMap.TILE)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	_build_floor(map, parent)
	_build_walls(map, parent)


static func _build_floor(map: DungeonMap, parent: Node) -> void:
	var source := TileSetAtlasSource.new()
	source.texture = piece(map, "piso")
	source.texture_region_size = Vector2i(VillageMap.TILE, VillageMap.TILE)
	var tiles := TileSet.new()
	tiles.tile_size = source.texture_region_size
	tiles.add_source(source, 0)
	var spots := {}
	var masks: Array = JSON.parse_string(FileAccess.get_file_as_string(ORDER)).masks
	for i in masks.size():
		spots[int(masks[i])] = Vector2i(i % 8, floori(i / 8.0))
		source.create_tile(spots[int(masks[i])])
	for i in 3:
		source.create_tile(Vector2i(i, SPARE_ROW))
	var layer := TileMapLayer.new()
	layer.tile_set = tiles
	parent.add_child(layer)
	for cell: Vector2i in map.plaza:
		var mask := _mask(map.plaza, cell)
		var spare := _pick(cell, 18)
		layer.set_cell(cell, 0, Vector2i(spare, SPARE_ROW) if mask == 255 and spare < 3 else spots[mask])
	for room in map.rooms:
		_scatter(map, room, parent)
		if room.kind == "chefe" and ResourceLoader.exists(FOLDER % [map.definition().art, "arena"]):
			var arena := _sprite(piece(map, "arena"), room.rect.position, parent)
			arena.position = Vector2(room.rect.position * 2 + room.rect.size) * VillageMap.TILE / 2.0


static func _build_walls(map: DungeonMap, parent: Node) -> void:
	var walls := {}
	for cell: Vector2i in map.plaza:
		for step in NEIGHBORS:
			if not map.plaza.has(cell + step):
				walls[cell + step] = true
	var inside := {}  # colunas e blocos no meio do salão ficam mais claros que o chão
	for room in map.rooms:
		inside.merge(room.holes)
	for cell: Vector2i in walls:
		var front: bool = map.plaza.has(cell + Vector2i.DOWN)
		var kind := "parede_frente" if front else "parede_topo"
		var wall := _sprite(piece(map, kind + ("_2" if _pick(cell, 5) == 0 else "")), cell, parent)
		if inside.has(cell):
			wall.modulate = PILLAR
		if front and _pick(cell, 7) == 1:
			_add_light(piece(map, "luz"), cell, parent)


static func _add_light(texture: Texture2D, cell: Vector2i, parent: Node) -> void:
	var s := _sprite(texture, cell, parent)
	s.hframes = 4
	Glow.add(s, Vector2.ZERO)
	var t := s.create_tween().set_loops()
	t.tween_property(s, "frame", 3, 0.5).from(0)
	t.tween_interval(0.16)


## Enfeites nos cantos da sala, sem colisão.
static func _scatter(map: DungeonMap, room: Dictionary, parent: Node) -> void:
	var inner: Rect2i = room.rect
	var spots: Array = [inner.position, inner.end - Vector2i.ONE, Vector2i(inner.end.x - 1, inner.position.y),
		Vector2i(inner.position.x, inner.end.y - 1)]
	# Sala maior, mais coisas encostadas na parede de cima, longe das passagens.
	for x in range(inner.position.x + 3, inner.end.x - 3, 4):
		spots.append(Vector2i(x, inner.position.y))
	for cell: Vector2i in spots:
		var by_door: bool = room.doors.any(func(d: Vector2i) -> bool: return d.distance_to(cell) < 2.0)
		if map.plaza.has(cell) and not by_door and _pick(cell, 2) == 0:
			var s := _sprite(piece(map, "objetos"), cell, parent)
			s.hframes = 3
			s.frame = _pick(cell + Vector2i(7, 3), 3)


## Troca o portal comum pela escada ou pelo portal de retorno.
static func dress_exit(portal: Sprite2D, id: String) -> void:
	if id == "descer":
		portal.texture = load(FOLDER % ["comum", "escada"])
		portal.hframes = 1
		# É um buraco no chão: a base fica acima do desenho para ninguém passar por trás.
		portal.position.y -= VillageMap.TILE
		portal.offset = Vector2(0, VillageMap.TILE)
	elif id == "retorno":
		portal.texture = load(FOLDER % ["comum", "portal_retorno"])
		portal.offset = Vector2(0, -16)


static func _sprite(texture: Texture2D, cell: Vector2i, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.position = VillageMap.center_of(cell)
	parent.add_child(s)
	return s


## Sorteio fixo por célula, para o cenário não mudar ao ser refeito.
static func _pick(cell: Vector2i, amount: int) -> int:
	return hash(cell) % amount


## Vizinhos iguais em bits. Um canto só conta se os dois lados dele contarem.
static func _mask(cells: Dictionary, cell: Vector2i) -> int:
	return preload("res://scripts/ui/village_scene.gd").mask_for(cells, cell)
