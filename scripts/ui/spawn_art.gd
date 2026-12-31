class_name SpawnArt
extends RefCounted
## Módulo 09 — aviso no chão de onde uma criatura vai aparecer. O círculo que
## fecha diz quando; o desenho muda com a masmorra.

const RADIUS := 13.0
const BITS := 6
const COLORS := {"ruinas_fumaca": Color("b9b3c7"), "masmorra_fios": Color("e07bff"), "templo_gosma": Color("9be35a"),
	"masmorra_mago": Color("5fe0ff"), "corte_jokenpo": Color("ffcb54"), "salao_olorff": Color("f0485a"), "festa_entrosa": Color("ff9a3c"), "": Color("e8a75a")}


static func draw(on: Node2D, pos: Vector2, part: float, dungeon: String, time: float) -> void:
	var color: Color = COLORS.get(dungeon, COLORS[""])
	on.draw_circle(pos, RADIUS, Color(0.06, 0.04, 0.1, 0.25 + 0.3 * part))
	match dungeon:
		"ruinas_fumaca":  # rolos de fumaça subindo
			for i in BITS:
				var rise := fposmod(time * 0.9 + i / float(BITS), 1.0)
				var at := pos + Vector2(sin(i * 2.4 + time) * 8.0, 4.0 - rise * 18.0)
				on.draw_circle(at.round(), 2.0 + 3.0 * rise, Color(color, 0.5 * (1.0 - rise)))
		"masmorra_fios":  # fios que se juntam no meio
			for i in BITS:
				var edge := pos + Vector2.from_angle(TAU * i / BITS + time * 0.8) * RADIUS
				on.draw_line(edge.round(), pos.lerp(edge, 0.35 * (1.0 - part)).round(), Color(color, 0.8), 1.0)
		"templo_gosma":  # bolhas na poça
			on.draw_circle(pos, RADIUS * (0.5 + 0.4 * part), Color(color, 0.35))
			for i in BITS:
				var pop := fposmod(time * 1.3 + i * 0.37, 1.0)
				on.draw_arc((pos + Vector2.from_angle(i * 2.1) * 7.0).round(), 1.0 + 3.0 * pop, 0.0, TAU, 8, Color(color, 1.0 - pop), 1.0)
		"masmorra_mago":  # zeros e uns girando
			for i in BITS:
				var at := (pos + Vector2.from_angle(TAU * i / BITS - time * 1.5) * 9.0).round()
				if i % 2 == 0:
					on.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 5)), color, false, 1.0)
				else:
					on.draw_rect(Rect2(at - Vector2(0, 2), Vector2(1, 5)), color)
		_:  # rachaduras no chão
			for i in BITS:
				var way := Vector2.from_angle(TAU * i / BITS + 0.4)
				var bend := pos + way * RADIUS * 0.5 * part + way.orthogonal() * (2.0 if i % 2 == 0 else -2.0)
				on.draw_polyline(PackedVector2Array([pos, bend.round(), (pos + way * RADIUS * part).round()]), Color(color, 0.9), 1.0)
	on.draw_arc(pos, RADIUS + 1.0, -PI / 2.0, TAU * part - PI / 2.0, 24, color, 2.0)
