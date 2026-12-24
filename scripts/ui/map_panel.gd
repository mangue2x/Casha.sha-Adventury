class_name MapPanel
extends ColorRect
## Módulo 09 — mapa expandido, com três abas: local, ilha e mundo (as duas últimas
## ficam em WorldMap). A local mostra região, mapa explorado, legenda, missão atual,
## progresso e pontos de interesse. Continua ao vivo no cooperativo.

signal closed

const SCREEN := Vector2(640, 360)
const LEGEND_OPEN := ["jogador", "aliado", "caido", "morador", "saida", "portal", "masmorra",
	"disponivel", "objetivo", "entrega", "secundaria"]
const LEGEND_DUNGEON := ["jogador", "aliado", "caido", "entrada", "atalho", "bau", "fonte", "moto", "elite", "chefe",
	"disponivel", "objetivo", "entrega", "secundaria"]
const LEGEND_FUTURE := ["comerciante", "ponto", "altar"]  # só aparecem onde existem
const ROOMS := [["Descoberta", MapArt.ROOM_KNOWN, MapArt.OUTLINE], ["Visitada", MapArt.ROOM_VISITED, MapArt.OUTLINE],
	["Concluída", MapArt.ROOM_CLEARED, MapArt.OUTLINE], ["Sala atual", MapArt.ROOM_VISITED, MapArt.GOLD],
	["Em combate", MapArt.ROOM_VISITED, MapArt.DANGER]]

const TABS := {"local": "Local", "ilha": "Ilha", "mundo": "Mundo"}

var tab := "local"
var mission: Label
var view := MapView.new()

var _world: GameModule = ModuleRegistry.get_module("world")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _page := Control.new()     # mapa local
var _header := Control.new()   # título, abas e Fechar, em todas as abas
var _tabs := {}
var _atlas := WorldMap.new()
var _title: Label
var _progress: Label
var _places: Label
var _legend: Control
var _legend_kinds: Array = []


func _ready() -> void:
	color = Color(0.08, 0.05, 0.12, 0.94)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	add_child(_atlas)
	add_child(_header)
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atlas.hide()
	_atlas.island_opened.connect(show_tab.bind("ilha"))
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(func() -> void: MapArt.frame(_page, Rect2(14, 38, 340, 228)))
	resized.connect(_center)
	_center()
	_title = MapArt.label("", _header, Rect2(16, 12, 320, 20), 16, MapArt.GOLD)
	view.position = Vector2(16, 40)
	_page.add_child(view.setup(Vector2(VillageMap.SIZE * 7), 2.0))
	_heading("Missão atual", 44)
	mission = _paragraph(60, 74)
	_heading("Exploração", 140)
	_progress = _paragraph(156, 14)
	_heading("Pontos descobertos", 180)
	_places = _paragraph(196, 156)
	_close_button()
	for id: String in TABS:
		_tabs[id] = _header_button(TABS[id], Rect2(334 + _tabs.size() * 58, 4, 54, 32), show_tab.bind(id), 8)
	show_tab("local")


## Mapa local, mapa da ilha ou mapa-múndi.
func show_tab(id: String) -> void:
	tab = id
	_page.visible = id == "local"
	_atlas.visible = id != "local"
	if id != "local":
		_atlas.open(id)
	for other: String in _tabs:
		_tabs[other].add_theme_color_override("font_color", MapArt.GOLD if other == id else Color("f4e7c9"))
	refresh(0.0)


## A página tem 640x360; em telas mais largas ela fica no centro.
func _center() -> void:
	for part: Control in [_page, _atlas, _header]:
		part.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


func _process(delta: float) -> void:
	refresh(delta)


func close() -> void:
	closed.emit()
	queue_free()


func refresh(delta: float) -> void:
	if tab != "local":
		_title.text = "Mapa-múndi" if tab == "mundo" else "Mapa da ilha"
		return
	if not view.refresh(delta):
		return
	var map: VillageMap = _world.map
	var trail := IslandMap.area_name(map.region_id, map.area)
	_title.text = trail if trail != "" else "%s de %s" % [MapMarkers.TITLES.get(map.area, "Mapa"), DataRegistry.get_def("regions", map.region_id).name]
	if _expedition(map) != null:
		_title.text = "%s, andar %d" % [_expedition(map).definition().name, _expedition(map).floor_number]
	if Training.is_field(map):
		_title.text = _expedition(map).definition().name
	mission.text = _mission_text()
	var done := MapDiscovery.progress(map, _world.explored)
	_progress.text = "%d de %d salas exploradas" % [done.x, done.y] if map is DungeonMap \
		else "%d%% do terreno explorado" % floori(100.0 * done.x / done.y)
	var names := {}
	for m in MapMarkers.fixed(view.player_id):
		if m.kind not in MapMarkers.QUEST_KINDS:
			names[m.label] = int(names.get(m.label, 0)) + 1
	_places.text = "\n".join(names.keys().map(func(n: String) -> String: return n if names[n] == 1 else "%s (%d)" % [n, names[n]]))
	if names.is_empty():
		_places.text = "Nada por enquanto."
	_refresh_legend(map)


static func _expedition(map: VillageMap) -> DungeonMap:
	var dungeon := map as DungeonMap
	return dungeon if dungeon != null and dungeon.expedition != "" else null


func _mission_text() -> String:
	var text: String = _quests.objective(view.player_id)
	if text == "":
		return "Nenhuma missão no momento."
	return "%s\n%s" % [DataRegistry.get_def("quests", _quests.tracked(view.player_id)[0].quest).name, text]


func _refresh_legend(map: VillageMap) -> void:
	var kinds: Array = (LEGEND_DUNGEON if map is DungeonMap else LEGEND_OPEN).duplicate()
	if _expedition(map) != null:  # sem atalho: a saída é a escada ou, no último andar, o portal
		kinds[kinds.find("atalho")] = "portal" if _expedition(map).floor_number == int(_expedition(map).definition().floors) else "escada"
	for kind: String in LEGEND_FUTURE:
		if view.places.any(func(m: Dictionary) -> bool: return m.kind == kind):
			kinds.append(kind)
	if kinds == _legend_kinds:
		return
	_legend_kinds = kinds
	if _legend != null:
		_legend.queue_free()
	_legend = Control.new()
	_legend.position = Vector2(16, 272)
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_legend)
	for kind: String in kinds:
		_legend_item(MapArt.icon(kind), MapArt.NAMES[kind])
	if map is DungeonMap:
		for room: Array in ROOMS:
			_legend_item(MapArt.swatch(room[1], room[2]), room[0])


## Três colunas de seis linhas.
func _legend_item(texture: Texture2D, text: String) -> void:
	var i := floori(_legend.get_child_count() / 2.0)
	var corner := Vector2(floori(i / 6.0) * 114, (i % 6) * 14)
	var t := TextureRect.new()
	t.texture = texture
	t.position = corner
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_child(t)
	MapArt.label(text, _legend, Rect2(corner + Vector2(13, -1), Vector2(100, 12)))


func _heading(text: String, y: float) -> void:
	MapArt.label(text, _page, Rect2(368, y, 256, 12), 8, MapArt.GOLD)


func _paragraph(y: float, height: float) -> Label:
	var l := MapArt.label("", _page, Rect2(368, y, 256, height))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(256, height)
	l.clip_text = true
	return l


func _close_button() -> void:
	_header_button("Fechar", Rect2(512, 4, 112, 32), close, 16)


func _header_button(text: String, rect: Rect2, action: Callable, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", MapArt.FONT)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("f4e7c9"))
	for state: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.pressed.connect(action)
	_header.add_child(b)
	b.size = rect.size
	return b
