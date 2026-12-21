class_name CharacterComposer
extends RefCounted
## Módulo 09 — monta as folhas do personagem a partir das camadas modulares e
## da aparência sorteada no ritual. As camadas usam as cores de BASE_HAIR e
## BASE_CLOTH; as outras cores saem trocando a paleta do manifesto.

const MANIFEST_PATH := "res://assets/characters/modular/manifest.json"
const BASE_HAIR := "castanho"
const BASE_CLOTH := "vermelho"

static var _manifest: Dictionary = {}


## Folha própria de um personagem fixo: 13 colunas x 4 linhas de 16x16, em
## assets/characters/<linhagem>.png. Enquanto ela não existe, valem as camadas.
const OWN_DIR := "res://assets/characters/"
const OWN_SIZE := Vector2i(208, 64)
const OWN_DODGE := [9, 10]
## Coluna da folha própria usada em cada coluna das folhas do jogo.
const OWN_COLUMNS := {
	"base": [0, 1, 2, 3, 4, 5],
	"actions": [6, 7, 8, 11, 12, 12, 0, 1, 0, 1],
}


## Folha própria do personagem, ou null. Personagens de antes da v0.7 guardam a
## aparência sorteada e continuam com ela.
static func own_sheet(identity: Dictionary) -> Texture2D:
	var id := str(identity.get("lineage", ""))
	var path := OWN_DIR + id + ".png"
	if id == "" or identity.appearance != DataRegistry.get_def("lineages", id).get("appearance") \
			or not ResourceLoader.exists(path):
		return null
	var sheet: Texture2D = load(path)
	if Vector2i(sheet.get_size()) != OWN_SIZE:
		push_error("%s: tamanho %s, esperado %s" % [path, sheet.get_size(), OWN_SIZE])
		return null
	return sheet


## Rosto para telas e cartões: o retrato próprio ou o primeiro quadro da folha.
static func portrait(identity: Dictionary) -> Texture2D:
	var path := OWN_DIR + str(identity.get("lineage", "")) + "_retrato.png"
	if own_sheet(identity) != null and ResourceLoader.exists(path):
		return load(path)
	var frame := AtlasTexture.new()
	frame.atlas = base_sheet(identity)
	frame.region = Rect2(0, 0, 16, 16)
	return frame


## Recorta da folha própria as colunas pedidas, na ordem.
static func pick_columns(sheet: Texture2D, columns: Array) -> ImageTexture:
	var source := sheet.get_image()
	if source.is_compressed():
		source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var out := Image.create(columns.size() * 16, 64, false, Image.FORMAT_RGBA8)
	for i in columns.size():
		out.blit_rect(source, Rect2i(int(columns[i]) * 16, 0, 16, 64), Vector2i(i * 16, 0))
	return ImageTexture.create_from_image(out)


## Folha de 96x64 (parado e andar), para CharacterSpriteBuilder.build().
static func base_sheet(identity: Dictionary) -> ImageTexture:
	return _compose(identity, "base", Vector2i(96, 64))


## Folha de 160x64 (ações), para CharacterSpriteBuilder.build_actions().
static func action_sheet(identity: Dictionary) -> ImageTexture:
	return _compose(identity, "actions", Vector2i(160, 64))


static func _compose(identity: Dictionary, sheet: String, size: Vector2i) -> ImageTexture:
	var own := own_sheet(identity)
	if own != null:
		return pick_columns(own, OWN_COLUMNS[sheet])
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	var look: Dictionary = identity.appearance
	var options: Dictionary = _manifest.options
	var body: Dictionary = options.pele[look.skin] if identity.race == "humano" else options.corpo[identity.race]
	var hair: Dictionary = options.cabelo[look.hair]
	var outfit: Dictionary = options.roupa[look.outfit]
	var layers := [
		[body.corpo, {}],
		[outfit.roupa, _swap("cloth", BASE_CLOTH, look.cloth)],
		[body.rosto, {}],
		[hair.cabelo, _swap("hair", BASE_HAIR, look.hair_color)],
		[body.raca, {}],
		[body.gesto, {}],
	]
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for layer: Array in layers:
		if not (layer[0] as Dictionary).has(sheet):
			continue
		var img := (load("res://" + str(layer[0][sheet])) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_recolor(img, layer[1])
		out.blend_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)


static func _swap(group: String, from: String, to: String) -> Dictionary:
	var swap := {}
	if from != to:
		var a: Array = _manifest.palettes[group][from]
		var b: Array = _manifest.palettes[group][to]
		for i in a.size():
			swap[Color(str(a[i])).to_rgba32()] = Color(str(b[i]))
	return swap


static func _recolor(img: Image, swap: Dictionary) -> void:
	if swap.is_empty():
		return
	for y in img.get_height():
		for x in img.get_width():
			var key := img.get_pixel(x, y).to_rgba32()
			if swap.has(key):
				img.set_pixel(x, y, swap[key])
