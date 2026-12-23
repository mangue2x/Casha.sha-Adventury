class_name MeleeView
extends Node2D
## Módulo 09 — arma corpo a corpo na mão: repouso, golpe e rastro. Só desenha; o dano é do combate.
## A folha traz a arma já virada em 24 ângulos (tools/sprites/gen_golpe.py), por isso nada gira aqui.
## Tudo é calculado para a direita; à esquerda, o resultado é espelhado.

const TURNS := 24
const COLUMNS := 8
const CENTER := Vector2(0, -5)      # de onde o braço sai
const REST := {"right": Vector2(5, -2), "left": Vector2(5, -2), "down": Vector2(6, -2), "up": Vector2(6, -3)}
const ARM := 6.0
const REST_ANGLE := -60.0           # arma em pé, um pouco para a frente
const SWEEP := 0.34                 # parte do golpe em que a arma varre o arco
const HOLD := 0.6                   # daí em diante, ela volta para o repouso
const TAIL := 0.2                   # atraso do rastro
const SPIN := 390.0

var sprite := Sprite2D.new()
var _mirror := false
var _off_hand := false              # punhos: um soco com cada mão
var _last := 10.0
var _head := 0.0
var _tail := 0.0
var _lunge := 0.0
var _aim := 0.0
var _reach := 0.0
var _kind := ""
var _color := Color.WHITE


func _init() -> void:
	sprite.hframes = COLUMNS
	add_child(sprite)


## Quanto dura o desenho do golpe: acompanha o ritmo da arma.
static func duration(w: Dictionary) -> float:
	return clampf(float(w.interval) * 0.85, 0.24, 0.5)


## Ângulo da arma em relação à mira, de 0 a 1 do golpe.
static func swing_angle(w: Dictionary, t: float) -> float:
	var k := 1.0 - pow(1.0 - clampf(t / SWEEP, 0.0, 1.0), 2.0)
	if w.move == "giro":
		return lerpf(-90.0, SPIN - 90.0, clampf(t / HOLD, 0.0, 1.0))
	var half := clampf(float(w.arc) / 2.0, 60.0, 100.0)
	return lerpf(-half, half, k)


## Quanto a mão avança numa estocada ou num soco.
static func thrust(t: float, far: float) -> float:
	if t < 0.12:
		return lerpf(0.4, 1.0, t / 0.12) * far
	return far if t < 0.35 else lerpf(far, 0.0, smoothstep(0.35, 1.0, t))


func pose(w: Dictionary, facing: String, dir: Vector2, since: float, step: float) -> void:
	var t := since / duration(w)
	var hitting := t < 1.0
	if since < _last and w.move == "soco":
		_off_hand = not _off_hand
	_last = since
	if facing in ["left", "right"]:
		_mirror = facing == "left"
	if hitting and absf(dir.x) > 0.01:
		_mirror = dir.x < 0.0
	var aim := rad_to_deg(Vector2(absf(dir.x), dir.y).angle())
	var rest := float(w.get("rest", REST_ANGLE))
	if w.move == "soco":
		rest = {"up": -90.0, "down": 90.0}.get(facing, 0.0)
	var hand: Vector2 = REST[facing] + Vector2(-2.0 if w.move == "soco" else 0.0, step)
	var angle := rest
	_kind = ""
	if hitting:
		var back := smoothstep(HOLD, 1.0, t)
		var at := CENTER
		match w.move:
			"corte", "giro":
				angle = aim + swing_angle(w, t)
				at += Vector2.from_angle(deg_to_rad(angle)) * ARM
				_head = angle
				_tail = aim + swing_angle(w, t - TAIL)
				_kind = "corte" if _head - _tail > 4.0 else ""
			"estocada", "soco":
				angle = aim
				_lunge = thrust(t, 7.0 if w.move == "estocada" else 6.0)
				var side := (3.0 if _off_hand else -3.0) if w.move == "soco" else 0.0
				at += Vector2.from_angle(deg_to_rad(aim)) * (ARM - 2.0 + _lunge) + Vector2.from_angle(deg_to_rad(aim + 90.0)) * side
				_kind = w.move if t < SWEEP else ""
			"som":
				angle = rest + sin(t * TAU * 3.0) * 28.0 * (1.0 - t)
				at = hand + Vector2(0, -2.0 * (1.0 - t))
		hand = at.lerp(hand, back)
		angle = rad_to_deg(lerp_angle(deg_to_rad(angle), deg_to_rad(rest), back))
	_aim = aim
	_reach = WeaponArt.reach(w)
	_color = WeaponArt.trail_color(w)
	var frame := posmod(roundi(angle * TURNS / 360.0), TURNS)
	sprite.frame = 0  # antes de mudar a grade, para o quadro nunca passar do fim
	sprite.texture = WeaponArt.texture("golpe", w)
	sprite.vframes = int(sprite.texture.get_height() / float(WeaponArt.FRAMES.golpe))
	sprite.frame = frame + (TURNS if hitting and t < HOLD and sprite.vframes > TURNS / COLUMNS else 0)
	sprite.flip_h = _mirror
	sprite.position = Vector2(-hand.x if _mirror else hand.x, hand.y).round()
	show_behind_parent = dir.y < -0.5 if hitting else facing == "up"
	queue_redraw()


## Rastro em pixels inteiros, para combinar com a arte.
func _draw() -> void:
	if _kind == "corte":
		var far := ARM + _reach
		var span := _head - _tail
		var cells := {}
		var steps := int(deg_to_rad(span) * far * 1.4) + 1
		for i in steps + 1:
			var k := i / float(steps)
			var ray := Vector2.from_angle(deg_to_rad(_tail + span * k))
			var thick := maxf(1.0, far * 0.36 * k * minf(1.0, span / 40.0))
			for d in ceili(thick):
				var cell := Vector2i((CENTER + ray * (far - d)).round())
				if not cells.has(cell):
					cells[cell] = [k, d / thick]
		for cell: Vector2i in cells:
			var k: float = cells[cell][0]
			var deep: float = cells[cell][1]
			_pixel(cell, Color(_color.lerp(Color.WHITE, 0.65) if deep < 0.3 else _color, (1.0 if deep < 0.3 else 0.75) * (0.3 + 0.7 * k)))
	elif _kind != "":
		var ray := Vector2.from_angle(deg_to_rad(_aim))
		var side := ray.orthogonal()
		var tip := CENTER + ray * (ARM - 2.0 + _lunge + _reach)
		var length := 14 if _kind == "estocada" else 6
		for s: float in [-3.0, 3.0] if _kind == "estocada" else [-5.0, 5.0]:
			for i in length:
				_pixel(Vector2i((tip - ray * (i + 3.0) + side * s).round()), Color(_color.lerp(Color.WHITE, 0.5), 0.85 * (1.0 - i / float(length))))
		for spark: Vector2 in [ray * 3.0, ray * 4.0, ray * 2.0 + side * 3.0, ray * 2.0 - side * 3.0, ray + side * 5.0, ray - side * 5.0]:
			_pixel(Vector2i((tip + spark).round()), _color.lerp(Color.WHITE, 0.7))


func _pixel(at: Vector2i, color: Color) -> void:
	draw_rect(Rect2(-at.x if _mirror else at.x, at.y, 1, 1), color)
