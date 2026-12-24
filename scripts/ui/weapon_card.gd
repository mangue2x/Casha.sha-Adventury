class_name WeaponCard
extends Control
## Módulo 09 — cartão pequeno da arma no chão, em duas linhas: a tecla e o nome em
## cima; embaixo, os números com uma seta de melhor ou pior que a arma na mão e o
## desenho da que fica no chão. Não segura toques.

const PAD := Vector2(6, 4)
const ROW := 15.0
const GAP := 9.0
const ICON := 16.0
const ARROW := 7.0
const BETTER := Color("8fd66a")
const WORSE := Color("ff6b5a")

var title := ""
var key := ""
var numbers: Array = []  # [texto, 1 melhor | 0 igual | -1 pior]
var out_name := ""       # a que fica no chão; "" quando cabe mais uma

var _tint := MenuKit.CREAM
var _icon: Texture2D
var _out: Texture2D
var _title_size := MenuKit.MEDIUM


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## `w` é a arma no chão e `out` a que sai da mão, ou {}. `room` é a largura livre.
func offer(w: Dictionary, stats: Array, out: Dictionary, use_key: String, room: float) -> void:
	title = w.name
	key = use_key
	numbers = stats
	out_name = out.get("name", "")
	_tint = CombatView.RARITY_COLORS.get(w.rarity, MenuKit.CREAM)
	_icon = WeaponArt.texture("mao", w)
	_out = null if out.is_empty() else WeaponArt.texture("mao", out)
	var spare := room - PAD.x * 2.0 - ICON - 4.0 - _key_width()
	_title_size = MenuKit.MEDIUM if _wide(title, MenuKit.MEDIUM) <= spare else MenuKit.SMALL
	var below := 0.0
	for n: Array in numbers:
		below += _wide(n[0]) + (ARROW + 4.0 if n[1] != 0 else 0.0) + GAP
	below += _wide("larga") + 3.0 + ICON if _out != null else -GAP
	size = Vector2(ceilf(PAD.x * 2.0 + ICON + 4.0 + maxf(_key_width() + _wide(title, _title_size), below)), PAD.y * 2.0 + ROW * 2.0)
	queue_redraw()


func _draw() -> void:
	draw_style_box(SpeechBox.note, Rect2(Vector2.ZERO, size))
	_picture(_icon, Vector2(PAD.x, (size.y - ICON) / 2.0))
	var x := PAD.x + ICON + 4.0
	if key != "":
		var wide := _wide(key)
		draw_rect(Rect2(x, PAD.y, wide + 4.0, ROW - 1.0), MenuKit.GOLD)
		draw_string(MenuKit.FONT, Vector2(x + 2.0, _base(0)), key, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuKit.MEDIUM, Color("1b1424"))
	_write(title, x + _key_width(), 0, _tint, _title_size)
	for n: Array in numbers:
		_write(n[0], x, 1, SpeechBox.INK)
		x += _wide(n[0])
		if n[1] != 0:
			_arrow(Vector2(x + 4.0, PAD.y + ROW + 4.0), n[1] > 0)
			x += ARROW + 4.0
		x += GAP
	if _out != null:
		_write("larga", x, 1, MenuKit.SOFT)
		_picture(_out, Vector2(x + _wide("larga") + 3.0, PAD.y + ROW))


func _arrow(at: Vector2, up: bool) -> void:
	var color := BETTER if up else WORSE
	for i in 4:  # em degraus, no mesmo pixel do resto
		var row := i if up else 3 - i
		draw_rect(Rect2(at + Vector2(3 - i, row * 2), Vector2(1 + i * 2, 2)), color)


func _picture(art: Texture2D, at: Vector2) -> void:
	var frame := Rect2(0, 0, WeaponArt.FRAMES.mao, WeaponArt.FRAMES.mao)
	draw_texture_rect_region(art, Rect2(at, Vector2(ICON, ICON)), frame)


func _write(text: String, x: float, row: int, color: Color, font_size := MenuKit.MEDIUM) -> void:
	for pass_of: Array in [[Vector2.ONE, Color("1c1317")], [Vector2.ZERO, color]]:
		draw_string(MenuKit.FONT, Vector2(x, _base(row)) + pass_of[0], text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, pass_of[1])


func _base(row: int) -> float:
	return PAD.y + ROW * row + roundf(MenuKit.FONT.get_ascent(MenuKit.MEDIUM))


func _key_width() -> float:
	return _wide(key) + 10.0 if key != "" else 0.0


static func _wide(text: String, font_size := MenuKit.MEDIUM) -> float:
	return MenuKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
