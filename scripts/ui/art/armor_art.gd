class_name ArmorArt
extends RefCounted
## Módulo 09 — veste a armadura nas folhas do personagem. Todos os bonecos têm o
## mesmo corpo, quadro a quadro, então a peça cai no lugar sem ajuste.

const CELL := 32  # pixels de verdade (ver Hd)
const ORDER := ["sapatos", "calca", "peitoral", "capacete", "luvas"]
const LYING := 12  # coluna da folha própria com o corpo no chão
## Coluna da folha própria: [folha da armadura, coluna dela, recuo da esquiva].
const POSES := {0: ["base", 0, 0], 1: ["base", 1, 0], 2: ["base", 2, 0], 3: ["base", 3, 0], 4: ["base", 4, 0], 5: ["base", 5, 0],
	6: ["actions", 0, 0], 7: ["actions", 1, 0], 8: ["actions", 2, 0], 9: ["base", 1, -1], 10: ["base", 1, 0],
	11: ["actions", 3, 0], 12: ["actions", 5, 0]}

static var _images := {}


## Camada inteira de uma peça, para a folha "base" ou "actions".
static func layer(set_id: String, slot: String, sheet: String) -> Image:
	var key := "%s_%s_%s" % [set_id, slot, sheet]
	if not _images.has(key):
		_images[key] = Hd.image(Armor.texture(set_id, slot, "_mov" if sheet == "base" else "_acao"))
	return _images[key]


## Veste uma folha própria já recortada. `columns`: a coluna da folha própria que está em cada coluna de `img`.
static func dress(img: Image, columns: Array, armor: Dictionary) -> void:
	if armor.is_empty():
		return
	for i in columns.size():
		for row in 4:
			_dress_cell(img, Vector2i(i, row) * CELL, armor, row, int(columns[i]))


static func _dress_cell(img: Image, corner: Vector2i, armor: Dictionary, row: int, column: int) -> void:
	var body := img.get_region(Rect2i(corner, Vector2i(CELL, CELL)))
	var pose: Array = POSES[column]
	var shift := Vector2i(int(pose[2]) * (-1 if row == 3 else 1), 0)
	for slot: String in ORDER:
		if not armor.has(slot):
			continue
		var part := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
		part.blit_rect(layer(armor[slot], slot, pose[0]), Rect2i(int(pose[1]) * CELL, row * CELL, CELL, CELL), shift)
		if slot == "capacete":
			_tuck(body, part, column == LYING, row)
		body.blend_rect(part, Rect2i(0, 0, CELL, CELL), Vector2i.ZERO)
	img.blit_rect(body, Rect2i(0, 0, CELL, CELL), corner)


## Cabelo, chapéu e orelhas não vazam para fora do capacete. O rosto fica: de frente, ele está
## entre duas partes do capacete; de lado, na frente dele. No chão, a cabeça aponta
## para a esquerda, e para a direita na linha que olha para a esquerda.
static func _tuck(body: Image, helmet: Image, lying: bool, row: int) -> void:
	if lying and row == 3:  # espelha, resolve como a linha da direita e desespelha
		body.flip_x()
		var turned := helmet.duplicate() as Image
		turned.flip_x()
		_tuck(body, turned, true, 2)
		body.flip_x()
		return
	var used := helmet.get_used_rect()
	var ahead := 0 if row < 2 else (1 if (row == 2) != lying else -1)
	for line in CELL:
		var first := CELL
		var last := -1
		for i in CELL:
			if helmet.get_pixelv(Vector2i(line, i) if lying else Vector2i(i, line)).a > 0.0:
				first = mini(first, i)
				last = i
		# Do topo da cabeça até o fim do capacete.
		if line >= (used.end.x if lying else used.end.y):
			continue
		for i in CELL:
			var face := last >= 0 and (ahead > 0 and i > last or ahead < 0 and i < first)
			if (i < first or i > last) and not face:
				body.set_pixelv(Vector2i(line, i) if lying else Vector2i(i, line), Color.TRANSPARENT)
