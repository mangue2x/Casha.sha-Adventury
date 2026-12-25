extends RefCounted
## Montagem das roupas do Ateliê, do pacote Atelie_Cashasha. O catálogo e as
## camadas já lidas ficam guardados: a grade monta dezenas de prévias de uma vez.
## Quem usa é scripts/character/casual.gd, que confere o perfil antes.

const ORDEM = ["Pele", "Pernas", "Calçados", "Camisa", "Cabelo", "Barba", "Óculos", "Chapéu", "Acessório"]

static var _pecas := {}  # id -> peça do catálogo
static var _camadas := {}  # caminho -> imagem


## id -> peça, na ordem do catálogo.
static func pecas() -> Dictionary:
	if _pecas.is_empty():
		for z: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://vestuario/catalogo.json")):
			_pecas[z.id] = z
	return _pecas


## Folha de 96x64 (movimento) ou 160x64 (ações) no mundo, com o dobro dos pixels. Nulo indica perfil inválido.
static func montar(perfil: Dictionary, acao := false) -> ImageTexture:
	var tam := Vector2i(320 if acao else 192, 128)
	var img := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	for cat: String in ORDEM:
		var id: Variant = perfil.get("camadas", {}).get(cat, "")
		if not id is String or pecas().get(id, {}).get("cat", "") != cat:
			return null
		var parte := _camada("res://vestuario/%s_%s.png" % [id, "acao" if acao else "mov"])
		if parte == null or parte.get_size() != tam:
			return null
		img.blend_rect(parte, Rect2i(Vector2i.ZERO, tam), Vector2i.ZERO)
	return Hd.half(img)


static func _camada(caminho: String) -> Image:
	if not _camadas.has(caminho):
		var tex := load(caminho) as Texture2D
		if tex == null:
			return null
		_camadas[caminho] = Hd.image(tex)
	return _camadas[caminho]
