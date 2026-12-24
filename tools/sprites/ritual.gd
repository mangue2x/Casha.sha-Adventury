extends SceneTree
## Desenha o cenário e as peças do Ritual da Casha.
##   godot --headless --path . -s tools/sprites/ritual.gd
## As peças que mudam de cor com a raridade saem em branco e cinza.

const OUT := "res://assets/ritual/"
const INK := Color("120a1e")
const STONE := [Color("2a2140"), Color("3a3054"), Color("51456e"), Color("6d608c"), Color("9084ad")]
const SCREEN := Vector2i(640, 360)
const RUNES := [
	["..#..", ".###.", "#.#.#", "..#..", "..#..", ".#.#.", "#...#"], ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
	["###..", "#..#.", "###..", "#.#..", "#..#.", "#...#", "#...."], ["..#..", ".#.#.", "#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
	["#####", "..#..", ".#.#.", "#...#", ".#.#.", "..#..", "..#.."], ["#..#.", "#.#..", "##...", "#.#..", "#..#.", "#.#..", "##..."],
	["..#..", "..##.", "..#.#", "..##.", "..#..", ".##..", "#.#.."], [".###.", "#...#", "#.#.#", "#...#", ".###.", "..#..", ".###."],
]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 20261223
	DirAccess.make_dir_recursive_absolute(OUT)
	_save("fundo", _hall())
	_save("plataforma", _platform())
	_save("pilar", _pillar())
	_save("chama", _flame())
	_save("cristal", _crystal())
	_save("runas", _runes())
	_save("luz", _light())
	_save("nevoa", _mist())
	_save("estrela", _from(["...#...", "...#...", "..###..", "#######", "..###..", "...#...", "...#..."], {"#": Color.WHITE}))
	_from(["................", "......ooooooo...", "......obbbbbo...", "......obaaabo...", "......obooobo...", "......obo.obo...", "......obo.obo...", "......obo.obo...",
		"...oooobo.obo...", "..obbbbboooboo..", ".obaabbbobbbbbo.", ".obabbbooabbbbo.", ".obbbbbooabbbbo.", "..ooooo..ooooo..", "................", "................"],
		{"o": INK, "b": Color("d66bf0"), "a": Color("ffd6ff")}).save_png("res://assets/ui/elemento_som.png")
	_from(["................", "................", "......ooooo.....", ".....oaaaaao....", ".....obbbbbo....", "....obbbbbbbo...", "....occccccco...", "..ooooo.ooooo...",
		".oaaaaaoaaaaao..", ".obbbbboobbbbo..", "obbbbbbbobbbbbo.", "occcccccocccccco", "oooooooooooooooo", "................", "................", "................"],
		{"o": INK, "a": Color("e8f0ff"), "b": Color("aebed5"), "c": Color("76869f")}).save_png("res://assets/ui/elemento_metal.png")
	_from(["................", ".oo..........oo.", ".oso........oso.", ".owso......owso.", "..owso....owso..", "...owso..owso...", "....owsoowso....", ".....owsoso.....",
		".....osowso.....", "....osoowsoo....", ".oo.oso..osooo..", ".ogoo.....oogo..", "..ogo......ogo..", ".obogo....ogobo.", ".oo.oo....oo.oo.", "................"],
		{"o": INK, "s": Color("9fb0cc"), "w": Color("f4f8ff"), "g": Color("ffcb54"), "b": Color("a8683a")}).save_png("res://assets/ui/criacao/classe_duelista.png")
	_icon().save_png("res://assets/ui/icone_ritual_anim.png")
	quit()


func _save(name: String, image: Image) -> void:
	image.save_png(OUT + name + ".png")


func _blank(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


func _from(rows: Array, colors: Dictionary) -> Image:
	var image := _blank(str(rows[0]).length(), rows.size())
	for y in rows.size():
		for x in str(rows[y]).length():
			if colors.has(rows[y][x]):
				image.set_pixel(x, y, colors[rows[y][x]])
	return image


## Trama de 4x4: troca o degradê liso por pontos, como no resto do jogo.
func _dither(x: int, y: int) -> float:
	return [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5][(y % 4) * 4 + x % 4] / 16.0


func _tone(shades: Array, value: float, x: int, y: int) -> Color:
	var at := clampf(value, 0.0, 0.999) * (shades.size() - 1)
	return shades[mini(int(at) + (1 if at - int(at) > _dither(x, y) else 0), shades.size() - 1)]


## O salão: parede de pedra com arcos cegos, um vitral redondo e o chão de lajes.
func _hall() -> Image:
	var image := _blank(SCREEN.x, SCREEN.y)
	var wall := [Color("0d0818"), Color("150e26"), Color("1e1535"), Color("2a1e47")]
	var floor_tones := [Color("0f0a1c"), Color("181029"), Color("231838"), Color("30234b")]
	for y in SCREEN.y:
		for x in SCREEN.x:
			var far := Vector2((x - 320) / 320.0, (y - 150) / 190.0).length()
			var c: Color
			if y < 188:
				c = _tone(wall, 1.0 - far * 0.95, x, y)
				var row := y / 14
				if y % 14 == 0 or (x + (row % 2) * 16) % 32 == 0:
					c = c.darkened(0.28)
				elif y % 14 == 1:
					c = c.lightened(0.05)
			else:
				var depth := (y - 188) / 172.0
				c = _tone(floor_tones, 0.95 - Vector2((x - 320) / 340.0, (y - 230) / 150.0).length() * 0.8, x, y)
				var line := (x - 320) / (0.55 + depth * 1.1)
				if posmod(int(floorf(line)), 46) == 0 or int(pow(depth, 1.5) * 90.0) % 13 == 0 and int(pow((y - 189) / 172.0, 1.5) * 90.0) % 13 != 0:
					c = c.darkened(0.35)
			if y in [186, 187]:
				c = Color("3d2f5e") if y == 186 else INK
			image.set_pixel(x, y, c)
	for middle: int in [66, 190, 450, 574]:
		_arch(image, middle, 40 if middle in [66, 574] else 34)
	_rose(image, Vector2(320, 74), 58.0)
	return image


func _arch(image: Image, middle: int, half: int) -> void:
	for y in range(28, 186):
		for x in range(middle - half - 5, middle + half + 6):
			var top := 34 + half
			var d := Vector2(x - middle, minf(0.0, y - top)).length()
			if d <= half:
				image.set_pixel(x, y, _tone([Color("08050f"), Color("0e0919"), Color("171028")], (y - 30) / 170.0, x, y))
			elif d <= half + 5:
				var stone: Color = STONE[1] if d > half + 1 else STONE[2]
				image.set_pixel(x, y, INK if d > half + 4 or (y + int(absf(x - middle)) / 6) % 12 == 0 else stone)


## Vitral com oito pétalas: a única luz do salão antes do ritual.
func _rose(image: Image, at: Vector2, radius: float) -> void:
	for y in range(int(at.y - radius - 4), int(at.y + radius + 5)):
		for x in range(int(at.x - radius - 4), int(at.x + radius + 5)):
			if y < 0:
				continue
			var p := Vector2(x, y) - at
			var d := p.length()
			var turn := fposmod(p.angle() + PI / 8.0, TAU / 8.0) - TAU / 16.0
			if d > radius + 3.5:
				continue
			var c: Color = STONE[2]
			if d > radius + 2.5 or absf(d - radius + 2.0) < 0.6:
				c = INK
			elif d < radius - 2.5:
				var glass := [Color("241a52"), Color("33277a"), Color("4a3aa3"), Color("6a58c8")]
				c = _tone(glass, 0.95 - d / radius * 0.75, x, y)
				if absf(turn) * d < 1.1 or absf(d - radius * 0.38) < 1.0 or absf(d - radius * 0.72 - 6.0 * cos(turn * 8.0)) < 1.0:
					c = INK
				elif d < radius * 0.38:
					c = _tone([Color("6a58c8"), Color("a99af0"), Color("e2dcff")], 1.0 - d / radius * 1.8, x, y)
			image.set_pixel(x, y, c)


## Plataforma redonda vista de cima e de frente, com dois sulcos para os círculos.
func _platform() -> Image:
	var w := 300
	var image := _blank(w, 116)
	var center := Vector2(150, 44)
	var r := Vector2(148, 42)
	for step: Array in [[24, 1.0], [12, 0.93]]:  # o degrau de baixo e o de cima
		var lift: int = 24 - int(step[0])
		var size: Vector2 = r * float(step[1])
		for y in image.get_height():
			for x in w:
				var p := Vector2(x + 0.5, y + 0.5) - center - Vector2(0, 12 - lift)
				var side := absf(p.x) <= size.x
				var edge := size.y * sqrt(maxf(0.0, 1.0 - pow(p.x / size.x, 2)))
				if not side or p.y < -edge or p.y > edge + 14:
					continue
				var c: Color
				if p.y > edge:  # a lateral, em blocos
					var turn := acos(clampf(p.x / size.x, -1.0, 1.0))
					c = _tone([STONE[0], STONE[1], STONE[2]], 0.85 - absf(p.x + 30) / size.x * 0.8, x, y)
					if fposmod(turn, 0.17) < 0.012 or p.y > edge + 12.6:
						c = INK
					elif p.y < edge + 2:
						c = STONE[3]
				else:
					var d := Vector2(p.x / size.x, p.y / size.y).length()
					c = _tone([STONE[1], STONE[2], STONE[3]], 0.75 - p.x / size.x * 0.25 - p.y / size.y * 0.2, x, y)
					var spin := Vector2(p.x / size.x, p.y / size.y).angle()
					if step[1] < 1.0:
						for ring: float in [0.94, 0.72, 0.5, 0.3]:
							if absf(d - ring) < 0.016:
								c = STONE[0]
						if d > 0.94 and fposmod(spin, TAU / 24.0) < 0.02 or d < 0.3 and d > 0.27:
							c = STONE[0]
						if d < 0.5 and d > 0.3 and fposmod(spin, TAU / 8.0) < 0.05:
							c = STONE[1]
					if _rng.randf() < 0.012:
						c = c.darkened(0.2)
				image.set_pixel(x, y, c)
	_outline(image)
	return image


func _outline(image: Image) -> void:
	var before := image.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			if before.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := Vector2i(x, y) + step
				if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) and before.get_pixelv(at).a > 0.0:
					image.set_pixel(x, y, INK)


func _pillar() -> Image:
	var image := _blank(36, 112)
	for y in range(1, 111):
		var half := 9
		if y < 8:
			half = 16 - absi(y - 4) / 2
		elif y < 13:
			half = 12
		elif y > 100:
			half = 16
		elif y > 94:
			half = 12
		for x in range(18 - half, 18 + half):
			var side := float(x - 18) / half
			var c := _tone([STONE[0], STONE[1], STONE[2], STONE[3], STONE[4]], 0.62 - side * 0.42 - (0.2 if absf(side) > 0.85 else 0.0), x, y)
			if half == 9 and (x - 9) % 5 == 0:
				c = c.darkened(0.3)
			if y in [8, 13, 94, 100] or half == 9 and y % 27 == 0:
				c = STONE[0]
			image.set_pixel(x, y, c)
	_outline(image)
	return image


## Quatro quadros de 16x24: em cima o corpo da chama, embaixo o miolo.
func _flame() -> Image:
	var image := _blank(64, 48)
	for frame in 4:
		for y in 24:
			for x in 16:
				var up := (23 - y) / 23.0
				var sway := sin(up * 5.0 + frame * TAU / 4.0) * 2.4 * up
				var half := 6.4 * pow(sin(minf(1.0, (1.0 - up) * 1.15 + 0.03) * PI * 0.86), 0.8) * (0.9 + 0.12 * sin(frame * 2.1))
				var off := absf(x + 0.5 - 8.0 - sway)
				if off < half:
					image.set_pixel(frame * 16 + x, y, Color.WHITE if off < half - 1.4 else Color(0.72, 0.72, 0.72))
				if off < half * 0.52 and up < 0.62:
					image.set_pixel(frame * 16 + x, 24 + y, Color.WHITE)
	return image


func _crystal() -> Image:
	var image := _from([
		".....##.....", "....#ab#....", "....#ab#....", "...#aabb#...", "...#aabb#...", "..#aaabbc#..", "..#aaabbc#..", ".#waaabbcc#.",
		".#waaabbcc#.", ".#waaabbcc#.", ".#waaabbcc#.", ".#waaabbcc#.", ".#waaabbcc#.", ".#aaaabbcc#.", "..#aaabbc#..", "..#aaabbc#..",
		"...#aabb#...", "...#aabb#...", "....#ab#....", "....#ab#....", ".....##.....", "............"],
		{"#": INK, "w": Color.WHITE, "a": Color(0.86, 0.86, 0.86), "b": Color(0.62, 0.62, 0.62), "c": Color(0.42, 0.42, 0.42)})
	return image


func _runes() -> Image:
	var image := _blank(RUNES.size() * 8, 8)
	for i in RUNES.size():
		image.blit_rect(_from(RUNES[i], {"#": Color.WHITE}), Rect2i(0, 0, 5, 7), Vector2i(i * 8 + 1, 0))
	return image


## Clarão redondo em degraus, para somar por cima da cena.
func _light() -> Image:
	var image := _blank(96, 96)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 48.0
			var steps := 7.0
			var value := clampf(1.0 - d, 0.0, 1.0) * steps
			var level := floorf(value) + (1.0 if value - floorf(value) > _dither(x, y) else 0.0)
			image.set_pixel(x, y, Color(1, 1, 1, pow(level / steps, 1.6)))
	return image


## Faixa de névoa que emenda nas pontas.
func _mist() -> Image:
	var image := _blank(320, 40)
	for y in 40:
		for x in 320:
			var a := x / 320.0 * TAU
			var top := 16.0 + 6.0 * sin(a * 3.0) + 4.0 * sin(a * 7.0 + 1.0) + 2.0 * sin(a * 13.0)
			var thick := minf((y - top) / 16.0, (39.0 - y) / 14.0)
			var value := clampf(thick, 0.0, 1.0) * 3.0
			var level := floorf(value) + (1.0 if value - floorf(value) > _dither(x, y) else 0.0)
			image.set_pixel(x, y, Color(1, 1, 1, level / 3.0))
	return image


## Ícone da preferência "Animação do ritual": um círculo de runas aceso.
func _icon() -> Image:
	return _from([
		"......oooo......", "....oovvvvoo....", "...ovvooooovo...", "..ovoo..g..ovo..", ".ovo...ggg..ovo.", ".ovo..ggwgg.ovo.", "ovo...gwwwg..ovo", "ovo..ggwwwgg.ovo",
		"ovo..ggwwwgg.ovo", "ovo...gwwwg..ovo", ".ovo..ggwgg.ovo.", ".ovo...ggg..ovo.", "..ovoo..g..ovo..", "...ovvooooovo...", "....oovvvvoo....", "......oooo......"],
		{"o": INK, "v": Color("b35cff"), "g": Color("ffb03a"), "w": Color("fff3a8")})
