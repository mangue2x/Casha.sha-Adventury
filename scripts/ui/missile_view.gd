extends Node2D
## Módulo 09 — os mísseis do Robô de Lixo no ar e a queimadura que eles deixam
## (scripts/combat/scrap_missiles.gd). O estouro sai pelos avisos do combate.

const HIGH := 26.0
const SMOKE := Color("c9c4d4")

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _time := 0.0


func refresh(delta: float) -> void:
	_time += delta
	visible = not _combat.missiles.flying.is_empty() or not _combat.missiles.burns.is_empty()
	queue_redraw()


func _draw() -> void:
	for id: String in _combat.missiles.burns:
		var foe: Dictionary = _combat.enemies.get(id, {})
		if foe.is_empty() or foe.hp <= 0:
			continue
		for i in 3:
			var part := fposmod(_time * 1.6 + i / 3.0, 1.0)
			var at: Vector2 = foe.pos + Vector2((i - 1) * 5.0, -4.0 - 12.0 * part)
			draw_rect(Rect2(at, Vector2(3, 3) if part < 0.5 else Vector2(2, 2)), Color("ffcb54").lerp(Color("e2583e"), part))
	for shot: Dictionary in _combat.missiles.flying:
		var part := clampf(1.0 - float(shot.left) / 0.55, 0.0, 1.0)
		var here := _point(shot, part)
		var way := (_point(shot, minf(1.0, part + 0.05)) - _point(shot, maxf(0.0, part - 0.05))).normalized()
		draw_circle(shot.aim, 4.0, Color(0, 0, 0, 0.25))
		draw_arc(shot.aim, 14.0, 0.0, TAU, 20, Color("ff6b4a"), 1.0)
		for i in range(1, 6):
			draw_circle(_point(shot, maxf(0.0, part - i * 0.06)), 3.5 - i * 0.5, Color(SMOKE, 0.7 - i * 0.12))
		draw_line(here - way * 6.0, here + way * 5.0, Color("747f9f"), 5.0)
		draw_line(here + way * 3.0, here + way * 7.0, Color("e2583e"), 4.0)
		draw_line(here - way * 9.0, here - way * 6.0, Color("ffcb54"), 3.0)


## Sobe em arco até o alvo.
static func _point(shot: Dictionary, part: float) -> Vector2:
	return (shot.from as Vector2).lerp(shot.aim, part) + Vector2(0, -8.0 - HIGH * sin(part * PI))
