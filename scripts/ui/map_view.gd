class_name MapView
extends Control
## Módulo 09 — o mapa desenhado, usado no minimapa e no mapa expandido.
## Três camadas: terreno e salas (em cache), lugares e pessoas. Cada uma só é
## redesenhada quando muda.

const INTERVAL := 0.25  # segundos entre consultas ao que muda devagar

var player_id := GameSession.local_player_id
var icon_scale := 1.0
var ground: ImageTexture
var places: Array[Dictionary] = []
var people: Array[Dictionary] = []  # {kind, facing, point}
var current_room := -1

var _world: GameModule = ModuleRegistry.get_module("world")
var _projection: MapProjection
var _drawn: Array = []
var _wait := 0.0
var _places_layer := Control.new()
var _people_layer := Control.new()
var _beat := 0  # a moldura da missão atual pulsa


func setup(area: Vector2, icons := 1.0) -> MapView:
	size = area
	icon_scale = icons
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_fit(VillageMap.SIZE)
	for layer: Control in [_places_layer, _people_layer]:
		layer.size = area
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_places_layer.draw.connect(_draw_places)
	_people_layer.draw.connect(_draw_people)
	return self


## A vila é maior que os outros mapas; todos cabem na mesma área.
func _fit(map_cells: Vector2i) -> void:
	_projection = MapProjection.new(map_cells, Rect2(Vector2.ZERO, size))


func _ready() -> void:
	# No cliente alguns avisos não chegam; a consulta periódica cobre a falta.
	for fact: Signal in [EventBus.region_entered, EventBus.quest_updated, EventBus.inventory_changed,
			EventBus.companion_bonded, EventBus.entity_defeated, EventBus.player_joined, EventBus.player_left]:
		fact.connect(_on_fact.unbind(fact_arguments(fact)))


static func fact_arguments(fact: Signal) -> int:
	for info: Dictionary in EventBus.get_signal_list():
		if info.name == fact.get_name():
			return info.args.size()
	return 0


func _on_fact() -> void:
	_wait = 0.0


## Descobertas e salas são comparadas a cada quadro, para a luta aparecer na
## hora. Retorna true quando os lugares foram consultados de novo.
func refresh(delta: float) -> bool:
	if _world.map == null:
		return false
	_wait -= delta
	var asked := _refresh_ground() or _wait <= 0.0
	if asked:
		_wait = INTERVAL
		_refresh_places()
	_refresh_people()
	return asked


## A instância e a semente separam uma expedição da outra.
func _refresh_ground() -> bool:
	var rooms := 0
	if _world.map is DungeonMap:
		for room in (_world.map as DungeonMap).rooms:
			rooms = rooms * 8 + int(room.closed) + 2 * int(room.cleared) + 4 * int(room.found)
	var state: Array = [_world.map.get_instance_id(), _world.map_seed, _world.explored, rooms, ModuleRegistry.get_module("combat").blessings.has(MapDiscovery.EAGLE)]
	if state == _drawn:
		return false
	_drawn = state
	if _projection.cells != _world.map.size:
		_fit(_world.map.size)
		_places_layer.queue_redraw()
	ground = ImageTexture.create_from_image(MapArt.terrain(_world.map, _world.explored))
	queue_redraw()
	return true


## O marcador de missão toma o lugar do que estiver na mesma célula.
func _refresh_places() -> void:
	var all := MapMarkers.fixed(player_id)
	var taken := {}
	for m in all:
		if m.kind in MapMarkers.QUEST_KINDS:
			taken[m.cell] = true
	var shown: Array[Dictionary] = []
	shown.assign(all.filter(func(m: Dictionary) -> bool: return m.kind in MapMarkers.QUEST_KINDS or not taken.has(m.cell)))
	if shown != places:
		places = shown
		_places_layer.queue_redraw()


func _refresh_people() -> void:
	var here: Vector2 = _world.actor(player_id).get("position", Vector2.INF)
	if here.is_finite() and _projection.follow(here, size):
		queue_redraw()
		_places_layer.queue_redraw()
	var now: Array[Dictionary] = []
	for p in MapMarkers.people(player_id):
		var ring := 0  # o aliado caído pisca, mais depressa na reta final
		if p.kind == "caido":
			ring = 1 + int(Time.get_ticks_msec() / (150.0 if p.urgent else 400.0)) % 2
		now.append({"kind": p.kind, "facing": p.facing, "point": _projection.from_world(p.position).round(), "ring": ring})
	var beat := int(Time.get_ticks_msec() / 400.0) % 2 if places.any(func(m: Dictionary) -> bool: return m.get("now", false)) else 0
	if now != people or beat != _beat:
		people = now
		_beat = beat
		_people_layer.queue_redraw()
	var room := -1
	var me: Dictionary = _world.actor(player_id)
	if _world.map is DungeonMap and not me.is_empty():
		room = MapDiscovery.room_at(_world.map as DungeonMap, VillageMap.cell_of(me.position))
	if room != current_room:
		current_room = room
		queue_redraw()


func _draw() -> void:
	if ground == null:
		return
	draw_texture_rect(ground, _projection.bounds(), false)
	if not _world.map is DungeonMap:
		return
	var rooms := (_world.map as DungeonMap).rooms
	for i in rooms.size():
		var rect := _projection.from_rect(rooms[i].rect)
		if rooms[i].closed:
			MapArt.outline(self, rect, MapArt.DANGER, icon_scale)
		if i == current_room:
			MapArt.outline(self, rect.grow(icon_scale), MapArt.GOLD, icon_scale)


func _draw_places() -> void:
	for current: bool in [false, true]:  # a missão atual fica por cima de tudo
		for m in places:
			if m.get("now", false) == current:
				_icon(_places_layer, MapArt.icon(m.get("icon", m.kind)), _projection.from_cell(m.cell).get_center())


func _draw_people() -> void:
	var goals := places.filter(func(m: Dictionary) -> bool: return m.get("now", false))
	if goals.size() <= MapMarkers.CALLS_MAX:
		for m: Dictionary in goals:
			var frame := Vector2.ONE * (11.0 + 4.0 * _beat) * icon_scale
			var corner := (_projection.from_cell(m.cell).get_center() - frame / 2.0).round().clamp(Vector2.ZERO, size - frame)
			MapArt.outline(_people_layer, Rect2(corner, frame), MapArt.GOLD, icon_scale)
	for p in people:
		_icon(_people_layer, MapArt.icon(p.kind, p.facing), p.point)
		if p.ring > 0:
			var side: Vector2 = Vector2.ONE * (9.0 + 4.0 * p.ring) * icon_scale
			MapArt.outline(_people_layer, Rect2(p.point - side / 2.0, side), MapArt.DANGER, icon_scale)


## Perto da borda, o ícone encosta nela em vez de sair do mapa.
func _icon(layer: Control, texture: Texture2D, point: Vector2) -> void:
	var extent := texture.get_size() * icon_scale
	var corner := (point - extent / 2.0).round().clamp(Vector2.ZERO, size - extent)
	layer.draw_texture_rect(texture, Rect2(corner, extent), false)
