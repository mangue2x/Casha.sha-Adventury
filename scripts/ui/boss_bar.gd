class_name BossBar
extends Control
## Módulo 09 — nome e vida do chefe ou subchefe da sala. Enquanto ele luta, a
## barra ocupa o alto da tela no lugar do nome do jogador e do lugar, até a ilha
## das bebidas: fica enorme sem cobrir mais nada da sala. A cor acompanha a vida
## que resta: amarela, laranja e vermelha.

const HEIGHT := 40.0      # nome e barra, acima dos corações
const LIFE_TOP := 21.0
const NAME_SIZE := 16     # nome que não cabe usa a letra pequena
const BACK := Color("1a1024")
const LOST := Color("fff3d6")
const YELLOW := Color("ffd23f")
const ORANGE := Color("ff8a24")
const RED := Color("e8283c")

var _name: Label
var _shown := 0.0   # a vida perdida escorre atrás da barra
var _part := 0.0
var _enemy := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = MenuKit.text("", Rect2(0, 0, 0, 20), self, NAME_SIZE, Color.WHITE)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	hide()


## O chefe vivo mais perto deste ponto, ou {}. Cópias do chefe não contam.
static func pick(combat: GameModule, from: Vector2) -> Dictionary:
	var best := {}
	for e: Dictionary in combat.enemies.values():
		if e.def.behavior != "chefe" or e.state == combat.State.DEFEATED or float(e.get("fades", 0.0)) > 0.0:
			continue
		if best.is_empty() or from.distance_to(e.pos) < from.distance_to(best.pos):
			best = e
	return best


## Um terço da vida para cada cor.
static func tone(part: float) -> Color:
	return YELLOW if part > 2.0 / 3.0 else (ORANGE if part > 1.0 / 3.0 else RED)


## Do canto do jogador até a ilha das bebidas (`right`).
func place(corner: Vector2, right: float) -> void:
	position = corner
	size = Vector2(maxf(0.0, right - corner.x), HEIGHT).floor()
	_fit_name()
	queue_redraw()


func refresh(e: Dictionary, delta: float) -> void:
	visible = not e.is_empty()
	if not visible:
		_enemy = ""
		return
	_part = clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
	if _enemy != e.id:
		_enemy = e.id
		_shown = _part
		_name.text = e.def.name
		_fit_name()
	_shown = maxf(_part, _shown - delta * 0.4)
	queue_redraw()


func _fit_name() -> void:
	_name.add_theme_font_size_override("font_size", NAME_SIZE)
	if _name.get_minimum_size().x > size.x:
		_name.add_theme_font_size_override("font_size", 8)
	_name.size = Vector2(size.x, 20)


func _draw() -> void:
	var frame := Rect2(0, LIFE_TOP, size.x, HEIGHT - LIFE_TOP)
	var inside := frame.grow(-3.0)
	draw_rect(frame, BACK)
	draw_rect(Rect2(inside.position, Vector2(roundf(inside.size.x * _shown), inside.size.y)), LOST)
	var color := tone(_part)
	# O último fio de vida continua à vista até o chefe cair.
	var life := Rect2(inside.position, Vector2(maxf(2.0, roundf(inside.size.x * _part)), inside.size.y))
	draw_rect(life, color)
	draw_rect(Rect2(life.position, Vector2(life.size.x, 3)), color.lightened(0.4))
	draw_rect(Rect2(life.position + Vector2(0, life.size.y - 3), Vector2(life.size.x, 3)), color.darkened(0.25))
	for third in [1, 2]:  # onde a cor muda
		draw_rect(Rect2(inside.position + Vector2(roundf(inside.size.x * third / 3.0) - 1.0, 0), Vector2(2, inside.size.y)), Color(BACK, 0.55))
	MapArt.outline(self, frame, BACK)
	MapArt.outline(self, frame.grow(-1.0), Color("ffcb54"))
