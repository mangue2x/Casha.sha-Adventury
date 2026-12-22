extends Node2D
## Maquete visual isolada. Nenhuma entidade interfere no estado de combate.
var layers: Array = []
var textures := {}
var frame := 0
var elapsed := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers = JSON.parse_string(FileAccess.get_file_as_string("res://tests/dominio_mendigo/sala.json"))
	for layer: Array in layers:
		var key: String = layer[0]
		if not textures.has(key):
			var path := "res://assets/dominios/mendigo/%s.png" % key
			if key == "heroi":
				path = "res://assets/characters/mendigo.png"
			textures[key] = load(path)
			if textures[key] == null:
				get_tree().quit(1)
				return
	get_viewport().size_changed.connect(_fit)
	_fit()
	if "--validar-arte" in OS.get_cmdline_user_args():
		for i in range(8):
			frame = i
			queue_redraw()
			await get_tree().process_frame
		print("Feijão com Farinha: %d texturas, 8 quadros" % textures.size())
		get_tree().quit(0)


func _fit() -> void:
	var size := get_viewport_rect().size
	var zoom := minf(size.x / 320.0, size.y / 192.0)
	scale = Vector2.ONE * (floorf(zoom) if zoom >= 1.0 else zoom)
	position = ((size - Vector2(320, 192) * scale) / 2).floor()


func _process(delta: float) -> void:
	elapsed += delta
	var next := floori(elapsed / 0.14) % 8
	if next != frame:
		frame = next
		queue_redraw()


func _draw() -> void:
	for layer: Array in layers:
		var tex: Texture2D = textures[layer[0]]
		var cell := Vector2i(int(layer[1][0]), int(layer[1][1]))
		var state: Array = layer[3][frame % layer[3].size()]
		var idx := int(state[0]) % int(layer[2])
		var cols := floori(float(tex.get_width()) / cell.x)
		var origin := Vector2i(idx % cols, floori(float(idx) / cols)) * cell
		draw_texture_rect_region(tex, Rect2(Vector2(state[1], state[2]), cell), Rect2(origin, cell))
