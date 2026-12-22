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

var _world: GameModule = ModuleRegistry.get_module("world")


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
	refresh(0.0)


func _process(delta: float) -> void:
	refresh(delta)


func refresh(delta: float) -> void:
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
