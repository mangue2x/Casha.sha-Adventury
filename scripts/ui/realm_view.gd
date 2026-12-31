class_name RealmView
extends Node2D
## Módulo 09 — base do desenho dos domínios de chefe (boss_domain.gd). Piso, paredes
## e avisos ficam atrás dos atores; os corpos altos entram na mesma ordem deles; o
## resto vai na frente. Só lê o estado do domínio.
const END_TIME := 1.0
const FOLLOW := 0.1        # quanto o amigo continua sem estado novo do anfitrião
const BAD := Color("ff5a4a")
const GOOD := Color("8dffbe")

var kind := ""
var sizes := {}            # folha -> tamanho do quadro
var floor_layer := Node2D.new()
var warn_marks := WarnMarks.new()  # avisos dos golpes, pedidos em _ground
var _dt := 0.0
var clock := 0.0
var scene: DomainScene
var _room := Rect2i()
var _area := Rect2()
var _closing := 0.0
var _shown := false
var _decor: Array = []     # {id, frame, pos} preso à parede de cima; pos é o pé
var _told := 0.0
var _extra := 0.0          # tempo corrido desde o último estado do anfitrião
var _props := {}           # corpos altos: nome -> Sprite2D
var _used := {}
var _actors: Node2D
var _combat: GameModule
var _domain
var _textures := {}


func install(ground: Node2D, actors: Node2D, combat: GameModule) -> void:
	_actors = actors
	_combat = combat
	_domain = combat.domain
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)
	floor_layer.add_child(warn_marks)


func closing() -> float:
	return _closing


## O chefe crescido na entrada.
func entrance() -> Dictionary:
	return {"tex": load("res://assets/creatures/%s.png" % kind), "frame": 5 + int(clock * 8.0) % 2} if _shown else {}


## O estado dos poderes, ou null antes de o domínio valer.
func realm() -> RefCounted:
	var now: RefCounted = _domain.boss.realm
	return now if _shown and now != null and now.KIND == kind and _domain.intro <= 0.0 and now.area.has_area() else null


## Segundos de domínio, sem saltos entre dois estados da rede.
func now(state: RefCounted) -> float:
	return state.time + _extra


func refresh(dt: float, world: GameModule) -> void:
	var on: bool = _domain.kind(_domain.owner) == kind and _domain.room.has_area()
	if on and not _shown:
		_room = _domain.room
		_area = Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE)
		_closing = 0.0
		_decor = arrange(world.map, _room)
	elif _shown and not on:
		_closing = END_TIME if _domain.owner == "" else 0.0
	_shown = on
	_closing = maxf(0.0, _closing - dt)
	_used.clear()
	_dt = dt
	if _domain.clash <= 0.0:
		clock += dt
	var state := realm()
	if state != null:
		_extra = 0.0 if state.time != _told or _domain.clash > 0.0 else minf(FOLLOW, _extra + dt)
		_told = state.time
		_stand(state)
	for id: String in _props.keys():
		if not _used.has(id):
			_props[id].queue_free()
			_props.erase(id)
	visible = on or _closing > 0.0
	floor_layer.visible = visible
	floor_layer.queue_redraw()
	queue_redraw()


# --- Cada domínio diz o seu


## O que fica preso à parede de cima: [[folha, quadro, lugar de 0 a 1, casas]...].
func pieces() -> Array:
	return []


func _stand(_state: RefCounted) -> void:
	pass


func _ground(_state: RefCounted) -> void:
	pass


func _above(_state: RefCounted) -> void:
	pass


## Desenho do chão sem poder nenhum, por cima do piso.
func _carpet() -> void:
	pass


func _tile(_cell: Vector2i) -> int:
	return 0


# --- Peças


func arrange(map: VillageMap, room: Rect2i) -> Array:
	var out: Array = []
	var row := room.position.y - 1
	var taken := {}
	for piece: Array in pieces():
		var wide: int = piece[3]
		var goal := room.position.x + int((room.size.x - wide) * float(piece[2]))
		for away in room.size.x:
			var fit := -1
			for x: int in [goal - away, goal + away]:
				if fit < 0 and x >= room.position.x and x + wide <= room.end.x and range(x, x + wide).all(func(i: int) -> bool:
						return not taken.has(i) and not map.plaza.has(Vector2i(i, row))):
					fit = x
			if fit >= 0 and away < 6:
				for i in wide:
					taken[fit + i] = true
				out.append({"id": piece[0], "frame": piece[1], "pos": Vector2((fit + wide / 2.0) * VillageMap.TILE, room.position.y * VillageMap.TILE + 2.0)})
			if fit >= 0:
				break
	return out


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://assets/dominios/%s/%s.png" % [kind, id])
	return _textures[id]


func _region(id: String, frame: int) -> Rect2:
	var tex := _tex(id)
	var size: Vector2 = sizes.get(id, tex.get_size())
	var columns := maxi(1, int(tex.get_width() / size.x))
	return Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * size, size)


## Um quadro centrado no ponto.
func _stamp(on: Node2D, id: String, center: Vector2, frame := 0, tint := Color.WHITE, grow := 1.0) -> void:
	var from := _region(id, frame)
	var size := (from.size * grow).round()
	on.draw_texture_rect_region(_tex(id), Rect2((center - size / 2.0).round(), size), from, tint)


## Um corpo alto, com o pé no ponto, na ordem dos atores.
func _put(key: String, id: String, foot: Vector2, frame := 0, tint := Color.WHITE, flip := false, lift := 0.0) -> void:
	_used[key] = true
	if not _props.has(key):
		var fresh := Sprite2D.new()
		fresh.region_enabled = true
		fresh.centered = false
		_actors.add_child(fresh)
		_props[key] = fresh
	var body: Sprite2D = _props[key]
	body.texture = _tex(id)
	body.region_rect = _region(id, frame)
	body.position = foot.round()
	body.offset = Vector2(-roundf(body.region_rect.size.x / 2.0), -body.region_rect.size.y + 2.0 - roundf(lift))
	body.modulate = tint
	body.flip_h = flip


func _oval(on: Node2D, center: Vector2, half: Vector2, tint: Color, edge := Color.TRANSPARENT) -> void:
	var ring := PackedVector2Array()
	for i in 29:
		ring.append(center + Vector2.from_angle(TAU * i / 28.0) * half)
	on.draw_colored_polygon(ring.slice(0, 28), tint)
	if edge.a > 0.0:
		on.draw_polyline(ring, edge, 1.0)


## Vermelho que enche até a hora e pisca no fim.
func _alarm(part: float) -> Color:
	return Color(BAD, 0.14 + 0.3 * clampf(part, 0.0, 1.0) + (0.12 if part > 0.75 and int(clock * 14.0) % 2 == 0 else 0.0))


func _words(text: String, foot: Vector2, tint: Color, big := 8) -> void:
	var wide := PixelBar.wide(text, big)
	PixelBar.write(self, text, (foot - Vector2(wide / 2.0, 0)).round(), tint, big)


## Um recado em cima do jogador deste aparelho, que a câmera sempre mostra.
func _tell(text: String, tint: Color) -> void:
	var spot: Vector2 = _combat._world().actor(GameSession.local_player_id).get("position", _area.get_center())
	_words(text, spot + Vector2(0, -34), tint, 16)


## A parte de uma forma que fica dentro da sala.
func _trim(shape: PackedVector2Array) -> PackedVector2Array:
	var box := PackedVector2Array([_area.position, Vector2(_area.end.x, _area.position.y), _area.end, Vector2(_area.position.x, _area.end.y)])
	var parts := Geometry2D.intersect_polygons(shape, box)
	return parts[0] if not parts.is_empty() else PackedVector2Array()


## Forma com borda, cortada na parede.
func _shape(shape: PackedVector2Array, tint: Color, edge: Color) -> void:
	var inner := _trim(shape)
	if inner.size() < 3:
		return
	floor_layer.draw_colored_polygon(inner, tint)
	inner.append(inner[0])
	floor_layer.draw_polyline(inner, edge, 1.0)


func _paint() -> void:
	if not _shown and _closing <= 0.0:
		return
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var ring := _room.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var at := VillageMap.center_of(cell)
			if _room.has_point(cell):
				_stamp(floor_layer, "piso", at, _tile(cell))
			elif not map.plaza.has(cell):
				var front: bool = y == ring.position.y and x > ring.position.x and x < ring.end.x - 1
				_stamp(floor_layer, "parede_frente" if front else "parede_topo", at, posmod(hash(cell), 4))
	_carpet()
	for piece: Dictionary in _decor:
		var size := _region(piece.id, 0).size
		_stamp(floor_layer, piece.id, piece.pos - Vector2(0, size.y / 2.0), _pose(piece))
	var state := realm()
	warn_marks.begin()
	if state != null:
		_ground(state)
	warn_marks.end(_dt)


func _pose(piece: Dictionary) -> int:
	return piece.frame


func _draw() -> void:
	var state := realm()
	if state != null:
		_above(state)
