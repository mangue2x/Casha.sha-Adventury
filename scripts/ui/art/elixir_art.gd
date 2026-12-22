class_name ElixirArt
extends Control
## Módulo 09 — elixires mágicos das ofertas de perk: frascos inventados, sem
## álcool, montados em camadas (frasco, líquido, tampa, símbolo e partículas).
## A semente é só do visual: a mesma semente dá sempre o mesmo frasco, e nada
## daqui muda o efeito, o nome ou o id da perk (docs/design/PERKS.md).
## Um PNG em assets/elixires/<camada>/<nome>.png substitui o desenho em código.

const SIZE := Vector2i(32, 40)
const FOLDER := "res://assets/elixires/%s/%s.png"
const FLASKS := ["redondo", "alto", "quadrado", "gota", "cone", "losango"]
const LIQUIDS := ["e2583e", "f08a3c", "f0c341", "7fce4f", "3fb98f", "56cfe1", "4a7fe0", "8d5fd3", "d65bb5", "f2a7c3"]
const PARTICLES := {"bolhas": "e8fbff", "brilhos": "ffe9a3", "folhas": "a5e08a", "notas": "ffcb54"}
const OUTLINE := Color("1b1424")
const GLASS := Color("cfe6ee")
const PALETTE := {"#": "1b1424", "c": "b0703c", "C": "d9a066", "g": "ffcb54", "G": "fff0b8", "a": "56cfe1", "A": "d8fbff",
	"r": "d54d58", "f": "58ad4a", "F": "a5e08a"}
## Desenhos de reserva, um caractere por pixel. A base da tampa encosta no gargalo.
const CAPS := {
	"rolha": [".######.", ".#CCCc#.", ".#Cccc#.", "..#cc#..", "..#cc#.."],
	"cristal": ["...##...", "..#Aa#..", ".#AAaa#.", ".#Aaaa#.", "..#aa#..", "..#gg#.."],
	"coroa": ["#..##..#", "g#.gg.#g", "#gg##gg#", "#gGrGgg#", "#gggggg#", ".######."],
	"estrela": ["...##...", "...gg...", "##gGGg##", ".#gGgg#.", "..#gg#..", "..#cc#.."],
	"folha": ["....###.", "..##Ff#.", ".#FFff#.", ".#Fff#..", "..#f#...", "..#cc#.."],
	"laco": ["##....##", "#rr##rr#", "#rrrrrr#", "#rr##rr#", "##.cc.##", "..#cc#.."],
}
const SYMBOLS := {
	"estrela": ["...G...", "...G...", "GGGGGGG", ".GGGGG.", "..GGG..", ".GG.GG.", ".G...G."],
	"lua": ["..GGG..", ".GG....", "GG.....", "GG.....", "GG.....", ".GG...G", "..GGGG."],
	"sol": ["...G...", ".G.G.G.", "..GGG..", "GGGGGGG", "..GGG..", ".G.G.G.", "...G..."],
	"raio": ["...GGG.", "..GGG..", ".GGG...", ".GGGGG.", "...GG..", "..GG...", ".GG...."],
	"coracao": [".......", ".GG.GG.", "GGGGGGG", "GGGGGGG", ".GGGGG.", "..GGG..", "...G..."],
	"olho": [".......", "..GGG..", ".G...G.", "G..G..G", ".G...G.", "..GGG..", "......."],
	"espiral": [".GGGGG.", "G.....G", "G.GGG.G", "G.G.G.G", "G.G...G", "G.GGGG.", "G......"],
	"trevo": ["..GGG..", "..GGG..", "GG.G.GG", "GGGGGGG", "GG.G.GG", "...G...", "..GG..."],
}

static var _cache: Dictionary = {}

var look: Dictionary = {}
var _time := 0.0


## Frasco com partículas em movimento, com `zoom` pontos de tela por pixel.
static func create(seed_value: int, zoom := 2) -> ElixirArt:
	var view := ElixirArt.new()
	view.look = pick(seed_value)
	view.custom_minimum_size = Vector2(SIZE * zoom)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return view


## Combinação da semente: {frasco, liquido, tampa, simbolo, particula, nivel}.
static func pick(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return {
		"frasco": FLASKS[rng.randi_range(0, FLASKS.size() - 1)],
		"liquido": rng.randi_range(0, LIQUIDS.size() - 1),
		"tampa": CAPS.keys()[rng.randi_range(0, CAPS.size() - 1)],
		"simbolo": SYMBOLS.keys()[rng.randi_range(0, SYMBOLS.size() - 1)],
		"particula": PARTICLES.keys()[rng.randi_range(0, PARTICLES.size() - 1)],
		"nivel": rng.randi_range(17, 20),
	}


## Na mesma oferta, nenhum frasco repete o formato nem a cor de outro.
static func seeds(looks: Array) -> Array:
	var out: Array = []
	var used: Array = []
	for value: int in looks:
		var l := pick(value)
		while used.any(func(u: Dictionary) -> bool: return u.frasco == l.frasco or u.liquido == l.liquido):
			value += 1
			l = pick(value)
		used.append(l)
		out.append(value)
	return out


static func texture(l: Dictionary) -> Texture2D:
	var key := "%s %d %s %s %d" % [l.frasco, l.liquido, l.tampa, l.simbolo, l.nivel]
	if not _cache.has(key):
		var out := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		_flask(out, l)
		_stamp(out, "simbolos", l.simbolo, SYMBOLS[l.simbolo], Vector2i(16, 32))
		_stamp(out, "tampas", l.tampa, CAPS[l.tampa], Vector2i(16, 10))
		_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(texture(look), Rect2(Vector2.ZERO, size), false)
	var zoom := size.x / SIZE.x
	for i in 5:
		var t := fposmod(_time * 0.35 + i * 0.2, 1.0)
		var at := Vector2(15.0 + sin(i * 2.4 + t * 4.0) * (7.0 + i), 34.0 - t * 32.0).floor() * zoom
		var tint := Color(Color(str(PARTICLES[look.particula])), sin(t * PI))
		for part: Rect2 in _particle(look.particula):
			draw_rect(Rect2(at + part.position * zoom, part.size * zoom), tint)


static func _particle(id: String) -> Array:
	match id:
		"bolhas":
			return [Rect2(1, 0, 1, 1), Rect2(0, 1, 1, 1), Rect2(2, 1, 1, 1), Rect2(1, 2, 1, 1)]
		"brilhos":
			return [Rect2(1, 0, 1, 3), Rect2(0, 1, 1, 1), Rect2(2, 1, 1, 1)]
		"folhas":
			return [Rect2(0, 0, 2, 1), Rect2(1, 1, 2, 1)]
		_:
			return [Rect2(1, 0, 1, 3), Rect2(2, 0, 1, 1), Rect2(0, 3, 2, 1)]


## Vidro e líquido, linha a linha, pela meia largura do formato.
static func _flask(out: Image, l: Dictionary) -> void:
	var base := Color(str(LIQUIDS[l.liquido]))
	var glass := _file("frascos", l.frasco + "_vidro")
	var liquid := _file("frascos", l.frasco + "_liquido")
	if glass != null and liquid != null:
		for y in liquid.get_height():
			for x in liquid.get_width():
				liquid.set_pixel(x, y, liquid.get_pixel(x, y) * base)
		for layer: Image in [liquid, glass]:
			out.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)
		return
	for y in range(9, SIZE.y - 1):
		var half := _half(l.frasco, y)
		var edge := mini(_half(l.frasco, y - 1) if y > 9 else 0, _half(l.frasco, y + 1))
		for i in range(-half, half):
			var side := i if i >= 0 else -i - 1  # 0 no meio, half - 1 na borda
			var color := Color(GLASS, 0.35)
			if side >= half - 1 or side >= edge:
				color = OUTLINE
			elif side == half - 2:
				color = GLASS if i < 0 else GLASS.darkened(0.35)
			elif y > int(l.nivel):
				color = base.lightened(0.25 * (1.0 - (y - int(l.nivel)) / 22.0)) if i < half / 3.0 else base.darkened(0.18)
			elif y == int(l.nivel):
				color = base.lightened(0.55)
			out.set_pixel(16 + i, y, color)


## Meia largura do frasco na linha `y`; o gargalo tem 4.
static func _half(flask: String, y: int) -> int:
	if y >= SIZE.y - 1:
		return 0
	if y < 14:
		return 4
	match flask:
		"redondo":
			return maxi(4 if y < 18 else 0, roundi(sqrt(maxf(0.0, 156.0 - pow(y - 26.0, 2.0)))))
		"alto":
			return 5 + mini(y - 13, 4) - maxi(0, y - 36)
		"quadrado":
			return 4 if y < 17 else 12 - maxi(0, y - 37)
		"gota":
			return clampi(4 + floori((y - 14) * 0.66), 4, 12) - maxi(0, y - 33)
		"cone":
			return mini(13, 4 + floori((y - 13) * 0.5)) - maxi(0, y - 36)
		_:
			return maxi(4 if y < 20 else 5, 13 - floori(absi(y - 27) * 0.75))


## Carimba uma camada com o meio da base em `at`.
static func _stamp(out: Image, layer: String, id: String, rows: Array, at: Vector2i) -> void:
	var img := _file(layer, id)
	if img == null:
		img = Image.create_empty(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			var line: String = rows[y]
			for x in line.length():
				if PALETTE.has(line[x]):
					img.set_pixel(x, y, Color(str(PALETTE[line[x]])))
	out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at - Vector2i(floori(img.get_width() / 2.0), img.get_height()))


static func _file(layer: String, id: String) -> Image:
	var path := FOLDER % [layer, id]
	if not ResourceLoader.exists(path):
		return null
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
