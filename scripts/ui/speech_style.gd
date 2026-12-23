class_name SpeechStyle
extends StyleBox
## Módulo 09 — fundo pixelado das falas, com a moldura de cordel por cima. O
## preto suave fica atrás do texto e esquenta para vermelho e laranja nas
## bordas. Os chefes trocam a moldura e os tons. O desenho sai do tamanho da caixa, para os pixels nunca esticarem.

const FRAME := preload("res://assets/ui/fala.tres")
const EDGE := 6.0  # o fundo começa embaixo da moldura
const TONES: Array[Color] = [Color("1c1317"), Color("33151a"), Color("5c1a1e"), Color("8f2620"), Color("cf5a26")]
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const KEPT := 24  # tamanhos guardados

var _frame: StyleBox
var _tones: Array[Color]
var _drawn := {}  # Vector2i -> ImageTexture


func _init(frame: StyleBox = FRAME, tones: Array[Color] = TONES) -> void:
	_frame = frame
	_tones = tones
	content_margin_left = frame.content_margin_left
	content_margin_top = frame.content_margin_top
	content_margin_right = frame.content_margin_right
	content_margin_bottom = frame.content_margin_bottom


func _draw(canvas: RID, rect: Rect2) -> void:
	var inside := rect.grow(-EDGE)
	if inside.size.x >= 1.0 and inside.size.y >= 1.0:
		var cell := 4 if inside.size.y > 60.0 else 2
		var grid := Vector2i((inside.size / cell).ceil())
		var source := Rect2(Vector2.ZERO, inside.size / cell)
		RenderingServer.canvas_item_add_texture_rect_region(canvas, inside, _texture(grid).get_rid(), source)
	_frame.draw(canvas, rect)


func _texture(grid: Vector2i) -> ImageTexture:
	if not _drawn.has(grid):
		if _drawn.size() >= KEPT:
			_drawn.clear()
		_drawn[grid] = ImageTexture.create_from_image(paint(grid, _tones))
	return _drawn[grid]


## Um pixel por quadradinho. O pontilhado mistura cada tom com o vizinho.
static func paint(grid: Vector2i, tones: Array[Color] = TONES) -> Image:
	var im := Image.create_empty(grid.x, grid.y, false, Image.FORMAT_RGB8)
	for y in grid.y:
		var low := (y + 0.5) / grid.y
		for x in grid.x:
			var side := absf(2.0 * (x + 0.5) / grid.x - 1.0)
			var wave := 0.07 * sin(x * 0.33) + 0.05 * sin(x * 0.13 + y * 0.6)
			var heat := 0.62 * low * low + 0.75 * pow(side, 9.0) + wave
			var step := heat * (tones.size() - 1) + (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0
			im.set_pixel(x, y, tones[clampi(floori(step), 0, tones.size() - 1)])
	return im
