class_name Hd
extends RefCounted
## Módulo 09 — desenhos com o dobro dos pixels no mesmo espaço da tela. Um boneco
## de 32x32 pixels ocupa 16x16 no mundo: recortes, posições e colisões continuam na
## medida de sempre, e só o detalhe aumenta. As folhas saem de
## tools/sprites/modelo02/gerar.py.
##
## Cuidado: get_image() de uma textura destas devolve os pixels de verdade (o
## dobro), e AtlasTexture.get_image() recorta no lugar errado. Use image() e cell().

const SCALE := 2
## Criaturas do tamanho dos jogadores. Os chefes das masmorras têm o dobro.
const PEOPLE := ["mendigo", "golem_pedra", "seu_neblino", "dona_trancuda", "gorilson", "seu_bugio"]

static var _sheets := {}  # caminho -> textura
static var _frames := {}  # caminho -> SpriteFrames


## A folha de um caminho, na medida do mundo.
static func sheet(path: String) -> ImageTexture:
	if not _sheets.has(path):
		_sheets[path] = half(image(load(path)))
	return _sheets[path]


## Desenho de uma criatura. Quem está em PEOPLE tem o tamanho dos jogadores.
static func creature(path: String) -> Texture2D:
	return sheet(path) if path.get_file().get_basename() in PEOPLE else load(path)


## Os quadros de um humanoide, na medida do mundo. O arquivo fica como está.
static func frames(path: String) -> SpriteFrames:
	if not _frames.has(path):
		var all: SpriteFrames = load(path)
		var out := SpriteFrames.new()
		for clip in all.get_animation_names():
			if not out.has_animation(clip):
				out.add_animation(clip)
			for i in all.get_frame_count(clip):
				var old: AtlasTexture = all.get_frame_texture(clip, i)
				var piece := AtlasTexture.new()
				piece.atlas = sheet(old.atlas.resource_path)
				piece.region = Rect2(old.region.position / SCALE, old.region.size / SCALE)
				out.add_frame(clip, piece)
		_frames[path] = out
	return _frames[path]


## Uma textura que ocupa metade do tamanho da imagem.
static func half(img: Image) -> ImageTexture:
	var texture := ImageTexture.create_from_image(img)
	texture.set_size_override(img.get_size() / SCALE)
	return texture


## Cópia dos pixels de verdade, pronta para mexer.
static func image(texture: Texture2D) -> Image:
	# Uma cópia: a imagem devolvida pode ser a do cache da textura.
	var img: Image = texture.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Pixels de verdade de um quadro recortado.
static func cell(atlas: AtlasTexture) -> Image:
	var img := image(atlas.atlas)
	var times := img.get_width() / atlas.atlas.get_width()
	return img.get_region(Rect2i(Rect2(atlas.region.position * times, atlas.region.size * times)))
