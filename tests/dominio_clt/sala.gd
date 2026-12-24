extends Node2D
## Maquete visual. Os quadros vêm do mesmo roteiro usado pelos GIFs.
const LAYOUT := "res://tests/dominio_clt/sala.json"
const CANVAS := Vector2(420, 200)
const ROOMS := [Rect2(5, 48, 176, 144), Rect2(191, 16, 224, 176)]

var layout: Dictionary
var textures: Dictionary
var frame := 0
var elapsed_ms := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layout = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	for key: String in layout.textures:
		var path: String = layout.textures[key][0]
		var texture := load("res://" + path) as Texture2D
		if texture == null:
			push_error("Textura ausente na maquete do CLT: " + path)
			get_tree().quit(1)
			return
		textures[key] = texture

	get_viewport().size_changed.connect(_fit)
	_fit()
	if "--validar-arte" in OS.get_cmdline_user_args():
		set_process(false)
		for index in layout.frames.size():
			frame = index
			queue_redraw()
			await get_tree().process_frame
		print("CLT: %d texturas, %d quadros, salas 11x9 e 14x11." % [
			textures.size(), layout.frames.size()
		])
		get_tree().quit()


func _fit() -> void:
	var view := get_viewport_rect().size
	var zoom := minf(view.x / CANVAS.x, view.y / CANVAS.y)
	scale = Vector2.ONE * (floorf(zoom) if zoom >= 1.0 else zoom)
	position = ((view - CANVAS * scale) * 0.5).floor()


func _process(delta: float) -> void:
	elapsed_ms += delta * 1000.0
	var duration: float = layout.times[frame >> 3]
	while elapsed_ms >= duration:
		elapsed_ms -= duration
		frame = (frame + 1) % layout.frames.size()
		duration = layout.times[frame >> 3]
		queue_redraw()


func _draw() -> void:
	if textures.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, CANVAS), Color("#1b1424"))
	var canvas_frame: Array = layout.frames[frame]
	for room_index in ROOMS.size():
		var room: Rect2 = ROOMS[room_index]
		draw_rect(room, Color("#483342"))
		for item: Array in canvas_frame[room_index]:
			var key: String = item[0]
			var atlas: Texture2D = textures[key]
			var cell := Vector2(layout.textures[key][1], layout.textures[key][2])
			var cols := floori(atlas.get_width() / cell.x)
			var index := int(item[1])
			var origin := Vector2(index % cols, floori(float(index) / cols)) * cell
			var target := Rect2(room.position + Vector2(item[2], item[3]), cell)
			var visible := target.intersection(room)
			if visible.has_area():
				var source := Rect2(origin + visible.position - target.position, visible.size)
				var tint := Color(1.0, 1.0, 1.0, float(item[4]) / 255.0)
				draw_texture_rect_region(atlas, visible, source, tint)
