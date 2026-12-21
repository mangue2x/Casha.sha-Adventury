class_name CharacterComposer
extends RefCounted
## Módulo 09 — monta as folhas do personagem a partir das camadas modulares e
## da aparência sorteada no ritual. As camadas usam as cores de BASE_HAIR e
## BASE_CLOTH; as outras cores saem trocando a paleta do manifesto.

const MANIFEST_PATH := "res://assets/characters/modular/manifest.json"
const BASE_HAIR := "castanho"
const BASE_CLOTH := "vermelho"

static var _manifest: Dictionary = {}


## Folha de 96x64 (parado e andar), para CharacterSpriteBuilder.build().
static func base_sheet(identity: Dictionary) -> ImageTexture:
	return _compose(identity, "base", Vector2i(96, 64))


## Folha de 160x64 (ações), para CharacterSpriteBuilder.build_actions().
static func action_sheet(identity: Dictionary) -> ImageTexture:
	return _compose(identity, "actions", Vector2i(160, 64))


static func _compose(identity: Dictionary, sheet: String, size: Vector2i) -> ImageTexture:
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
