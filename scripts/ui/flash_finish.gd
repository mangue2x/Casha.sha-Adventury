class_name FlashFinish
extends Node2D
## Módulo 09 — golpe final do Tapa da Mulesta: a criatura vira uma silhueta preta de
## borda vermelha, o corte passa e as metades se separam entre raios. Só desenho:
## a derrota já aconteceu, e ninguém fica parado por causa dele.

const RED := BlackFlash.RED
const BLACK := BlackFlash.BLACK
const CUT := 0.3        # parte do tempo em que o corte passa
const SLOPE := 0.55     # inclinação do corte
const STEP := 0.05

var _time := 0.0
var _total := 0.7
var _boss := false
var _dim := false
var _dir := Vector2.RIGHT
var _seed := randi()
var _sheet: Texture2D
var _region := Rect2()
var _flip := false
var _foot := Vector2.ZERO   # do ponto no chão ao canto do desenho
var _burst := false


## `body` é o nó da criatura. `dim` escurece o fundo, só para quem bateu.
static func show_on(parent: Node, body: Node2D, fact: Dictionary, dim: bool) -> FlashFinish:
	var show := FlashFinish.new()
	show.position = Vector2(fact.pos).round()
	show.z_index = 6
	show._total = float(fact.time)
	show._boss = fact.boss
	show._dim = dim
	show._dir = fact.dir if fact.dir != Vector2.ZERO else Vector2.RIGHT
	show._copy(body)
	parent.add_child(show)
	return show


func _copy(body: Node2D) -> void:
	if body is AnimatedSprite2D:
		var art: Texture2D = body.sprite_frames.get_frame_texture(body.animation, body.frame)
		_sheet = art.atlas if art is AtlasTexture else art
		_region = art.region if art is AtlasTexture else Rect2(Vector2.ZERO, art.get_size())
	elif body is Sprite2D:
		_sheet = body.texture
		var size := Vector2(_sheet.get_width() / float(body.hframes), _sheet.get_height() / float(body.vframes))
		_region = Rect2(Vector2(body.frame_coords) * size, size)
	else:
		return
	_flip = body.flip_h
	_foot = Vector2(body.offset) - _region.size / 2.0


func _process(delta: float) -> void:
	_time += delta
	if not _burst and _time >= _total * CUT:
		_burst = true
		if Settings.value("particles"):
			BlackFlash.burst(get_parent(), position + Vector2(0, -_region.size.y * 0.4), _dir)
	if _time >= _total:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var part := clampf(_time / _total, 0.0, 1.0)
	var apart := clampf((part - CUT) / (1.0 - CUT), 0.0, 1.0)
	var middle := Vector2(0, _foot.y + _region.size.y / 2.0)
	if _dim:
		draw_rect(Rect2(-700, -500, 1400, 1000), Color(0.04, 0.0, 0.02, 0.6 * (1.0 - apart * apart)))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + int(_time / STEP)
	var shake := Vector2(rng.randi_range(-1, 1), 0) if apart == 0.0 else Vector2.ZERO
	var slip := Vector2(1.0, SLOPE).normalized() * ease(apart, 0.4) * (16.0 if _boss else 11.0)
	var solid := 1.0 - maxf(0.0, apart - 0.45) / 0.55
	for edge: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_halves(edge + shake, slip, Color(12.0, 0.6, 1.0, solid))
	_halves(shake, slip, Color(0.05, 0.02, 0.04, solid))
	var reach := maxf(_region.size.x, _region.size.y) * (1.1 if _boss else 0.9) + 14.0
	var cuts: Array = [SLOPE] if not _boss else [SLOPE, -SLOPE, 0.05]
	for i in cuts.size():
		var at := part - i * 0.09
		if at < CUT * 0.45 or at > CUT + 0.3:
			continue
		_slash(middle, Vector2(1.0, cuts[i]).normalized() * reach, clampf((at - CUT * 0.45) / (CUT * 0.45), 0.0, 1.0),
			1.0 - clampf((at - CUT) / 0.3, 0.0, 1.0))
	# Os raios se juntam antes do corte e escapam depois dele.
	for i in (10 if _boss else 5):
		if rng.randf() < apart:
			continue
		var angle := rng.randf() * TAU
		var from := Vector2.from_angle(angle) * (reach * (0.75 - part) if apart == 0.0 else reach * apart * 0.5)
		BlackFlash.bolt(self, rng, middle + from, angle, reach * rng.randf_range(0.3, 0.6), 0.8)


## As duas metades, cortadas na diagonal, linha por linha para manter o pixel.
func _halves(shift: Vector2, slip: Vector2, color: Color) -> void:
	if _sheet == null:
		return
	var size := _region.size
	for y in int(size.y):
		# A coluna em que o corte cruza esta linha.
		var cross := clampf(roundf(size.x / 2.0 + (y - size.y / 2.0) / SLOPE), 0.0, size.x)
		for half: Array in [[0.0, cross, -slip], [cross, size.x, slip]]:
			var wide: float = half[1] - half[0]
			if wide <= 0.0:
				continue
			var source := Rect2(_region.position + Vector2(size.x - half[1] if _flip else half[0], y), Vector2(wide, 1))
			var place := Rect2((_foot + Vector2(half[0], y) + shift + half[2]).round(), Vector2(-wide if _flip else wide, 1))
			draw_texture_rect_region(_sheet, place, source, color)


func _slash(at: Vector2, half: Vector2, grown: float, thick: float) -> void:
	if thick <= 0.0 or grown <= 0.0:
		return
	var from := at - half
	var to := from + half * 2.0 * grown
	var side := half.orthogonal().normalized()
	var middle := (from + to) / 2.0
	for layer: Array in [[5.0, RED], [3.0, BLACK], [1.0, BlackFlash.CORE]]:
		var wide: float = layer[0] * thick
		if wide > 0.3:
			draw_colored_polygon(PackedVector2Array([from, middle + side * wide, to, middle - side * wide]), layer[1])
