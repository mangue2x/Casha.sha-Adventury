class_name PixelBar
extends RefCounted
## Módulo 09 — barra em blocos usada pela XP e pelo domínio: ferro em volta,
## ponta em lança e brilho em cima, no mesmo desenho da barra dos chefes.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const BACK := Color("1a1024")
const EMPTY := Color("33203c")
const IRON := Color("8d7f9e")
const IRON_DARK := Color("4b3f5c")
const GOLD := Color("ffcb54")
const CREAM := Color("fff3d6")


## `part` é o quanto está cheio, e `shown`, até onde o rastro claro já chegou.
static func draw(on: CanvasItem, frame: Rect2, part: float, shown: float, color: Color, blocks: int, tip := GOLD) -> void:
	cut_rect(on, frame, BACK)
	cut_rect(on, frame.grow(-1.0), IRON_DARK)
	on.draw_rect(Rect2(frame.position + Vector2(2, 1), Vector2(frame.size.x - 4.0, 1)), IRON)
	for i in 4:
		var side := Rect2(frame.end.x + i, frame.position.y + i + 1.0, 1, frame.size.y - 2.0 * (i + 1))
		if side.size.y > 0.0:
			on.draw_rect(side, BACK if i == 3 else tip)
	var inside := frame.grow(-2.0)
	on.draw_rect(inside, EMPTY)
	var full := roundf(inside.size.x * clampf(part, 0.0, 1.0))
	var trail := roundf(inside.size.x * clampf(shown, 0.0, 1.0))
	# O que acabou de entrar aparece claro, e a cor vem atrás.
	on.draw_rect(Rect2(inside.position, Vector2(full, inside.size.y)), CREAM)
	var solid := minf(full, trail)
	if solid > 0.0:
		on.draw_rect(Rect2(inside.position, Vector2(solid, inside.size.y)), color)
		on.draw_rect(Rect2(inside.position, Vector2(solid, 1)), color.lightened(0.55))
		on.draw_rect(Rect2(inside.position + Vector2(0, inside.size.y - 2.0), Vector2(solid, 2)), color.darkened(0.3))
	for i in range(1, blocks):
		on.draw_rect(Rect2(inside.position + Vector2(roundf(inside.size.x * i / blocks), 0), Vector2(1, inside.size.y)), Color(BACK, 0.55))


## Retângulo sem os quatro cantos.
static func cut_rect(on: CanvasItem, r: Rect2, color: Color) -> void:
	on.draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), color)
	on.draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), color)


static func wide(text: String, font_size := 8) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Letra com contorno escuro, para ler sobre qualquer chão. `at` é a linha de base.
static func write(on: CanvasItem, text: String, at: Vector2, color: Color, font_size := 8) -> void:
	for x in [-1.0, 0.0, 1.0]:
		for y in [-1.0, 0.0, 1.0]:
			on.draw_string(FONT, at + Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, BACK)
	on.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Aproxima o rastro do valor de verdade; se a barra esvaziou, vai direto.
static func follow(shown: float, part: float, delta: float) -> float:
	return part if part < shown else minf(part, shown + delta * maxf(0.25, (part - shown) * 3.0))
