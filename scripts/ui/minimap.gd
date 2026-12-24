class_name Minimap
extends Control
## Módulo 09 — minimapa da HUD. Mostra o lugar em que o jogador está e avisa
## quando é tocado; quem abre o mapa expandido é a cena.

signal opened

const SIZE := Vector2(100, 90)
const BORDER := 2.0
const BELOW_POTIONS := 66.0  # as poções e a bolsa ficam no alto

var view := MapView.new()
var caption: Label
var clock: Label
var link: Label  # em dupla, a demora da rede

const LINK_TINTS := [Color("8fd66a"), Color("ffcb54"), Color("ff8f7a"), Color("ff8f7a")]

var _world: GameModule = ModuleRegistry.get_module("world")
var _sky: GameModule = ModuleRegistry.get_module("sky")
var _plate := Panel.new()
var _icon := TextureRect.new()
var _shown := ""
var _network: GameModule = ModuleRegistry.get_module("network")
var _link_plate := Panel.new()


## Canto superior direito, abaixo das poções e dentro da área segura.
static func spot(screen: Vector2, margin: Vector4) -> Vector2:
	return Vector2(screen.x - margin.z - 8 - SIZE.x, margin.y + BELOW_POTIONS).floor()


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	view.position = Vector2(BORDER, BORDER)
	add_child(view.setup(Vector2(VillageMap.SIZE * 2)))
	caption = MapArt.label("", self, Rect2(0, 67, SIZE.x, 20))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("line_spacing", 0)
	_build_clock()
	refresh(0.0)


## Hora e clima, numa plaquinha no canto do mapa.
func _build_clock() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b1424d8")
	style.corner_radius_bottom_right = 3
	_plate.add_theme_stylebox_override("panel", style)
	_plate.position = Vector2(BORDER, BORDER)
	_plate.size = Vector2(50, 16)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_icon.position = Vector2(2, 2)
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_icon)
	clock = MapArt.label("", _plate, Rect2(17, 3, 32, 10))
	clock.add_theme_font_size_override("font_size", 8)
	_link_plate.add_theme_stylebox_override("panel", style)
	_link_plate.position = Vector2(BORDER, BORDER + 16)
	_link_plate.size = Vector2(50, 14)
	_link_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_link_plate)
	link = MapArt.label("", _link_plate, Rect2(3, 2, 46, 10))
	link.add_theme_font_size_override("font_size", 8)


func _draw_link() -> void:
	var now: Dictionary = _network.quality()
	_link_plate.visible = not now.is_empty()
	if not now.is_empty():
		link.text = "Sem rede" if now.level == 3 else "%d ms" % mini(now.ms, 9999)
		link.modulate = LINK_TINTS[now.level]


## O desenho é o do clima; com céu limpo, à noite, é a lua.
func _draw_clock() -> void:
	clock.text = _sky.clock()
	var art: String = _sky.weather()
	if art == "sol" and _sky.is_night():
		art = "lua"
	if art != _shown:
		_shown = art
		_icon.texture = load("res://assets/ui/clima_%s.png" % art)


func _process(delta: float) -> void:
	refresh(delta)


func refresh(delta: float) -> void:
	_draw_clock()
	_draw_link()
	if view.refresh(delta):
		var done := MapDiscovery.progress(_world.map, _world.explored)
		var amount := "Salas %d/%d" % [done.x, done.y] if _world.map is DungeonMap else "Visto %d%%" % floori(100.0 * done.x / done.y)
		var place: String = MapMarkers.TITLES.get(_world.map.area, "") if _world.map is not IslandMap or _world.map.area == "vila" else "Trilha"
		if _world.map is DungeonMap and _world.map.expedition != "":
			place = "Andar %d" % _world.map.floor_number
		var text := "%s\n%s" % [place, amount]
		if caption.text != text:
			caption.text = text


func _draw() -> void:
	MapArt.frame(self, Rect2(Vector2.ZERO, SIZE))


## O toque chega aqui no celular e, no PC, o clique também vira toque.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if is_inside_tree():
			accept_event()
		opened.emit()
