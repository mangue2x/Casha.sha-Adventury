class_name PerkArt
extends RefCounted
## Módulo 09 — o que as perks põem em campo: ajudantes, armadilhas e a galinha.
## Desenho em código, como a Bigorna Viva; só lê estado.

const DARK := Color("1b1424")


static func draw(on: CanvasItem, t: Dictionary, time: float) -> void:
	var pos: Vector2 = t.pos.round()
	var fade := clampf(t.left / 0.5, 0.0, 1.0)
	match t.kind:
		"sombra":
			_shadow(on, pos, time, fade)
		"caranguejo":
			_crab(on, pos, time)
		"esfera":
			for i in 3:
				var turn := time * (3.0 + i) + i * 2.0
				on.draw_arc(pos, 18.0 - i * 5.0, turn, turn + 4.4, 20, Color(Color("8a5bb8").lightened(i * 0.2), 0.8 * fade), 2.0)
			on.draw_circle(pos, 6.0, Color(DARK, fade))
		"sabao":
			on.draw_circle(pos, 7.0, Color(0.75, 0.93, 1.0, 0.35 * fade))
			for i in 3:
				var bubble := pos + Vector2.from_angle(i * 2.2) * 5.0
				on.draw_arc(bubble, 2.0 + absf(sin(time * 2.0 + i)), 0.0, TAU, 8, Color(1, 1, 1, 0.8 * fade), 1.0)
		"banana":
			var up := sin(clampf(1.0 - t.left / PerkEffects.FALL_TIME, 0.0, 1.0) * PI) * 22.0
			on.draw_set_transform(pos - Vector2(0, 6.0 + up), time * 14.0)
			on.draw_arc(Vector2(0, -3), 6.0, 0.3, 2.8, 8, DARK, 6.0)
			on.draw_arc(Vector2(0, -3), 6.0, 0.4, 2.7, 8, Color("ffd84a"), 4.0)
			on.draw_set_transform(Vector2.ZERO)
		"cuscuz":
			var high := clampf(t.left / PerkEffects.FALL_TIME, 0.0, 1.0) * 70.0
			on.draw_circle(pos, 8.0 - high / 14.0, Color(0, 0, 0, 0.3))
			var at := pos - Vector2(0, 6.0 + high)
			on.draw_circle(at, 8.0, DARK)
			on.draw_circle(at, 7.0, Color("f0c341"))
			on.draw_rect(Rect2(at + Vector2(-7, 1), Vector2(14, 2)), Color("d99a2b"))


static func _shadow(on: CanvasItem, pos: Vector2, time: float, fade: float) -> void:
	var at := pos + Vector2(0, sin(time * 4.0) * 1.5)
	var ink := Color(0.16, 0.08, 0.28, 0.85 * fade)
	on.draw_circle(pos, 6.0, Color(0, 0, 0, 0.25 * fade))
	on.draw_circle(at + Vector2(0, -12), 5.0, ink)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -9), at + Vector2(6, -9), at + Vector2(4, 0),
		at + Vector2(0, -3), at + Vector2(-4, 0)]), ink)
	for x: float in [-3.0, 1.0]:
		on.draw_rect(Rect2(at + Vector2(x, -13), Vector2(2, 2)), Color(Color("c9a4f0"), fade))


static func _crab(on: CanvasItem, pos: Vector2, time: float) -> void:
	var step := sin(time * 12.0)
	var shell := Color("e2583e")
	on.draw_circle(pos, 9.0, Color(0, 0, 0, 0.25))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var foot := 11.0 + (step if i % 2 == 0 else -step)
			on.draw_line(pos + Vector2(side * 6.0, -5 + i * 2), pos + Vector2(side * foot, -1 + i * 2), DARK, 2.0)
		var claw := pos + Vector2(side * 11.0, -10.0 - absf(step) * 2.0)
		on.draw_circle(claw, 4.0, DARK)
		on.draw_circle(claw, 3.0, shell)
	on.draw_rect(Rect2(pos + Vector2(-9, -10), Vector2(18, 10)), DARK)
	on.draw_rect(Rect2(pos + Vector2(-8, -9), Vector2(16, 8)), shell)
	on.draw_rect(Rect2(pos + Vector2(-8, -9), Vector2(16, 2)), shell.lightened(0.3))
	for x: float in [-4.0, 2.0]:
		on.draw_rect(Rect2(pos + Vector2(x, -13), Vector2(3, 4)), Color.WHITE)
		on.draw_rect(Rect2(pos + Vector2(x + 1, -12), Vector2(1, 2)), DARK)


static func hen(on: CanvasItem, pos: Vector2, left: bool, time: float) -> void:
	var white := Color("fff7e8")
	var hop := absf(sin(time * 12.0)) * 3.0
	on.draw_circle(pos, 6.0, Color(0, 0, 0, 0.25))
	on.draw_set_transform((pos - Vector2(0, hop)).round(), 0.0, Vector2(-1 if left else 1, 1))
	for x: float in [-2.0, 2.0]:
		on.draw_line(Vector2(x, -4), Vector2(x, 0), Color("f0a03c"), 1.0)
	on.draw_circle(Vector2(-1, -7), 6.0, DARK)
	on.draw_rect(Rect2(2, -15, 6, 9), DARK)
	on.draw_circle(Vector2(-1, -7), 5.0, white)
	on.draw_rect(Rect2(3, -14, 4, 7), white)
	on.draw_rect(Rect2(3, -17, 4, 3), Color("d54d58"))
	on.draw_rect(Rect2(8, -12, 3, 2), Color("f0a03c"))
	on.draw_rect(Rect2(5, -13, 1, 2), DARK)
	on.draw_rect(Rect2(-5, -8, 5, 3), Color("d9c9b0"))
	on.draw_set_transform(Vector2.ZERO)
