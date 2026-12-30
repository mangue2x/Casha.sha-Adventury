class_name PlayerProportions
extends RefCounted
## Folhas de repouso e caminhada dos oito jogáveis fixos. As aparências
## montadas pelo jogador e as ações antigas continuam com suas camadas.

const SIDE := 32
const DRAWN_PATH := "res://assets/characters/jogaveis/repouso_e_andar.png"
const DRAWN := ["crianca", "clt", "mariapolus", "mendigo", "peludinho", "taroba", "ratao", "jo"]
static var _atlas: Image
static var _drawn := {}
# Cortes em faixas planas de cada desenho. As marcas do rosto ficam fora
# dos cortes verticais. O Personalizável usa cortes discretos entre camadas.
const DEFAULT := [[7, 24], [5, 22, 26]]
const CUTS := {
	"crianca": [[6, 9, 22, 25], [5, 14, 22, 25]],
	"clt": [[4, 27], [4, 8, 22, 29]],
	"mariapolus": [[5, 7, 24, 26], [5, 10, 22, 27]],
	"mendigo": [[4, 8, 23, 27], [5, 12, 21, 24]],
	"peludinho": [[7, 24], [5, 11, 24, 26]],
	"taroba": [[7, 24], [4, 11, 24, 27]],
	"ratao": [[6, 9, 22, 25], [10, 14, 24, 26]],
	"jo": [[6, 25], [3, 8, 15, 24]],
}


static func drawn_base(lineage: String) -> ImageTexture:
	if not _drawn.has(lineage):
		var row := DRAWN.find(lineage)
		if row < 0:
			return null
		if _atlas == null:
			_atlas = Hd.image(load(DRAWN_PATH))
		var width := _atlas.get_width()
		var front := _atlas.get_region(Rect2i(0, row * SIDE, width, SIDE))
		var sheet := Image.create(width, 4 * SIDE, false, Image.FORMAT_RGBA8)
		for direction in 3:
			sheet.blit_rect(front, Rect2i(0, 0, width, SIDE), Vector2i(0, direction * SIDE))
		for col in width / SIDE:
			var reflected := front.get_region(Rect2i(col * SIDE, 0, SIDE, SIDE))
			reflected.flip_x()
			sheet.blit_rect(reflected, Rect2i(0, 0, SIDE, SIDE), Vector2i(col * SIDE, 3 * SIDE))
		_drawn[lineage] = Hd.half(sheet)
	return _drawn[lineage]


static func apply(sheet: ImageTexture, lineage: String, keep_columns: Array = []) -> ImageTexture:
	var source := Hd.image(sheet)
	var out := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
	var cuts: Array = CUTS.get(lineage, DEFAULT)
	var columns: Array = cuts[0]
	var rows: Array = cuts[1]
	var width := SIDE - columns.size()
	var narrow := Image.create(width, SIDE, false, Image.FORMAT_RGBA8)
	for row in source.get_height() / SIDE:
		for col in source.get_width() / SIDE:
			var origin := Vector2i(col, row) * SIDE
			if col in keep_columns:
				out.blit_rect(source, Rect2i(origin, Vector2i.ONE * SIDE), origin)
				continue
			var px := 0
			for x in SIDE:
				if x not in columns:
					narrow.blit_rect(source, Rect2i(origin.x + x, origin.y, 1, SIDE), Vector2i(px, 0))
					px += 1
			# Preenche de cima para baixo a partir do recuo. O último pixel
			# do pé continua na mesma linha da folha que o jogo já usa.
			var at := origin + Vector2i(columns.size() / 2, rows.size())
			for y in SIDE:
				if y not in rows:
					out.blit_rect(narrow, Rect2i(0, y, width, 1), at)
					at.y += 1
	return Hd.half(out)
