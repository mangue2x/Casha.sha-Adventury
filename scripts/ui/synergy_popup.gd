class_name SynergyPopup
extends Control
## Módulo 09 — aviso de sinergia: os dois elixires se juntam, e o nome e o
## efeito aparecem ao lado. Não pausa nem segura toque; some sozinho.

const SIZE := Vector2(310, 58)
const TEXT_X := 72.0
const TIME := 4.0
const JOIN := 0.55     # até os frascos se encontrarem
const LEAVE := 0.4
const INK := Color("1b1424")

var _left := TIME
var _flasks: Array[Control] = []
var _texts: Array[Label] = []


static func create(id: String, fresh: bool) -> SynergyPopup:
	var popup := SynergyPopup.new()
	var d := DataRegistry.get_def("synergies", id)
	popup.size = SIZE
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for perk: String in d.perks:
		var art := ElixirArt.create(hash(perk), 1)
		art.size = Vector2(ElixirArt.SIZE)
		popup.add_child(art)
		popup._flasks.append(art)
	popup._line("Nova sinergia!" if fresh else "Sinergia!", 4, 8, Color("ff8a3c") if fresh else Color("9ce6d1"))
	popup._line(d.name, 15, 16 if str(d.name).length() * 12 <= SIZE.x - TEXT_X - 8 else 8, Color("ffcb54"))
	popup._line(d.gain, 34, 8, Color("f4e7c9"))
	popup._pose()
	return popup


func _line(content: String, y: float, font_size: int, tint: Color) -> void:
	var l := PerksPage.text(content, self, font_size, tint)
	l.position = Vector2(TEXT_X, y)
	l.size = Vector2(SIZE.x - TEXT_X - 8, 20)
	_texts.append(l)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_pose()


func _pose() -> void:
	var gone := TIME - _left
	var near := clampf(gone / JOIN, 0.0, 1.0)
	near *= near
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_flasks[i].position = Vector2(TEXT_X / 2.0 - 16.0 + side * lerpf(34.0, 12.0, near), 8).round()
	for l in _texts:
		l.modulate.a = clampf((gone - JOIN) / 0.2, 0.0, 1.0)
	modulate.a = clampf(_left / LEAVE, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var gone := TIME - _left
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(INK, 0.88))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("ffcb54"), false, 2.0)
	var glow := gone - JOIN
	if glow < 0.0:
		return
	var center := Vector2(TEXT_X / 2.0, 28)
	if glow < 0.35 and Settings.value("flashes"):
		draw_circle(center, 12.0 + glow * 40.0, Color(1.0, 0.95, 0.75, 0.8 * (1.0 - glow / 0.35)))
	for i in 8:  # raios que giram devagar atrás dos frascos
		var way := Vector2.from_angle(i * TAU / 8.0 + gone * 0.6)
		draw_line((center + way * 22.0).round(), (center + way * (26.0 + 3.0 * sin(gone * 5.0 + i))).round(), Color("ffcb54"), 2.0)
