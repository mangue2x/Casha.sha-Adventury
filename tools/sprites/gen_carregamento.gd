extends SceneTree
## Monta assets/logo/carregamento.png, a imagem parada que o Godot mostra até o
## primeiro quadro: o letreiro e o caranguejo onde scripts/ui/carregando.gd começa.
## Uso: godot --headless --path . -s res://tools/sprites/gen_carregamento.gd

const OUT := "res://assets/logo/carregamento.png"


func _init() -> void:
	var out := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	var crab := _read("res://assets/logo/titulo.png")
	crab.resize(326, 326, Image.INTERPOLATE_LANCZOS)
	out.blend_rect(crab, Rect2i(0, 0, 326, 326), Vector2i(640 - 163, 632 - 326))
	var logo := _read("res://assets/inicio/logo.png")
	logo.resize(664, 204, Image.INTERPOLATE_NEAREST)
	out.blend_rect(logo, Rect2i(0, 0, 664, 204), Vector2i(308, 54))
	out.save_png(OUT)
	quit()


func _read(path: String) -> Image:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	image.convert(Image.FORMAT_RGBA8)
	return image
