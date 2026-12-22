class_name TravelView
extends Control
## Módulo 09 — a viagem de ônibus. Fica por cima da tela enquanto o Transitions
## carrega o destino: embarque, estrada e chegada. A estrada só acaba quando o
## destino está pronto, e a paisagem vai mudando da origem para o destino.

const BUS_CELL := Vector2(96, 48)
const ZOOM := 3.0
const DOOR := Vector2(74, 42)      # porta, dentro do quadro do ônibus
const WHEELS := [Rect2(12, 34, 18, 14), Rect2(69, 34, 18, 14)]
const BOARDING := 2.4
const ROAD := 2.8
const ARRIVAL := 1.6
const DISCOVERY := 3.0
const SPEED := 330.0               # pixels da estrada por segundo
const NEAR_GAP := 260.0            # distância entre as copas da frente
const OUTLINE := Color("1b1424")

enum { BOARD, DRIVE, ARRIVE, FOUND, DONE }

## true quando a animação acabou e o Transitions pode abrir o destino.
var done := false
var can_skip := false
var phase := BOARD

## Carregadas aqui: um preload daria erro na primeira importação do projeto.
var _bus: Texture2D = load("res://assets/viagem/onibus.png")
var _terminal: Texture2D = load("res://assets/vila/viagem/terminal.png")
var _magic: Texture2D = load("res://assets/viagem/portal.png")
var _ready_to_land := false
var _skipped := false
var _time := 0.0
var _phase_time := 0.0
var _scroll := 0.0
var _from := {}
var _to := {}
var _first := false
var _stop := {}
var _line := ""
var _riders: Array[Dictionary] = []  # {body, pet}
var _driver := AnimatedSprite2D.new()
var _front := Control.new()
var _speech: Label
var _title: Label
var _note: Label
var _skip_hint: Label
var _stars: HeartsBar


## trip é a viagem do módulo de transporte; player_id é quem está assistindo.
static func create(trip: Dictionary, player_id: String) -> TravelView:
	var v := TravelView.new()
	v._stop = DataRegistry.get_def("routes", trip.to)
	v._first = player_id in trip.fresh
	v.can_skip = not v._first
	v._line = ModuleRegistry.get_module("transport").line("saida", trip.to)
	v._from = _scenery(trip.old_region, trip.from)
	v._to = _scenery(trip.region, trip.to)
	for pid: String in trip.riders:
		var identity: Dictionary = ModuleRegistry.get_module("character").sheet(pid).get("identity", {})
		if identity.is_empty():
			continue
		var body := AnimatedSprite2D.new()
		body.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
		var pet: Sprite2D = null
		var species: String = ModuleRegistry.get_module("companions").active(pid)
		if species != "":
			pet = Sprite2D.new()
			pet.texture = load("res://assets/primordiais/%s.png" % species)
			pet.hframes = 7
		var pets := ModuleRegistry.get_module("pets")
		var animal: PetView = null
		if pets.walking(pid) != "":
			animal = PetView.create(pets.walking(pid), pets.entry(pid, pets.walking(pid)), null)
		v._riders.append({"body": body, "pet": pet, "animal": animal})
	return v


static func _scenery(region: String, stop: String) -> Dictionary:
	var folder := "res://assets/tilesets/%s/" % region
	var out := MapArt.palette(region).duplicate()
	out["sky"] = Color(DataRegistry.get_def("routes", stop).sky)
	out["art"] = [load(folder + "arvore.png"), load(folder + "casa.png") if ResourceLoader.exists(folder + "casa.png") else null]
	return out


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_driver.sprite_frames = DriverArt.frames()
	_driver.scale = Vector2.ONE * ZOOM
	add_child(_driver)
	_driver.play("chamar")
	for r in _riders:
		for node: Node2D in [r.pet, r.animal, r.body]:
			if node != null:
				node.scale = Vector2.ONE * ZOOM
				add_child(node)
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_speech = _label(8, OUTLINE)
	_speech.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_speech.text = _line
	_title = _label(32, Color("ffcb54"))
	_title.text = _stop.name
	_note = _label(16, Color("f4e7c9"))
	_note.text = "Nova região descoberta!\nVolte quando quiser pelo Terminal." if _first else "Chegamos!"
	_stars = HeartsBar.new().setup(HeartsBar.STAR, Color("ffcb54"))
	add_child(_stars)
	if int(_stop.stars) > 0:
		_stars.show_points(int(_stop.stars) * 2, 10)
	_skip_hint = _label(8, Color("f4e7c9"))
	_skip_hint.text = "Toque para pular" if can_skip else ""
	_place()


func _label(font_size: int, tint: Color) -> Label:
	var l := MapArt.label("", self, Rect2(0, 0, 0, 0), font_size, tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## O destino está pronto: a estrada já pode acabar.
func land() -> void:
	_ready_to_land = true


func skip() -> void:
	if can_skip:
		_skipped = true


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # um quadro longo do carregamento não dá salto na estrada
	_time += delta
	_phase_time += delta
	if _skipped and _ready_to_land:
		phase = DONE
	match phase:
		BOARD:
			if _phase_time >= BOARDING or _skipped:
				_next(DRIVE)
		DRIVE:
			_scroll += SPEED * delta * minf(1.0, _phase_time / 0.6)
			if _phase_time >= ROAD and _ready_to_land:
				_next(ARRIVE)
		ARRIVE:
			_scroll += SPEED * delta * maxf(0.0, 1.0 - _phase_time / 0.6)
			if _phase_time >= ARRIVAL:
				_next(FOUND if _first else DONE)
		FOUND:
			if _phase_time >= DISCOVERY:
				_next(DONE)
	if phase == DONE:
		done = true
	_place()
	queue_redraw()
	_front.queue_redraw()


func _next(to: int) -> void:
	phase = to
	_phase_time = 0.0


## 0 na origem, 1 no destino.
func _blend() -> float:
	match phase:
		BOARD:
			return 0.0
		DRIVE:
			return clampf(_phase_time / ROAD, 0.0, 1.0)
	return 1.0


func _road_top() -> float:
	return floorf(size.y * 0.70)


func _bus_corner() -> Vector2:
	var home := Vector2(size.x / 2.0 - BUS_CELL.x * ZOOM / 2.0, _road_top() - 92.0)
	var shake := 0.0 if phase in [FOUND, DONE] else float(int(_time * (12.0 if phase == DRIVE else 6.0)) % 2)
	return (home + Vector2(0, shake)).floor()


## Passageiros, motorista e textos em cada momento.
func _place() -> void:
	var door := _bus_corner() + DOOR * ZOOM + Vector2(0, 14)
	var ground := _road_top() + 66.0
	var boarding := phase == BOARD
	var leaving := phase in [ARRIVE, FOUND]
	_driver.visible = boarding and _phase_time < BOARDING - 0.7
	_driver.position = Vector2(door.x + 70.0, ground - 24.0)
	if boarding and _phase_time > BOARDING - 1.2:
		_driver.position.x = lerpf(door.x + 70.0, door.x, clampf((_phase_time - BOARDING + 1.2) / 0.5, 0.0, 1.0))
		_driver.play("walk_right")
		_driver.flip_h = true
	for i in _riders.size():
		var body: AnimatedSprite2D = _riders[i].body
		var pet: Sprite2D = _riders[i].pet
		var t := 0.0
		if boarding:
			t = clampf((_phase_time - 0.15 - i * 0.25) / 1.0, 0.0, 1.0)
		elif leaving:
			t = 1.0 - clampf((_phase_time - 0.6 - i * 0.2) / 0.8, 0.0, 1.0)
		var away := Vector2(door.x - 210.0 - i * 40.0, ground) if boarding else Vector2(door.x - 60.0 - i * 60.0, ground)
		body.visible = (boarding and t < 1.0) or (leaving and t < 1.0)
		body.position = away.lerp(Vector2(door.x, door.y), t).floor()
		var wanted := "walk_right" if boarding else ("walk_left" if t > 0.0 else "idle_down")
		if body.animation != wanted or not body.is_playing():
			body.play(wanted)
		if pet != null:
			pet.visible = body.visible
			pet.position = body.position + Vector2(-34.0 if boarding else 34.0, 6)
			pet.frame = int(_time * 6) % 4
		var animal: PetView = _riders[i].animal
		if animal != null:
			animal.visible = body.visible
			animal.position = body.position + Vector2(-66.0 if boarding else 66.0, 12)
			animal.flip_h = leaving
			animal.pose(1, _time)
	_speech.visible = _driver.visible
	_speech.size = Vector2(_speech.get_minimum_size().x + 8.0, 12)
	_speech.position = (_driver.position + Vector2(-_speech.size.x / 2.0, -66)).clamp(Vector2(8, 8), size - _speech.size - Vector2(8, 8)).floor()
	_title.visible = leaving
	_title.size = Vector2(size.x, 34)
	_title.position = Vector2(0, 34)
	_note.visible = leaving
	_note.size = Vector2(size.x, 40)
	_note.position = Vector2(0, 92 if int(_stop.stars) > 0 else 80)
	_stars.visible = leaving and int(_stop.stars) > 0
	_stars.position = Vector2(floorf(size.x / 2.0 - 30.0), 76)
	_skip_hint.visible = can_skip and phase != DONE
	_skip_hint.size = Vector2(160, 10)
	_skip_hint.position = Vector2(size.x - 168, size.y - 16)


func _draw() -> void:
	var t := _blend()
	var top := _road_top()
	var sky: Color = (_from.sky as Color).lerp(_to.sky, t)
	var grass: Color = (_from.grass as Color).lerp(_to.grass, t)
	var path: Color = (_from.path as Color).lerp(_to.path, t)
	var tree: Color = (_from.tree as Color).lerp(_to.tree, t)
	for i in 6:
		draw_rect(Rect2(0, i * top / 6.0, size.x, top / 6.0 + 1.0), sky.lightened(0.05 * i))
	draw_circle(Vector2(size.x * 0.78, 58), 22, Color("ffe08a"))
	for i in 6:  # nuvens
		var x := fposmod(i * 190.0 - _scroll * 0.05 - _time * 4.0, size.x + 160.0) - 80.0
		var y := 30.0 + posmod(i * 37, 60)
		draw_rect(Rect2(floorf(x), y, 56, 8), Color(1, 1, 1, 0.75))
		draw_rect(Rect2(floorf(x) + 12, y - 6, 30, 6), Color(1, 1, 1, 0.75))
	_hills(top, 0.10, 74.0, sky.lerp(tree, 0.35))
	_hills(top, 0.22, 44.0, sky.lerp(tree, 0.6))
	draw_rect(Rect2(0, top - 34, size.x, size.y - top + 34), grass)
	_row(0.42, 58.0, top - 20.0, 2.0, 0.78)
	draw_rect(Rect2(0, top, size.x, 58), path)
	draw_rect(Rect2(0, top, size.x, 3), path.darkened(0.25))
	draw_rect(Rect2(0, top + 55, size.x, 3), path.darkened(0.25))
	for i in ceili(size.x / 64.0) + 2:  # faixa
		draw_rect(Rect2(floorf(i * 64.0 - fposmod(_scroll, 64.0)), top + 34, 30, 4), path.lightened(0.45))
	# A origem fica para trás na partida, e o terminal do destino chega no fim.
	var building := _terminal.get_size() * 2.0
	var left_behind := size.x * 0.16 - (0.0 if phase == BOARD else _scroll)
	if phase in [BOARD, DRIVE] and left_behind > -building.x:
		draw_texture_rect(_terminal, Rect2(Vector2(floorf(left_behind), top - building.y + 4), building), false)
	if phase in [ARRIVE, FOUND, DONE]:
		var rest := pow(maxf(0.0, 1.0 - _phase_time / 0.6), 2.0) if phase == ARRIVE else 0.0
		draw_texture_rect(_terminal, Rect2(Vector2(floorf(size.x * 0.10 + rest * size.x), top - building.y + 4), building), false)
	_draw_bus()
	if phase == DRIVE:
		_draw_magic()


## Morros em degraus de 8 pixels.
func _hills(base: float, depth: float, height: float, tint: Color) -> void:
	var shift := _scroll * depth
	for i in ceili(size.x / 8.0) + 1:
		var x := i * 8.0 + floorf(shift / 8.0) * 8.0
		var h := height * (0.62 + 0.25 * sin(x * 0.013) + 0.13 * sin(x * 0.041 + depth * 40.0))
		draw_rect(Rect2(floorf(i * 8.0 - fposmod(shift, 8.0)), base - 30.0 - floorf(h / 4.0) * 4.0, 8, h + 8.0), tint)


## Fileira de árvores e casas. As que nascem depois do meio do caminho já são do destino.
func _row(depth: float, gap: float, base: float, zoom: float, light: float) -> void:
	var shift := _scroll * depth
	var middle := SPEED * depth * ROAD * 0.45 + size.x * 0.5
	var first := floori(shift / gap) - 2
	for i in range(first, first + ceili(size.x / gap) + 5):
		var art: Array = _from.art if i * gap < middle else _to.art
		var house: bool = posmod(i * 7, 11) == 3 and art[1] != null
		var texture: Texture2D = art[1] if house else art[0]
		var extent := texture.get_size() * (zoom if texture.get_height() < 48 else zoom * 0.7)
		var at := Vector2(i * gap - shift + posmod(i * 13, 17), base + posmod(i * 5, 9) - extent.y + 12.0)
		draw_texture_rect(texture, Rect2(at.floor(), extent.floor()), false, Color(light, light, light + 0.05))


## A lataria vem do quadro da porta; as rodas, dos quadros que giram.
func _draw_bus() -> void:
	var corner := _bus_corner()
	var open := 0.0
	if phase == BOARD:
		open = clampf(_phase_time / 0.3, 0.0, 1.0) * clampf((BOARDING - _phase_time) / 0.4, 0.0, 1.0)
	elif phase in [ARRIVE, FOUND]:
		open = 1.0 if phase == FOUND else clampf((_phase_time - 0.4) / 0.3, 0.0, 1.0)
	var column := roundi(open * 7.0)
	var extent := BUS_CELL * ZOOM
	draw_rect(Rect2(corner + Vector2(12, extent.y - 6), Vector2(extent.x - 24, 8)), Color(0, 0, 0, 0.25))
	draw_texture_rect_region(_bus, Rect2(corner, extent), Rect2(Vector2(column * BUS_CELL.x, 0), BUS_CELL))
	if phase == DRIVE or (phase == ARRIVE and _phase_time < 0.6):
		var turn := int(_time * 14.0) % 8
		for wheel: Rect2 in WHEELS:
			draw_texture_rect_region(_bus, Rect2(corner + wheel.position * ZOOM, wheel.size * ZOOM),
				Rect2(wheel.position + Vector2(turn * BUS_CELL.x, 0), wheel.size))
		# Farol
		draw_colored_polygon(PackedVector2Array([corner + Vector2(92, 32) * ZOOM, corner + Vector2(130, 26) * ZOOM,
			corner + Vector2(130, 46) * ZOOM]), Color(1.0, 0.95, 0.6, 0.18))


## No meio do caminho, o atalho de Seu Silvestre: um anel mágico leva o ônibus.
func _draw_magic() -> void:
	var t := (_phase_time - ROAD * 0.38) / 0.7
	if t < 0.0 or t > 1.0:
		return
	var extent := Vector2(64, 64) * ZOOM * (1.0 + t)
	var center := _bus_corner() + BUS_CELL * ZOOM / 2.0
	draw_texture_rect_region(_magic, Rect2((center - extent * Vector2(0.5, 0.7)).floor(), extent.floor()),
		Rect2(int(_time * 12.0) % 8 * 64, 0, 64, 64), Color(1, 1, 1, sin(t * PI)))


## Por cima do ônibus: poeira, moitas perto da câmera, clarão e o andamento da estrada.
func _draw_front() -> void:
	var top := _road_top()
	var corner := _bus_corner()
	var t := _blend()
	if phase == DRIVE:
		var dust: Color = (_from.path as Color).lerp(_to.path, t).lightened(0.3)
		for i in 9:
			var age := fposmod(_time * 1.6 + i / 9.0, 1.0)
			var side := 6.0 + age * 14.0
			dust.a = 0.6 * (1.0 - age)
			_front.draw_rect(Rect2((corner + Vector2(14.0 - age * 90.0, 128.0 - age * 26.0 + (i % 3) * 5)).floor(), Vector2(side, side).floor()), dust)
	# Copas perto da câmera, mais rápidas que a estrada.
	var shift := _scroll * 1.5
	for i in range(floori(shift / NEAR_GAP) - 1, floori((shift + size.x) / NEAR_GAP) + 2):
		var tree: Texture2D = (_from if i * NEAR_GAP < SPEED * 1.5 * ROAD * 0.45 + size.x * 0.5 else _to).art[0]
		var extent := tree.get_size() * (160.0 / tree.get_width())
		_front.draw_texture_rect(tree, Rect2(Vector2(i * NEAR_GAP - shift, size.y - 24.0 - posmod(i * 11, 14)).floor(), extent), false,
			Color(0.55, 0.55, 0.62))
	if _speech.visible:
		var box := Rect2(_speech.position, _speech.size).grow(5)
		_front.draw_rect(box, OUTLINE)
		_front.draw_rect(box.grow(-1), Color("f4e7c9"))
		_front.draw_rect(Rect2(_driver.position.x - 3, box.end.y, 6, 5), OUTLINE)
	if phase == DRIVE:
		var flash := 1.0 - absf(_phase_time - ROAD * 0.38 - 0.35) / 0.25
		if flash > 0.0:
			_front.draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 1.0, 0.95, flash * 0.55))
		_draw_progress(t)
	if phase in [ARRIVE, FOUND]:
		_front.draw_rect(Rect2(0, 26, size.x, 106), Color(0.08, 0.05, 0.12, 0.72))


## A linha pontilhada do mapa, com o ônibus andando da origem ao destino.
func _draw_progress(t: float) -> void:
	var from := Vector2(size.x / 2.0 - 110.0, 22)
	_front.draw_rect(Rect2(from - Vector2(16, 12), Vector2(252, 24)), Color(0.08, 0.05, 0.12, 0.72))
	for i in 23:
		_front.draw_rect(Rect2(from + Vector2(i * 10, -1), Vector2(5, 2)), Color("ffcb54") if i / 22.0 <= t else Color("7a6b86"))
	for x: float in [-4.0, 222.0]:
		_front.draw_rect(Rect2(from + Vector2(x, -4), Vector2(8, 8)), Color("f4e7c9"))
	_front.draw_texture_rect_region(_bus, Rect2((from + Vector2(t * 220.0 - 16.0, -10)).floor(), Vector2(32, 16)), Rect2(Vector2.ZERO, BUS_CELL))
