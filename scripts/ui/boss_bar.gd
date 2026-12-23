class_name BossBar
extends Control
## Módulo 09 — nome e vida do chefe ou subchefe da sala, no alto da tela.

const WIDTH := 144.0  # cabe entre as barras do jogador e o botão Domínio
const BACK := Color("1a1024")
const LOST := Color("ffcb54")
const LIFE := Color("d8354a")

var _name: Label
var _shown := 0.0   # a vida perdida escorre atrás da barra
var _part := 0.0
var _enemy := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, 22)
	_name = MenuKit.text("", Rect2(0, 0, WIDTH, 10), self, 8, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	_shown = maxf(_part, _shown - delta * 0.4)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 12, WIDTH, 9), BACK)
	draw_rect(Rect2(1, 13, roundf((WIDTH - 2) * _shown), 7), LOST)
	draw_rect(Rect2(1, 13, roundf((WIDTH - 2) * _part), 7), LIFE)
	MapArt.outline(self, Rect2(0, 12, WIDTH, 9), Color("ffcb54"))
