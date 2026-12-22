class_name EnemyArt
extends RefCounted
## Módulo 09 — avisos no chão e efeitos dos humanoides. O desenho do aviso usa os
## mesmos números da área de dano (EnemyCombat).

const WARN := Color("ff5a4a")
const ROOT := Color("8fd66a")
const HEAL := Color("9ce6d1")
const SPARK := Color("ffe9a8")

const FOE := Color("ff2e3e")   # a aura de todo inimigo
const OUTLINE := preload("res://assets/shaders/contorno.gdshader")

static var _stamps := {}
static var _outlines := {}


## Contorno brilhante; um material por cor, dividido entre os corpos.
static func outline(tone: Color) -> ShaderMaterial:
	if not _outlines.has(tone):
		_outlines[tone] = ShaderMaterial.new()
		_outlines[tone].shader = OUTLINE
		_outlines[tone].set_shader_parameter("glow", tone)
	return _outlines[tone]


## Brilho vermelho no chão, embaixo de todo inimigo de pé.
static func aura(canvas: CanvasItem, e: Dictionary, now: float) -> void:
	var size: float = float(e.def.get("radius", 8)) + 5.0 + sin(now * 4.0)
	canvas.draw_set_transform(e.pos + Vector2(0, 1), 0.0, Vector2(1.0, 0.5))
	for step in 3:
		canvas.draw_circle(Vector2.ZERO, size * (1.0 - step * 0.25), Color(FOE, 0.2))
	canvas.draw_set_transform(Vector2.ZERO)


## Área que o golpe em preparo vai atingir, enchendo até a hora.
static func warn(canvas: CanvasItem, e: Dictionary) -> void:
	var m := EnemyBase.move(e, e.attack)
	if m.is_empty():
		return
	var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)
	var reach := float(m.get("reach", 0))
	match m.kind:
		"arco":
			_slice(canvas, e.pos, e.dir.angle(), deg_to_rad(float(m.arc)), reach + EnemyCombat.BLADE, part)
		"estocada":
			_lane(canvas, e.pos, e.dir, reach + EnemyCombat.BLADE, EnemyCombat.BLADE * 2.0, part)
		"investida":
			_lane(canvas, e.pos, e.dir, float(m.speed) * float(m.time) * 0.5, float(e.def.get("radius", 8)) * 2.0, part)
		"tiro":
			for i in int(m.get("shots", 1)):
				var angle := 0.0 if int(m.get("shots", 1)) == 1 else deg_to_rad(float(m.fan)) * (float(i) / (int(m.shots) - 1) - 0.5)
				var dir: Vector2 = e.dir.rotated(angle)
				canvas.draw_dashed_line(e.pos + dir * 14.0, e.pos + dir * (14.0 + 60.0 * part), Color(WARN, 0.35 + 0.4 * part), 1.0, 4.0)
		"onda":
			var center: Vector2 = e.pos + e.dir * float(m.get("offset", 0))
			_disc(canvas, center, float(m.radius), part, WARN)
		"cura":
			canvas.draw_arc(e.pos, reach * part, 0.0, TAU, 40, Color(HEAL, 0.7), 1.0)
		"teleporte":
			canvas.draw_arc(e.pos, 14.0 * (1.0 - part) + 4.0, 0.0, TAU, 24, Color("b98cff"), 1.0)


static func hazard(canvas: CanvasItem, h: Dictionary, now: float) -> void:
	if h.kind == "espinhos":
		var rising: bool = h.delay > 0.0 and h.delay < RoomChallenge.SPIKE_WARN
		if rising:
			_disc(canvas, h.pos, h.radius, 1.0 - h.delay / RoomChallenge.SPIKE_WARN, WARN)
		_stamp(canvas, "espinhos", 32, 2 if h.delay <= 0.0 else int(rising), h.pos, 32.0, Color.WHITE)
	elif h.kind in EnemyCombat.LASTING:
		if h.delay > 0.0:
			_disc(canvas, h.pos, h.radius, 1.0 - h.delay / h.warn, WARN if h.kind == "nuvem" else ROOT)
		else:
			var seen := minf(1.0, h.left * 2.0) * minf(1.0, (h.span - h.left) * 4.0)
			_stamp(canvas, h.kind, 64, int(now * 5.0) % 4, h.pos, h.radius * 2.3, Color(1, 1, 1, seen))
	elif h.kind in ["banana", "digito"] and h.delay > 0.0:
		_disc(canvas, h.pos, h.radius, 1.0 - h.delay / h.warn, WARN)
		if h.delay < 0.5:  # cai do alto até a marca
			_stamp(canvas, h.kind, 16, int(now * 14.0) % 4, h.pos + Vector2(0, -220.0 * h.delay), 16.0, Color.WHITE)
	elif h.kind == "glitch" and h.delay <= 0.0:
		_stamp(canvas, "glitch", 48, clampi(int((1.0 - h.left / h.span) * 4.0), 0, 3), h.pos, 48.0, Color.WHITE)
	elif h.kind == "trancas" and h.delay <= 0.0:
		_stamp(canvas, "mecha", 32, clampi(int((1.0 - h.left / h.span) * 4.0), 0, 3), h.pos + Vector2(0, -10), 32.0, Color.WHITE)
	elif h.delay > 0.0:
		_disc(canvas, h.pos, h.radius, 1.0 - h.delay / h.warn, ROOT if h.kind == "raiz" else WARN)
	elif h.kind == "onda":
		var crest := EnemyCombat.wave_radius(h)
		var fade: float = clampf(h.left / h.span * 1.6, 0.2, 1.0)
		canvas.draw_arc(h.pos, crest, 0.0, TAU, 48, Color(SPARK, 0.9 * fade), 3.0)
		canvas.draw_arc(h.pos, maxf(1.0, crest - 4.0), 0.0, TAU, 48, Color(WARN, 0.5 * fade), 3.0)
	elif h.kind == "raiz":
		for i in 7:  # raízes saindo do chão
			var at: Vector2 = h.pos + Vector2.from_angle(TAU * i / 7.0) * h.radius * (0.35 + 0.45 * (i % 2))
			var tall := 9.0 * clampf(h.left / h.span * 2.0, 0.0, 1.0)
			canvas.draw_line(at, at + Vector2(2 if i % 2 == 0 else -2, -tall), Color("1b1424"), 4.0)
			canvas.draw_line(at, at + Vector2(2 if i % 2 == 0 else -2, -tall), Color("7a5230"), 2.0)


static func _stamp(canvas: CanvasItem, id: String, cell: int, frame: int, pos: Vector2, size: float, tint: Color) -> void:
	# Guarda a textura: o desenho acontece depois, e solta ela já teria sumido.
	if not _stamps.has(id):
		_stamps[id] = load("res://assets/enemies/effects/%s.png" % id)
	canvas.draw_texture_rect_region(_stamps[id], Rect2(pos - Vector2(size, size) / 2.0, Vector2(size, size)),
		Rect2(frame * cell, 0, cell, cell), tint)


## Efeito em volta do chefe que prepara um golpe da dificuldade.
static func boss(canvas: CanvasItem, e: Dictionary, now: float) -> void:
	var id: String = {"renato": "fumaca", "seu_neblino": "fumaca", "rita": "trancas", "dona_trancuda": "trancas",
		"malucaca": "gosma", "gorilson": "gosma"}.get(e.type, "binario")
	_stamp(canvas, id, 48, int(now * 12.0) % 8, e.pos + Vector2(0, -12), 72.0, Color.WHITE)


## Brilho de quem concentra energia, escudo erguido e estrelas de quem está tonto.
static func over(canvas: CanvasItem, e: Dictionary, states: Dictionary, now: float) -> void:
	if e.state == states.PREPARE and EnemyBase.is_ranged(e):
		var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)
		var color: Color = WeaponArt.COLORS.get(e.def.element, WeaponArt.COLORS[""])
		for i in 5:
			var at: Vector2 = e.pos + Vector2(0, -12) + Vector2.from_angle(TAU * i / 5.0 + now * 5.0) * (16.0 - 11.0 * part)
			canvas.draw_rect(Rect2(at.floor(), Vector2(2, 2)), Color(color, 0.5 + 0.5 * part))
	elif e.state == states.BLOCK:
		canvas.draw_arc(e.pos + Vector2(0, -9), 15.0, e.dir.angle() - 0.9, e.dir.angle() + 0.9, 12, Color("6fb7ee"), 2.0)
	elif e.state == states.STUNNED:
		for i in 3:
			var at: Vector2 = e.pos + Vector2(0, -31) + Vector2.from_angle(TAU * i / 3.0 + now * 6.0) * Vector2(9, 3)
			canvas.draw_rect(Rect2(at.floor(), Vector2(2, 2)), Color("ffcb54"))


static func _disc(canvas: CanvasItem, pos: Vector2, radius: float, part: float, color: Color) -> void:
	canvas.draw_circle(pos, radius * clampf(part, 0.0, 1.0), Color(color, 0.22))
	canvas.draw_arc(pos, radius, 0.0, TAU, 36, Color(color, 0.8), 1.0)


static func _slice(canvas: CanvasItem, pos: Vector2, angle: float, arc: float, reach: float, part: float) -> void:
	canvas.draw_colored_polygon(_fan(pos, angle, arc, reach * maxf(0.2, part)), Color(WARN, 0.25))
	var edge := _fan(pos, angle, arc, reach)
	edge.append(pos)
	canvas.draw_polyline(edge, Color(WARN, 0.75), 1.0)


static func _fan(pos: Vector2, angle: float, arc: float, reach: float) -> PackedVector2Array:
	var out := PackedVector2Array([pos])
	for i in 17:
		out.append(pos + Vector2.from_angle(angle + arc * (i / 16.0 - 0.5)) * reach)
	return out


static func _lane(canvas: CanvasItem, pos: Vector2, dir: Vector2, length: float, width: float, part: float) -> void:
	var side := dir.orthogonal() * width / 2.0
	var tip := dir * length
	var fill := dir * length * maxf(0.1, part)
	canvas.draw_colored_polygon(PackedVector2Array([pos - side, pos + side, pos + side + fill, pos - side + fill]), Color(WARN, 0.25))
	canvas.draw_polyline(PackedVector2Array([pos - side, pos - side + tip, pos + side + tip, pos + side, pos - side]), Color(WARN, 0.75), 1.0)
