class_name PowerArt
extends RefCounted
## Módulo 09 — desenho provisório dos Poderes de Raça, feito por código até as
## artes próprias chegarem.

const FIRE := preload("res://assets/effects/fogo.png")
const WINE := Color("b3274d")
const GOLD := Color("ffcb54")


## Ícone próprio de um poder, com o nome da linhagem dona dele, ou null.
static func icon(power: String) -> Texture2D:
	for l in DataRegistry.list_defs("lineages"):
		var path := "res://assets/ui/poder_%s.png" % l.id
		if l.power == power and ResourceLoader.exists(path):
			return load(path)
	return null


static func draw(on: CanvasItem, p: Dictionary, pos: Vector2, time: float) -> void:
	match p.power:
		"robo_lixo":
			var top := pos + Vector2(0, -28)
			on.draw_line(top, top + Vector2(0, -5), Color("5b6170"), 1.0)
			on.draw_rect(Rect2(top + Vector2(-1.5, -8), Vector2(3, 3)), Color("ff5a4d") if int(time * 6) % 2 == 0 else Color("7a2b2b"))
		"hora_extra":
			var side := FIRE.get_width() / 4.0
			for x: float in [-6.0, 6.0]:
				on.draw_texture_rect_region(FIRE, Rect2(pos + Vector2(x - side / 2.0, 3.0 - side), Vector2(side, side)),
					Rect2(side * (1 + absi(int(time * 10 + x)) % 2), 0, side, FIRE.get_height()), Color(1, 1, 1, 0.8))
		"hexu":
			for i in 8:
				var t := fposmod(time * 0.9 + i / 8.0, 1.0)
				on.draw_rect(Rect2(pos + Vector2(sin(i * 2.4) * 11.0, 2.0 - t * 26.0), Vector2(2, 2)), Color(0.62, 0.3, 0.95, 1.0 - t))
		"estouro":
			for i in 6:
				var t := fposmod(time * 2.0 + i / 6.0, 1.0)
				on.draw_circle(pos + Vector2(sin(i * 2.0) * 12.0, 3.0 - t * 5.0), 1.0 + t * 2.5, Color(0.8, 0.68, 0.5, 0.7 * (1.0 - t)))
		"invocacao":
			_runes(on, p.zone, float(RacePowers.def("invocacao").mods.zone_px) / 2.0, time)
			_angel(on, pos + Vector2(0, -38 + sin(time * 3.0) * 2.0))
	if p.copied:
		for i in 3:
			var t := fposmod(time * 0.8 + i / 3.0, 1.0)
			var note := pos + Vector2(sin(i * 2.1 + time) * 14.0, -14.0 - t * 18.0)
			var color := Color(GOLD, 1.0 - t)
			on.draw_rect(Rect2(note, Vector2(3, 2)), color)
			on.draw_rect(Rect2(note + Vector2(2, -5), Vector2(1, 6)), color)


## Quadrado de runas com vinho escorrendo das linhas.
static func _runes(on: CanvasItem, center: Vector2, half: float, time: float) -> void:
	on.draw_rect(Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0), Color(WINE, 0.16))
	var inner := half * 0.62
	for reach: float in [half, inner]:
		on.draw_rect(Rect2(center - Vector2(reach, reach), Vector2(reach, reach) * 2.0), WINE, false, 2.0)
	var tips: Array[Vector2] = [Vector2(0, -inner), Vector2(inner, 0), Vector2(0, inner), Vector2(-inner, 0)]
	for i in 4:
		on.draw_line(center + tips[i], center + tips[(i + 1) % 4], WINE, 1.0)
		var corner := center + Vector2(-1 if i % 2 == 0 else 1, -1 if i < 2 else 1) * (half + inner) / 2.0
		on.draw_line(corner + Vector2(0, -5), corner + Vector2(0, 5), GOLD, 1.0)
		on.draw_line(corner + Vector2(0, -5), corner + Vector2(4, -1), GOLD, 1.0)
		on.draw_line(corner + Vector2(0, 1), corner + Vector2(-4, 4), GOLD, 1.0)
	for i in 14:
		var t := fposmod(time * 0.5 + i * 0.37, 1.0)
		var top := center + Vector2(-half + (i % 7 + 0.5) * half * 2.0 / 7.0, -half if i < 7 else inner)
		on.draw_rect(Rect2(top, Vector2(2, 3.0 + t * 11.0)), Color(WINE, 1.0 - t * 0.7))


static func _angel(on: CanvasItem, pos: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		on.draw_colored_polygon(PackedVector2Array([pos + Vector2(side * 2, 0), pos + Vector2(side * 14, -7),
			pos + Vector2(side * 12, 1), pos + Vector2(side * 8, 5)]), Color(1, 1, 1, 0.85))
	on.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -3), pos + Vector2(5, 9), pos + Vector2(-5, 9)]), Color("f4e7c9"))
	on.draw_circle(pos + Vector2(0, -4), 3.0, Color("e8b98f"))
	on.draw_arc(pos + Vector2(0, -9), 3.5, 0.0, TAU, 12, GOLD, 1.0)


## Bigorna Viva, que pula ao bater, e Drone de Sucata.
static func turret(on: CanvasItem, kind: String, pos: Vector2, time: float) -> void:
	var dark := Color("2b2438")
	var steel := Color("8d97a8")
	on.draw_circle(pos, 6.0, Color(0, 0, 0, 0.25))
	if kind == "ferreiro":
		var base := pos + Vector2(0, -absf(sin(time * PI)) * 7.0)
		on.draw_rect(Rect2(base + Vector2(-10, -15), Vector2(20, 8)), dark)
		on.draw_rect(Rect2(base + Vector2(-9, -14), Vector2(18, 5)), steel)
		on.draw_rect(Rect2(base + Vector2(-4, -8), Vector2(8, 5)), dark)
		on.draw_rect(Rect2(base + Vector2(-7, -4), Vector2(14, 4)), Color("5b6170"))
		for x: float in [-4.0, 3.0]:
			on.draw_rect(Rect2(base + Vector2(x, -13), Vector2(2, 2)), GOLD)
		return
	var body := pos + Vector2(0, -20 + sin(time * 5.0) * 2.0)
	var blade := 5.0 + absf(sin(time * 30.0)) * 4.0
	on.draw_line(body + Vector2(-blade, -5), body + Vector2(blade, -5), Color(steel, 0.8), 1.0)
	on.draw_rect(Rect2(body + Vector2(-5, -4), Vector2(10, 8)), dark)
	on.draw_rect(Rect2(body + Vector2(-4, -3), Vector2(8, 6)), Color("b0703c"))
	on.draw_rect(Rect2(body + Vector2(-1, -1), Vector2(3, 3)), Color("8ffdf2") if int(time * 6.0) % 2 == 0 else GOLD)
