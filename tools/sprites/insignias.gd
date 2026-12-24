extends SceneTree
## Desenha as insígnias do perfil: uma linha por insígnia, na ordem de
## data/insignias.json, e uma coluna por metal (bronze, prata e ouro). Uso:
##   godot --headless --path . --script res://tools/sprites/insignias.gd

const OUTLINE := Color("1b1424")
const FIELD := Color("3a2d4d")
const METALS := [["e0935a", "a55a34", "ffd0a0"], ["c3cede", "7c88a3", "ffffff"], ["ffcb54", "c07a2c", "fff2b8"]]  # base, sombra, luz
const SIGNS := [
	["##......", "######..", "########", "######..", "##......", "##......", "##......", "##......"],  # bandeira
	["########", ".######.", "..####..", "...##...", "...##...", "..#..#..", ".######.", "########"],  # ampulheta
	[".##..##.", ".##..##.", "........", "##.##.##", "##.##.##", "..####..", ".######.", ".##..##."],  # pegada
	["#......#", "##.##.##", ".######.", ".#.##.#.", ".######.", "..####..", "..#..#..", "........"],  # caveira de chifres
	["...##...", "...##...", "########", ".######.", "..####..", ".######.", ".##..##.", "#......#"],  # estrela
	["######..", "######..", "######..", "..##....", "...##...", "....##..", ".....##.", "......##"],  # martelo
	["#...#...", "##..##..", ".##..##.", "..##..##", ".##..##.", "##..##..", "#...#...", "........"],  # setas
	["....###.", "...###..", "..###...", ".######.", "...###..", "..###...", ".##.....", "#......."],  # raio
	["########", "###..###", "###..###", "#......#", "###..###", ".##..##.", "..####..", "...##..."],  # escudo
	[".##..##.", "########", "########", "########", ".######.", "..####..", "...##...", "........"],  # coração
	["...##...", "..####..", ".######.", "########", "...##...", "...##...", "...##...", "...##..."],  # levantar
	[".#....#.", "###..###", ".#....#.", "###..###", "########", "###..###", "#.#..#.#", "#.#..#.#"],  # dupla
	["........", "########", ".#######", "..#####.", "...###..", "...###..", ".######.", "........"],  # bigorna
	["..####..", ".#....#.", "#..##..#", "#.#....#", "#.#....#", "#..##..#", ".#....#.", "..####.."],  # moeda
]


func _init() -> void:
	var sheet := Image.create(48, 16 * SIGNS.size(), false, Image.FORMAT_RGBA8)
	for row in SIGNS.size():
		for grade in 3:
			_medal(sheet, Vector2i(grade * 16, row * 16), grade, SIGNS[row])
	sheet.save_png("res://assets/ui/insignias.png")
	quit()


func _medal(sheet: Image, at: Vector2i, grade: int, lines: Array) -> void:
	var base := Color(METALS[grade][0])
	var shade := Color(METALS[grade][1])
	var light := Color(METALS[grade][2])
	for y in 16:
		for x in 16:
			var p := Vector2(x - 7.5, y - 7.5)
			if p.length() < 5.7:
				sheet.set_pixelv(at + Vector2i(x, y), FIELD)
			elif _metal(p, grade):
				sheet.set_pixelv(at + Vector2i(x, y), light if p.x + p.y < -5.0 else shade if p.x + p.y > 5.0 else base)
			elif [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(func(d: Vector2) -> bool: return _metal(p + d, grade)):
				sheet.set_pixelv(at + Vector2i(x, y), OUTLINE)
	for y in 8:
		for x in 8:
			if lines[y][x] == "#":
				sheet.set_pixelv(at + Vector2i(x + 4, y + 4), light if y < 4 else base)


## O aro. Prata ganha pontas nos cantos; ouro, também no alto, embaixo e nos lados.
func _metal(p: Vector2, grade: int) -> bool:
	var far := p.length()
	if far < 6.8:
		return true
	var corner := grade >= 1 and absf(p.x) < 6.0 and absf(p.y) < 6.0 and absf(absf(p.x) - absf(p.y)) < 1.5
	return corner or grade == 2 and minf(absf(p.x), absf(p.y)) < 2.0 and far < 7.8
