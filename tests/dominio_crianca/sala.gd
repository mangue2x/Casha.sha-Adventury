extends Node2D
## Amostra de três saltos, repetida a cada seis segundos. Sem colisões.
var layout: Array
var textures := {}
var elapsed := 0.0
var frame := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://tests/dominio_crianca/sala.json"))
	for rows: Array in [layout[0]] + layout[1]:
		for row: Array in rows:
			var key: String = row[0]
			if not textures.has(key):
				var path := "res://assets/dominios/crianca/%s.png" % key
				if key == "heroi":
					path = "res://assets/characters/crianca.png"
				textures[key] = load(path)
				if textures[key] == null:
					get_tree().quit(1)
					return
			var tex: Texture2D = textures[key]
			if tex.get_width() * tex.get_height() < (row[1] + 1) * row[4] * row[5]:
				push_error("Quadro inválido em " + key)
				get_tree().quit(1)
				return
	get_viewport().size_changed.connect(_fit)
	_fit()
	if "--validar-arte" in OS.get_cmdline_user_args():
		print("Criança: %d texturas, %d quadros" % [textures.size(), layout[1].size()])
		get_tree().quit(0)


func _fit() -> void:
	var size := get_viewport_rect().size
	var zoom := minf(size.x / 320.0, size.y / 192.0)
	scale = Vector2.ONE * (floorf(zoom) if zoom >= 1.0 else zoom)
	position = ((size - Vector2(320, 192) * scale) / 2).floor()


func _process(delta: float) -> void:
	elapsed += delta
	var next: int = floori(elapsed * 8) % layout[1].size()
	if next != frame:
		frame = next
		queue_redraw()


func _draw() -> void:
	for row: Array in layout[0] + layout[1][frame]:
		var tex: Texture2D = textures[row[0]]
		var cell := Vector2i(int(row[4]), int(row[5]))
		var idx := int(row[1])
		var cols := floori(float(tex.get_width()) / cell.x)
		var origin := Vector2i(idx % cols, floori(float(idx) / cols)) * cell
		draw_texture_rect_region(tex, Rect2(Vector2(row[2], row[3]), cell), Rect2(origin, cell))
