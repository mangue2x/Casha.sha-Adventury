class_name WeaponArt
extends RefCounted
## Módulo 09 — desenho das armas fundidas: junta o sprite de base com as cores e
## peças escolhidas (data/weapon_looks.json) e desenha as habilidades delas.

const DIR := "res://assets/weapons/%s/%s.png"
const FRAMES := {"mao": 16, "ataque": 32, "projeteis": 16, "corpo": 48, "golpe": 64}
const GRIP := {"mao": Vector2i(3, 9), "ataque": Vector2i(10, 16), "golpe": Vector2i(32, 32)}
const MELEE_ICON_GRIP := Vector2i(4, 11)  # o ícone corpo a corpo é na diagonal
const COLORS := {"fogo": Color("ff7a3a"), "gelo": Color("8fe3ff"), "natureza": Color("6fcf5a"), "sombra": Color("8a5bd8"),
	"eletricidade": Color("ffe14a"), "agua": Color("4a9bff"), "terra": Color("b98448"), "luz": Color("fff3a8"),
	"vento": Color("bff5e0"), "metal": Color("aebed5"), "": Color("f4e7c9")}

static var _cache: Dictionary = {}
static var _reach: Dictionary = {}


## Textura de uma arma em "mao", "ataque" ou "projeteis", com o visual dela.
static func texture(folder: String, w: Dictionary) -> Texture2D:
	var look: Dictionary = w.get("look", {})
	var sprite: String = model(w).sprite
	var path := DIR % [folder, sprite]
	if look.is_empty() or folder == "efeito":
		if not _cache.has(path):  # guardada: quem só a desenha não segura a textura
			_cache[path] = load(path)
		return _cache[path]
	var key := "%s|%s|%s|%s|%s|%s" % [folder, sprite, look.get("cor", ""), look.get("cabo", ""), look.get("enfeite", ""), look.get("efeito", "")]
	if not _cache.has(key):
		_cache[key] = _compose(folder, sprite, load(path), look)
	return _cache[key]


## A arma de quem vem o desenho: a forma escolhida na personalização ou ela mesma.
static func model(w: Dictionary) -> Dictionary:
	var other := str(w.get("look", {}).get("modelo", ""))
	return DataRegistry.get_def("weapons", other) if other != "" else w


## true se a arma é desenhada em volta do corpo, e não girada na mão.
static func around_body(w: Dictionary) -> bool:
	return model(w).get("art", "") == "corpo"


## true se a arma é corpo a corpo, desenhada por MeleeView.
static func melee(w: Dictionary) -> bool:
	return model(w).get("art", "") == "golpe"


## Distância da mão à ponta da arma, medida no desenho virado para a direita.
static func reach(w: Dictionary) -> float:
	var sprite: String = model(w).sprite
	if not _reach.has(sprite):
		var img := (load(DIR % ["golpe", sprite]) as Texture2D).get_image()
		var size: int = FRAMES.golpe
		var row := img.get_height() - size * 3  # a forma do golpe, quando existe, é a última
		_reach[sprite] = img.get_region(Rect2i(0, row, size, size)).get_used_rect().end.x - size / 2.0
	return _reach[sprite]


## Cor do rastro: a da lâmina personalizada, a do elemento ou um branco de aço.
static func trail_color(w: Dictionary) -> Color:
	var blade := _piece(w.get("look", {}), "cor")
	if blade.has("color"):
		return Color(str(blade.color))
	return COLORS[w.element] if COLORS.has(w.element) and w.element != "" else Color("cfe0f2")


static func _piece(look: Dictionary, part: String) -> Dictionary:
	return DataRegistry.get_def("weapon_looks", look.get(part, "")) if look.get(part, "") != "" else {}


static func _compose(folder: String, sprite: String, base: Texture2D, look: Dictionary) -> Texture2D:
	var img: Image = base.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var blade := _piece(look, "cor")
	var handle := _piece(look, "cabo")
	var grip := _grip_colors(sprite) if handle.has("color") else {}
	# Só a parte desenhada de cada quadro: a folha do golpe é quase toda vazia.
	var parts := _used_parts(img, FRAMES[folder])
	var amounts := {}  # cor -> quantos pixels
	for part: Rect2i in parts:
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				var c := img.get_pixel(x, y)
				if c.a > 0.5:
					amounts[c] = amounts.get(c, 0) + 1
	var metal := 0
	var solid := 0
	for c: Color in amounts:
		solid += amounts[c]
		metal += amounts[c] if _is_metal(c) else 0
	# Armas quase sem metal, como a luva, são tingidas por inteiro.
	var whole := metal < solid * 0.15
	var dyed := {}
	for c: Color in amounts:
		if c.v < 0.2:
			continue
		if grip.has(c.to_rgba32()):
			dyed[c] = _dye(c, Color(handle.color))
		elif blade.has("color") and not _is_wood(c) and (whole or _is_metal(c)):
			dyed[c] = _dye(c, Color(blade.color))
	for part: Rect2i in parts:
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				var c := img.get_pixel(x, y)
				if dyed.has(c):
					img.set_pixel(x, y, dyed[c])
	if GRIP.has(folder):
		var diagonal: bool = folder == "mao" and ResourceLoader.exists(DIR % ["golpe", sprite])
		_decorate(img, FRAMES[folder], MELEE_ICON_GRIP if diagonal else GRIP[folder], _piece(look, "enfeite"))
	_glow(img, FRAMES[folder], parts, _piece(look, "efeito"))
	return ImageTexture.create_from_image(img)


## A área com desenho de cada quadro da folha.
static func _used_parts(img: Image, size: int) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for row in int(img.get_height() / float(size)):
		for i in int(img.get_width() / float(size)):
			var corner := Vector2i(i, row) * size
			var used := img.get_region(Rect2i(corner, Vector2i(size, size))).get_used_rect()
			if used.has_area():
				out.append(Rect2i(corner + used.position, used.size))
	return out


## Cores que só aparecem no cabo: na mão, ele é a ponta esquerda do desenho.
static func _grip_colors(sprite: String) -> Dictionary:
	var img: Image = (load(DIR % ["mao", sprite]) as Texture2D).get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	var limit := used.position.x + int(used.size.x * 0.35)
	var out := {}
	for side: int in 2:
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if side == 0 and x <= limit and c.a > 0.5 and c.v >= 0.2:
					out[c.to_rgba32()] = true
				elif side == 1 and x > limit + 2 and not _is_wood(c):
					out.erase(c.to_rgba32())
	return out


static func _is_metal(c: Color) -> bool:
	return c.a > 0.5 and c.v >= 0.2 and c.s < 0.36


static func _is_wood(c: Color) -> bool:
	return c.s >= 0.36 and c.h > 0.03 and c.h < 0.13 and c.v < 0.85


## Troca a cor e guarda o claro e escuro do desenho.
static func _dye(c: Color, to: Color) -> Color:
	return Color.from_hsv(to.h, to.s * clampf(1.7 - c.v, 0.6, 1.0), c.v * lerpf(1.0, to.v, 0.6), c.a)


## Enfeite no cabo, em todos os quadros.
static func _decorate(img: Image, size: int, grip: Vector2i, piece: Dictionary) -> void:
	if not piece.has("pixels"):
		return
	for row in int(img.get_height() / float(size)):
		for i in int(img.get_width() / float(size)):
			var frame := Rect2i(i * size, row * size, size, size)
			for spot: Array in piece.pixels:
				var at := frame.position + grip + Vector2i(int(spot[0]), int(spot[1]))
				if frame.has_point(at):
					img.set_pixelv(at, Color(str(spot[2])))


## Contorno colorido em volta da arma, sem vazar de um quadro para outro.
static func _glow(img: Image, size: int, parts: Array[Rect2i], piece: Dictionary) -> void:
	if not piece.has("glow"):
		return
	var before: Image = img.duplicate()
	for part in parts:
		var frame := Rect2i(part.position / size * size, Vector2i(size, size))
		var area := part.grow(1).intersection(frame)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				if (x + y) % int(piece.get("step", 1)) != 0 or before.get_pixel(x, y).a > 0.1:
					continue
				for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n := Vector2i(x, y) + side
					if frame.has_point(n) and before.get_pixelv(n).a > 0.5:
						img.set_pixel(x, y, Color(str(piece.glow[int((x + y) / 2.0) % piece.glow.size()])))
						break


## Invocação de uma arma: o próprio objeto, maior, com sombra e o tempo que falta.
static func draw_ally(on: CanvasItem, a: Dictionary, time: float) -> void:
	var fade := clampf(a.left / 0.5, 0.0, 1.0)
	var bob := sin(time * 5.0) * 1.5
	on.draw_set_transform(a.pos, 0.0, Vector2(1.0, 0.4))
	on.draw_circle(Vector2.ZERO, 9.0, Color(0.05, 0.03, 0.08, 0.4 * fade))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect(texture("mao", a.weapon), Rect2((a.pos + Vector2(-12, -24 + bob)).round(), Vector2(24, 24)), false, Color(1, 1, 1, fade))
	on.draw_arc(a.pos, 9.0, 0.0, TAU * clampf(a.left / 12.0, 0.0, 1.0), 20, Color(COLORS[""], 0.6 * fade), 1.0)


# --- Habilidades


static func skill_icon(id: String) -> Texture2D:
	return load("res://assets/weapons/habilidades/%s.png" % id)


## Cores de uma habilidade, pelos elementos dela.
static func palette(id: String) -> Array:
	var s := Fusion.skill(id)
	var kinds: Array = s.params.get("alternate_elements", s.elements)
	return [COLORS[""], Color("b98cff")] if kinds.is_empty() else [COLORS[kinds[0]], COLORS[kinds[-1]]]


static func _dot(on: CanvasItem, pos: Vector2, size: float, color: Color) -> void:
	on.draw_rect(Rect2((pos - Vector2.ONE * size / 2.0).round(), Vector2(size, size)), color)


## Chão da habilidade, por baixo dos personagens.
static func draw_floor(on: CanvasItem, z: Dictionary, time: float) -> void:
	var params: Dictionary = Fusion.skill(z.skill).params
	var radius := float(params.radius)
	var fade := clampf(z.left / 0.4, 0.0, 1.0)
	var colors := palette(z.skill)
	match z.skill:
		"magma":
			on.draw_circle(z.pos, radius, Color(Color("7a2a18"), 0.75 * fade))
			AttackInk.patch(on, z.pos, radius, fposmod(time * 0.75, 1.0), Color(colors[0], fade), "pedra")
			for i in 7:
				var at: Vector2 = z.pos + Vector2.from_angle(i * 2.4) * radius * (0.2 + 0.1 * i)
				_dot(on, at, 5.0 + 3.0 * sin(time * 4.0 + i), Color(colors[0], 0.9 * fade))
		"ruptura_dimensional":
			AttackInk.patch(on, z.pos, radius, fposmod(time * 0.65, 1.0), Color("b98cff", 0.7 * fade), "runa")
			on.draw_set_transform(z.pos, 0.5, Vector2(1.0, 0.28 + 0.05 * sin(time * 8.0)))
			on.draw_circle(Vector2.ZERO, radius, Color(Color("b98cff"), 0.8 * fade))
			on.draw_circle(Vector2.ZERO, radius * 0.85, Color(Color("120a1e"), fade))
			on.draw_set_transform(Vector2.ZERO)
		"eclipse", "eclipse_total":
			on.draw_circle(z.pos, radius, Color(Color("1a1030"), 0.45 * fade))
			for i in 12:
				var side := Vector2.from_angle(time + TAU * i / 12.0)
				AttackInk.crease(on, z.pos + side * radius, -side, minf(radius * 0.2, 6.0),
					Color(colors[i % 2], fade))
		"exercito_espectral":
			pass
		_:
			AttackInk.patch(on, z.pos, radius, fposmod(time * 1.1, 1.0), Color(colors[1], fade), "runa")


## Partículas e corpos da habilidade, por cima do mapa.
static func draw_zone(on: CanvasItem, z: Dictionary, time: float) -> void:
	var params: Dictionary = Fusion.skill(z.skill).params
	var radius := float(params.radius)
	var fade := clampf(z.left / 0.4, 0.0, 1.0)
	var colors := palette(z.skill)
	var pos: Vector2 = z.pos
	match z.skill:
		"tornado_flamejante":
			for i in 36:
				var up := i / 36.0
				var angle := time * 9.0 + i * 0.9
				_dot(on, pos + Vector2(cos(angle) * (6.0 + up * 22.0), sin(angle) * (3.0 + up * 6.0) - up * 46.0), 4.0, Color(colors[i % 2], fade))
		"nevasca", "eclipse", "eclipse_total":
			for i in 28:
				var far := radius * (0.25 + 0.75 * fposmod(i * 0.37, 1.0))
				var angle := time * (2.4 if z.skill == "nevasca" else 1.6) + i * 2.4
				_dot(on, pos + Vector2(cos(angle), sin(angle) * 0.7) * far + Vector2(0, -8), 3.0, Color(colors[i % 2], fade))
		"vapor_escaldante":
			for i in 12:
				var rise := fposmod(time * 0.5 + i / 12.0, 1.0)
				var at := pos + Vector2.from_angle(i * 2.4) * radius * 0.8 * sqrt(i / 12.0) - Vector2(0, rise * 16.0)
				on.draw_circle(at.round(), 9.0 + 3.0 * rise, Color(Color("e8eef4"), 0.45 * (1.0 - rise) * fade))
		"raizes_vivas", "floresta_corrompida", "cristalizacao", "prisao_glacial":
			var grown := clampf((float(params.duration) - z.left) / 0.3, 0.0, 1.0)
			var amount := int(params.get("amount", 9))
			for i in amount:
				var at := pos + Vector2.from_angle(i * 2.4 + 0.5) * radius * (0.35 + 0.6 * i / amount)
				var tall := (22.0 if params.has("amount") else 13.0) * grown
				var sway := sin(time * 4.0 + i) * (3.0 if z.skill in ["raizes_vivas", "floresta_corrompida"] else 0.0)
				on.draw_colored_polygon([at + Vector2(-4, 0), at + Vector2(4, 0), at + Vector2(sway, -maxf(tall, 1.0))], Color(colors[i % 2], fade))
				if z.skill == "floresta_corrompida":
					_dot(on, at + Vector2(sway, -tall), 7.0, Color(colors[1], fade))
		"magma":
			for i in 5:
				var rise := fposmod(time * 0.9 + i * 0.23, 1.0)
				_dot(on, pos + Vector2(sin(i * 5.0) * radius * 0.6, -rise * 18.0), 3.0, Color(colors[0], (1.0 - rise) * fade))
		"ruptura_dimensional":
			for i in 16:
				var inward := fposmod(time * 0.8 + i * 0.31, 1.0)
				_dot(on, pos + Vector2.from_angle(i * 2.4 + inward * 2.0) * radius * (1.0 - inward), 3.0, Color(colors[1], fade))
		"exercito_espectral":
			var owner: Dictionary = ModuleRegistry.get_module("combat").weapon(z.owner)
			if owner.is_empty():
				return
			for i in int(params.amount):
				var angle := time * 2.5 + TAU * i / int(params.amount)
				on.draw_set_transform((pos + Vector2(cos(angle) * 30.0, sin(angle) * 14.0 - 14.0)).round(), angle, Vector2.ONE)
				on.draw_texture(texture("mao", owner), Vector2(-8, -8), Color(0.7, 0.8, 1.6, 0.75 * fade))
			on.draw_set_transform(Vector2.ZERO)
