extends SceneTree
## Godot --headless --script tools/sprites/banda_praca.gd
## A banda da praça: Mestre Sanfona, Zé da Zabumba e Chico do Triângulo. Cada um
## tem a folha de morador (6 colunas, 4 direções) e a de gesto, tocando.
const DIR := "res://assets/characters/npcs/"
const INK := {
	"x": "211731", "h": "8a4f2c", "s": "ffdf82", "a": "d99a6c", "b": "e9e4f0", "c": "f3ead7", "p": "413057",
	"r": "c23b3b", "g": "f1b445", "k": "2f2440", "w": "fff6d9", "y": "e8c46a", "v": "b8433a", "d": "8b5237",
	"e": "3f8f5b", "o": "f0d9a8", "n": "3a2433", "u": "3f5fa8", "t": "dfeaf5", "m": "b98048"}
const LEGS := ["..xxppppppppxx..", "...xppxxxxppx...", "...xxx....xxx..."]
const SANFONA := [
	"................", "....xxxxxxxx....", "..xxhhhsshhhxx..", ".xhhhhsssshhhhx.", ".xhxxxxxxxxxxhx.", "..xaaaaaaaaaax..",
	"..xaaxaaaaxaax..", "..xaabbbbbbaax..", "...xaaaaaaaax...", "..xccccccccccx.."]
const SANFONA_IDLE := [".xaccccccccccax.", ".xacccxxxxcccax.", "..xccccccccccx.."]
const SANFONA_OPEN := ["xarrkwkwkwkwrrax", "xargkwkwkwkwgrax", "xxrrkwkwkwkwrrxx"]
const SANFONA_SHUT := ["..xarrkwkwrrax..", "..xargkwkwgrax..", "..xxrrkwkwrrxx.."]
const ZABUMBA := [
	"................", "....xxxxxxxx....", "...xyyyyyyyyx...", "...xvvvvvvvvx...", ".xyyyyyyyyyyyyx.", "..xddddddddddx..",
	"..xddxddddxddx..", "..xddddwwddddx..", "...xddddddddx...", "..xeeeeeeeeeex..", ".xdxooooooooxdx.", ".xexwwwwwwwwxex.", ".xexooooooooxex."]
const TRIANGULO := [
	"................", "....xxxxxxxx....", "...xnnnnnnnnx...", "..xnnnnnnnnnnx..", "..xnnaaaaaannx..", "..xnaaaaaaaanx..",
	"..xaaxaaaaxaax..", "..xaaaawwaaaax..", "...xaaaaaaaax...", "..xuuuuuuuuuux..", ".xauuuuuuuuuuax.", ".xauuuuuuuuuuax.", "..xuuuuuuuuuux.."]
const STEEL: Array[Vector2i] = [Vector2i(7, 9), Vector2i(6, 10), Vector2i(8, 10), Vector2i(5, 11), Vector2i(9, 11),
	Vector2i(4, 12), Vector2i(5, 12), Vector2i(6, 12), Vector2i(7, 12), Vector2i(8, 12), Vector2i(9, 12), Vector2i(10, 12)]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_save("mestre_sanfona", SANFONA + SANFONA_IDLE + LEGS, [SANFONA + SANFONA_OPEN + LEGS, SANFONA + SANFONA_SHUT + LEGS], [{}, {}], "h")
	# Maceta no alto, com a mão, e depois no couro.
	var up := {Vector2i(14, 9): "d", Vector2i(14, 8): "m", Vector2i(14, 7): "m", Vector2i(14, 6): "w", Vector2i(13, 6): "w", Vector2i(15, 6): "w"}
	var down := {Vector2i(12, 9): "d", Vector2i(11, 10): "m", Vector2i(10, 11): "r", Vector2i(9, 11): "r"}
	_save("ze_zabumba", ZABUMBA + LEGS, [ZABUMBA + LEGS, ZABUMBA + LEGS], [up, down], "y")
	# A varinha encosta no aço, e ele brilha.
	var away := _steel("t").merged({Vector2i(12, 8): "g", Vector2i(12, 9): "g", Vector2i(12, 10): "a"})
	var touch := _steel("w").merged({Vector2i(10, 10): "g", Vector2i(11, 11): "g", Vector2i(12, 11): "a"}, true)
	_save("chico_triangulo", TRIANGULO + LEGS, [TRIANGULO + LEGS, TRIANGULO + LEGS], [away, touch], "n", _steel("t"))
	quit()


func _steel(key: String) -> Dictionary:
	var out := {}
	for at in STEEL:
		out[at] = key
	return out


## `head`: a cor que cobre o rosto de quem está de costas.
func _save(id: String, idle: Array, play: Array, over: Array, head: String, held := {}) -> void:
	var base := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	var gesture := Image.create_empty(32, 64, false, Image.FORMAT_RGBA8)
	for row in 4:
		for frame in 6:
			_draw(base, idle, held, head, row, frame)
		for frame in 2:
			_draw(gesture, play[frame], over[frame], head, row, frame, frame)
	base.save_png(DIR + id + ".png")
	gesture.save_png(DIR + id + "_gesto.png")


func _draw(sheet: Image, rows: Array, over: Dictionary, head: String, row: int, frame: int, bob := -1) -> void:
	var lift := bob if bob >= 0 else frame % 2
	for y in 16:
		assert(str(rows[y]).length() == 16, "linha torta: " + str(rows[y]))
		for x in 16:
			var key: String = rows[y][x]
			if over.has(Vector2i(x, y)) and row != 1:
				key = over[Vector2i(x, y)]
			if key == ".":
				continue
			if row == 1 and y in [5, 6, 7] and x > 2 and x < 13:
				key = head
			elif row >= 2 and y == 6 and x == 5:  # de lado, um olho só
				key = "d" if head == "y" else "a"
			if bob < 0 and y == 15 and ((frame == 2 and x < 8) or (frame == 4 and x > 7)):
				continue
			var to := Vector2i(15 - x if row == 3 else x, y + (lift if y < 9 else 0))
			sheet.set_pixel(frame * 16 + to.x, row * 16 + to.y, Color(INK[key]))
