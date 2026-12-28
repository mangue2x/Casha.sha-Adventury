class_name AttackInk
extends RefCounted
## Marcas de chão e rastros desenhados como recortes, fibras e costuras.
## As medidas já chegam dos efeitos do combate. A arte não escolhe alvos.

const INK := Color("241a2c")
const LINEN := Color("fff0c5")
const THREAD := Color("f29373")
const PAPER := Color("c1e5ef")


## Um corte aberto feito de pequenas lâminas. O leque inteiro é perigoso.
static func fan(on: CanvasItem, at: Vector2, angle: float, span: float, reach: float, phase: float, tint: Color) -> void:
	if reach <= 0.0 or span <= 0.0:
		return
	var edge := PackedVector2Array([at])
	var teeth := clampi(ceili(reach * span / 9.0), 5, 16)
	for i in teeth + 1:
		var way := Vector2.from_angle(angle + span * (float(i) / teeth - 0.5))
		edge.append(at + way * reach)
	on.draw_colored_polygon(edge, Color(tint, 0.16))
	edge.append(at)
	on.draw_polyline(edge, Color(INK, 0.9), 3)
	on.draw_polyline(edge, Color(tint, 0.85), 1)
	for i in teeth:
		var first := edge[i + 1]
		var last := edge[i + 2]
		var inner := at.lerp((first + last) / 2.0, 0.7 + 0.18 * phase)
		on.draw_colored_polygon(PackedVector2Array([first, last, inner]), Color(LINEN if phase >= 0.82 else tint, 0.9))


## Duas bordas mostram o corredor todo. As travessas avançam como passos.
static func corridor(on: CanvasItem, at: Vector2, way: Vector2, length: float, width: float, phase: float, tint: Color, fold := false) -> void:
	if length <= 0.0 or width <= 0.0 or way.is_zero_approx():
		return
	var half := way.orthogonal() * width * 0.5
	var end := at + way * length
	on.draw_colored_polygon(PackedVector2Array([at - half, end - half, end + half, at + half]), Color(tint, 0.14))
	for sign_: float in [-1.0, 1.0]:
		on.draw_line(at + half * sign_, end + half * sign_, INK, 3)
		on.draw_line(at + half * sign_, end + half * sign_, Color(tint, 0.88), 1)
	var count := clampi(ceili(length / (18.0 if fold else 13.0)), 2, 18)
	for i in count:
		var part := (float(i) + 0.2 + phase * 0.65) / count
		var p := at.lerp(end, part)
		var size := minf(width * 0.4, length / count * 0.34)
		if fold:
			crease(on, p, way, size, Color(tint.lerp(LINEN, phase), 0.85))
		else:
			on.draw_polyline(PackedVector2Array([p - half * 0.78, p + way * size, p + half * 0.78]), Color(tint.lerp(LINEN, phase), 0.83), 1)


## Marcas geométricas encostadas na borda real. Costuras apontam para fora.
static func patch(on: CanvasItem, at: Vector2, radius: float, phase: float, tint: Color, mark := "costura") -> void:
	if radius <= 0.0:
		return
	var count := clampi(ceili(radius * TAU / 12.0), 8, 28)
	var border := PackedVector2Array()
	for i in count + 1:
		border.append(at + Vector2.from_angle(TAU * i / count) * radius)
	on.draw_colored_polygon(border.slice(0, count), Color(tint, tint.a * (0.12 + phase * 0.07)))
	on.draw_polyline(border, Color(INK, tint.a), 3)
	on.draw_polyline(border, Color(tint, tint.a * 0.75), 1)
	for i in count:
		var way := (border[i] - at).normalized()
		var base := border[i]
		var lit := i < ceili(phase * count)
		var fiber := Color(LINEN if lit else tint, tint.a * (0.95 if lit else 0.6))
		match mark:
			"pedra":
				var across := way.orthogonal()
				on.draw_colored_polygon(PackedVector2Array([base, base - way * 7.0 + across * 3.0,
					base - way * 10.0, base - way * 4.0 - across * 3.0]), fiber)
			"queda":
				on.draw_line(base - way * 5.0, base + way * 2.0, fiber, 2)
			"runa":
				crease(on, base - way * 3.0, -way, 3.0, fiber)
			_:
				var bias := way.orthogonal() * (2.0 if i % 2 == 0 else -2.0)
				on.draw_line(base - way * 5.0 + bias, base + way * 2.0 - bias, fiber, 1)


static func crease(on: CanvasItem, at: Vector2, way: Vector2, size: float, tint: Color) -> void:
	if size <= 0.0:
		return
	var side := way.orthogonal() * size
	var head := at + way * size
	var tail := at - way * size
	on.draw_colored_polygon(PackedVector2Array([tail + side, head, at, tail - side, tail]), Color(tint, tint.a * 0.66))
	on.draw_polyline(PackedVector2Array([tail + side, head, tail - side]), tint, 1)
	on.draw_line(tail, head, Color(LINEN, tint.a), 1)


## Trilho sem largura de acerto presumida: cada marca é uma indicação de rumo.
static func sight(on: CanvasItem, at: Vector2, way: Vector2, reach: float, phase: float, tint: Color) -> void:
	for i in range(4):
		var p := at + way * lerpf(14.0, reach, (i + phase * 0.85) / 4.0)
		crease(on, p, way, 2.6, Color(tint.lerp(LINEN, phase), 0.45 + 0.45 * i / 3.0))


## Corte que aparece como fibra rompida. Mantém mancha, lâmina e lascas juntas.
static func cut(on: CanvasItem, at: Vector2, arm: Vector2, width: float, life: float, tint: Color) -> void:
	if arm.is_zero_approx() or width < 0.4 or life <= 0.0:
		return
	var side := arm.orthogonal().normalized() * width
	var start := at - arm
	var end := at + arm
	on.draw_colored_polygon(PackedVector2Array([start, at - arm * 0.30 + side, end, at + arm * 0.26 - side]), Color(INK, 0.8 * life))
	on.draw_colored_polygon(PackedVector2Array([start, at - arm * 0.24 + side * 0.52, end, at + arm * 0.2 - side * 0.47]), Color(tint, life))
	on.draw_polyline(PackedVector2Array([start, at - arm * 0.21 + side * 0.19, at + arm * 0.33 - side * 0.15, end]), Color(LINEN, life), 1)
	for i in 6:
		var bias := 1.0 if i % 2 == 0 else -1.0
		var p := start.lerp(end, (i + 0.5) / 6.0) + side * bias * (1.25 + (1.0 - life) * 0.7)
		on.draw_line(p, p + arm.normalized() * (3.0 + i % 3), Color(tint, life * 0.78), 1)


## O rastro usa a matéria do disparo. Contorno escuro separa tiro de cenário.
static func projectile(on: CanvasItem, tip: Vector2, direction: Vector2, travel: float, tint: Color, kind: String, hostile: bool) -> void:
	if direction.is_zero_approx():
		return
	var side := direction.orthogonal()
	var bold := 3.5 if hostile else 2.0
	var color := tint.lerp(THREAD, 0.34) if hostile else tint
	var foot := Vector2(0, 6)
	if hostile:
		on.draw_rect(Rect2(tip + foot - Vector2(3, 1), Vector2(6, 2)), Color(INK, 0.88))
	match kind:
		"papel":
			for i in range(1, 6):
				var p := tip - direction * travel * i / 6.0 + side * (1.5 if i % 2 == 0 else -1.5)
				crease(on, p, direction, 3.6 - 0.43 * i, Color(PAPER.lerp(color, 0.35), 1.0 - i / 6.0))
		"fogo", "luz":
			cut(on, tip - direction * travel * 0.5, direction * travel * 0.5, bold, 0.8, color)
			for i in range(1, 5):
				var p := tip - direction * travel * i / 5.0 + side * (i * 1.2 if i % 2 == 0 else -i * 1.2)
				on.draw_rect(Rect2(p.round(), Vector2.ONE * (3.0 - i * 0.5)), Color(color, 1.0 - i * 0.17))
		"agua", "gelo":
			for i in range(1, 6):
				var p := tip - direction * travel * i / 6.0 + side * sin(i * 2.1) * 3.0
				on.draw_colored_polygon(PackedVector2Array([p + direction * 3.0, p + side * 2.0, p - direction * 2.0, p - side * 2.0]),
					Color(color.lerp(LINEN, 0.24), 1.0 - i * 0.145))
		"eletricidade", "ar", "vento", "som":
			var path := PackedVector2Array([tip])
			for i in range(1, 7):
				path.append(tip - direction * travel * i / 6.0 + side * (2.4 if i % 2 == 0 else -2.4))
			on.draw_polyline(path, Color(INK, 0.8), bold + 1)
			on.draw_polyline(path, Color(color, 0.85), 1)
		"terra", "sombra":
			for i in range(1, 6):
				var p := tip - direction * travel * i / 6.0 + side * (i % 3 - 1) * 2.0
				on.draw_rect(Rect2(p.round(), Vector2(5.5, 3.5) * (1.0 - i / 7.0)), Color(color, 1.0 - i / 6.0))
		_:
			for i in range(1, 5):
				var p := tip - direction * travel * i / 5.0
				on.draw_line(p - side * bold, p + side * bold, Color(color, 0.8 - i * 0.14), 1)
	if hostile and kind != "papel":
		crease(on, tip, direction, bold, Color(THREAD, 0.8))
