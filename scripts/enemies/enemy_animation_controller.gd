class_name EnemyAnimationController
extends AnimatedSprite2D
## Módulo 09 — mostra um inimigo humanoide. O quadro sai do tempo do estado, e não
## de um relógio próprio, para o desenho do golpe e a área de dano andarem juntos,
## também no aparelho do amigo.

const SHEETS := "res://assets/enemies/humanoids/%s.tres"
const FEET := 18.0            # linha dos pés na célula, que ocupa 24 no mundo
const TALL := 18              # altura do corpo
const HURT_TIME := 0.2
const FREEZE := 0.06          # pausa de impacto: o quadro congela
const FALL_TIME := 0.9
const FACES := ["direita", "baixo", "esquerda", "cima"]

var _last_pos := Vector2.INF
var _moving := 0.0
var _fell_at := -1.0
var _held_until := -1.0
var _was := -1


func setup(sprite: String) -> EnemyAnimationController:
	sprite_frames = Hd.frames(SHEETS % sprite)
	offset = Vector2(0, 3.0 - (FEET - 12.0))
	return self


## `struck` é quando levou o último golpe, no mesmo relógio de `now`.
func refresh(e: Dictionary, states: Dictionary, now: float, delta: float, struck: float) -> void:
	position = e.pos
	if _last_pos != Vector2.INF and delta > 0.0:
		_moving = lerpf(_moving, _last_pos.distance_to(e.pos) / delta, minf(1.0, delta * 12.0))
	_last_pos = e.pos
	if e.state != _was:
		if e.state == states.DEFEATED:
			_fell_at = now
		elif _was == states.DEFEATED:
			_fell_at = -1.0
		_was = e.state
	if now - struck < FREEZE and struck > _held_until and e.state != states.DEFEATED:
		_held_until = struck  # começa a pausa deste golpe
	if now - struck < FREEZE and e.state != states.DEFEATED:
		return
	var pick := _pose(e, states, now, struck)
	var clip := "%s_%s" % [pick[0], face(e.dir)]
	if animation != clip:
		animation = clip
	frame = clampi(int(pick[1] * sprite_frames.get_frame_count(clip)), 0, sprite_frames.get_frame_count(clip) - 1)


## Some depois de cair.
func gone(now: float) -> bool:
	return _fell_at >= 0.0 and now - _fell_at > FALL_TIME


static func face(dir: Vector2) -> String:
	return FACES[wrapi(roundi(dir.angle() / (PI / 2.0)), 0, 4)]


## [ação, parte dela já mostrada, de 0 a 1].
func _pose(e: Dictionary, states: Dictionary, now: float, struck: float) -> Array:
	var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 0.999)
	match e.state:
		states.DEFEATED:
			return ["derrota", clampf((now - _fell_at) / (FALL_TIME * 0.8), 0.0, 0.999)]
		states.SPAWN:
			return ["surgir", part]
		states.PREPARE:
			return ["preparar", part]
		states.ATTACK:
			return [EnemyBase.move(e, e.attack).get("anim", "ataque"), part]
		states.RECOVERY:
			return ["recuperar", part]
		states.STUNNED:
			return ["atordoado", fposmod(now, 0.6) / 0.6]
		states.DODGE:
			return ["esquiva", part]
		states.BLOCK:
			return ["preparar", 0.5 + 0.2 * sin(now * 8.0)]
	if now - struck < HURT_TIME:
		return ["dano", (now - struck) / HURT_TIME]
	if _moving > 48.0:
		return ["correr", fposmod(now, 0.7) / 0.7]
	if _moving > 6.0:
		return ["andar", fposmod(now, 0.75) / 0.75]
	return ["repouso", fposmod(now, 1.1) / 1.1]
