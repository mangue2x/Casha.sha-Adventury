class_name DomainMeter
extends Control
## Módulo 09 — o botão de domínio: um medalhão com o poder do personagem e, ao
## lado, a carga em blocos na cor dele. Cheia, o medalhão acende e solta raios.
## Na recarga, o medalhão escurece e conta os segundos, e a barra segue enchendo.

const SIZE := Vector2(110, 38)
const CENTER := Vector2(19, 19)
const FRAME := Rect2(35, 18, 70, 14)
const BLOCKS := 10
const COLORS := {"mendigo": Color("7ddc4a"), "taroba": Color("ee3a2c"), "crianca": Color("ff7fb0"), "clt": Color("3fc3ee"),
	"peludinho": Color("f08a32"), "mariapolus": Color("ffd86a"), "ratao": Color("b48cf0"),
	"renato": Color("7fd65a"), "mago": Color("3dffa0")}
const WAIT := Color("a08fb4")

var key := ""        # tecla no computador; vazia no toque
var pressed := false
var _state := {"kind": "", "title": "", "note": "", "part": 0.0, "seconds": 0, "ready": false, "hot": false, "dim": false}
var _shown := -1.0
var _time := 0.0
var _icon: Texture2D


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `state`: kind, title, note, part (0 a 1), seconds (contagem no medalhão, 0 sem),
## ready (dá para usar), hot (domínio ou disputa valendo) e dim (em espera).
func refresh(state: Dictionary, delta: float) -> void:
	if state.kind != _state.kind or _icon == null:
		_icon = load("res://assets/ui/poder_%s.png" % state.kind)
		_shown = -1.0
	_state = state
	_time += delta
	_shown = state.part if _shown < 0.0 else PixelBar.follow(_shown, state.part, delta)
	queue_redraw()


func _draw() -> void:
	if _icon == null:
		return
	var color: Color = COLORS.get(_state.kind, PixelBar.GOLD)
	var beat := 0.5 + 0.5 * sin(_time * 7.0)
	var lit: bool = _state.ready or _state.hot
	var fill := color.lightened(0.18 * beat) if lit else (color.lerp(WAIT, 0.6) if _state.dim else color)
	PixelBar.draw(self, FRAME, _state.part, _shown, fill, BLOCKS, PixelBar.GOLD if lit else PixelBar.IRON)
	PixelBar.write(self, _state.title, Vector2(41, 14), PixelBar.GOLD if lit else PixelBar.CREAM)
	PixelBar.write(self, _state.note, Vector2(39.0 + roundf((FRAME.size.x - 4.0 - PixelBar.wide(_state.note)) / 2.0), 28), PixelBar.CREAM)
	if _state.ready:
		_draw_rays(color, beat)
	_draw_medal(color, lit)
	if key != "":
		var plate := Rect2(-3, -3, PixelBar.wide(key) + 5.0, 11)
		PixelBar.cut_rect(self, plate, PixelBar.GOLD)
		draw_string(PixelBar.FONT, Vector2(0, 5), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PixelBar.BACK)


func _draw_medal(color: Color, lit: bool) -> void:
	var shift := Vector2(0, 1) if pressed else Vector2.ZERO
	_disc(18, PixelBar.BACK, shift)
	_disc(17, PixelBar.GOLD if lit else PixelBar.IRON, shift)
	_disc(15, PixelBar.BACK, shift)
	_disc(14, color.darkened(0.45 if lit else 0.7), shift)
	draw_texture_rect(_icon, Rect2(CENTER - Vector2(12, 12) + shift, Vector2(24, 24)), false, Color(0.35, 0.3, 0.42) if _state.dim else Color.WHITE)
	if _state.seconds > 0:
		var text := str(_state.seconds)
		PixelBar.write(self, text, CENTER + shift + Vector2(1.0 - roundf(PixelBar.wide(text, 16) / 2.0), 6), PixelBar.CREAM, 16)


## Oito raios curtos em volta do medalhão, que crescem e encolhem.
func _draw_rays(color: Color, beat: float) -> void:
	for i in 8:
		var way := Vector2.from_angle(i * PI / 4.0)
		for step in roundi(2.0 + 3.0 * beat):
			var at := (CENTER + way * (19.0 + step)).round()
			draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), PixelBar.GOLD if step < 2 else color.lightened(0.3))


## Disco em degraus de pixel.
func _disc(radius: int, color: Color, shift: Vector2) -> void:
	for y in range(-radius, radius):
		var half := roundf(sqrt(radius * radius - (y + 0.5) * (y + 0.5)))
		draw_rect(Rect2(CENTER + shift + Vector2(-half, y), Vector2(half * 2.0, 1)), color)
