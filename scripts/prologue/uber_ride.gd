class_name UberRide
extends Control
## Módulo 09 — o close no banco de trás do Uber: a rua da noite passa atrás da
## cabine, e as falas avançam sob comando. A rua freia na última.

signal finished

const STREET := preload("res://assets/abertura/rua_noturna_loop.png")
const CABIN := preload("res://assets/abertura/uber_cabine.png")
const SEATS := {"nicolas_sousa": 98, "player": 160, "romulo": 222}  # meio de cada banco
const SMOOTH := 2       # vezes que o boneco dobra: 16 para 64, na mesma escala da cabine
const HEAD_TOP := 57    # topo do boneco no desenho; as pernas somem atrás das falas
const BELT := Color("1d1a28")
const BELT_EDGE := Color("55586c")
const SPEED := 50.0   # pixels do desenho por segundo
const BRAKE := 38.0
const ZOOM := 2.0

var talk: StoryTalk
var speed := SPEED

var _shift := 0.0
var _time := 0.0
var _braking := false
var _bodies := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(GameSession.local_player_id)
	_bodies["player"] = _sat(CharacterComposer.base_sheet(sheet.identity), 1)
	for id: String in ["nicolas_sousa", "romulo"]:
		_bodies[id] = _sat(FriendBody.sheet(id), -1 if id == "romulo" else 1)
	var lines: Array = PrologueModule.def("uber").lines
	var pages := lines.map(func(l: Dictionary) -> Dictionary:
		if DataRegistry.has_def("friends", l.who):
			return StoryTalk.said(l.who, l.text)
		return {"name": l.name, "text": l.text})
	talk = StoryTalk.create(pages, ["Descer do carro"], true)
	talk.turned.connect(func(page: int) -> void: _braking = page >= lines.size() - 1)
	talk.closed.connect(func() -> void: finished.emit())
	add_child(talk)
	talk.color.a = 0.0


## O primeiro quadro, de frente, dobrado sem borrar e com o cinto por cima.
## `side` é o ombro de onde o cinto desce: 1, o da esquerda da tela.
static func _sat(sheet: Texture2D, side: int) -> Texture2D:
	var art := sheet.get_image()
	if art.is_compressed():
		art.decompress()
	art.convert(Image.FORMAT_RGBA8)
	art = art.get_region(Rect2i(0, 0, 16, 16))
	for i in SMOOTH:
		art = doubled(art)
	for y in range(40, 60):  # do ombro à cintura
		var middle := 32 + side * (y - 50)
		for x in range(middle - 3, middle + 3):
			if art.get_pixel(x, y).a > 0.5:
				art.set_pixel(x, y, BELT_EDGE if x == middle - 3 else BELT)
	return ImageTexture.create_from_image(art)


## O dobro do tamanho com as diagonais arredondadas (Scale2x), sem cor nova.
static func doubled(art: Image) -> Image:
	var extent := art.get_size()
	var out := Image.create(extent.x * 2, extent.y * 2, false, Image.FORMAT_RGBA8)
	var at := func(x: int, y: int) -> Color:
		return art.get_pixel(clampi(x, 0, extent.x - 1), clampi(y, 0, extent.y - 1))
	for y in extent.y:
		for x in extent.x:
			var here: Color = at.call(x, y)
			var up: Color = at.call(x, y - 1)
			var down: Color = at.call(x, y + 1)
			var left: Color = at.call(x - 1, y)
			var right: Color = at.call(x + 1, y)
			var corner := up != down and left != right
			out.set_pixel(x * 2, y * 2, left if corner and left == up else here)
			out.set_pixel(x * 2 + 1, y * 2, right if corner and right == up else here)
			out.set_pixel(x * 2, y * 2 + 1, left if corner and left == down else here)
			out.set_pixel(x * 2 + 1, y * 2 + 1, right if corner and right == down else here)
	return out


func _process(delta: float) -> void:
	_time += delta
	if _braking:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	_shift = fposmod(_shift + speed * delta, STREET.get_width())
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("191524"))
	var left := floorf((size.x - 640.0) / 2.0)
	var bump := 1.0 if speed > 8.0 and int(_time * 5.0) % 4 == 0 else 0.0
	var wide := STREET.get_width() * ZOOM
	var x := -floorf(_shift * ZOOM)
	while x < size.x:
		draw_texture_rect(STREET, Rect2(x, 20, wide, STREET.get_height() * ZOOM), false)
		x += wide
	if left > 0.0:  # telas largas: a lataria continua dos lados
		draw_rect(Rect2(0, 0, left + 14.0, 256), Color("191524"))
		draw_rect(Rect2(size.x - left - 14.0, 0, left + 14.0, 256), Color("191524"))
	draw_texture_rect(CABIN, Rect2(left, bump, 640, 256), false)
	for id: String in SEATS:
		var art: Texture2D = _bodies[id]
		var extent := art.get_size() * ZOOM
		var at := Vector2(left + float(SEATS[id]) * ZOOM - extent.x / 2.0, HEAD_TOP * ZOOM + bump)
		draw_texture_rect(art, Rect2(at + Vector2(6, 6), extent), false, Color(0.03, 0.02, 0.07, 0.45))  # sombra no banco
		draw_texture_rect(art, Rect2(at, extent), false)
	# A luz de cada poste varre a cabine enquanto o carro anda.
	var pass_by := fposmod(_shift * ZOOM, 320.0) / 320.0
	var lamp := left + 60.0 + 500.0 * (1.0 - pass_by)
	draw_colored_polygon(PackedVector2Array([Vector2(lamp, 0), Vector2(lamp + 70, 0), Vector2(lamp + 10, 256), Vector2(lamp - 60, 256)]),
		Color(1.0, 0.78, 0.42, 0.07))
