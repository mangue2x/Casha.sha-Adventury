extends Node2D
## Plays the same frame cues used by the exported GIFs.

const STORY_PATH := "res://tests/dominio_taroba/roteiro.json"
const FRAME_TIME := 0.09
const CELL := 16

@export_enum("sala", "guardiao") var mostra: String = "sala"

var atlas: Dictionary = {}
var rooms: Array = []
var elapsed := 0.0
var tick := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
	rooms = data["shows"][mostra]
	for name: String in data["textures"]:
		var spec: Array = data["textures"][name]
		var tex := load("res://" + String(spec[0])) as Texture2D
		assert(tex != null, spec[0])
		atlas[name] = [tex, Vector2i(int(spec[1]), int(spec[2])), int(spec[3])]
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	var next := floori(elapsed / FRAME_TIME)
	if next != tick:
		tick = next
		queue_redraw()


func _draw() -> void:
	var origin := Vector2i(16, 32)
	for room: Array in rooms:
		var w := int(room[0])
		var h := int(room[1])
		var sequence: Array = room[2]
		var frame: Array = sequence[tick % sequence.size()]
		var font := ThemeDB.fallback_font
		var title := "INFERNO BAIANO  /  %d × %d" % [w, h]
		if mostra == "guardiao":
			title = "GUARDIÃO DAS RACHADURAS"
		draw_string(font, Vector2(origin.x, origin.y - 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f4baff"))
		_draw_tiles(w, h, tick % sequence.size(), origin)
		for item: Array in frame[0]:
			_sprite(item[0], int(item[1]), origin + Vector2i(int(item[2]), int(item[3])))
		var speech := String(frame[1])
		if not speech.is_empty():
			var caption_y := origin.y + h * CELL - 20
			draw_rect(Rect2(Vector2(origin.x + 4, caption_y), Vector2(w * CELL - 8, 13)), Color("#0d0a14"))
			draw_string(font, Vector2(origin.x + 7, caption_y + 9), speech,
				HORIZONTAL_ALIGNMENT_LEFT, w * CELL - 14, 8, Color("#ffdb75"))
		origin.x += w * CELL + 16


func _draw_tiles(w: int, h: int, frame: int, origin: Vector2i) -> void:
	for y in range(h):
		for x in range(w):
			var tile := "piso"
			var index := 0
			if y == 0:
				tile = "parede_topo_2" if x % 3 == 2 else "parede_topo"
			elif y == 1 and x % 3 == 1:
				tile = "parede_olhos"
				index = (frame + x % 3) % 8
			elif y == 1 or y == h - 1 or x == 0 or x == w - 1:
				tile = "parede_frente_2" if (x + y) % 2 else "parede_frente"
			else:
				index = (x * 17 + y * 29 + x * y * 3) % 56
			_sprite(tile, index, origin + Vector2i(x, y) * CELL + Vector2i(8, 8))


func _sprite(name: String, index: int, center: Vector2i) -> void:
	var data: Array = atlas[name]
	var size_px: Vector2i = data[1]
	var columns: int = data[2]
	@warning_ignore("integer_division")
	var source := Vector2i((index % columns) * size_px.x, (index / columns) * size_px.y)
	var dest := center - size_px / 2
	draw_texture_rect_region(data[0], Rect2(Vector2(dest), Vector2(size_px)),
		Rect2(Vector2(source), Vector2(size_px)))
