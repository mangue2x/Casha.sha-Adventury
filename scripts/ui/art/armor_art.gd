class_name ArmorArt
extends RefCounted
## Módulo 09 — veste a armadura nas folhas do personagem. Ela é pintada em cada
## quadro do corpo, então nunca sai do compasso dele. Nas folhas próprias, o
## encaixe de cada quadro vem de data/armor_fit.json.

const CELL := 16
const LYING := 5  # coluna de armaduras/*_acao.png com o corpo no chão
const ORDER := ["sapatos", "calca", "peitoral", "capacete", "luvas"]

static var _images := {}


## Camada inteira de uma peça, para a folha "base" ou "actions".
static func layer(set_id: String, slot: String, sheet: String) -> Image:
	var key := "%s_%s_%s" % [set_id, slot, sheet]
	if not _images.has(key):
		# Uma cópia: a imagem devolvida pode ser a do cache da textura.
		var img: Image = Armor.texture(set_id, slot, "_mov" if sheet == "base" else "_acao").get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_images[key] = img
	return _images[key]


## Veste uma folha própria já recortada. `columns`: a coluna da folha própria que está em cada coluna de `img`.
static func dress(img: Image, lineage: String, columns: Array, armor: Dictionary) -> void:
	if armor.is_empty():
		return
	var fit := DataRegistry.get_def("armor_fit", lineage)
	for i in columns.size():
		var column := int(columns[i])
		var pose: String = fit.poses.get(str(column), "")
		if pose == "sem":
			continue  # o corpo se desfaz neste quadro
		for row in 4:
			_dress_cell(img, Vector2i(i, row) * CELL, armor, row, column, pose, fit)


static func _dress_cell(img: Image, corner: Vector2i, armor: Dictionary, row: int, column: int, pose: String, fit: Dictionary) -> void:
	var body := img.get_region(Rect2i(corner, Vector2i(CELL, CELL)))
	var shift := Vector2i(int(fit.shifts[row][column][0]), int(fit.shifts[row][column][1]))
	for slot: String in ORDER:
		if not armor.has(slot):
			continue
		var part := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
		if pose == "deitado":
			part.blit_rect(layer(armor[slot], slot, "actions"), Rect2i(LYING * CELL, row * CELL, CELL, CELL), Vector2i.ZERO)
		else:
			# As pernas seguem o passo; o resto acompanha a cabeça e o tronco.
			var legs := slot in ["sapatos", "calca"]
			var at := Vector2i.ZERO if legs or pose == "virado" else shift
			if slot == "capacete":
				at.y += int(fit.head)
			part.blit_rect(layer(armor[slot], slot, "base"),
				Rect2i((column if legs and column < 6 else 0) * CELL, row * CELL, CELL, CELL), at)
			if pose == "virado":
				part.rotate_180()
		if slot == "capacete":
			_tuck(body, part, pose, row)
		body.blend_rect(part, Rect2i(0, 0, CELL, CELL), Vector2i.ZERO)
	img.blit_rect(body, Rect2i(0, 0, CELL, CELL), corner)


## Cabelo, chapéu e orelhas não vazam para fora do capacete. O rosto fica: de frente, ele está
## entre duas partes do capacete; de lado, na frente dele.
static func _tuck(body: Image, helmet: Image, pose: String, row: int) -> void:
	var used := helmet.get_used_rect()
	var lying := pose == "deitado"
	if lying and row > 1:
		return  # a queda só usa a linha de frente
	var ahead := 0 if row < 2 else (1 if (row == 2) != (pose == "virado") else -1)
	for line in CELL:
		var first := CELL
		var last := -1
		for i in CELL:
			if helmet.get_pixelv(Vector2i(line, i) if lying else Vector2i(i, line)).a > 0.0:
				first = mini(first, i)
				last = i
		# Do topo da cabeça até o fim do capacete.
		var inside := line < used.end.x if lying else (line >= used.position.y if pose == "virado" else line < used.end.y)
		if not inside:
			continue
		var from := used.position.y if lying else used.position.x
		var to := used.end.y if lying else used.end.x
		for i in range(from, to):
			var face := last >= 0 and (ahead > 0 and i > last or ahead < 0 and i < first)
			if (i < first or i > last) and not face:
				body.set_pixelv(Vector2i(line, i) if lying else Vector2i(i, line), Color.TRANSPARENT)
