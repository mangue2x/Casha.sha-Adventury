extends SceneTree
## Godot --headless --script tools/sprites/amigos.gd
## Os 13 amigos do Salão da Casha. Para mudar um deles, mexa na ficha em FRIENDS e
## rode de novo. Cada um tem a folha de andar (6 colunas: 2 parado e 4 andando;
## linhas: frente, costas, direita, esquerda) e a de gesto (4 quadros de 24x20, de frente).
const DIR := "res://assets/lobby/amigos/"
const INK := "211731"

## h cabelo, H brilho do cabelo, a pele, x contorno. Oito linhas de cima.
const HAIR := {
	"cacheado": [
		["....xx.xx.xx....", "...xhHxhhxHhx...", "..xhhhHhhHhhhx..", ".xhHhhhhhhhhHhx.", ".xhhhHhhhHhhhhx.", ".xhhaahaahaahhx.", "..xhaaaaaaaahx..", "..xaaaaaaaaaax.."],
		["....xx.xx.xx....", "...xhHxhhxHhx...", "..xhhhHhhHhhhx..", ".xhHhhhhhhhhHx..", ".xhhhHhhhHhhhx..", ".xhhHhhhaahaax..", "..xhhhhaaaaaax..", "..xxhhaaaaaaax.."]],
	"cacheado_curto": [
		["................", "....xxxxxxxx....", "...xhHhhHhhHx...", "..xhhhHhhHhhhx..", "..xhHhhhhhhHhx..", "..xhahaahaahhx..", "..xaaaaaaaaaax..", "..xaaaaaaaaaax.."],
		["................", "....xxxxxxxx....", "...xhHhhHhhHx...", "..xhhhHhhHhhhx..", "..xhHhhhhhhHhx..", "..xhhhhaahaaax..", "..xhhaaaaaaaax..", "..xhhaaaaaaaax.."]],
	"ondulado": [
		["................", "....xxxxxxxx....", "...xhhhHhhhhx...", "..xhhHHhhhHhhx..", ".xhhhhhhHHhhhhx.", ".xhhhaahhaaahhx.", ".xhhaaaaaaaahhx.", "..xhaaaaaaaahx.."],
		["................", "....xxxxxxxx....", "...xhhhHhhhhx...", "..xhhHHhhhHhhx..", ".xhhhhhhHHhhhx..", ".xhhHhhhhaaaax..", ".xhhhhhaaaaaax..", "..xhhhaaaaaaax.."]],
	"franja": [
		["................", "....xxxxxxxx....", "...xhhhHHhhhx...", "..xhhHHHhhhhhx..", "..xhhhhhhhhhhx..", "..xhhhhhhhaahx..", "..xhhhaaaaaahx..", "..xaaaaaaaaaax.."],
		["................", "....xxxxxxxx....", "...xhhhHHhhhx...", "..xhhHHHhhhhhx..", "..xhhhhhhhhhhx..", "..xhhhhhhhhhax..", "..xhhhaaaaaaax..", "..xhhaaaaaaaax.."]],
	"espetado": [
		["...x..xx..x..x..", "..xhxxhhxxhxxhx.", "..xhhhHhhhHhhhx.", "..xhhHhhhHhhhx..", "..xhhhhhhhhhhx..", "..xhahahahahhx..", "..xaaaaaaaaaax..", "..xaaaaaaaaaax.."],
		["..x..x..xx..x...", ".xhxxhxxhhxxhx..", ".xhhhHhhhHhhhx..", "..xhhHhhhHhhhx..", "..xhhhhhhhhhhx..", "..xhhhhahahaax..", "..xhhaaaaaaaax..", "..xhhaaaaaaaax.."]],
	"black": [
		["...xxxxxxxxxx...", "..xhhHhhhHhhhx..", ".xhhhhhHhhhhHhx.", ".xhHhhhhhhHhhhx.", ".xhhhHhhhhhhHhx.", ".xhhhaaaaaahhhx.", ".xhaaaaaaaaaahx.", "..xaaaaaaaaaax.."],
		["...xxxxxxxxxx...", "..xhhHhhhHhhhx..", ".xhhhhhHhhhhHhx.", ".xhHhhhhhhHhhhx.", ".xhhhHhhhhhhHhx.", ".xhhhhhhhaaahx..", ".xhhhhaaaaaaax..", "..xhhaaaaaaaax.."]],
	"preso": [
		["......xxxx......", ".....xhHhhx.....", "...xxxhhhhxxx...", "..xhhHhhhhHhhx..", "..xhhhhhhhhhhx..", "..xhhaaaaaahhx..", "..xhaaaaaaaahx..", "..xaaaaaaaaaax.."],
		["...xxxx.........", "..xhHhhxxxxx....", "..xhhhhhhhhhx...", "..xhhHhhhhHhhx..", "..xhhhhhhhhhhx..", "..xhhhhhaaaaax..", "..xhhhaaaaaaax..", "..xhhaaaaaaaax.."]],
	"raspado": [
		["................", "....xxxxxxxx....", "...xhhhhhhhhx...", "..xhhhhhhhhhhx..", "..xhaaaaaaaahx..", "..xaaaaaaaaaax..", "..xaaaaaaaaaax..", "..xaaaaaaaaaax.."],
		["................", "....xxxxxxxx....", "...xhhhhhhhhx...", "..xhhhhhhhhhhx..", "..xhhhhaaaaaax..", "..xhhaaaaaaaax..", "..xaaaaaaaaaax..", "..xhhaaaaaaaax.."]],
	"curto": [
		["................", "....xxxxxxxx....", "...xhhhHHhhhx...", "..xhhhHhhhhhhx..", "..xhhhhhhhhhhx..", "..xhaaaaaaaahx..", "..xaaaaaaaaaax..", "..xaaaaaaaaaax.."],
		["................", "....xxxxxxxx....", "...xhhhHHhhhx...", "..xhhhHhhhhhhx..", "..xhhhhhhhhhhx..", "..xhhhhaaaaaax..", "..xhhaaaaaaaax..", "..xhhaaaaaaaax.."]],
}
## s camisa, S sombra da camisa, m manga, p calça, l perna abaixo da barra, k calçado.
const BODY := [
	["...xaaaaaaaax...", "..xssssssssssx..", ".xmxssssssssxmx.", ".xaxSssssssSxax.", "..xxppppppppxx..", "...xppxxxxppx...", "...xllx..xllx...", "...xkkx..xkkx..."],
	["...xxaaaaaaax...", "....xssssssx....", "....xsmmmssx....", "....xSsaasSx....", "....xppppppx....", "....xppppppx....", "....xllxxllx....", "....xkkxxkkx...."]]
const SLIM := [
	[".....xxxxxx.....", "....xhhhhhhx....", "...xhhhhhhhhx...", "...xhhhhhhhhx...", "...xaaaaaaaax...", "...xaaaaaaaax...", "...xaaaaaaaax...", "....xaaaaaax....",
		"...xxssssssxx...", "..xmxssssssxmx..", "..xaxssssssxax..", "..xaxSssssSxax..", "...xxppppppxx...", "....xppxxppx....", "....xllxxllx....", "....xkkxxkkx...."],
	[".....xxxxxx.....", "....xhhhhhhx....", "...xhhhhhhhhx...", "...xhhhhhhhhx...", "...xhhaaaaaax...", "...xhaaaaaaax...", "...xaaaaaaaax...", "....xaaaaaax....",
		".....xssssx.....", ".....xsmmsx.....", ".....xsaasx.....", ".....xSaaSx.....", ".....xppppx.....", ".....xppppx.....", ".....xllllx.....", ".....xkkkkx....."]]

const LIGHT := "f0c39c"
const TAN := "d99a6c"
const BROWN := "a8683f"
const DARK := "7a4a2e"
const FRIENDS := {
	# Descritos pela pessoa.
	"pedro": {"hair": "cacheado", "h": "4a2c1c", "H": "6f4527", "a": TAN, "s": "c8242c", "m": "c8242c", "p": "2b2b3d", "k": "e8e4ee",
		"stripes": "221a24", "beard": "bigode", "phones": "2b2b38", "gesture": "fone"},
	"nicolau": {"hair": "ondulado", "h": "2f1f1a", "H": "54362a", "a": LIGHT, "s": "f4f1f6", "m": "f4f1f6", "p": "d6bd8c", "k": "5a3a26",
		"beard": "cavanhaque_fino", "belt": "1d1822", "gesture": "cabelo"},
	"tavares": {"hair": "cacheado", "h": "2c1d1a", "H": "4d3329", "a": TAN, "s": "8d8f9c", "m": "8d8f9c", "p": "24212e", "l": TAN, "k": "e8e4ee",
		"glasses": "15111c", "bag": "3a2a22", "watch": "e8c46a", "gesture": "oculos"},
	"diego": {"hair": "cacheado_curto", "h": "261a18", "H": "493029", "a": BROWN, "s": "f4f1f6", "m": "f4f1f6", "sleeve": true, "p": "2f2d40", "k": "1d1822",
		"beard": "cavanhaque", "chain": "cfd6e6", "buds": "ffffff", "gesture": "corrente"},
	"nicolas_sousa": {"hair": "ondulado", "h": "5b3a22", "H": "85582f", "a": LIGHT, "s": "2350c4", "m": "2350c4", "p": "8b8d99", "k": "ffffff",
		"collar": "f4f1f6", "gesture": "embaixadinha"},
	"anthony": {"slim": true, "h": "6f8299", "H": "93a6bb", "a": TAN, "s": "f4f1f6", "m": "f4f1f6", "p": "2f2d40", "l": TAN, "k": "e8e4ee",
		"cap": "54657b", "watch": "2b2b38", "gesture": "relogio"},
	# Inventados, até a pessoa corrigir.
	"ze": {"hair": "raspado", "h": "3a2a25", "H": "3a2a25", "a": BROWN, "s": "3f9a5b", "m": BROWN, "p": "3f5f9a", "l": BROWN, "k": "b0713c",
		"beard": "cheia", "gesture": "danca"},
	"henryco": {"hair": "franja", "h": "d8a03e", "H": "f4cf6d", "a": LIGHT, "s": "7a4fc0", "m": "7a4fc0", "sleeve": true, "p": "3f5f9a", "k": "f4f1f6",
		"collar": "5c3799", "gesture": "alongamento"},
	"heitor": {"hair": "espetado", "h": "1f1a2b", "H": "433a5c", "a": TAN, "s": "f0b429", "m": "f0b429", "p": "2b4a7a", "k": "c8242c", "gesture": "golpes"},
	"rafael": {"hair": "curto", "h": "a8431f", "H": "d4642e", "a": LIGHT, "s": "2f7d6b", "m": "2f7d6b", "p": "6b4f3a", "k": "3a2a22",
		"frames": "b98a3c", "plaid": "56a891", "gesture": "livro"},
	"romulo": {"hair": "preso", "h": "241a1c", "H": "493439", "a": TAN, "s": "8a2f45", "m": "2b2733", "sleeve": true, "p": "38435c", "k": "1d1822",
		"jacket": "2b2733", "beard": "cheia", "gesture": "queixo"},
	"julio": {"hair": "curto", "h": "1f1a22", "H": "3f3644", "a": TAN, "s": "e8742c", "m": "e8742c", "sleeve": true, "p": "3a3a4a", "k": "f4f1f6",
		"collar": "b9531a", "gesture": "gole"},
	"augusto": {"hair": "black", "h": "1d1719", "H": "3a2d2f", "a": DARK, "s": "9cc4ea", "m": "9cc4ea", "sleeve": true, "p": "2b3352", "k": "4a2f22",
		"collar": "f4f1f6", "gesture": "aceno"},
}
const CELL := Vector2i(24, 20)  # quadro do gesto: sobra lugar para braço e bola
const PAD := Vector2i(4, 4)     # onde o amigo fica dentro dele

var _f := {}         # ficha do amigo em desenho
var _px := {}        # Vector2i -> cor em texto


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for id: String in FRIENDS:
		_f = FRIENDS[id]
		var walk := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
		for row in 4:
			for frame in 6:
				_figure(row, frame)
				_stamp(walk, frame, row, row == 3)
		walk.save_png(DIR + id + ".png")
		var gesture := Image.create_empty(CELL.x * 4, CELL.y, false, Image.FORMAT_RGBA8)
		for frame in 4:
			_figure(0, 0)
			_gesture(frame)
			for at: Vector2i in _px:
				if Rect2i(-PAD, CELL).has_point(at):
					gesture.set_pixelv(at + PAD + Vector2i(frame * CELL.x, 0), Color(_px[at]))
		gesture.save_png(DIR + id + "_gesto.png")
	quit()


func _stamp(sheet: Image, column: int, row: int, mirror: bool) -> void:
	for at: Vector2i in _px:
		if at.x >= 0 and at.x < 16 and at.y >= 0 and at.y < 16:
			sheet.set_pixel(column * 16 + (15 - at.x if mirror else at.x), row * 16 + at.y, Color(_px[at]))


func _dot(x: int, y: int, color: String) -> void:
	_px[Vector2i(x, y)] = color


func _line(from: int, to: int, y: int, color: String) -> void:
	for x in range(from, to + 1):
		_dot(x, y, color)


func _skin_shade() -> String:
	return Color(_f.a).darkened(0.18).to_html(false)


func _color(key: String) -> String:
	match key:
		"x": return INK
		"H": return _f.H
		"S": return Color(_f.s).darkened(0.2).to_html(false)
		"l": return _f.get("l", _f.p)
		"m": return _f.m
	return _f[key]


## row: 0 frente, 1 costas, 2 e 3 de lado.
func _figure(row: int, frame: int) -> void:
	_px = {}
	var side := row >= 2
	var slim: bool = _f.get("slim", false)
	var rows: Array = SLIM[int(side)] if slim else HAIR[_f.hair][int(side)] + BODY[int(side)]
	for y in 16:
		assert(str(rows[y]).length() == 16, "linha torta: " + rows[y])
		for x in 16:
			if rows[y][x] != ".":
				_dot(x, y, _color(rows[y][x]))
	if _f.get("sleeve", false) and not side:
		_dot(2, 11, _f.m)
		_dot(13, 11, _f.m)
	_clothes(side, row == 1)
	if row == 1:
		_back(slim)
	else:
		_face(side, slim)
	_wear(side, row == 1, slim)
	if frame == 1:
		_bob()
	elif frame >= 2:
		_step(frame - 2, side)


func _clothes(side: bool, back: bool) -> void:
	var left := 5 if side else 4
	var right := 10 if side else 11
	if _f.has("stripes"):
		_line(left, right, 10, _f.stripes)
		if not side:
			_dot(2, 10, _f.stripes)
			_dot(13, 10, _f.stripes)
	if _f.has("plaid"):
		for x in range(left, right + 1, 2):
			_dot(x, 9, _f.plaid)
			_dot(x + (1 if x < right else 0), 10, _f.plaid)
			_dot(x, 11, _f.plaid)
	if _f.has("jacket"):
		if back:
			for y in [9, 10, 11]:
				_line(left, right, y, _f.jacket)
		else:
			for y in [9, 10, 11]:
				_line(left, left + (3 if side else 1), y, _f.jacket)
				if not side:
					_line(right - 1, right, y, _f.jacket)
	if _f.has("belt"):
		_line(left, right, 12, _f.belt)
		if not side and not back:
			_line(7, 8, 12, "e8c46a")
	if back:
		return
	if _f.has("collar"):
		_line(8 if side else 6, 10 if side else 9, 9, _f.collar)
	if _f.has("chain"):
		for at: Vector2i in ([Vector2i(9, 9), Vector2i(10, 10)] if side else [Vector2i(5, 9), Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 9)]):
			_dot(at.x, at.y, _f.chain)


func _face(side: bool, slim: bool) -> void:
	var y := 5 if slim else 6
	var eyes := ([10] if slim else [10]) if side else ([5, 10] if slim else [5, 10])
	for x: int in eyes:
		_dot(x, y, INK)
		_dot(x, y + 1, INK)
	if _f.has("glasses"):
		for dy in 2:
			for x: int in ([9, 10, 11] if side else [4, 5, 6, 9, 10, 11]):
				_dot(x, 6 + dy, _f.glasses)
		_line(8 if side else 3, 12, 6, _f.glasses)
		_dot(9, 6, "5c5570")
		if not side:
			_dot(4, 6, "5c5570")
	if _f.has("frames"):
		for x: int in ([10] if side else [5, 10]):
			_dot(x - 1, 6, _f.frames)
			_dot(x + 1, 6, _f.frames)
			_dot(x - 1, 7, _f.frames)
			_dot(x + 1, 7, _f.frames)
			_dot(x, 6, "dfeaf5")
		if not side:
			_line(7, 8, 6, _f.frames)
	var mouth := 9 if side else 6
	var dark: String = _f.h
	match _f.get("beard", ""):
		"bigode":
			_line(mouth, mouth + 3 if not side else 11, 8, dark)
		"cavanhaque_fino":
			_line(mouth, mouth + (2 if side else 3), 7, _skin_shade())
			_line(mouth + 1, mouth + 2, 8, dark)
		"cavanhaque":
			_line(mouth, mouth + (2 if side else 3), 7, dark)
			_line(mouth, mouth + (2 if side else 3), 8, dark)
			_dot(mouth + 1, 8, Color("8a4a44").to_html(false))
		"cheia":
			_line(6 if side else 4, 11, 8, dark)
			_dot(7 if side else 4, 7, dark)
			if not side:
				_dot(11, 7, dark)
				_line(7, 8, 8, "8a4a44")
		_:
			if not slim:
				_line(mouth + 1, mouth + (1 if side else 2), 8, _skin_shade())


## De costas o cabelo cobre o rosto, e o resto da roupa continua.
func _back(slim: bool) -> void:
	if slim:
		for y in [4, 5]:
			_line(4, 11, y, "3a2a25")
		return
	for y in [4, 5, 6, 7]:
		for x in range(3, 13):
			if _px.get(Vector2i(x, y), INK) != INK:
				var low: bool = y == 7 and _f.hair in ["raspado", "curto", "cacheado_curto", "espetado"]
				_dot(x, y, _f.a if low else _f.H if (x * 3 + y) % 7 == 0 else _f.h)


func _wear(side: bool, back: bool, slim: bool) -> void:
	if _f.has("phones"):
		for x in range(4, 12):
			_dot(x, 1, _f.phones)
		for y in [5, 6, 7]:
			if side:
				_line(6, 7, y, _f.phones)
			else:
				_line(1, 2, y, _f.phones)
				_line(13, 14, y, _f.phones)
		if side:
			_dot(7, 6, "c8242c")
		else:
			_dot(1, 6, "c8242c")
			_dot(14, 6, "c8242c")
	if _f.has("cap"):
		if side:
			_line(10, 13, 3, _f.cap)
			_line(11, 14, 4, INK)
			_line(3, 12, 3, _f.cap)
		elif not back:
			_line(2, 13, 3, _f.cap)
			_line(3, 12, 4, INK)
			_dot(7, 2, _f.H)
			_dot(8, 2, _f.H)
	if _f.has("buds") and not back:
		if side:
			_dot(7, 6, _f.buds)
		else:
			_dot(3, 7, _f.buds)
			_dot(12, 7, _f.buds)
	if _f.has("bag"):
		var strap := [Vector2i(5, 9), Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 11), Vector2i(9, 11)] if not side else [Vector2i(6, 9), Vector2i(7, 10), Vector2i(8, 11)]
		for at: Vector2i in strap:
			_dot(at.x, at.y, _f.bag)
		var x := 8 if side else 10
		_line(x, x + 2, 12, _f.bag)
		_line(x, x + 2, 13, _f.bag)
		_dot(x + 1, 12, "e8c46a")
	if _f.has("watch") and not back:
		if side:
			_dot(8, 11 if not slim else 10, _f.watch)
		else:
			_dot(12 if slim else 13, 10, _f.watch)


## Respira: a cabeça desce um ponto.
func _bob() -> void:
	var out := {}
	for at: Vector2i in _px:
		if at.y > 8:
			out[at] = _px[at]
	for at: Vector2i in _px:
		if at.y <= 8:
			out[at + Vector2i(0, 1)] = _px[at]
	_px = out


func _step(step: int, side: bool) -> void:
	if step % 2 == 0:
		return
	# Um pé sai do chão de cada vez.
	var first := step == 1
	for x in 16:
		if (x < 8) == first and _px.has(Vector2i(x, 15)):
			_px[Vector2i(x, 14)] = _px[Vector2i(x, 15)]
			_px.erase(Vector2i(x, 15))
			if side:
				_px[Vector2i(x, 15)] = INK if x in [5, 6, 9, 10] else ""
				_px.erase(Vector2i(x, 15))


# --- Gestos


func _no_arm(left: bool) -> void:
	for y in range(9, 13):
		for x in ([1, 2] if left else [13, 14]):
			_px.erase(Vector2i(x, y))
	_dot(3 if left else 12, 10, INK)
	_dot(3 if left else 12, 11, INK)


## Braço por estes pontos; o último é a mão. O contorno acompanha.
func _arm(left: bool, points: Array) -> void:
	_no_arm(left)
	for p: Vector2i in points:
		for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not _px.has(p + off):
				_dot(p.x + off.x, p.y + off.y, INK)
	for i in points.size():
		_dot(points[i].x, points[i].y, _f.a if i == points.size() - 1 or not (_f.get("sleeve", false) or i == 0) else _f.m)


func _gesture(frame: int) -> void:
	var on := frame in [1, 2]
	match _f.gesture:
		"fone":  # mão no fone, cabeça no ritmo
			_arm(false, [Vector2i(13, 10), Vector2i(14, 9), Vector2i(14, 8)])
			if frame % 2 == 1:
				_bob()
		"cabelo":
			var reach := [Vector2i(13, 10), Vector2i(14, 9), Vector2i(14, 7), Vector2i(14, 8), Vector2i(13, 4 if on else 5)]
			_arm(false, reach)
		"oculos":
			_arm(false, [Vector2i(13, 10), Vector2i(13, 9), Vector2i(13, 8), Vector2i(12, 7 if on else 8)])
			if on:  # o brilho corre pela lente
				_dot(5 if frame == 1 else 10, 6, "ffffff")
				_dot(6 if frame == 1 else 11, 7, "ffffff")
		"corrente":
			_arm(false, [Vector2i(13, 10), Vector2i(12, 11), Vector2i(10, 11 if on else 10)])
			_dot(7 if frame % 2 == 0 else 8, 10, "ffffff")
		"embaixadinha":
			var top: int = [11, 6, 3, 6][frame]
			for y in 5:
				for x in 5:
					var edge := x in [0, 4] or y in [0, 4]
					if edge and x in [0, 4] and y in [0, 4]:
						continue
					_dot(x - 4, top + y, INK if edge or (x + y + frame) % 4 == 0 and x != y else "f4f1f6")
			if frame == 0:
				_line(2, 4, 14, _f.k)
				_px.erase(Vector2i(4, 15)); _px.erase(Vector2i(5, 15))
		"relogio":
			_px.erase(Vector2i(13, 10)); _px.erase(Vector2i(13, 11))
			for y in [9, 10, 11]:
				_px.erase(Vector2i(12, y))
			for y in [9, 10]:
				_px.erase(Vector2i(13, y))
			_line(8, 11, 9 if on else 10, _f.a)
			_dot(9, 9 if on else 10, _f.watch)
			_dot(12, 9, INK)
			_dot(12, 10, INK)
			if on:
				_dot(9, 8, "ffcb54")
		"danca":
			var up := frame < 2
			_arm(not up, [Vector2i(2 if not up else 13, 10), Vector2i(1 if not up else 14, 9), Vector2i(1 if not up else 14, 7)])
			if frame % 2 == 1:
				_bob()
		"alongamento":
			if on:
				_arm(true, [Vector2i(2, 10), Vector2i(1, 8), Vector2i(1, 9), Vector2i(1, 5), Vector2i(1, 6), Vector2i(1, 7), Vector2i(2, 2)])
				_arm(false, [Vector2i(13, 10), Vector2i(14, 8), Vector2i(14, 9), Vector2i(14, 5), Vector2i(14, 6), Vector2i(14, 7), Vector2i(13, 2)])
			else:
				_arm(true, [Vector2i(2, 10), Vector2i(1, 9), Vector2i(1, 8)])
				_arm(false, [Vector2i(13, 10), Vector2i(14, 9), Vector2i(14, 8)])
		"golpes":
			_arm(true, [Vector2i(2, 10), Vector2i(1, 9) if frame != 1 else Vector2i(1, 10), Vector2i(1, 8) if frame != 1 else Vector2i(0, 10)])
			_arm(false, [Vector2i(13, 10), Vector2i(14, 9) if frame != 3 else Vector2i(14, 10), Vector2i(14, 8) if frame != 3 else Vector2i(15, 10)])
		"livro":
			_line(4, 11, 10, "f4e7c9")
			_line(4, 11, 11, "f4e7c9")
			_line(4, 11, 12, "8a2f45")
			_dot(7, 10, INK); _dot(8, 10, INK); _dot(7, 11, INK); _dot(8, 11, INK)
			for x: int in ([5, 6] if frame < 2 else [9, 10]):
				_dot(x, 10, "a89a88")
			if frame == 3:
				_dot(9, 9, "f4e7c9")
		"queixo":
			_arm(false, [Vector2i(13, 10), Vector2i(12, 11), Vector2i(11, 10), Vector2i(10, 9)])
			if on:
				_dot(5, 6, _f.a); _dot(10, 6, _f.a)
		"gole":
			var lift := 0 if not on else 2
			_arm(false, [Vector2i(13, 10), Vector2i(12, 11 - lift), Vector2i(10, 11 - lift)])
			_line(8, 9, 10 - lift, "3f9a5b")
			_line(8, 9, 11 - lift, "3f9a5b")
			_dot(8, 9 - lift, "dfeaf5"); _dot(9, 9 - lift, "dfeaf5")
		"aceno":
			_arm(false, [Vector2i(13, 10), Vector2i(14, 9), Vector2i(14, 7), Vector2i(14, 8), Vector2i(14 if on else 15, 6)])
