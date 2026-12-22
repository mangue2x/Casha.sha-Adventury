class_name Glow
extends RefCounted
## Módulo 09 — brilho suave em volta de lanternas, tochas e portais. É só uma
## textura somada por cima, leve em qualquer aparelho. Desliga em
## Configurações, Gráficos, Iluminação.

const GROUP := "brilho"

static var _texture: Texture2D
static var _material: CanvasItemMaterial


static func add(owner: Node2D, at: Vector2, tint := Color("ffb45a"), width := 72.0) -> void:
	if _texture == null:
		_texture = _draw()
		_material = CanvasItemMaterial.new()
		_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var s := Sprite2D.new()
	s.texture = _texture
	s.material = _material
	s.position = at
	s.scale = Vector2.ONE * width / _texture.get_width()
	s.modulate = Color(tint, 0.22)
	s.visible = Settings.value("lights")
	s.add_to_group(GROUP)
	owner.add_child(s)


## Quatro degraus de luz, para combinar com o pixel art.
static func _draw() -> Texture2D:
	var side := 36
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * (side - 1) / 2.0
	for y in side:
		for x in side:
			var near := 1.0 - Vector2(x, y).distance_to(middle) / (side / 2.0)
			image.set_pixel(x, y, Color(1, 1, 1, ceilf(clampf(near, 0.0, 1.0) * 4.0) / 4.0))
	return ImageTexture.create_from_image(image)
