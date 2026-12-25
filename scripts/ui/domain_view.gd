class_name DomainView
extends Node2D
## Módulo 09 — o que os domínios do Cachorro Ouvido, da Mariapolus e do Ratão têm em comum:
## piso, paredes, caixas trocadas e o tempo de saída. Piso e chão ficam atrás dos
## atores; `bodies` entram na ordem de profundidade deles. Só lê o estado do domínio.

const END_TIME := 1.2

var root := ""               # pasta da arte
var kind := ""               # domínio que este desenho mostra
var crate := ""              # folha que toma o lugar da caixa
var tone := Color.WHITE       # escurece um piso claro, para textos e avisos aparecerem
var sizes := {}              # tamanho do quadro de cada folha; o resto é 16 por 16
var floor_layer := Node2D.new()
var clock := 0.0
var origin := Vector2.ZERO
var scene: DomainScene
var _room := Rect2i()
var _closing := 0.0
var _shown := false
var _bodies: Array[Sprite2D] = []
var _combat: GameModule
var _domain
var _sounds := CombatSounds.new()
var _textures := {}


func install(ground: Node2D, actors: Node2D, combat: GameModule) -> void:
	_combat = combat
	_domain = combat.domain
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)
	add_child(_sounds)
	_make_bodies(actors)


func _make_bodies(_actors: Node2D) -> void:
	pass


## Um espírito: quadros em linha, com os pés na posição dele.
func _body(actors: Node2D, id: String, lift := 0.0) -> void:
	var body := Sprite2D.new()
	body.texture = _tex(id)
	body.hframes = _columns(id)
	body.offset = Vector2(0, 2.0 - body.texture.get_height() / 2.0 - lift)
	body.visible = false
	actors.add_child(body)
	_bodies.append(body)


func crate_art(cell: Vector2i, common: Texture2D) -> Texture2D:
	return _tex(crate) if _shown and _room.has_point(cell) and _reached(VillageMap.center_of(cell)) else common


func closing() -> float:
	return _closing


func refresh(dt: float, world: GameModule) -> void:
	var on: bool = _domain.kind(_domain.owner) == kind and _domain.room.has_area()
	if on and not _shown:
		_room = _domain.room
		_closing = 0.0
		_opened()
	elif _shown and not on:
		_closing = END_TIME if _domain.owner == "" else 0.0
		_ended()
	_shown = on
	_closing = maxf(0.0, _closing - dt)
	if _domain.clash <= 0.0:
		clock += dt
	if on:
		origin = world.actor(_domain.owner).get("position", origin)
	visible = on or _closing > 0.0
	floor_layer.visible = visible
	_live(dt)
	for body in _bodies:
		body.visible = body.visible and fighting()
	floor_layer.queue_redraw()
	queue_redraw()


## O domínio valendo, depois da entrada.
func fighting() -> bool:
	return _shown and _domain.intro <= 0.0


func _opened() -> void:
	pass


func _ended() -> void:
	pass


func _live(_dt: float) -> void:
	pass


func _paint_floor() -> void:
	pass


## Leva os corpos até as posições que vieram do anfitrião, sem saltos.
func _glide(spots: PackedVector2Array, dt: float, frame: Callable, bodies := _bodies) -> void:
	for i in bodies.size():
		var body := bodies[i]
		var there := i < spots.size() and fighting()
		if not there:
			body.visible = false
			continue
		if not body.visible:
			body.position = spots[i]
		body.visible = true
		var step := spots[i] - body.position
		if absf(step.x) > 0.5:
			body.flip_h = step.x < 0.0
		body.position = body.position.move_toward(spots[i], maxf(150.0, step.length() * 10.0) * dt)
		body.frame = frame.call(i, step.length() > 1.0)


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(root + id + ".png")
	return _textures[id]


func _size(id: String) -> Vector2:
	return sizes.get(id, Vector2(16, 16))


func _columns(id: String) -> int:
	return maxi(1, int(_tex(id).get_width() / _size(id).x))


func _stamp(on: Node2D, id: String, center: Vector2, frame: int, tint := Color.WHITE, scale_by := 1.0) -> void:
	var size := _size(id)
	var columns := _columns(id)
	var place := size * scale_by
	on.draw_texture_rect_region(_tex(id), Rect2((center - place / 2.0).round(), place),
		Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * size, size), tint)


## Pelos pés: o meio de baixo do quadro fica no ponto.
func _plant(on: Node2D, id: String, foot: Vector2, frame: int, tint := Color.WHITE) -> void:
	_stamp(on, id, foot - Vector2(0, _size(id).y / 2.0), frame, tint)


func _reached(point: Vector2) -> bool:
	return not _shown or scene == null or scene.reached(point)


func _center() -> Vector2:
	return (Vector2(_room.position) + Vector2(_room.size) / 2.0) * VillageMap.TILE


func _tall(foe: Dictionary) -> float:
	return float(preload("res://scripts/ui/inferno_view.gd")._tall(foe.def))


func _paint() -> void:
	if not _shown and _closing <= 0.0:
		return
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var ring := _room.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var at := VillageMap.center_of(cell)
			var pick := posmod(hash(cell), 56)
			if _room.has_point(cell):
				_stamp(floor_layer, "piso", at, pick, tone)
			elif not map.plaza.has(cell):
				var front: bool = y == ring.position.y and x > ring.position.x and x < ring.end.x - 1
				if front and pick % 5 == 0:
					_stamp(floor_layer, "parede_olhos", at, (int(clock * 5.0) + pick) % 8)
				else:
					_stamp(floor_layer, ("parede_frente" if front else "parede_topo") + ("_2" if pick % 4 == 0 else ""), at, 0)
	_paint_floor()
