class_name MapArt
extends RefCounted
## Módulo 09 — desenho do mapa: terreno com um pixel por célula, ícones de 7 x 7
## com contorno e a moldura. Tudo é feito em código e guardado em cache.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const OUTLINE := Color("1b1424")
const BACK := Color(0.07, 0.05, 0.11, 0.78)
const GOLD := Color("ffcb54")
const DANGER := Color("ff4d4d")
const ROOM_KNOWN := Color("4a4655")
const ROOM_VISITED := Color("b9b4c2")
const ROOM_CLEARED := Color("6f9c72")
const CORRIDOR := Color("6d6879")
const DOOR_CLOSED := Color("d43a3a")
## Parte do terreno -> arquivo em assets/tilesets/<região>/, de onde sai a cor,
## e quanto ela clareia para se destacar num mapa pequeno.
const LAND := {"grass": ["grama", 0.0], "shore": ["areia", 0.1], "path": ["terra", 0.08], "water": ["agua", 0.15],
	"plaza": ["pedra", 0.35], "tree": ["arvore", -0.45]}
const HOUSE := Color("d8603f")  # telhado igual em toda região, para achar as casas
const UNSEEN := 0.55  # quanto escurece o terreno que falta explorar

const ICONS := {
	"jogador": ["5cb3ff", ["0001000", "0001000", "0011100", "0011100", "0111110", "1110111", "1000001"]],
	"aliado": ["63e06b", ["0001000", "0001000", "0011100", "0011100", "0111110", "1110111", "1000001"]],
	"caido": ["ff5a6e", ["1100011", "1110111", "0111110", "0011100", "0111110", "1110111", "1100011"]],
	"morador": ["f4e7c9", ["0011100", "0011100", "0011100", "0001000", "0111110", "0111110", "0111110"]],
	"mendigo": ["a3e07a", ["0111110", "0100010", "0111110", "0001000", "1111111", "1011101", "0110110"]],
	"crianca": ["ff7fb0", ["0110000", "1111000", "0110010", "0111111", "0110010", "0101000", "1101100"]],
	"clt": ["3fc3ee", ["0011100", "0010100", "1111111", "1000001", "1111111", "1000001", "1111111"]],
	"taroba": ["b36bff", ["0011100", "0111110", "1101011", "1111111", "1111111", "1111111", "1010101"]],
	"peludinho": ["e0953a", ["1000001", "1100011", "1111111", "1011101", "1111111", "0110110", "0011100"]],
	"mariapolus": ["6fd0ff", ["0001000", "0001000", "0111110", "0001000", "0001000", "0001000", "0001000"]],
	"ratao": ["ff7860", ["1100011", "1100011", "0111110", "0101010", "0111110", "0011100", "0001000"]],
	"cativo": ["a3e07a", ["1111111", "1010101", "1011101", "1010101", "1011101", "1010101", "1111111"]],
	"comerciante": ["f0a63c", ["0011100", "0001000", "0011100", "0111110", "1111111", "1111111", "0111110"]],
	"bar": ["ff5a3c", ["1000001", "1101011", "0111110", "1111111", "0111110", "1010101", "1000001"]],
	"moto": ["ff8a2a", ["0011100", "0111110", "0110010", "1111110", "1101011", "1111111", "0100010"]],
	"ponto": ["f4e7c9", ["0111100", "0111110", "0111100", "0100000", "0100000", "0100000", "1110000"]],
	"portal": ["b98cff", ["0011100", "0110110", "1100011", "1101011", "1100011", "0110110", "0011100"]],
	"saida": ["f4e7c9", ["0001000", "0001100", "1111110", "1111111", "1111110", "0001100", "0001000"]],
	"masmorra": ["c9c4d4", ["1010101", "1111111", "0111110", "0110110", "0100010", "0100010", "1100011"]],
	"entrada": ["f4e7c9", ["0111110", "1100011", "1000001", "1000001", "1000001", "1000001", "1000001"]],
	"atalho": ["7fe3e0", ["0001000", "0011100", "0111110", "1111111", "0011100", "0011100", "0011100"]],
	"escada": ["7fe3e0", ["1100000", "1100000", "1111000", "1111000", "1111110", "1111110", "1111111"]],
	"bau": ["e0953a", ["0000000", "0111110", "1111111", "1110111", "1110111", "1111111", "1111111"]],
	"fonte": ["6fd0ff", ["0001000", "0011100", "0111110", "1111111", "1111111", "1111111", "0111110"]],
	"altar": ["ffe082", ["0010100", "0101010", "0011100", "0001000", "0011100", "0111110", "1111111"]],
	"elite": ["ff9a3c", ["1000001", "1100011", "0110110", "0011100", "0110110", "1101011", "1000001"]],
	"chefe": ["ff5a6e", ["0111110", "1111111", "1001001", "1111111", "0110110", "0111110", "0101010"]],
	"atual": ["ffcb54", ["0011100", "0011100", "0011100", "0011100", "0001000", "0000000", "0011100"]],
	"disponivel": ["7fd0ff", ["0111110", "1100011", "0000011", "0001110", "0001100", "0000000", "0001100"]],
	"objetivo": ["ffcb54", ["0001000", "0011100", "0111110", "1111111", "0111110", "0011100", "0001000"]],
	"entrega": ["63e06b", ["0111110", "1100011", "0000011", "0001110", "0001100", "0000000", "0001100"]],
	"secundaria": ["5cb3ff", ["0001000", "0011100", "0111110", "1111111", "0111110", "0011100", "0001000"]],
}
const NAMES := {
	"jogador": "Você", "aliado": "Aliado", "caido": "Aliado caído", "morador": "Morador",
	"mendigo": "Mendigo", "crianca": "Criança", "clt": "CLT", "taroba": "Taroba", "peludinho": "Cachorro Ouvido", "mariapolus": "Mariapolus", "ratao": "Ratão", "cativo": "Alguém preso", "comerciante": "Comerciante", "ponto": "Ponto de interesse", "bar": "Bora Bora", "moto": "José Delivery", "portal": "Portal", "saida": "Saída",
	"masmorra": "Masmorra", "entrada": "Entrada", "atalho": "Atalho", "escada": "Escada", "bau": "Baú",
	"fonte": "Descanso", "altar": "Altar", "elite": "Elite", "chefe": "Chefe", "atual": "Missão atual", "disponivel": "Tem missão",
	"objetivo": "Objetivo", "entrega": "Entregar missão", "secundaria": "Outra missão",
}

static var _cache := {}
static var _palettes := {}


static func icon(kind: String, facing := "up") -> ImageTexture:
	var key := "%s/%s" % [kind, facing]
	if not _cache.has(key):
		var image := _stamp(ICONS[kind][1], Color(ICONS[kind][0]))
		match facing:
			"right":
				image.rotate_90(CLOCKWISE)
			"left":
				image.rotate_90(COUNTERCLOCKWISE)
			"down":
				image.rotate_180()
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


## Quadradinho da legenda das salas.
static func swatch(fill: Color, border: Color) -> ImageTexture:
	var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	image.fill(border)
	image.fill_rect(Rect2i(1, 1, 7, 7), fill)
	return ImageTexture.create_from_image(image)


static func _stamp(rows: Array, color: Color) -> Image:
	var image := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	for pass_color: Color in [OUTLINE, color]:
		for y in 7:
			for x in 7:
				if rows[y][x] == "1":
					if pass_color == OUTLINE:
						image.fill_rect(Rect2i(x, y, 3, 3), OUTLINE)
					else:
						image.set_pixel(x + 1, y + 1, color)
	return image


## O mapa parado, com um pixel por célula. O que está oculto fica transparente.
static func terrain(map: VillageMap, explored: int) -> Image:
	var image := Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	if map is DungeonMap:
		_draw_rooms(image, map as DungeonMap, explored)
	else:
		_draw_land(image, map, explored)
	return image


## Cores do terreno de uma região: a média da arte que ela já usa no jogo.
static func palette(region: String) -> Dictionary:
	if not _palettes.has(region):
		var colors := {}
		for part: String in LAND:
			var color := _average(load("res://assets/tilesets/%s/%s.png" % [region, LAND[part][0]]))
			var shift: float = LAND[part][1]
			colors[part] = color.lightened(shift) if shift >= 0.0 else color.darkened(-shift)
		colors["house"] = HOUSE
		_palettes[region] = colors
	return _palettes[region]


## Média dos pixels visíveis, lendo um a cada três.
static func _average(texture: Texture2D) -> Color:
	var image := texture.get_image()
	var total := Vector3.ZERO
	var amount := 0
	for y in range(0, image.get_height(), 3):
		for x in range(0, image.get_width(), 3):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				total += Vector3(c.r, c.g, c.b)
				amount += 1
	total /= maxi(1, amount)
	return Color(total.x, total.y, total.z)


static func _draw_rooms(image: Image, map: DungeonMap, explored: int) -> void:
	var states: Array = range(map.rooms.size()).map(func(i: int) -> int: return MapDiscovery.room_state(map, explored, i))
	for a in map.rooms.size():
		for b: int in map.rooms[a].links:
			# Uma ligação só aparece depois que alguém esteve numa das pontas.
			if a < b and maxi(states[a], states[b]) >= MapDiscovery.VISITED and mini(states[a], states[b]) != MapDiscovery.HIDDEN:
				for part in DungeonMap.corridor(map.rooms[a], map.rooms[b]):
					image.fill_rect(part, CORRIDOR)
	for i in map.rooms.size():
		var room: Dictionary = map.rooms[i]
		if states[i] != MapDiscovery.HIDDEN:
			image.fill_rect(room.rect, [Color.TRANSPARENT, ROOM_KNOWN, ROOM_VISITED, ROOM_CLEARED][states[i]])
			for cell: Vector2i in room.holes:
				image.set_pixelv(cell, Color.TRANSPARENT)
		if room.closed:
			for cell: Vector2i in room.doors:
				image.set_pixelv(cell, DOOR_CLOSED)


static func _draw_land(image: Image, map: VillageMap, explored: int) -> void:
	var colors := palette(map.region_id)
	image.fill(colors.grass)
	for layer: Array in [[map.shore, "shore"], [map.paths, "path"], [map.water, "water"], [map.plaza, "plaza"]]:
		for cell: Vector2i in layer[0]:
			image.set_pixelv(cell, colors[layer[1]])
	for corner in map.trees:
		image.fill_rect(Rect2i(corner, Vector2i(2, 2)), colors.tree)
	for corner in map.houses:
		image.fill_rect(Rect2i(corner, Vector2i(3, 3)), colors.house)
	if map is IslandMap:
		for cell: Vector2i in (map as IslandMap).roofs:
			image.set_pixelv(cell, colors.house)
	if not map.bar.is_empty():
		image.fill_rect(BarSite.solid_of(map.bar.cell, map.bar.kind), colors.house)
	for id: String in map.places:
		if id == BarSite.PLACE:
			continue
		var place := DataRegistry.get_def("places", id)
		var solid := Rect2i(int(place.solid[0]), int(place.solid[1]), int(place.solid[2]), int(place.solid[3]))
		image.fill_rect(Rect2i(VillageMap.to_cell(place.cell) + solid.position, solid.size), colors.house)
	for y in map.size.y:
		for x in map.size.x:
			if not MapDiscovery.is_seen(map, explored, Vector2i(x, y)):
				image.set_pixel(x, y, image.get_pixel(x, y).darkened(UNSEEN))


## Contorno por dentro, em pixels inteiros.
static func outline(canvas: CanvasItem, rect: Rect2, color: Color, width := 1.0) -> void:
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, width)), color)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - width), Vector2(rect.size.x, width)), color)
	canvas.draw_rect(Rect2(rect.position, Vector2(width, rect.size.y)), color)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x - width, 0), Vector2(width, rect.size.y)), color)


## Moldura fina de ferro e bronze, com rebites nos cantos.
static func frame(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, BACK)
	outline(canvas, rect, OUTLINE)
	outline(canvas, rect.grow(-1), Color("9a6b35"))
	canvas.draw_rect(Rect2(rect.position + Vector2.ONE, Vector2(rect.size.x - 2, 1)), Color("d9a552"))
	for x: float in [0.0, rect.size.x - 4]:
		for y: float in [0.0, rect.size.y - 4]:
			canvas.draw_rect(Rect2(rect.position + Vector2(x, y), Vector2(4, 4)), OUTLINE)
			canvas.draw_rect(Rect2(rect.position + Vector2(x + 1, y + 1), Vector2(2, 2)), GOLD)


static func label(text: String, parent: Node, rect: Rect2, font_size := 8, color := Color("f4e7c9")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", OUTLINE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = rect.position
	l.size = rect.size
	parent.add_child(l)
	return l
