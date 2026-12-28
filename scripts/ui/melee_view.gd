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
const LUNGE := 8.0                  # além disto a arma se solta da mão
const LONGEST := 0.5                # nenhum golpe dura mais que isto
const CHARGE_COLORS := {1: Color("ffcb54"), 2: Color("ff8a3c")}  # as do anel da carga

var sprite := Sprite2D.new()
var _mirror := false
var _off_hand := false              # punhos: um soco com cada mão
var _last := 10.0
var _head := 0.0
var _tail := 0.0
var _lunge := 0.0
var _aim := 0.0
var _reach := 0.0
var _far := 0.0                     # até onde o rastro vai
var _kind := ""
var _cut_kind := ""
var _color := Color.WHITE


func _init() -> void:
	sprite.hframes = COLUMNS
	add_child(sprite)


## A arma com o que o golpe da sequência, ou o carregado, muda no desenho.
static func strike(w: Dictionary, index: int, level: int) -> Dictionary:
	var family := WeaponMoves.family(w)
	var steps: Array = family.get("steps", [])
	var step := {}
	if level > 1:
		step = family.get("charged", {})
	elif level == 0 and index > 0 and index <= steps.size():
		step = steps[index - 1]
	var arc := clampf(float(w.arc) + float(step.get("arc", 0.0)), minf(24.0, float(w.arc)), 360.0)
	var out := {"own": w.move, "level": level, "arc": arc, "range": float(w.range) + float(step.get("range", 0.0)),
		"interval": float(w.interval) * float(step.get("pace", 1.0)), "far": float(step.get("range", 0.0)) * 0.5}
	# Instrumento só balança, e quem acerta em volta aparece girando.
	if w.move != "som":
		out["move"] = step.get("move", w.move)
		if arc >= 300.0 and out.move in ["corte", "volta", "duplo"]:
			out.move = "giro"
	return w.merged(out, true)


## Quanto dura o desenho do golpe: acompanha o ritmo da arma.
static func duration(w: Dictionary) -> float:
	return clampf(float(w.interval) * 0.85, 0.24, LONGEST)


## Ângulo da arma em relação à mira, de 0 a 1 do golpe.
static func swing_angle(w: Dictionary, t: float) -> float:
	var k := 1.0 - pow(1.0 - clampf(t / SWEEP, 0.0, 1.0), 2.0)
	var half := clampf(float(w.arc) / 2.0, 60.0, 100.0)
	match w.move:
		"giro":
			return lerpf(-90.0, SPIN - 90.0, clampf(t / HOLD, 0.0, 1.0))
		"volta":
			return lerpf(half, -half, k)
		"duplo":
			var again := clampf(t / SWEEP, 0.0, 1.2) * 2.0 / 1.2
			return lerpf(-half, half, again if again < 1.0 else 2.0 - again)
		"esmaga":
			return lerpf(-140.0, 10.0, k)
		"gancho":
			return lerpf(-85.0, 10.0, k)
		"uppercut":
			return lerpf(80.0, -15.0, k)
	return lerpf(-half, half, k)


## Quanto a mão avança numa estocada ou num soco.
static func thrust(t: float, far: float) -> float:
	if t < 0.12:
		return lerpf(0.4, 1.0, t / 0.12) * far
	return far if t < 0.35 else lerpf(far, 0.0, smoothstep(0.35, 1.0, t))


func pose(w: Dictionary, facing: String, dir: Vector2, since: float, step: float, charge := -1.0) -> void:
	var t := since / duration(w)
	var own: String = w.get("own", w.move)
	var loading := charge >= 0.0
	var hitting := t < 1.0 and not loading
	if since < _last and own == "soco":
		_off_hand = not _off_hand
	_last = since
	if facing in ["left", "right"]:
		_mirror = facing == "left"
	if (hitting or loading) and absf(dir.x) > 0.01:
		_mirror = dir.x < 0.0
	var aim := rad_to_deg(Vector2(absf(dir.x), dir.y).angle())
	var rest := float(w.get("rest", REST_ANGLE))
	if own == "soco":
		rest = {"up": -90.0, "down": 90.0}.get(facing, 0.0)
	var hand: Vector2 = REST[facing] + Vector2(-2.0 if own == "soco" else 0.0, step)
	var angle := rest
	_kind = ""
	_cut_kind = ""
	if loading:
		# Puxa o golpe para trás; na carga cheia, a mão treme.
		var pull := smoothstep(0.0, 0.35, charge)
		var back_to := aim if own in ["estocada", "soco"] else aim - 125.0
		var ready := CENTER + Vector2.from_angle(deg_to_rad(back_to)) * (-3.0 if own in ["estocada", "soco"] else 5.0) + Vector2(0, 2)
		if own != "som":
			angle = rad_to_deg(lerp_angle(deg_to_rad(rest), deg_to_rad(back_to), pull))
			hand = hand.lerp(ready, pull)
		if WeaponMoves.charge_level(charge) >= 2:
			hand.x += float(int(charge * 24.0) % 2)
	elif hitting:
		var back := smoothstep(HOLD, 1.0, t)
		var at := CENTER
		match w.move:
			"corte", "volta", "duplo", "giro", "esmaga":
				_cut_kind = w.move
				angle = aim + swing_angle(w, t)
				at += Vector2.from_angle(deg_to_rad(angle)) * ARM
				_head = angle
				_tail = aim + swing_angle(w, t - TAIL)
				_kind = "corte" if absf(_head - _tail) > 4.0 else ""
			"gancho", "uppercut":
				_cut_kind = w.move
				angle = aim + swing_angle(w, t)
				at += Vector2.from_angle(deg_to_rad(angle)) * (ARM + 4.0)
				_head = angle
				_tail = aim + swing_angle(w, t - TAIL)
				_kind = "corte" if absf(_head - _tail) > 4.0 else ""
			"estocada", "soco":
				angle = aim
				_lunge = thrust(t, minf(LUNGE, (6.0 if w.move == "estocada" else 5.0) + float(w.get("far", 0.0))))
				var side := (3.0 if _off_hand else -3.0) if w.move == "soco" else 0.0
				at += Vector2.from_angle(deg_to_rad(aim)) * (ARM - 2.0 + _lunge) + Vector2.from_angle(deg_to_rad(aim + 90.0)) * side
				_kind = w.move if t < SWEEP else ""
			"som":
				angle = rest + sin(t * TAU * 3.0) * 28.0 * (1.0 - t)
				at = hand + Vector2(0, -2.0 * (1.0 - t))
				_kind = "som" if t < HOLD else ""
				_lunge = t / HOLD
		hand = at.lerp(hand, back)
		angle = rad_to_deg(lerp_angle(deg_to_rad(angle), deg_to_rad(rest), back))
	_aim = aim
	_reach = WeaponArt.reach(w)
	_far = clampf(float(w.range), ARM + _reach, ARM + _reach + 5.0) if own != "soco" else ARM + 4.0 + _reach
	_color = CHARGE_COLORS.get(int(w.get("level", 0)), WeaponArt.trail_color(w))
	var frame := posmod(roundi(angle * TURNS / 360.0), TURNS)
	sprite.frame = 0  # antes de mudar a grade, para o quadro nunca passar do fim
	sprite.texture = WeaponArt.texture("golpe", w)
	sprite.vframes = int(sprite.texture.get_height() / float(WeaponArt.FRAMES.golpe))
	sprite.frame = frame + (TURNS if hitting and t < HOLD and sprite.vframes > TURNS / COLUMNS else 0)
	sprite.flip_h = _mirror
	sprite.position = Vector2(-hand.x if _mirror else hand.x, hand.y).round()
	show_behind_parent = dir.y < -0.5 if hitting or loading else facing == "up"
	queue_redraw()


## Rastro em pixels inteiros, para combinar com a arte.
func _draw() -> void:
	if _kind == "corte":
		var far := _far
		var span := _head - _tail
		var cells := {}
		var steps := int(deg_to_rad(absf(span)) * far * 1.4) + 1
		for i in steps + 1:
			var k := i / float(steps)
			var ray := Vector2.from_angle(deg_to_rad(_tail + span * k))
			var thick := maxf(1.0, far * 0.36 * k * minf(1.0, absf(span) / 40.0))
			var split := (_cut_kind == "duplo" or _cut_kind == "giro") and int(i / 3.0) % 2 == 0
			if split:
				thick *= 0.42
			if _cut_kind in ["esmaga", "gancho", "uppercut"]:
				thick *= 0.75 + 0.55 * k
			for d in ceili(thick):
				var cell := Vector2i((CENTER + ray * (far - d)).round())
				if not cells.has(cell):
					cells[cell] = [k, d / thick]
		for cell: Vector2i in cells:
			var k: float = cells[cell][0]
			var deep: float = cells[cell][1]
			var ink := _color.lerp(AttackInk.LINEN, 0.8) if deep < 0.23 else (_color if deep < 0.63 else AttackInk.INK)
			_pixel(cell, Color(ink, 0.32 + 0.68 * k))
		for i in 5:
			var k := (i + 1.0) / 6.0
			var ray := Vector2.from_angle(deg_to_rad(_tail + span * k))
			var at := CENTER + ray * (far + 1.0 + 2.0 * k)
			_pixel(Vector2i(at.round()), Color(_color, 0.55 + 0.4 * k))
	elif _kind == "som":
		var at := Vector2(-CENTER.x if _mirror else CENTER.x, CENTER.y)
		var angle := deg_to_rad(180.0 - _aim if _mirror else _aim)
		AttackInk.fan(self, at, angle, PI * 0.47, _far * _lunge, _lunge, _color)
	elif _kind == "estocada":
		var ray := Vector2.from_angle(deg_to_rad(_aim))
		var tip := CENTER + ray * (ARM - 2.0 + _lunge + _reach)
		var flip := Vector2(-1, 1) if _mirror else Vector2.ONE
		AttackInk.cut(self, (tip - ray * 6.0) * flip, ray * flip * 11.0, 3.0, 0.92, _color)
	elif _kind == "soco":
		var ray := Vector2.from_angle(deg_to_rad(_aim))
		var tip := CENTER + ray * (ARM - 2.0 + _lunge + _reach)
		for i in 5:
			var arm := ray.rotated((i - 2.0) * 0.38)
			for j in 2 + i % 3:
				_pixel(Vector2i((tip + arm * (2.0 + j)).round()), AttackInk.LINEN if j == 0 else _color)


func _pixel(at: Vector2i, color: Color) -> void:
	draw_rect(Rect2(-at.x if _mirror else at.x, at.y, 1, 1), color)
