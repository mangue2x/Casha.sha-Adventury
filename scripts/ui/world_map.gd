class_name WorldMap
extends Control
## Módulo 09 — o mapa-múndi em pergaminho e o mapa de cada ilha, as outras duas
## abas do mapa expandido. Só mostra. As paradas e os lugares ficam em
## data/routes.json e os desenhos em assets/mapa/ (tools/sprites/gen_mapa.py).

signal island_opened

const BOARD := Rect2(12, 42, 400, 306)
const SIDE := Rect2(420, 42, 208, 306)
const ART := "res://assets/mapa/%s.png"
const ISLE := Vector2(72, 52)
const BIG := Vector2(400, 292)      # mapa da ilha, no dobro do tamanho do desenho
const ROUTE_WIDTH := 344.0          # largura em que data/routes.json marca as paradas
const INK := Color("4a3020")
const ROAD := Color("a8482f")
const CREAM := Color("f4e7c9")
const GREEN := Color("9ce6d1")
const RED := Color("ff8f7a")
const BUS_SPEED := 26.0             # pixels por segundo
const KINDS := {"cidade": "Cidade", "mata": "Natureza", "masmorra": "Masmorra"}

var mode := "mundo"    # mundo ou ilha
var selected := ""     # parada escolhida
var place := ""        # lugar escolhido no mapa da ilha

var _pid: String = GameSession.local_player_id
var _transport: GameModule = ModuleRegistry.get_module("transport")
var _world: GameModule = ModuleRegistry.get_module("world")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _stops: Array = []
var _time := 0.0
var _art := {}
var _seen := ""


func _ready() -> void:
	_stops = DataRegistry.list_defs("routes")
	_stops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	selected = _transport.here()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = PagePanel.SCREEN
	draw.connect(_draw_board)
	refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _state() != _seen:  # alguém trocou de área ou uma missão andou
		refresh()
	queue_redraw()


## Resumo do que os textos mostram, para só remontar quando algo muda.
func _state() -> String:
	return "%s %s %s" % [_transport.here(), _spot(), _quests.tracked(_pid)]


func open(new_mode: String) -> void:
	mode = new_mode
	if mode == "ilha" and not _transport.visited(_pid, selected):
		selected = _transport.here()
	place = _spot() if selected == _transport.here() else "vila"
	refresh()


func select(stop: String) -> void:
	selected = stop
	refresh()


func select_place(id: String) -> void:
	place = id
	refresh()


static func at(stop: Dictionary) -> Vector2:
	return BOARD.position + Vector2(roundf(float(stop.map[0]) * BOARD.size.x / ROUTE_WIDTH), float(stop.map[1]))


## Lugar da ilha em que o grupo está agora.
func _spot() -> String:
	var map: VillageMap = _world.map
	if map == null:
		return ""
	if map is DungeonMap:
		var expedition: String = (map as DungeonMap).expedition
		return expedition if expedition != "" else "ruinas_antigas"
	return map.area


func _areas() -> Array:
	return DataRegistry.get_def("routes", selected).get("areas", [])


func _texture(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load(ART % name)
	return _art[name]


func refresh() -> void:
	_seen = _state()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	box.position = SIDE.position
	box.size = SIDE.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	if mode == "ilha":
		_add_places()
		_side_island(box)
	else:
		for stop: Dictionary in _stops:
			_name_tag(stop.name, at(stop) + Vector2(0, ISLE.y / 2.0 + 1.0))
			_hit(Rect2(at(stop) - ISLE / 2.0, ISLE + Vector2(0, 12)), select.bind(stop.id), stop.name)
		_side_world(box)


func _name_tag(content: String, top: Vector2) -> void:
	MenuKit.text(content, Rect2(top - Vector2(70, 0), Vector2(140, 10)), self, 8, INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _hit(rect: Rect2, action: Callable, hint: String) -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = hint
	b.pressed.connect(action)
	add_child(b)


# --- Desenho


func _draw_board() -> void:
	draw_texture_rect(_texture("pergaminho"), BOARD, false)
	if mode == "ilha":
		_draw_island()
	else:
		_draw_world()


func _draw_world() -> void:
	for i in _stops.size() - 1:
		var to: Dictionary = _stops[i + 1]
		_dots(at(_stops[i]), at(to), ROAD if _transport.status_of(_pid, to.id) in ["aqui", "aberta"] else INK.lightened(0.3))
	for stop: Dictionary in _stops:
		var known: bool = _transport.visited(_pid, stop.id)
		var corner := at(stop) - (ISLE / 2.0).floor()
		if stop.id == selected:
			_brackets(Rect2(corner, ISLE).grow(2))
		draw_texture(_texture("ilha_" + stop.id), corner, Color.WHITE if known else Color(0.52, 0.44, 0.42))
		if known:
			_icons(_marks(stop), at(stop) - Vector2(0, ISLE.y / 2.0 + 5.0 + _bob()))
		else:
			_clouds(stop, corner)
		if int(stop.stars) > 0:
			for s in int(stop.stars):
				draw_texture(_star(), (at(stop) + Vector2(s * 8 - int(stop.stars) * 4.0, ISLE.y / 2.0 + 11.0)).floor())
	_draw_bus()


func _dots(from: Vector2, to: Vector2, tint: Color) -> void:
	var steps := floori(from.distance_to(to) / 8.0)
	for s in steps:
		draw_rect(Rect2(from.lerp(to, (s + 0.5) / steps).floor() - Vector2(2, 1), Vector2(4, 2)), tint)


func _brackets(rect: Rect2) -> void:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := rect.position + rect.size * corner
		var d := Vector2(1, 1) - corner * 2.0
		draw_rect(Rect2(p, Vector2(10, 3) * d).abs(), ROAD)
		draw_rect(Rect2(p, Vector2(3, 10) * d).abs(), ROAD)


func _bob() -> float:
	return float(int(_time * 3.0) % 2)


func _star() -> Texture2D:
	if not _art.has("estrela"):
		_art["estrela"] = ImageTexture.create_from_image(MapArt._stamp(HeartsBar.STAR + ["0000000"], MenuKit.GOLD))
	return _art.estrela


## Ícones de uma ilha conhecida: missões, masmorras e chefes por vencer.
func _marks(stop: Dictionary) -> Array:
	var out: Array = []
	for entry: Dictionary in _quests.tracked(_pid):
		if MapMarkers.quest_stop(entry) == stop.id:
			var kind := MapMarkers.quest_kind(entry)
			if kind not in out:
				out.append(kind)
	if stop.get("areas", []).any(func(a: Dictionary) -> bool: return a.kind == "masmorra"):
		out.append("masmorra")
	if stop.bosses.any(func(b: Dictionary) -> bool: return b.expedition == "" or _quests.expeditions_done(_pid, b.expedition) == 0):
		out.append("chefe")
	return out


func _icons(kinds: Array, center: Vector2) -> void:
	for i in kinds.size():
		draw_texture(MapArt.icon(kinds[i]), (center + Vector2(i * 11.0 - kinds.size() * 5.5 + 1.0, -4.0)).floor())


## Nuvens que vão e vêm sobre o que ainda não foi visitado. Estrada aberta: uma só.
func _clouds(stop: Dictionary, corner: Vector2) -> void:
	var spots := [Vector2(0, 14), Vector2(24, 2), Vector2(26, 24)]
	if _transport.status_of(_pid, stop.id) == "aberta":
		spots = [Vector2(28, 0)]
	for i in spots.size():
		var drift := roundf(sin(_time * (0.35 + i * 0.12) + float(stop.order) * 1.7 + i * 2.1) * 6.0)
		draw_texture(_texture("nuvem_%d" % ((i + int(stop.order)) % 2)), corner + spots[i] + Vector2(drift, 0), Color(1, 1, 1, 0.93))


## O ônibus vai e volta pelas paradas já visitadas; com uma só, espera nela.
func _draw_bus() -> void:
	var road: Array = _stops.filter(func(s: Dictionary) -> bool: return _transport.visited(_pid, s.id)).map(at)
	var spot: Vector2 = road[0] + Vector2(30, 14)
	var back := false
	if road.size() > 1:
		var total := 0.0
		for i in road.size() - 1:
			total += road[i].distance_to(road[i + 1])
		var gone := fposmod(_time * BUS_SPEED, total * 2.0)
		back = gone > total
		var left := total * 2.0 - gone if back else gone
		for i in road.size() - 1:
			var part: float = road[i].distance_to(road[i + 1])
			if left <= part or i == road.size() - 2:
				spot = road[i].lerp(road[i + 1], minf(1.0, left / part))
				back = back != (road[i + 1].x < road[i].x)
				break
			left -= part
	var extent := _texture("onibus").get_size()
	var corner := (spot - extent / 2.0 - Vector2(0, _bob())).floor()
	draw_texture_rect(_texture("onibus"), Rect2(corner, extent * Vector2(-1.0 if back else 1.0, 1.0)), false)


# --- Mapa da ilha


func _node(area: Dictionary) -> Vector2:
	return BOARD.position + Vector2(float(area.at[0]), float(area.at[1])) * 2.0 + Vector2(0, 2)


func _add_places() -> void:
	for area: Dictionary in _areas():
		_name_tag(area.name, _node(area) + Vector2(0, 5))
		_hit(Rect2(_node(area) - Vector2(26, 34), Vector2(52, 50)), select_place.bind(area.id), area.name)


func _draw_island() -> void:
	if not ResourceLoader.exists(ART % ("grande_" + selected)):
		return
	draw_texture_rect(_texture("grande_" + selected), Rect2(BOARD.position + Vector2(0, 2), BIG), false)
	var here: String = _spot() if selected == _transport.here() else ""
	for area: Dictionary in _areas():
		var node := _node(area)
		var marks := _place_marks(area)
		draw_rect(Rect2(node + Vector2(-_plate(area.name) / 2.0, 4), Vector2(_plate(area.name), 12)).abs(), Color("ecd6a4"))
		if area.id == place:
			_brackets(Rect2(node - Vector2(26, 34), Vector2(52, 52)))
		if area.id == here:
			marks.append("jogador")
		if area.get("closed", false):
			draw_texture(_texture("nuvem_0"), node - Vector2(26 - roundf(sin(_time * 0.5 + node.x) * 5.0), 26))
		_icons(marks, node - Vector2(0, 38.0 + _bob()))


func _plate(content: String) -> float:
	return roundf(MenuKit.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 8.0


func _place_marks(area: Dictionary) -> Array:
	var out: Array = []
	for entry: Dictionary in _quests.tracked(_pid):
		var kind := MapMarkers.quest_kind(entry)
		if MapMarkers.quest_stop(entry) == selected and MapMarkers.quest_place(entry) == area.id and kind not in out:
			out.append(kind)
	if area.kind == "masmorra" and not area.get("closed", false) and _quests.expeditions_done(_pid, area.expedition) == 0:
		out.append("chefe")
	return out


# --- Lado direito


func _side_world(box: Control) -> void:
	var stop := DataRegistry.get_def("routes", selected)
	var state: String = _transport.status_of(_pid, selected)
	MenuKit.text(stop.name, Rect2(12, 10, 190, 34), box, 16, MenuKit.GOLD)
	var y := 32.0 if stop.name.length() <= 15 else 50.0
	var rows: Array = [[TerminalPanel.STATES[state][0], TerminalPanel.STATES[state][1]],
		["Classificação: " + ("%d de 5 estrelas" % int(stop.stars) if int(stop.stars) > 0 else "a definir"), CREAM],
		[stop.text, CREAM]]
	if _transport.visited(_pid, selected):
		if GameSession.is_authority():  # o cliente não guarda a exploração
			rows.append(["Exploração: %d%%" % _world.explored_pct(_region(stop)), CREAM])
		rows.append(["Terminal: registrado", GREEN])
		var count := func(kind: String) -> int:
			return stop.get("areas", []).filter(func(a: Dictionary) -> bool: return a.kind == kind).size()
		rows.append(["Cidades: %d   Masmorras: %d" % [count.call("cidade"), count.call("masmorra")], CREAM])
	if not stop.bosses.is_empty():
		var names := ", ".join(stop.bosses.map(func(b: Dictionary) -> String:
			return str(b.name) + (" (vencido)" if b.expedition != "" and _quests.expeditions_done(_pid, b.expedition) > 0 else "")))
		rows.append([("Chefes: " if stop.bosses.size() > 1 else "Chefe: ") + names, CREAM])
	if stop.resources != "":
		rows.append(["Recursos: " + stop.resources, CREAM])
	if state == "bloqueada":
		rows.append(["Falta vencer: " + ", ".join(_transport.missing(_pid, selected).map(func(id: String) -> String:
			return DataRegistry.get_def("expeditions", id).name)), RED])
	for entry: Dictionary in _quests.tracked(_pid):
		if MapMarkers.quest_stop(entry) == selected:
			rows.append(["Missão: " + str(DataRegistry.get_def("quests", entry.quest).name), MenuKit.GOLD])
			break
	_rows(rows, y, box, 254.0)
	if _transport.visited(_pid, selected):
		MenuKit.button("Ver a ilha", Rect2(12, 264, 184, 30), func() -> void: island_opened.emit(), box)


func _side_island(box: Control) -> void:
	var stop := DataRegistry.get_def("routes", selected)
	MenuKit.text(stop.name, Rect2(12, 10, 190, 34), box, 16, MenuKit.GOLD)
	var rows: Array = []
	for area: Dictionary in _areas():
		if area.id != place:
			continue
		rows = [[area.name, MenuKit.GOLD], [KINDS[area.kind], MenuKit.SOFT], [area.text, CREAM]]
		if selected == _transport.here() and place == _spot():
			rows.append(["Você está aqui", GREEN])
		if area.has("expedition"):
			var done: int = _quests.expeditions_done(_pid, area.expedition)
			rows.append(["Ainda não concluída" if done == 0 else "Concluída %d %s" % [done, "vez" if done == 1 else "vezes"], CREAM if done == 0 else GREEN])
		for entry: Dictionary in _quests.tracked(_pid):
			if MapMarkers.quest_stop(entry) == selected and MapMarkers.quest_place(entry) == area.id:
				rows.append(["Missão: " + str(DataRegistry.get_def("quests", entry.quest).name), MenuKit.GOLD])
	_rows(rows, 36.0, box, 290.0)


func _rows(rows: Array, y: float, box: Control, limit: float) -> void:
	for row: Array in rows:
		var l := MenuKit.text(row[0], Rect2(12, y, 186, 10), box, 8, row[1])
		var height := maxf(10.0, l.get_minimum_size().y)
		if y + height > limit:
			l.queue_free()
			return
		y += height + 5.0


func _region(stop: Dictionary) -> String:
	return stop.region if stop.region != "" else str(ModuleRegistry.get_module("character").sheet(_pid).get("identity", {}).get("region", ""))
