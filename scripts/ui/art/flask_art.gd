class_name FlaskArt
extends RefCounted
## Módulo 09 — ícone de poção: vidro no formato escolhido e líquido tingido.

static var _cache: Dictionary = {}


static func icon(flask: String, color: Color) -> Texture2D:
	var key := flask + color.to_html(false)
	if not _cache.has(key):
		var out := _layer(flask, "liquido")
		for y in out.get_height():
			for x in out.get_width():
				out.set_pixel(x, y, out.get_pixel(x, y) * color)
		var glass := _layer(flask, "vidro")
		out.blend_rect(glass, Rect2i(Vector2i.ZERO, glass.get_size()), Vector2i.ZERO)
		_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]


static func _layer(flask: String, layer: String) -> Image:
	var img := (load("res://assets/potions/frascos/%s_%s.png" % [flask, layer]) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
