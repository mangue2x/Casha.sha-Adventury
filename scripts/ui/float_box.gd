class_name FloatBox
extends PagePanel
## Módulo 09 — caixinha que flutua por cima do jogo, com uma fileira de botões
## pequenos. O jogo continua à vista, e um toque fora dela fecha.

const CELL := Vector2(40, 38)
const STEP := 44
const EDGE := 8


func _ready() -> void:
	super()
	color = Color(0.08, 0.05, 0.12, 0.12)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()


## Desenha a caixa com lugar para `cells` botões e retorna o canto do primeiro.
func _box(title: String, cells: float, at: Vector2) -> Vector2:
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	box.position = at
	box.size = box_size(cells)
	_page.add_child(box)
	_text(title, Rect2(at + Vector2(EDGE + 2, 8), Vector2(box.size.x - 2 * EDGE, 10)), _page, 8, GOLD)
	return at + Vector2(EDGE, 21)


static func box_size(cells: float) -> Vector2:
	return Vector2(2 * EDGE + cells * STEP - (STEP - CELL.x), 21 + CELL.y + EDGE)


func _cell(icon: Texture2D, corner: Vector2, i: int, action: Callable, on: bool) -> Button:
	var b := _button("", Rect2(corner + Vector2(i * STEP, 0), CELL), action, on)
	_icon(icon, Rect2(4, 3, 32, 32), b)
	return b
