class_name HurtOverlay
extends TextureRect
## Módulo 09 — bordas da tela que acendem quando o jogador leva dano: vermelhas
## na vida, azuis no escudo. Com pouca vida, pulsam devagar até ele se curar.

const LIFE := Color(0.95, 0.08, 0.12)
const SHIELD := Color(0.3, 0.65, 1.0)
const LOW := 0.3        # parte da vida em que o aviso começa
const FADE := 0.55      # segundos até a pancada sumir

var _hit := 0.0
var _tint := LIFE
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch_mode = TextureRect.STRETCH_SCALE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color.WHITE])
	var art := GradientTexture2D.new()
	art.gradient = fade
	art.fill = GradientTexture2D.FILL_RADIAL
	art.fill_from = Vector2(0.5, 0.5)
	art.fill_to = Vector2(1.0, 1.0)
	art.width = 160
	art.height = 90
	texture = art
	modulate.a = 0.0


## `strength` vai de 0 a 1: golpes maiores acendem mais.
func hit(strength: float, on_shield: bool) -> void:
	_hit = maxf(_hit, lerpf(0.65, 1.0, clampf(strength, 0.0, 1.0)))
	_tint = SHIELD if on_shield else LIFE


func refresh(delta: float, life: float) -> void:
	_time += delta
	_hit = maxf(0.0, _hit - delta / FADE)
	var low := 0.0
	if life > 0.0 and life <= LOW:
		low = 0.3 + 0.15 * sin(_time * 5.0)
	modulate = _tint if _hit > low else LIFE
	modulate.a = maxf(_hit, low)
