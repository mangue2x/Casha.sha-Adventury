class_name PathArt
extends Node2D
## Módulo 09 — efeitos dos caminhos das classes: cada um tem forma e cor próprias,
## desenhadas em pixels inteiros. O nó se apaga sozinho.

const TIME := 0.45
const ELEMENTS := {"fogo": Color("ff7a3c"), "gelo": Color("9fe4ff"), "eletricidade": Color("ffe45c")}

var _fact: Dictionary
var _color: Color
var _age := 0.0
var _seed := 0


static func show_on(parent: Node2D, fact: Dictionary) -> void:
	var art := PathArt.new()
	art._fact = fact
	art._color = ELEMENTS.get(fact.element, tint(fact.path)) if fact.path == "elementalista" else tint(fact.path)
	art._seed = randi() % 100
	art.position = Vector2(fact.pos).round()
	parent.add_child(art)


static func tint(path: String) -> Color:
	return Color(str(ClassPaths.def(path).get("color", "#f4e7c9")))


static func icon(path: String) -> Texture2D:
	return load("res://assets/classes/caminhos/%s.png" % path)


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / TIME, 0.0, 1.0)
	var fade := 1.0 - t * t
	var color := Color(_color, fade)
	var white := Color(1, 1, 1, fade)
	var radius := maxf(16.0, float(_fact.radius))
	var to: Vector2 = Vector2(_fact.to) - Vector2(_fact.pos)
	if _fact.shape == "toque":
		_dotted(Vector2(0, -8), to + Vector2(0, -8), color)
		return
	match _fact.path:
		"boxeador":
			if _fact.shape == "final":
				_star(Vector2(0, -26), 9.0, color, white)
			else:  # marca de luva, uma de cada lado
				var side := 6.0 if _seed % 2 == 0 else -6.0
				_star(Vector2(side, -8), 6.0 + 8.0 * t, color, white)
		"monge":
			if _fact.shape == "linha":
				var dir := to.normalized()
				var at := to * minf(1.0, t * 1.6)
				for i in 3:  # palma aberta que avança
					draw_arc(at - dir * i * 9.0 + Vector2(0, -6), 14.0 - i * 3.0, dir.angle() - 1.1, dir.angle() + 1.1, 14, Color(color, fade / (i + 1)), 3.0 - i)
			else:
				_petals(radius * (0.4 + 0.6 * t), 8, color)
		"brigao":
			for i in 7:  # rachaduras no chão
				var a := TAU * i / 7.0 + _seed
				var mid := Vector2.from_angle(a) * radius * 0.5 * minf(1.0, t * 3.0)
				var tip := Vector2.from_angle(a + 0.25) * radius * minf(1.0, t * 3.0)
				draw_line(Vector2.ZERO, mid, color, 3.0)
				draw_line(mid, tip, color, 2.0)
				draw_rect(Rect2((tip + Vector2(0, -18.0 * sin(t * PI))).round(), Vector2(3, 3)), white)
		"samurai":
			if _fact.shape == "avanco":
				draw_line(Vector2(0, -6), to + Vector2(0, -6), color, 5.0 * fade + 1.0)
				draw_line(Vector2(0, -6), to + Vector2(0, -6), white, 1.0)
			else:
				draw_arc(Vector2(0, -4), radius, TAU * t, TAU * t + 4.2, 30, color, 4.0)
				draw_arc(Vector2(0, -4), radius - 2.0, TAU * t + 1.0, TAU * t + 4.0, 30, white, 1.0)
		"duelista":
			var a := (_seed % 5 - 2) * 0.35
			var dir := Vector2.from_angle(a)
			draw_line(Vector2(0, -8) - dir * 22.0 * (1.0 - t), Vector2(0, -8) + dir * 22.0, color, 3.0)
			draw_line(Vector2(0, -8) + Vector2(-5, 0), Vector2(5, -8), white, 1.0)
			draw_line(Vector2(0, -13), Vector2(0, -3), white, 1.0)
		"cavaleiro":
			draw_arc(Vector2.ZERO, radius * (0.5 + 0.5 * t), 0.0, TAU, 32, color, 3.0)
			for i in 6:  # escudos em roda
				_shield(Vector2.from_angle(TAU * i / 6.0) * radius * (0.5 + 0.4 * t), color, white)
		"elementalista":
			_element(t, radius, color, white)
		"conjurador":
			for i in 5:  # fogos que sobem
				var x := (i - 2) * 7.0
				var y := -t * 26.0 - absf(x) * 0.4
				draw_circle(Vector2(x, y).round(), 3.0, color)
				draw_rect(Rect2(Vector2(x - 1, y - 1).round(), Vector2(2, 2)), white)
			draw_arc(Vector2.ZERO, radius * (0.6 + 0.4 * t), 0.0, TAU, 24, Color(color, fade * 0.6), 1.0)
		"arcanista":
			var size := radius * (1.0 - 0.6 * t if t < 0.35 else minf(1.0, 0.4 + t))
			draw_arc(Vector2.ZERO, size, 0.0, TAU, 32, color, 2.0)
			for turn in 2:  # dois triângulos girando
				var points := PackedVector2Array()
				for i in 4:
					points.append(Vector2.from_angle(TAU * i / 3.0 + t * 2.0 + turn * PI) * size)
				draw_polyline(points, color if turn == 0 else white, 1.0)


func _element(t: float, radius: float, color: Color, white: Color) -> void:
	match _fact.element:
		"gelo":
			for i in 6:
				var tip := Vector2.from_angle(TAU * i / 6.0) * radius * minf(1.0, t * 2.5)
				draw_line(Vector2.ZERO, tip, color, 2.0)
				draw_line(tip * 0.6, tip * 0.6 + tip.rotated(0.8).normalized() * 6.0, white, 1.0)
		"fogo":
			for i in 9:
				var at := Vector2.from_angle(TAU * i / 9.0) * radius * (0.3 + 0.6 * t)
				draw_circle((at + Vector2(0, -12.0 * t)).round(), 4.0 * (1.0 - t) + 1.0, color)
		_:
			var from := Vector2(0, -90)
			for i in range(1, 7):  # raio que cai do alto
				var next := Vector2((((_seed + i * 37) % 17) - 8) * (0.0 if i == 6 else 1.0), -90.0 + i * 15.0)
				draw_line(from, next, color, 3.0)
				draw_line(from, next, white, 1.0)
				from = next
			draw_arc(Vector2.ZERO, radius * minf(1.0, t * 2.0), 0.0, TAU, 28, color, 1.0)


func _star(at: Vector2, size: float, color: Color, core: Color) -> void:
	for i in 8:
		var length := size if i % 2 == 0 else size * 0.6
		draw_line(at + Vector2.from_angle(TAU * i / 8.0) * size * 0.3, at + Vector2.from_angle(TAU * i / 8.0) * length, color, 2.0)
	draw_circle(at, size * 0.3, core)


func _petals(size: float, amount: int, color: Color) -> void:
	for i in amount:
		draw_arc(Vector2.from_angle(TAU * i / amount) * size * 0.6, size * 0.4, 0.0, TAU, 14, color, 1.0)


func _shield(at: Vector2, color: Color, core: Color) -> void:
	at = at.round()
	draw_rect(Rect2(at + Vector2(-4, -10), Vector2(8, 6)), color)
	draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 2)), color)
	draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 2)), color)
	draw_rect(Rect2(at + Vector2(-1, -9), Vector2(2, 5)), core)


func _dotted(from: Vector2, to: Vector2, color: Color) -> void:
	for i in 6:
		draw_circle(from.lerp(to, i / 5.0).round(), 2.0, color)


## O espírito do Conjurador, que gira em volta do dono.
static func spirit(on: CanvasItem, pos: Vector2, time: float) -> void:
	var color := tint("conjurador")
	var at := (pos + Vector2(0, -16 + sin(time * 4.0) * 2.0)).round()
	on.draw_circle(pos, 4.0, Color(0, 0, 0, 0.25))
	on.draw_circle(at, 7.0, Color(color, 0.25))
	on.draw_rect(Rect2(at + Vector2(-5, -6), Vector2(10, 11)), Color("173b3a"))
	on.draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 9)), color)
	for i in 3:  # barra ondulada
		on.draw_rect(Rect2(at + Vector2(-4 + i * 3, 4 + (int(time * 6.0) + i) % 2), Vector2(2, 3)), color)
	on.draw_rect(Rect2(at + Vector2(-3, -2), Vector2(2, 3)), Color("173b3a"))
	on.draw_rect(Rect2(at + Vector2(1, -2), Vector2(2, 3)), Color("173b3a"))
