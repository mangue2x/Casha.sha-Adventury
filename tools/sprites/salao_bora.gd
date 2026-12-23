extends SceneTree
## Godot --headless --path . --script tools/sprites/salao_bora.gd
## Desenha o salão do Bora Bora da Vila Inicial: o fundo, os móveis, os balões
## de pensamento e os sete frequentadores, cada um com 16 animações. E o que as
## histórias deles pedem: a Gruta do Espelho, o outro Jailson, a moldura Fiscal de
## Gaia e o Fragmento Dimensional.
##
## Folha de frequentador: quadros de 32x32, uma linha por animação de ANIMS, na
## ordem, voltada para a direita. Os pés ficam na linha 29.

const OUT := "res://assets/bora_bora/salao/"
const CAVE := "res://assets/interiores/gruta/"
const INK := Color("1b1424")
const WOOD := Color("8f6243")
const WOOD_D := Color("5f3f2c")
const WOOD_L := Color("b98455")
const CREAM := Color("f4e7c9")
const GOLD := Color("ffcb54")
const RED := Color("e2405a")
const TEAR := Color("7fd0ff")
const ANIMS := Patrons.ANIMS

const CAST := {
	"seu_ednaldo": {"skin": "c98a5e", "hair": "2c1d24", "top": "9fc4dc", "legs": "5a4436", "feet": "2a1c26", "look": "ednaldo"},
	"jailson": {"skin": "a86a42", "hair": "241820", "top": "2f7fd0", "legs": "e8e2d2", "feet": "e2405a", "look": "jailson"},
	"robson": {"skin": "d09a6c", "hair": "8d8a98", "top": "7a4a2e", "legs": "4a4a5c", "feet": "3a2a22", "look": "robson"},
	"dona_creuza": {"skin": "b9794f", "hair": "b8b0bd", "top": "d85a8a", "legs": "d85a8a", "feet": "6a3a4a", "look": "creuza"},
	"valdir": {"skin": "e0ab7c", "hair": "6a3b22", "top": "f0ead8", "legs": "7a2f45", "feet": "2a1c26", "look": "valdir"},
	"betinho": {"skin": "dca67a", "hair": "f0ece4", "top": "5a8a5a", "legs": "7d705c", "feet": "4a3528", "look": "betinho"},
	"outro_jailson": {"skin": "7f9fc4", "hair": "e8f4ff", "top": "7a4ac0", "legs": "2c2238", "feet": "70f7d6", "look": "jailson"},
	"dona_iraci": {"skin": "9a5f3a", "hair": "1c1620", "top": "3f8f6a", "legs": "3f8f6a", "feet": "6a4a34", "look": "iraci"},
	"biu_canoeiro": {"skin": "7a4a30", "hair": "d8d2c8", "top": "e8e2d2", "legs": "3a5a78", "feet": "7a4a30", "look": "biu"},
	"wellington": {"skin": "d8a27a", "hair": "3a2418", "top": "4a4a6a", "legs": "2c2a3c", "feet": "e8e2d2", "look": "wellington"},
	"gilvan": {"skin": "8a5434", "hair": "1f1620", "top": "f0b83c", "legs": "3f5a86", "feet": "c98a5a", "look": "gilvan"},
}

var _img: Image
var _o := Vector2i.ZERO


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("fundo", _background())
	_save("fundo_mata", _jungle_hall())
	_save("canoa", _canoe())
	_save("terminal", _terminal())
	_save("rede", _hammock())
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		_save("janela_" + region, _view(region))
		_save("parede_" + region, _keepsake(region))
	_save("mesa", _table(26, false))
	_save("mesa_domino", _table(32, true))
	_save("cadeira", _chair())
	_save("sinuca", _pool())
	_save("maquina_musica", _jukebox())
	_save("caixa_som", _speaker())
	_save("ventilador", _fan())
	_save("televisao", _tv())
	_save("porta_salao", _arch())
	_save("pensamentos", _thoughts())
	for id: String in CAST:
		_save(id, _patron(CAST[id]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAVE))
	_cave().save_png(CAVE + "fundo.png")
	_crystal().save_png(CAVE + "cristal.png")
	_crack().save_png("res://assets/vila/fenda.png")
	_horns_frame().save_png("res://assets/ui/molduras/gaia.png")
	_shard().save_png("res://assets/materials/fragmento_dimensional.png")
	quit()


func _save(name: String, image: Image) -> void:
	image.save_png(OUT + name + ".png")


func _new(w: int, h: int) -> Image:
	_img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	_o = Vector2i.ZERO
	return _img


func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	_img.fill_rect(Rect2i(_o.x + x, _o.y + y, w, h), c)


func _p(x: int, y: int, c: Color) -> void:
	_r(x, y, 1, 1, c)


## Retângulo com contorno.
func _b(x: int, y: int, w: int, h: int, c: Color) -> void:
	_r(x, y, w, h, INK)
	_r(x + 1, y + 1, w - 2, h - 2, c)


func _line(a: Vector2, b: Vector2, thick: int, c: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in steps + 1:
		var at := a.lerp(b, i / float(steps)).round()
		_r(int(at.x), int(at.y), thick, thick, c)


func _dots(x: int, y: int, rows: Array, c: Color) -> void:
	for j in rows.size():
		for i in str(rows[j]).length():
			if str(rows[j])[i] == "#":
				_p(x + i, y + j, c)


## Contorno de tinta em volta do que já foi pintado neste quadro.
func _outline(rect: Rect2i) -> void:
	var copy := _img.get_region(rect)
	for y in rect.size.y:
		for x in rect.size.x:
			if copy.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n := Vector2i(x, y) + d
				if Rect2i(Vector2i.ZERO, rect.size).has_point(n) and copy.get_pixelv(n).a > 0.0:
					_img.set_pixelv(rect.position + Vector2i(x, y), INK)
					break


# --- O salão


func _background() -> Image:
	var im := _new(304, 140)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# Parede: reboco amarelado em cima, azulejo azul e branco embaixo.
	_r(0, 0, 304, 47, Color("d9a95c"))
	for i in 40:
		_r(rng.randi_range(0, 300), rng.randi_range(5, 24), rng.randi_range(2, 6), 1, Color("cc9a50"))
	_r(0, 0, 304, 4, Color("3f281f"))
	for i in range(0, 304, 38):  # caibros do telhado
		_r(i, 0, 4, 6, WOOD_D)
	_r(0, 28, 304, 2, WOOD_D)
	for x in range(0, 304, 8):
		for y in [30, 38]:
			_r(x, y, 8, 8, Color("e6ecee"))
			_r(x, y + 7, 8, 1, Color("a9bcc8"))
			_r(x + 7, y, 1, 8, Color("a9bcc8"))
			var blue := Color("3f78b0") if rng.randf() > 0.12 else Color("8fb0c8")
			_dots(x + 1, y + 1, ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"], blue)
			if rng.randf() < 0.06:  # azulejo quebrado
				_r(x + 2, y + 2, 4, 4, Color("b98f62"))
	_r(0, 46, 304, 1, INK)
	# Piso quadriculado, gasto por onde o povo passa.
	for x in range(0, 304, 10):
		for y in range(47, 140, 10):
			var light := (x / 10 + (y - 47) / 10) % 2 == 0
			_r(x, y, 10, 10, Color("d8c39a") if light else Color("a34f45"))
			_r(x, y + 9, 10, 1, Color("b9a27c") if light else Color("84392f"))
			for k in 3:
				if rng.randf() < 0.45:
					_r(x + rng.randi_range(0, 7), y + rng.randi_range(0, 7), rng.randi_range(1, 3), 1, Color("c4ad84") if light else Color("b26a58"))
	# Quadro de avisos.
	_b(8, 8, 32, 19, WOOD_L)
	_r(10, 10, 28, 15, Color("b07a48"))
	for n: Array in [[11, 11, 7, 6, "f4e7c9"], [20, 12, 6, 8, "9ce6d1"], [28, 11, 8, 5, "ffcb54"], [12, 19, 6, 5, "f0a0b0"], [28, 18, 7, 6, "f4e7c9"]]:
		_r(n[0], n[1], n[2], n[3], Color(n[4]))
		_p(n[0] + n[2] / 2, n[1], RED)
		_r(n[0] + 1, n[1] + 2, n[2] - 2, 1, Color("7a6a72"))
	# Fotografias antigas.
	for f: Array in [[46, 8, 11, 13], [59, 11, 9, 10], [70, 7, 11, 12]]:
		_b(f[0], f[1], f[2], f[3], WOOD_D)
		_r(f[0] + 2, f[1] + 2, f[2] - 4, f[3] - 4, Color("cdb58c"))
		var mid: int = f[0] + f[2] / 2
		_r(mid - 1, f[1] + 4, 3, 3, Color("6e5138"))
		_r(mid - 2, f[1] + 7, 5, f[3] - 9, Color("4e3a2c"))
	# Janelas: a do Betinho e a do meio.
	for x: int in [136, 212]:
		_b(x, 5, 34, 23, WOOD_D)
		_r(x + 2, 7, 30, 19, Color("8fd3e8"))
		_r(x + 2, 20, 30, 6, Color("5aa35a"))
		for k in range(0, 30, 6):
			_r(x + 2 + k, 18, 4, 3, Color("4c9a50"))
		_r(x + 6, 10, 9, 2, Color.WHITE)
		_r(x + 20, 8, 7, 1, Color.WHITE)
		_r(x + 16, 7, 2, 19, WOOD)
		_r(x + 2, 15, 30, 1, WOOD)
		_r(x - 1, 27, 36, 2, WOOD_L)
	# Relógio de parede.
	_r(182, 9, 11, 11, INK)
	_r(183, 8, 9, 13, INK)
	_r(184, 9, 7, 11, CREAM)
	_r(183, 10, 9, 9, CREAM)
	for m: Vector2i in [Vector2i(187, 10), Vector2i(187, 18), Vector2i(184, 14), Vector2i(190, 14)]:
		_p(m.x, m.y, Color("7a6a72"))
	_r(187, 11, 1, 4, INK)
	_r(187, 14, 3, 1, INK)
	# Calendário antigo.
	_b(197, 8, 12, 17, CREAM)
	_r(198, 9, 10, 6, Color("4fae9a"))
	_r(200, 11, 4, 3, GOLD)
	for y in range(17, 24, 2):
		for x in range(199, 207, 2):
			_p(x, y, Color("7a6a72") if y > 17 else RED)
	# Palco, com cortina, estrado e bandeirinhas.
	_r(250, 4, 54, 43, Color("5a2038"))
	for x in range(250, 304, 6):
		_r(x, 4, 2, 43, Color("7a2c48"))
	_r(248, 4, 2, 43, INK)
	_r(250, 8, 54, 1, CREAM)
	for i in 9:
		var c: Color = [RED, GOLD, Color("4fae9a")][i % 3]
		_r(251 + i * 6, 9, 5, 2, c)
		_r(252 + i * 6, 11, 3, 1, c)
		_p(253 + i * 6, 12, c)
	_r(246, 46, 58, 14, WOOD_L)
	for y in range(49, 60, 4):
		_r(246, y, 58, 1, WOOD)
	_r(246, 60, 58, 7, WOOD_D)
	for x in range(252, 304, 10):
		_r(x, 61, 1, 6, INK)
	_r(246, 46, 1, 21, INK)
	_r(246, 67, 58, 1, INK)
	_r(246, 60, 58, 1, INK)
	# Microfone no pedestal.
	_r(274, 32, 3, 4, Color("c8c8d4"))
	_r(275, 36, 1, 18, INK)
	_r(272, 54, 7, 1, INK)
	# Lâmpadas penduradas; a luz delas é do jogo.
	for x: int in [43, 175, 247]:
		_r(x, 4, 1, 4, INK)
		_r(x - 2, 1, 5, 3, WOOD_D)
		_r(x - 1, 8, 3, 4, GOLD)
		_p(x, 9, Color("fff3b0"))
	return im


# --- As regiões


## Salão de Igarasselva: tábua, palha e três janelas abertas para a mata.
func _jungle_hall() -> Image:
	var im := _new(304, 140)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var plank := Color("7d5638")
	_r(0, 0, 304, 47, plank)
	for y in range(5, 47, 7):
		_r(0, y, 304, 1, plank.darkened(0.3))
		_r(0, y + 1, 304, 1, plank.lightened(0.08))
		for i in 6:  # emendas e nós
			var x := rng.randi_range(0, 300)
			_r(x, y + 1, 1, 6, plank.darkened(0.3))
			_r(rng.randi_range(0, 298), y + 3, rng.randi_range(3, 8), 1, plank.darkened(0.12))
	for x: int in [44, 122, 200, 296]:  # troncos que seguram o teto
		_r(x, 0, 6, 47, WOOD_D)
		_r(x + 1, 0, 2, 47, WOOD)
		_r(x, 0, 1, 47, INK)
		_r(x + 5, 0, 1, 47, INK)
	for x: int in [54, 132, 210]:
		_jungle_window(x, rng)
	for x in range(0, 304, 3):  # beira da palha
		var long := rng.randi_range(4, 8)
		_r(x, 0, 3, long, Color("c49a4e") if x % 2 else Color("a87d3a"))
		_r(x + 2, 0, 1, long, Color("7d5a2a"))
	_r(0, 45, 304, 1, WOOD_D)
	_r(0, 46, 304, 1, INK)
	# Assoalho de tábuas largas, com musgo nos cantos.
	var board := Color("a8784c")
	for y in range(47, 140, 9):
		var tone := board.darkened(rng.randf() * 0.1)
		_r(0, y, 304, 9, tone)
		_r(0, y + 8, 304, 1, board.darkened(0.35))
		_r(0, y, 304, 1, board.lightened(0.12))
		var x := rng.randi_range(10, 60)
		while x < 304:
			_r(x, y, 1, 8, board.darkened(0.35))
			_p(x - 2, y + 4, INK)
			_p(x + 2, y + 4, INK)
			x += rng.randi_range(48, 90)
		for i in 7:
			_r(rng.randi_range(0, 296), y + rng.randi_range(2, 6), rng.randi_range(3, 9), 1, tone.darkened(0.1))
	for i in 26:
		var side := rng.randi_range(0, 34)
		_r(side if i % 2 else 303 - side, 47 + rng.randi_range(0, 3), rng.randi_range(2, 5), 1, Color("5a8a4a"))
	# Um cipó que entrou pela parede e ninguém teve coragem de cortar.
	for i in 40:
		_p(4 + i, 12 + roundi(sin(i * 0.4) * 2.0), Color("3f7a42"))
		if i % 5 == 0:
			_r(4 + i, 13 + roundi(sin(i * 0.4) * 2.0), 2, 2, Color("63b35a"))
	for x: int in [47, 125, 203]:  # lampiões; a luz é do jogo
		_r(x - 1, 9, 2, 3, INK)
		_b(x - 3, 12, 6, 8, GOLD)
		_r(x - 1, 14, 2, 4, Color("fff3b0"))
	return im


func _jungle_window(x: int, rng: RandomNumberGenerator) -> void:
	_b(x, 8, 62, 30, WOOD_D)
	_r(x + 2, 10, 58, 25, Color("9ed0b4"))  # a claridade da neblina
	for i in 14:
		var trunk := rng.randi_range(0, 54)
		_r(x + 3 + trunk, 10, rng.randi_range(1, 2), 25, Color("6fa68a"))
	for i in 34:
		var leaf := Vector2i(rng.randi_range(2, 54), rng.randi_range(10, 16) if i % 2 else rng.randi_range(26, 32))
		_r(x + leaf.x, leaf.y, rng.randi_range(3, 6), rng.randi_range(2, 3), [Color("2f6a42"), Color("3f8a4e"), Color("5aa35a")][i % 3])
	for i in 9:  # neblina em farrapos
		_r(x + 2 + rng.randi_range(0, 46), rng.randi_range(18, 24), rng.randi_range(6, 12), 1, Color("b8e0c8"))
	for i in 7:  # a copa pingando
		_r(x + rng.randi_range(4, 57), rng.randi_range(16, 28), 1, 3, Color("d8f4f0"))
	_r(x - 2, 37, 66, 2, WOOD_L)
	_r(x - 2, 39, 66, 1, INK)


## Canoa aposentada que virou mesa.
func _canoe() -> Image:
	var im := _new(66, 24)
	for x: int in [14, 48]:
		_r(x, 14, 4, 10, WOOD_D)
	for i in 9:
		_r(1 + mini(i, 5), 5 + i, 64 - mini(i, 5) * 2, 1, WOOD.lightened(0.1) if i < 3 else WOOD)
	_r(0, 3, 6, 3, WOOD)
	_r(60, 3, 6, 3, WOOD)
	_r(4, 5, 58, 4, WOOD_L)
	_r(4, 5, 58, 1, Color("d6a874"))
	_r(6, 10, 54, 1, Color("4fae9a"))
	_r(16, 1, 3, 6, Color("63b35a"))
	_r(30, 4, 3, 3, Color("d8f0f4"))
	_line(Vector2(38, 7), Vector2(54, 5), 1, Color("e8c890"))
	_outline(Rect2i(0, 0, 66, 24))
	return im


## Mesa com o terminal velho de Wellington, 4 quadros de cursor.
func _terminal() -> Image:
	var im := _new(28 * 4, 30)
	for f in 4:
		_o = Vector2i(f * 28, 0)
		_r(3, 20, 3, 10, WOOD_D)
		_r(22, 20, 3, 10, WOOD_D)
		_r(0, 16, 28, 4, WOOD_L)
		_r(0, 19, 28, 2, WOOD)
		_b(6, 0, 17, 14, Color("c9bd9c"))
		_b(8, 2, 13, 9, Color("123a2a"))
		for i in 3:
			_r(10, 4 + i * 2, [6, 8, 3][i], 1, Color("70f7a6"))
		if f % 2 == 0:
			_r(14, 8, 2, 1, Color("d8ffe8"))
		_p(20, 12, RED if f < 2 else GOLD)
		_r(5, 14, 19, 2, Color("a89c7c"))
		_outline(Rect2i(_o, Vector2i(28, 30)))
	return im


## Rede de dormir armada na parede.
func _hammock() -> Image:
	var im := _new(62, 22)
	for x in 62:
		var sag := roundi(sin(x / 61.0 * PI) * 12.0)
		var tall := roundi(sin(x / 61.0 * PI) * 7.0)
		if tall < 2:
			_p(x, sag, CREAM)
		else:
			_r(x, sag, 1, tall, [Color("e2405a"), CREAM, GOLD, Color("4fae9a")][(x / 3) % 4])
			if x % 2 and x < 58:
				_r(x, sag + tall, 1, 2, CREAM)
	_outline(Rect2i(0, 0, 62, 22))
	return im


## O que se vê pela janela do salão em cada vila natal. Cobre a do fundo.
func _view(region: String) -> Image:
	var im := _new(30, 19)
	match region:
		"ardor":  # o vulcão, com o céu de brasa
			_r(0, 0, 30, 19, Color("e88a5a"))
			_r(0, 0, 30, 6, Color("b8506a"))
			for i in 10:
				_r(14 - i, 5 + i, 4 + i * 2, 1, Color("4a2c3a"))
			_r(14, 4, 4, 2, Color("ffcb54"))
			_line(Vector2(16, 6), Vector2(18, 12), 1, Color("ff6a3a"))
			_r(17, 1, 5, 2, Color("7a5a66"))
			_r(20, 0, 6, 1, Color("8f6c76"))
			_r(0, 15, 30, 4, Color("6a3a34"))
			for x: int in [3, 23]:
				_r(x, 12, 4, 4, Color("3a242c"))
				_p(x + 1, 13, GOLD)
		"ludegreens":  # a roça em fileiras
			_r(0, 0, 30, 19, Color("8fd3e8"))
			_r(5, 3, 8, 2, Color.WHITE)
			_r(0, 8, 30, 3, Color("5aa35a"))
			_r(0, 10, 30, 9, Color("8a5f3c"))
			for y in range(11, 19, 3):
				for x in range(1, 30, 4):
					_r(x, y, 2, 2, Color("63b35a"))
					_p(x, y - 1, GOLD if (x + y) % 3 == 0 else Color("4c9a50"))
			_r(22, 4, 1, 7, WOOD_D)  # o espantalho
			_r(20, 6, 5, 1, WOOD_D)
			_r(21, 3, 3, 2, Color("e8c472"))
		"piratobas":  # o mar e uma jangada
			_r(0, 0, 30, 19, Color("a8e0ee"))
			_r(3, 2, 8, 1, Color.WHITE)
			_r(0, 8, 30, 8, Color("2f8fb8"))
			for i in 7:
				_r((i * 11) % 27, 9 + i, 3, 1, Color("7fd0ff"))
			for i in 7:
				_r(20, 1 + i, i / 2 + 1, 1, CREAM)
			_r(19, 1, 1, 8, WOOD_D)
			_r(15, 9, 10, 1, WOOD_L)
			_r(0, 16, 30, 3, Color("ecd49a"))
	_r(14, 0, 2, 19, WOOD)
	_r(0, 8, 30, 1, WOOD)
	return im


## Lembrança da região pendurada nos azulejos.
func _keepsake(region: String) -> Image:
	var im := _new(40, 17)
	_r(1, 1, 38, 2, WOOD_D)
	match region:
		"ardor":  # tenaz, martelo e ferradura
			_line(Vector2(6, 3), Vector2(4, 14), 1, Color("8a8494"))
			_line(Vector2(6, 3), Vector2(9, 14), 1, Color("8a8494"))
			_r(18, 3, 2, 10, WOOD_L)
			_r(15, 10, 8, 4, Color("6a6a7c"))
			_r(29, 4, 7, 2, Color("c98a5a"))
			_r(29, 4, 2, 9, Color("c98a5a"))
			_r(34, 4, 2, 9, Color("c98a5a"))
		"ludegreens":  # ramos secando
			for i in 5:
				var x := 3 + i * 7
				_r(x + 2, 3, 1, 3, CREAM)
				_r(x, 6, 5, 4, [Color("4c9a50"), Color("8a6ac0"), Color("63b35a"), Color("d0a04c"), Color("4c9a50")][i])
				_r(x + 1, 10, 3, 3, [Color("3f7a42"), Color("6a4aa0"), Color("4c9a50"), Color("a87d3a"), Color("3f7a42")][i])
		"piratobas":  # rede de pesca com boias
			for x in range(2, 38, 4):
				var deep := 5 + roundi(sin(x / 38.0 * PI) * 8.0)
				_line(Vector2(x, 3), Vector2(x + 2, deep), 1, Color("d8cba8"))
				_line(Vector2(x + 4, 3), Vector2(x + 2, deep), 1, Color("d8cba8"))
			for x: int in [6, 18, 30]:
				_r(x, 9, 3, 3, RED if x != 18 else GOLD)
			_r(22, 6, 6, 3, Color("5cb3ff"))  # um peixe de madeira
			_r(28, 5, 2, 5, Color("3f78b0"))
	_outline(Rect2i(0, 0, 40, 17))
	return im


func _table(w: int, domino: bool) -> Image:
	var im := _new(w, 20)
	_r(3, 8, 3, 12, WOOD_D)
	_r(w - 6, 8, 3, 12, WOOD_D)
	_r(1, 0, w - 2, 9, WOOD_L)
	_r(0, 1, w, 7, WOOD_L)
	_r(2, 1, w - 4, 1, Color("d6a874"))
	_r(0, 8, w, 3, WOOD)
	if domino:
		for d: Array in [[9, 3, 4, 2], [13, 3, 2, 4], [15, 5, 4, 2], [20, 5, 4, 2], [5, 5, 3, 2], [26, 2, 2, 4]]:
			_r(d[0], d[1], d[2], d[3], CREAM)
			_p(d[0], d[1], INK)
	else:  # copo e garrafa do salão
		_r(6, 0, 3, 6, Color("63b35a"))
		_r(7, 0, 1, 1, CREAM)
		_r(16, 3, 3, 3, Color("d8f0f4"))
	_outline(Rect2i(0, 0, w, 20))
	return im


## Cadeira de plástico branca, vista de frente e um pouco de lado.
func _chair() -> Image:
	var im := _new(18, 22)
	var white := Color("eef0f2")
	var shade := Color("b9c2cc")
	_r(2, 1, 14, 11, white)
	for x: int in [4, 8, 12]:
		_r(x, 3, 2, 7, shade)
	_r(2, 12, 14, 4, white)
	_r(2, 15, 14, 1, shade)
	_r(2, 16, 2, 5, shade)
	_r(14, 16, 2, 5, shade)
	_outline(Rect2i(0, 0, 18, 22))
	return im


func _pool() -> Image:
	var im := _new(62, 32)
	for x: int in [4, 53]:
		_b(x, 20, 6, 12, WOOD_D)
	_b(0, 0, 62, 25, WOOD)
	_r(1, 1, 60, 1, Color("d6a874"))
	_r(1, 20, 60, 4, WOOD_D)
	_r(4, 3, 54, 16, Color("2f8a56"))
	_r(4, 3, 54, 2, Color("236a42"))
	for p: Vector2i in [Vector2i(3, 2), Vector2i(29, 2), Vector2i(56, 2), Vector2i(3, 17), Vector2i(29, 17), Vector2i(56, 17)]:
		_r(p.x, p.y, 3, 3, INK)
	for ball: Array in [[14, 9, "f4e7c9"], [36, 8, "e2405a"], [40, 11, "ffcb54"], [42, 7, "5cb3ff"], [46, 10, "1b1424"], [25, 13, "c98a5a"]]:
		_r(ball[0], ball[1], 2, 2, Color(ball[2]))
	_line(Vector2(8, 15), Vector2(22, 10), 1, Color("e8c890"))
	return im


## Máquina de música, 6 quadros de luzes.
func _jukebox() -> Image:
	var im := _new(24 * 6, 38)
	for f in 6:
		_o = Vector2i(f * 24, 0)
		_r(4, 1, 16, 36, INK)
		_r(2, 4, 20, 33, INK)
		_r(5, 2, 14, 34, Color("7a2c48"))
		_r(3, 5, 18, 31, Color("7a2c48"))
		var lights := [RED, GOLD, Color("4fae9a"), Color("5cb3ff"), Color("e07ad0"), Color("63b35a")]
		for i in 6:
			_r(3, 6 + i * 5, 2, 4, lights[(i + f) % 6])
			_r(19, 6 + i * 5, 2, 4, lights[(i + f + 3) % 6])
		_r(6, 3, 12, 2, lights[f])
		_b(6, 7, 12, 10, Color("d8f0f4"))
		_r(9, 9, 6, 6, INK)
		_r(11 + [0, 1, 1, 0, -1, -1][f], 11, 2, 2, GOLD)
		for i in 4:
			_r(7 + i * 3, 19, 2, 2, CREAM)
		_b(6, 23, 12, 12, Color("3a1a2c"))
		for y in range(25, 34, 2):
			_r(8, y, 8, 1, Color("a86a42"))
	return im


func _speaker() -> Image:
	var im := _new(16, 28)
	_b(0, 0, 16, 28, WOOD_D)
	_r(2, 2, 12, 24, Color("3a2a30"))
	for c: Array in [[4, 4, 8], [3, 14, 10]]:
		_r(c[0], c[1] + 1, c[2], c[2] - 2, Color("8a8494"))
		_r(c[0] + 1, c[1], c[2] - 2, c[2], Color("8a8494"))
		_r(c[0] + 2, c[1] + 2, c[2] - 4, c[2] - 4, INK)
	return im


## Ventilador de parede, 6 quadros.
func _fan() -> Image:
	var im := _new(22 * 6, 22)
	for f in 6:
		_o = Vector2i(f * 22, 0)
		for y in 22:
			for x in 22:
				var d := Vector2(x - 10.5, y - 10.5)
				var far := d.length()
				if far < 10.8 and far > 9.4:
					_p(x, y, Color("8a94a4"))
				elif far <= 9.4:
					var blade := fposmod(d.angle() + f * TAU / 18.0, TAU / 3.0) < 1.1
					_p(x, y, Color("e6eef2") if blade and far > 2.0 else Color(0.10, 0.08, 0.14, 0.35))
		_r(9, 9, 4, 4, RED)
		_outline(Rect2i(_o, Vector2i(22, 22)))
	return im


## Televisão antiga com o clássico Mangue x Sertão, 8 quadros.
func _tv() -> Image:
	var im := _new(30 * 8, 26)
	for f in 8:
		_o = Vector2i(f * 30, 0)
		_line(Vector2(14, 5), Vector2(9, 0), 1, Color("8a8494"))
		_line(Vector2(15, 5), Vector2(20, 0), 1, Color("8a8494"))
		_b(0, 5, 30, 18, Color("7a4f34"))
		_b(2, 7, 20, 14, Color("3fa050"))
		for x in range(3, 21, 6):
			_r(x, 8, 3, 12, Color("4fb45e"))
		_r(12, 8, 1, 12, Color("d8f0d8"))
		var ball: int = [5, 7, 9, 12, 14, 16, 18, 11][f]
		for i in 3:  # Mangue de vermelho, Sertão de amarelo
			_r(clampi(ball - 3 + i * 2, 3, 19), 9 + i * 4, 1, 2, RED)
			_r(clampi(ball + 2 + (i + f) % 3, 3, 20), 10 + i * 3, 1, 2, GOLD)
		_p(ball, 14 - [0, 1, 2, 3, 2, 1, 0, 0][f], Color.WHITE)
		if f == 7:  # gol fora: chuvisco
			for i in 12:
				_r(3 + (i * 7) % 17, 8 + i, 3, 1, Color("e6eef2"))
		_r(24, 9, 3, 3, CREAM)
		_r(24, 14, 3, 3, CREAM)
		_r(24, 19, 3, 1, GOLD)
		_r(3, 23, 24, 3, WOOD_D)
	return im


## Passagem entre o balcão e o salão, com cortina de contas.
func _arch() -> Image:
	var im := _new(24, 44)
	_b(0, 0, 24, 44, WOOD_L)
	_r(3, 4, 18, 40, Color("2a1c26"))
	_r(3, 30, 18, 14, Color("7a3a34"))
	for i in 9:
		for y in range(4, 28 + (i * 5) % 7, 2):
			_p(4 + i * 2, y, [RED, GOLD, Color("4fae9a")][(i + y / 4) % 3])
	_r(1, 1, 22, 1, Color("d6a874"))
	return im


## Oito pensamentos, uma linha para cada, 6 quadros de 18x18.
func _thoughts() -> Image:
	var icons := {
		"coracao_partido": [[".#..#.", "##.###", "#.####", "##.##.", ".#.#..", "..#..."], RED],
		"lagrimas": [["..#..", ".###.", ".###.", "#####", ".###."], TEAR],
		"interrogacao": [[".##..", "#..#.", "..#..", ".....", "..#.."], Color("8a5a48")],
		"raiva": [["##.##", "##.##", "##.##", ".....", "##.##"], Color("d8322c")],
		"saudade": [["..#..", ".#.#.", "#...#", "#.#.#", "#####"], Color("3f78b0")],
		"musica": [[".####", ".#..#", ".#..#", "##.##", "##.##"], Color("6a3a8a")],
		"fotografia": [["#####", "#.#.#", "##.##", "#...#", "#####"], Color("6e5138")],
		"coracao_reconstruido": [[".#.#.", "#####", "#####", ".###.", "..#.."], Color("e07a9a")],
	}
	var im := _new(18 * 6, 18 * 8)
	for row in Patrons.THOUGHTS.size():
		var icon: Array = icons[Patrons.THOUGHTS[row]]
		for f in 6:
			_o = Vector2i(f * 18, row * 18)
			var up: int = [0, 0, 1, 1, 1, 0][f]
			_r(3, 1 + 1 - up, 12, 11, CREAM)
			_r(2, 2 + 1 - up, 14, 9, CREAM)
			_r(6, 13 - up + 1, 3, 2, CREAM)
			_p(5, 16, CREAM)
			_outline(Rect2i(_o, Vector2i(18, 18)))
			var at := Vector2i(6, 5 - up)
			_dots(at.x, at.y, icon[0], icon[1])
			if Patrons.THOUGHTS[row] == "coracao_reconstruido":  # remendo costurado
				_p(at.x + 2, at.y + 1 + f % 3, CREAM)
			elif Patrons.THOUGHTS[row] == "lagrimas":
				_p(at.x - 2, at.y + f, TEAR)
				_p(at.x + 6, at.y + (f + 3) % 6, TEAR)
	return im


# --- Os frequentadores


func _patron(who: Dictionary) -> Image:
	var most := 0
	for a: String in ANIMS:
		most = maxi(most, ANIMS[a][0])
	var im := _new(32 * most, 32 * ANIMS.size())
	var row := 0
	for a: String in ANIMS:
		for f in int(ANIMS[a][0]):
			_o = Vector2i(f * 32, row * 32)
			_puppet(who, _pose(a, f, int(ANIMS[a][0])))
		row += 1
	return im


## h: desvio da cabeça; l e r: mãos; e: olhos; m: boca; tear: altura da lágrima;
## seat: 1 sentado, 0 em pé; step: passo; prop: o que segura.
func _pose(anim: String, f: int, n: int) -> Dictionary:
	var t := f / float(n) * TAU
	var wave := sin(t)
	var p := {"h": Vector2i.ZERO, "l": Vector2(10, 24), "r": Vector2(21, 24), "e": "aberto", "m": "reta", "tear": -1, "seat": 1.0, "step": -1, "prop": ""}
	match anim:
		"parado":
			p.seat = 0.0
			p.h = Vector2i(0, 1 if wave > 0.3 else 0)
			p.e = "fechado" if f == n - 1 else "aberto"
		"sentado":
			p.h = Vector2i(0, 1 if wave > 0.3 else 0)
			p.e = "fechado" if f == n - 1 else "aberto"
		"conversando":
			p.r = Vector2(23, 19 + roundf(wave * 2.0))
			p.m = "aberta" if f % 2 == 0 else "reta"
			p.h = Vector2i(1 if wave > 0.0 else 0, 0)
		"chorando":
			p.h = Vector2i(0, 1 + f % 2)
			p.e = "fechado"
			p.m = "triste" if f % 4 < 2 else "aberta"
			p.tear = f
		"limpando":
			p.h = Vector2i(0, 1)
			p.e = "fechado"
			p.m = "triste"
			p.r = Vector2(19 - (f % 4), 12)
			p.prop = "lenco"
			p.tear = f if f < 3 else -1
		"foto":
			p.h = Vector2i(1, 1)
			p.r = Vector2(23, 19 + (1 if wave > 0.4 else 0))
			p.l = Vector2(20, 21)
			p.e = "triste"
			p.m = "triste"
			p.prop = "foto"
		"suspirando":
			var lift: int = [0, -1, -1, -2, -2, -1, 1, 2, 2, 1][f]
			p.h = Vector2i(0, lift)
			p.e = "fechado" if f > 1 else "triste"
			p.m = "o" if f in [5, 6, 7] else "triste"
			p.prop = "suspiro" if f in [6, 7, 8] else ""
		"mesa":
			p.h = Vector2i(4, 5 + (1 if wave > 0.2 else 0))
			p.e = "fechado"
			p.m = "triste"
			p.r = Vector2(26, 21)
			p.l = Vector2(23, 23)
		"balancando":
			p.h = Vector2i(roundi(wave * 2.0), 0 if f % 2 == 0 else 1)
			p.e = "fechado"
			p.m = "sorriso"
		"cantando":
			p.h = Vector2i(roundi(wave), -1 if f % 4 < 2 else 0)
			p.e = "fechado"
			p.m = "o" if f % 4 < 2 else "aberta"
			p.r = Vector2(22, 15)
			p.l = Vector2(8 - (1 if wave > 0.0 else 0), 20)
			p.prop = "microfone"
		"rindo":
			p.h = Vector2i(0, -1 if f % 2 == 0 else 0)
			p.e = "feliz"
			p.m = "aberta"
			p.l = Vector2(14, 23)
			p.r = Vector2(18, 23)
		"apontando":
			var out: float = [18, 20, 23, 26, 27, 26, 27, 26][f]
			p.r = Vector2(out, 18 if f > 1 else 21)
			p.m = "aberta" if f in [3, 4, 6] else "reta"
			p.h = Vector2i(1 if f > 1 else 0, 0)
		"domino":
			var reach: Array = [Vector2(21, 22), Vector2(21, 21), Vector2(22, 18), Vector2(23, 15), Vector2(24, 14), Vector2(25, 17), Vector2(26, 21), Vector2(26, 21), Vector2(23, 22), Vector2(21, 22)]
			p.r = reach[f]
			p.prop = "pedra" if f < 7 else ""
			p.h = Vector2i(1, 1 if f in [0, 1, 8, 9] else 0)
			p.m = "sorriso" if f in [6, 7, 8] else "reta"
		"levantando":
			p.seat = 1.0 - f / float(n - 1)
			p.h = Vector2i([1, 2, 2, 1, 0, 0][f], 0)
			p.l = Vector2(12, 24)
		"caminhando":
			p.seat = 0.0
			p.step = f
			p.h = Vector2i(0, f % 4 / 2)
			p.l = Vector2(13 + roundf(wave * 3.0), 23)
			p.r = Vector2(18 - roundf(wave * 3.0), 23)
		"cumprimentando":
			p.r = Vector2(23 + roundf(wave * 2.0), 9)
			p.e = "feliz" if f in [3, 4, 5] else "aberto"
			p.m = "sorriso"
	return p


func _puppet(who: Dictionary, p: Dictionary) -> void:
	var skin := Color(who.skin)
	var skin_d := skin.darkened(0.2)
	var top := Color(who.top)
	var top_d := top.darkened(0.25)
	var legs := Color(who.legs)
	var look: String = who.look
	var down := roundi(3.0 * p.seat)
	var frame := Rect2i(_o, Vector2i(32, 32))
	var arm := skin if look == "robson" else top
	# Braço de trás.
	_line(Vector2(11, 19 + down), p.l + Vector2(0, down), 2, arm.darkened(0.25))
	_r(int(p.l.x), int(p.l.y) + down, 2, 2, skin_d)
	# Pernas.
	if look in ["creuza", "iraci"]:
		if p.seat > 0.5:
			_r(11, 25 + down, 12, 2, top_d)
			_r(20, 28, 3, 1, skin)
			_r(20, 29, 4, 1, Color(who.feet))
		else:
			_r(10, 24 + down, 12, 4 - down, top_d)
			var walk: int = p.step % 4 if p.step >= 0 else 1
			_r(12 + (1 if walk == 0 else 0), 28, 3, 1, skin)
			_r(17 - (1 if walk == 0 else 0), 28, 3, 1, skin)
			_r(12 + (1 if walk == 0 else 0), 29, 3, 1, Color(who.feet))
			_r(17 - (1 if walk == 0 else 0), 29, 3, 1, Color(who.feet))
	elif p.seat > 0.5:
		_r(12, 26, 10, 2, legs)
		_r(12, 27, 8, 1, legs.darkened(0.2))
		_r(20, 27, 3, 2, legs)
		_r(20, 29, 4, 1, Color(who.feet))
	else:
		var swing := [0, 0]
		if p.step >= 0:
			var s := roundi(sin(p.step / 8.0 * TAU) * 3.0)
			swing = [s, -s]
		var lifts := [1 if swing[0] > 1 else 0, 1 if swing[1] > 1 else 0]
		_r(12 + swing[0], 24, 3, 5 - lifts[0], legs.darkened(0.2))
		_r(12 + swing[0], 29 - lifts[0], 4, 1, Color(who.feet))
		_r(17 + swing[1], 24, 3, 5 - lifts[1], legs)
		_r(17 + swing[1], 29 - lifts[1], 4, 1, Color(who.feet))
	# Tronco.
	var y := 17 + down
	_r(11, y, 10, 8, top)
	_r(11, y + 1, 2, 7, top_d)
	_r(11, y + 7, 10, 1, top_d)
	match look:
		"ednaldo":  # camisa social aberta no peito
			_r(16, y, 3, 4, skin)
			_r(17, y + 4, 1, 2, skin)
			_p(15, y + 1, CREAM)
			_p(19, y + 1, CREAM)
			_p(17, y + 6, INK)
		"jailson":  # camisa do Sertão Esporte Clube
			for x: int in [13, 16, 19]:
				_r(x, y, 1, 8, GOLD)
			_r(15, y, 4, 1, CREAM)
		"robson":  # couro velho e ombreira
			_r(11, y + 5, 10, 1, GOLD.darkened(0.2))
			_line(Vector2(12, y), Vector2(18, y + 5), 1, WOOD_L)
			_r(19, y - 1, 3, 3, Color("9a9ab0"))
		"creuza":  # vestido florido
			for d: Vector2i in [Vector2i(14, 1), Vector2i(18, 2), Vector2i(15, 4), Vector2i(19, 5), Vector2i(13, 6)]:
				_p(d.x, y + d.y, GOLD)
			_r(15, y, 4, 1, skin)
		"valdir":  # gravata-borboleta e rosa no bolso
			_r(15, y, 4, 2, RED)
			_p(17, y, RED.darkened(0.4))
			_r(19, y + 3, 2, 2, RED)
			_p(19, y + 5, Color("4c9a50"))
		"betinho":  # casaco de lã com botões
			_r(16, y, 2, 8, CREAM)
			_p(18, y + 2, INK)
			_p(18, y + 5, INK)
		"iraci":  # bata bordada e colar de sementes
			_r(11, y + 5, 10, 1, GOLD)
			for x: int in [14, 16, 18]:
				_p(x, y + (1 if x == 16 else 0), RED)
		"biu":  # listras de canoeiro e lenço
			for i: int in [1, 3, 5]:
				_r(13, y + i, 8, 1, Color("3a5a78"))
			_r(14, y - 1, 6, 1, RED)
		"wellington":  # moletom e crachá
			_r(16, y, 1, 5, Color("4fae9a"))
			_r(15, y + 4, 4, 3, CREAM)
			_p(16, y + 5, INK)
		"gilvan":  # camisa de botão com folhas
			for d: Vector2i in [Vector2i(13, 2), Vector2i(18, 1), Vector2i(15, 5), Vector2i(19, 5)]:
				_r(d.x, y + d.y, 2, 1, Color("4c9a50"))
	_head(who, p, down)
	# Braço da frente, por cima.
	_line(Vector2(19, 19 + down), p.r + Vector2(0, down), 2, arm)
	_r(int(p.r.x), int(p.r.y) + down, 2, 2, skin)
	_outline(frame)
	_props(p, down)


func _head(who: Dictionary, p: Dictionary, down: int) -> void:
	var skin := Color(who.skin)
	var skin_d := skin.darkened(0.2)
	var hair := Color(who.hair)
	var hair_l := hair.lightened(0.22)
	var look: String = who.look
	var x: int = 10 + p.h.x
	var y: int = 6 + p.h.y + down
	_r(x + 1, y, 10, 11, skin)
	_r(x, y + 2, 12, 8, skin)
	_r(x + 1, y + 10, 9, 1, skin_d)
	_r(x + 1, y + 6, 2, 2, skin_d)  # orelha
	match look:
		"ednaldo":
			_r(x + 1, y - 1, 10, 3, hair)
			_r(x, y + 1, 3, 5, hair)
			_r(x + 3, y, 5, 1, hair_l)
			_r(x + 10, y + 1, 1, 2, hair)
		"jailson":
			_r(x + 1, y - 1, 10, 3, hair)
			_r(x, y + 1, 2, 4, hair)
			for i in range(1, 11, 2):
				_p(x + i, y - 2, hair)
				_p(x + i, y, hair_l)
		"robson":
			_r(x + 1, y - 1, 10, 2, hair)
			_r(x - 1, y + 1, 4, 9, hair)
			_r(x, y + 2, 12, 2, Color("b03a3a"))
			_r(x - 3, y + 3, 3, 1, Color("b03a3a"))
			_r(x + 3, y + 9, 8, 2, hair)
			_r(x + 5, y + 11, 5, 1, hair)
			_line(Vector2(x + 9, y + 4), Vector2(x + 10, y + 7), 1, Color("8a3a3a"))
		"creuza":
			_r(x + 1, y - 1, 10, 3, hair)
			_r(x, y + 1, 3, 6, hair)
			_r(x + 1, y - 4, 5, 4, hair)
			_r(x + 2, y - 3, 2, 1, hair_l)
			_r(x + 5, y, 4, 1, hair_l)
			_p(x + 2, y + 8, GOLD)
		"valdir":
			_r(x + 1, y - 2, 10, 4, hair)
			_r(x, y, 3, 6, hair)
			_r(x + 8, y - 3, 4, 3, hair)
			_r(x + 4, y - 1, 5, 1, hair_l)
		"betinho":
			_r(x + 5, y, 4, 1, skin.lightened(0.35))
			_r(x - 1, y + 4, 3, 5, hair)
			_r(x + 3, y + 8, 8, 4, hair)
			_r(x + 5, y + 12, 4, 1, hair)
		"iraci":  # trança comprida e uma flor
			_r(x + 1, y - 1, 10, 3, hair)
			_r(x, y + 1, 3, 5, hair)
			_r(x - 1, y + 5, 2, 9, hair)
			for i in range(6, 13, 2):
				_p(x - 1, y + i, hair_l)
			_r(x - 1, y + 13, 2, 1, RED)
			_r(x + 2, y - 2, 3, 3, Color("f0a0b0"))
			_p(x + 3, y - 1, GOLD)
		"biu":  # chapéu de folha e barba rala
			_r(x, y + 2, 2, 5, hair)
			_r(x + 3, y - 3, 6, 2, Color("8aa050"))
			_r(x, y - 1, 12, 2, Color("6f8a3e"))
			_r(x - 3, y + 1, 18, 1, Color("5a7434"))
			_r(x + 4, y + 10, 6, 1, hair)
		"wellington":  # fone de ouvido e franja
			_r(x + 1, y - 1, 10, 3, hair)
			_r(x, y + 1, 2, 4, hair)
			_r(x + 6, y + 1, 5, 2, hair)
			_r(x + 1, y - 2, 9, 1, Color("4fae9a"))
			_r(x, y - 1, 1, 6, Color("4fae9a"))
			_r(x, y + 4, 3, 4, Color("2c6a5e"))
		"gilvan":  # chapéu de palha
			_r(x, y + 2, 2, 4, hair)
			_r(x + 1, y - 3, 10, 4, Color("e8c472"))
			_r(x + 1, y, 10, 1, RED)
			_r(x - 3, y + 1, 18, 2, Color("d0a04c"))
			_r(x + 3, y - 3, 5, 1, Color("f6dc98"))
	# Olhos: o rosto olha para a direita, com os dois à vista.
	var eye := y + 5
	for ex: int in [x + 5, x + 9]:
		match str(p.e):
			"aberto":
				_r(ex, eye, 1, 2, INK)
			"fechado":
				_r(ex - 1, eye + 1, 2, 1, INK)
			"feliz":
				_p(ex - 1, eye + 1, INK)
				_p(ex, eye, INK)
				_p(ex + 1, eye + 1, INK)
			"triste":
				_r(ex, eye, 1, 2, INK)
				_p(ex + (-1 if ex == x + 5 else 1), eye - 1, INK)
	if look in ["creuza", "betinho", "wellington"]:  # óculos
		var rim := Color("7a4a8a") if look == "creuza" else Color("8a8494")
		for ex: int in [x + 5, x + 9]:
			_p(ex - 1, eye - 1, rim)
			_p(ex, eye - 1, rim)
			_p(ex + 1, eye + 1, rim)
		_r(x + 2, eye, 2, 1, rim)
	var mouth := Vector2i(x + 7, y + 8)
	if look == "ednaldo":
		_r(x + 4, y + 7, 7, 1, hair)
		_p(x + 4, y + 8, hair)
		_p(x + 10, y + 8, hair)
		mouth.y += 1
	elif look in ["robson", "betinho"]:
		mouth.y += 1
	match str(p.m):
		"reta":
			_r(mouth.x - 1, mouth.y, 3, 1, skin_d.darkened(0.35))
		"aberta":
			_r(mouth.x - 1, mouth.y, 3, 1, INK)
			_r(mouth.x - 1, mouth.y + 1, 3, 1, Color("c0404a"))
		"o":
			_r(mouth.x, mouth.y, 2, 2, INK)
		"sorriso":
			_p(mouth.x - 2, mouth.y - 1, INK)
			_r(mouth.x - 1, mouth.y, 3, 1, INK)
			_p(mouth.x + 2, mouth.y - 1, INK)
		"triste":
			_p(mouth.x - 2, mouth.y + 1, INK)
			_r(mouth.x - 1, mouth.y, 3, 1, INK)
			_p(mouth.x + 2, mouth.y + 1, INK)
	if p.tear >= 0:  # escorre pelo rosto e pinga
		_r(x + 5, eye + 2 + p.tear % 4, 1, 2, TEAR)
		_r(x + 9, eye + 2 + (p.tear + 2) % 4, 1, 2, TEAR)


func _props(p: Dictionary, down: int) -> void:
	var at := Vector2i(int(p.r.x), int(p.r.y) + down)
	match str(p.prop):
		"foto":
			_b(at.x - 1, at.y - 7, 8, 8, CREAM)
			_r(at.x + 1, at.y - 5, 4, 3, Color("6e5138"))
		"lenco":
			_r(at.x - 1, at.y - 2, 4, 3, Color.WHITE)
			_p(at.x, at.y + 1, Color("b9c2cc"))
		"pedra":
			_b(at.x, at.y - 4, 4, 6, CREAM)
			_p(at.x + 1, at.y - 3, INK)
			_p(at.x + 2, at.y, INK)
		"microfone":
			_r(at.x, at.y - 4, 3, 3, Color("c8c8d4"))
			_r(at.x + 1, at.y - 1, 1, 3, INK)
		"suspiro":
			_r(24, 13 + down, 3, 2, Color(1, 1, 1, 0.75))
			_r(27, 11 + down, 2, 2, Color(1, 1, 1, 0.5))


# --- A Gruta do Espelho e os prêmios


func _cave() -> Image:
	var im := _new(304, 140)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	_r(0, 0, 304, 140, Color("2a2140"))
	for i in 420:  # pedra da parede
		_r(rng.randi_range(0, 300), rng.randi_range(0, 66), rng.randi_range(3, 9), rng.randi_range(1, 3), [Color("332a4e"), Color("231b36"), Color("3d3260")][rng.randi_range(0, 2)])
	for x in range(0, 304, 7):  # estalactites
		var tall := rng.randi_range(3, 17)
		for y in tall:
			_r(x + y / 5, y, maxi(1, 6 - y / 3), 1, Color("1b1424") if y > tall - 3 else Color("231b36"))
	_r(0, 68, 304, 72, Color("4a3d66"))  # chão
	for i in 260:
		_r(rng.randi_range(0, 298), rng.randi_range(70, 138), rng.randi_range(2, 8), 1, [Color("54467a"), Color("403458"), Color("5e5088")][rng.randi_range(0, 2)])
	for x in range(0, 304, 4):
		_r(x, 66 + (x / 4) % 3, 4, 3, Color("1b1424"))
	for y in 72:  # luz da trilha entrando pela fenda
		_r(8 + y / 6, 68 + y, 22, 1, Color("6a5c86"))
	_r(8, 22, 22, 46, INK)
	_r(11, 26, 16, 42, Color("9fd0a8"))
	_r(11, 26, 5, 42, Color("cfeac0"))
	# O espelho do Mago: moldura de pedra com zeros e uns, vidro que ondula.
	_r(122, 6, 60, 62, INK)
	_r(124, 8, 56, 60, Color("7a5cc0"))
	_r(127, 11, 50, 57, Color("3a2c5e"))
	_r(130, 14, 44, 54, Color("70c8e0"))
	for y in range(14, 68):
		var wave := int(3.0 * sin(y * 0.35))
		_r(136 + wave, y, 12, 1, Color("a8ecf4"))
		_r(158 + wave, y, 3, 1, Color("d8fbff"))
	for i in 9:  # os nove tracinhos
		_r(131 + i * 2, 63, 1, 4, INK)
	for i in 7:
		_dots(126 + i * 8, 7, ["##", "##", "##"] if i % 2 else [".#", ".#", ".#"], Color("70f7d6"))
	for row in 4:  # recado do teste, riscado na parede
		for x in range(222, 252, 4):
			if rng.randf() < 0.8:
				_r(x, 34 + row * 6, rng.randi_range(1, 3), 2, Color("8a7ab8"))
	return im


func _crystal() -> Image:
	var im := _new(24, 26)
	for shard: Array in [[3, 10, 5, 15, "2fa893"], [9, 1, 7, 24, "70f7d6"], [16, 8, 5, 17, "4fc8b0"]]:
		for y in int(shard[3]):
			var wide := mini(int(shard[2]), 1 + y)
			_r(int(shard[0]) + (int(shard[2]) - wide) / 2, int(shard[1]) + y, wide, 1, Color(str(shard[4])))
		_r(int(shard[0]) + 1, int(shard[1]) + 5, 1, int(shard[3]) - 7, Color("d8fff4"))
	_outline(Rect2i(0, 0, 24, 26))
	return im


## A pedra da trilha, com a fenda por onde se entra.
func _crack() -> Image:
	var im := _new(32, 48)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for y in 42:
		var wide := mini(30, 12 + y * 2)
		_r(16 - wide / 2, 5 + y, wide, 1, Color("6d6a80"))
		_r(16 - wide / 2, 5 + y, 3, 1, Color("8d8a9e"))
		_r(16 + wide / 2 - 4, 5 + y, 4, 1, Color("4e4b62"))
	for i in 26:
		_r(rng.randi_range(4, 24), rng.randi_range(14, 44), rng.randi_range(2, 5), 1, [Color("7d7a90"), Color("5c596e")][rng.randi_range(0, 1)])
	for i in 9:  # musgo
		_r(rng.randi_range(3, 26), rng.randi_range(8, 16), rng.randi_range(2, 4), 2, Color("4f9a4a"))
	for y in 30:  # a fenda, com o brilho lá do fundo
		var wide := 2 + y / 5
		_r(11 - wide / 2 + (y / 7) % 2, 17 + y, wide, 1, INK)
		if y > 12:
			_p(11 + (y / 7) % 2, 17 + y, Color("9a7bff") if y % 3 else Color("70f7d6"))
	_outline(Rect2i(0, 0, 32, 48))
	return im


## Moldura do retrato, 56x56 com 48x48 livres: vermelha, com chifrinhos.
func _horns_frame() -> Image:
	var im := _new(56, 56)
	for i in 5:
		var tint: Color = [INK, Color("ffd0da"), RED, Color("7a1f3a"), INK][i]
		_r(i, i, 56 - i * 2, 1, tint)
		_r(i, 55 - i, 56 - i * 2, 1, tint)
		_r(i, i, 1, 56 - i * 2, tint)
		_r(55 - i, i, 1, 56 - i * 2, tint)
	var horn := [".##.......", "#oO#......", "#ooO#.....", "#oooO#....", ".#oooO#...", ".#ooooO##.", "..#ooooOO#", "...#oooo#.", "....####.."]
	for side in 2:
		for y in horn.size():
			for x in 10:
				var c: String = horn[y][x]
				if c != ".":
					_p(4 + x if side == 0 else 51 - x, y, {"#": INK, "o": CREAM, "O": Color("c9b48a")}[c])
	for at: Vector2i in [Vector2i(4, 46), Vector2i(45, 46)]:  # coração partido nos cantos de baixo
		_dots(at.x, at.y, [".#..#.", "######", "######", ".####.", "..##.."], RED)
		_dots(at.x + 2, at.y + 1, ["#", ".#", "#", ".#"], INK)
	return im


func _shard() -> Image:
	var im := _new(16, 16)
	for y in 13:
		var wide: int = [2, 4, 6, 7, 8, 9, 9, 8, 7, 6, 4, 3, 1][y]
		_r(8 - wide / 2, 1 + y, wide, 1, Color("9a7bff"))
		_r(8 - wide / 2, 1 + y, maxi(1, wide / 3), 1, Color("70f7d6"))
	_line(Vector2(9, 3), Vector2(6, 11), 1, Color("f4fff8"))
	_outline(Rect2i(0, 0, 16, 16))
	return im
