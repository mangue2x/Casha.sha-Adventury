extends SceneTree
## Godot --headless --path . --script tools/sprites/caixa_fala.gd
## Caixa das falas: borda de madeira com dentes de cordel, tampinhas de garrafa
## nos cantos, bandeirinhas de São João, placa de bar e o caranguejo. A dos
## chefes troca as cores por roxo e as tampinhas por caveiras, e tem chifres.
const FOLDER := "res://assets/ui/"
const INK := {"x": "1b1424", "r": "e02c3f", "d": "8f1d38", "o": "f58a4b", "g": "ffcb54",
	"G": "d4a75d", "w": "fff6d9", "t": "2fb59b", "T": "1b7f78", "b": "8a5232", "B": "5e3527", "l": "b5743f",
	"a": "a8642a", "A": "d99a4e", "s": "c9a27a"}
const BOSS_INK := {"x": "0d0814", "r": "7a3bc0", "g": "d9c2ff", "G": "4b2478", "w": "f3ead9", "b": "3a2159", "B": "1f1033",
	"l": "7a3bc0", "h": "c9b79c", "H": "8a7466", "D": "55434a"}
const SKULL := [
	"..xxxxx..",
	".xwwwwwx.",
	"xwwwwwwwx",
	"xwxxwxxwx",
	"xwxxwxxwx",
	"xwwwxwwwx",
	".xwwwwwx.",
	".xwxwxwx.",
	"..xxxxx.."]
const HORN := [
	".xx.........",
	"xwwx........",
	"xwhx........",
	"xwhHx.......",
	"xhhHx.......",
	"xhhhHx......",
	".xhhHHxx....",
	".xhhhHHHxxx.",
	"..xhhhHHHHDx",
	"...xHHHDDDDx",
	"....xxxxxxx."]
const CAP := [
	"..xxxxx..",
	".xgrgrgx.",
	"xgrrrrrgx",
	"xrrrwrrrx",
	"xgrwwwrgx",
	"xrrrwrrrx",
	"xgrrrrrgx",
	".xgrgrgx.",
	"..xxxxx.."]
const BAND := ["xxxx", "rrrg", "GrGG", "BBBB", "xxxx"]  # de fora para dentro
const FLAGS := ["r", "g", "t", "w", "o"]
const FLAG := ["ccccccc", "ccccccc", "ccccccc", "ccccccc", "ccc.ccc", "cc...cc", "c.....c"]
const PLAQUE := [
	"..xxxxxxxxxxxx..",
	".xllllllllllllx.",
	"xlbbbbbbbbbbbbBx",
	"xlbgbbbbbbbbgbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbbbbBBBBbbbbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbbbbBBBBbbbbBx",
	"xlbbbbbbbbbbbbBx",
	"xlbgbbbbbbbbgbBx",
	"xlbbbbbbbbbbbbBx",
	".xBBBBBBBBBBBBx.",
	"..xxxxxxxxxxxx.."]
const CRAB := [
	"....xxxxxx..............",
	"..xxoorrrrx.......xxx...",
	".xoorrrrxx........xgx...",
	".xorrrxx..........xax...",
	"xorrrx...xx......xaAax..",
	"xorrrxxxxrx......xaAax..",
	"xrrrrrrrrx.......xwwwx..",
	".xdrrrrrx........xwrwx..",
	"..xddrrxxxxxxxx..xwwwx..",
	"...xxrxttttgtttxxxaAaxx.",
	"....xxtttTgwgTttxrrrrrox",
	"....xrxxxrrgrrxxxrdrrrrx",
	"....xrwwxrrrrxwwrxddddx.",
	"....xrwxxrrrrxxwrxxxxx..",
	"....xrwwwrrrrwwwrx......",
	"...xxrrrrwwwwrrrrxx.....",
	"..xrxxrrrrwwrrrrxxrx....",
	".xrrxdxddooooddxdxrrx...",
	".xrx.xrxxxxxxxxrx.xrx...",
	".xx..xx........xx..xx..."]


func _init() -> void:
	_frame(INK, CAP).save_png(FOLDER + "fala.png")
	_frame(BOSS_INK, SKULL).save_png(FOLDER + "fala_chefe.png")
	_flags().save_png(FOLDER + "fala_bandeirinhas.png")
	_drawing(PLAQUE).save_png(FOLDER + "fala_placa.png")
	_drawing(PLAQUE, BOSS_INK).save_png(FOLDER + "fala_placa_chefe.png")
	_drawing(HORN, BOSS_INK).save_png(FOLDER + "fala_chifre.png")
	_drawing(CRAB).save_png(FOLDER + "fala_caranguejo.png")
	quit()


## 28x28, com margens de 9. O meio fica vazio: o fundo é de SpeechStyle. A borda
## fica 2 px para dentro, atrás das tampinhas.
func _frame(ink: Dictionary, corner_art: Array) -> Image:
	var im := Image.create_empty(28, 28, false, Image.FORMAT_RGBA8)
	for depth in BAND.size():
		for i in range(2 + depth, 26 - depth):
			var tint := Color(ink[BAND[depth][(i + 2) % 4]])
			for at: Vector2i in [Vector2i(i, 2 + depth), Vector2i(i, 25 - depth), Vector2i(2 + depth, i), Vector2i(25 - depth, i)]:
				im.set_pixelv(at, tint)
	for corner: Vector2i in [Vector2i.ZERO, Vector2i(19, 0), Vector2i(0, 19), Vector2i(19, 19)]:
		_stamp(im, corner_art, corner, "", ink)
	return im


func _flags() -> Image:
	var im := Image.create_empty(FLAGS.size() * 10, 8, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(0, 0, im.get_width(), 1), Color(INK.s))
	for i in FLAGS.size():
		_stamp(im, FLAG, Vector2i(i * 10 + 1, 1), FLAGS[i])
	return im


func _drawing(rows: Array, ink := INK) -> Image:
	var im := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	_stamp(im, rows, Vector2i.ZERO, "", ink)
	return im


func _stamp(im: Image, rows: Array, at: Vector2i, tint := "", ink := INK) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				im.set_pixel(at.x + x, at.y + y, Color(ink[tint if key == "c" else key]))
