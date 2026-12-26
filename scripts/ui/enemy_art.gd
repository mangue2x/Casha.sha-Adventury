class_name EnemyArt
extends RefCounted
## Módulo 09 — avisos no chão e efeitos dos humanoides. O desenho do aviso usa os
## mesmos números da área de dano (EnemyCombat).

const WARN := Color("ff5a4a")
const ROOT := Color("8fd66a")
const HEAL := Color("9ce6d1")
const THREAD := Color("e07bff")
const SPARK := Color("ffe9a8")
const GHOST := Color("b98cff")
const NOW := 0.75              # parte do aviso em que a borda engrossa e clareia
const BITE_ARC := 140.0        # iguais aos de CombatModule
const BITE_ROOM := 6.0
const OUTLINE_TONE := Color("1b1424")
## Claro e escuro do que os mobs da fraqueza deixam no chão.
const LEFT := {"fogo": [Color("ffcb54"), Color("ff6e3a")], "vento": [Color("f1fff8"), Color("9ce6d1")], "gelo": [Color("ffffff"), Color("8fd8ff")],
	"terra": [Color("d9a066"), Color("8a5a34")], "agua": [Color("b8e6ff"), Color("3f8fe0")]}
const CRATE := preload("res://assets/masmorras/comum/caixa.png")

const FOE := Color("ff2e3e")   # a aura de todo inimigo
const STRONG := Color("ffcb54")  # e a dos minichefes, que têm o tamanho dos outros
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
	if KingArt.is_king(e):
		KingArt.shadow(canvas, e)
		if KingArt.hiding(e):
			return
	var size: float = float(e.def.get("radius", 8)) + 5.0 + sin(now * 4.0)
	canvas.draw_set_transform(e.pos + Vector2(0, 1), 0.0, Vector2(1.0, 0.5))
	for step in 3:
		canvas.draw_circle(Vector2.ZERO, size * (1.0 - step * 0.25), Color(FOE, 0.2))
	canvas.draw_set_transform(Vector2.ZERO)


## Área que o golpe em preparo vai atingir, enchendo até a hora. Cada forma diz o
## que fazer: cone, sair da frente; faixa, sair do caminho; círculo, sair de perto;
## tracejado, tiro; vulto roxo, onde ele vai aparecer.
static func warn(canvas: CanvasItem, e: Dictionary) -> void:
	var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)
	if e.def.has("herald") and e.attack in [BossHeralds.CAST, "zero_um"]:
		_warn_herald(canvas, e, part)
		return
	if not EnemyBase.is_one(e):
		_warn_common(canvas, e, part)
		return
	var m := EnemyBase.move(e, e.attack)
	if m.is_empty():
		return
	var reach := float(m.get("reach", 0))
	match m.kind:
		"arco":
			_slice(canvas, e.pos, e.dir.angle(), deg_to_rad(float(m.arc)), reach + EnemyCombat.BLADE, part)
		"estocada":
			_lane(canvas, e.pos, e.dir, reach + EnemyCombat.BLADE, EnemyCombat.BLADE * 2.0, part)
		"investida":
			_lane(canvas, e.pos, e.dir, float(m.speed) * float(m.time) * 0.5, _wide(e), part)
		"tiro":
			_aims(canvas, e.pos, e.dir, int(m.get("shots", 1)), deg_to_rad(float(m.get("fan", 0))), part)
		"onda":
			var center: Vector2 = e.pos + e.dir * float(m.get("offset", 0))
			_disc(canvas, center, float(m.radius), part, WARN)
		"cura":
			canvas.draw_arc(e.pos, reach * part, 0.0, TAU, 40, Color(HEAL, 0.7), 1.0)
		"teleporte":
			canvas.draw_arc(e.pos, 14.0 * (1.0 - part) + 4.0, 0.0, TAU, 24, GHOST, 1.0)
			_ghost(canvas, e.spot, part)


## Criaturas comuns e os golpes de sempre dos chefes.
static func _warn_common(canvas: CanvasItem, e: Dictionary, part: float) -> void:
	var body := _wide(e)
	match e.def.behavior:
		"perseguidor":
			_slice(canvas, e.pos, e.dir.angle(), deg_to_rad(BITE_ARC), float(e.def.reach) + BITE_ROOM, part)
		"investida":
			_lane(canvas, e.pos, e.dir, float(e.def.dash_speed) * float(e.def.dash_time), body, part)
		"atirador":
			_aims(canvas, e.pos, e.dir, 1, 0.0, part)
		"chefe":
			if e.attack == "tiros" and not e.def.get("guardian", false):
				var amount := int(e.def.ring_shots if e.raged else e.def.fan_shots)
				_aims(canvas, e.pos, e.dir, amount, TAU * (amount - 1) / maxf(1.0, amount) if e.raged else deg_to_rad(float(e.def.fan_deg)), part, not e.raged)


## Golpe próprio dos mobs que anunciam os chefes. O que cai no chão avisa sozinho
## depois; antes disso, um aro se fecha em volta de quem prepara.
static func _warn_herald(canvas: CanvasItem, e: Dictionary, part: float) -> void:
	var s: Dictionary = e.def.herald
	match s.kind:
		"feixe":
			pass  # a linha dourada de CombatView já avisa
		"rajada":
			_aims(canvas, e.pos, e.dir, int(s.shots), deg_to_rad(float(s.fan)), part)
		"chicote":
			_lane(canvas, e.pos, e.dir, float(s.reach), float(s.radius) * 1.4, part)
		"quebra":
			_lane(canvas, e.pos, e.dir, float(s.step) * (int(s.count) + 0.5), float(s.radius) * 1.4, part)
		"onda":
			_disc(canvas, e.pos, float(s.radius), part, WARN)
		"anel":
			canvas.draw_arc(e.pos, float(s.radius), 0.0, TAU, 48, Color(WARN, 0.35), 1.0)
			canvas.draw_arc(e.pos, 12.0, 0.0, TAU * part, 24, _edge(WARN, part), 2.0)
		_:
			canvas.draw_arc(e.pos, 22.0 - 12.0 * part, 0.0, TAU, 24, _edge(GHOST if s.kind in ["salto", "clones"] else WARN, part), _thick(part))


## Golpe da dificuldade em preparo. O que cai no chão avisa sozinho, pelo próprio
## `hazard`; aqui ficam os que saem do corpo do chefe.
static func warn_skill(canvas: CanvasItem, e: Dictionary, s: Dictionary) -> void:
	var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)
	match s.get("kind", ""):
		"investida":
			_lane(canvas, e.pos, e.dir, float(s.speed) * float(s.time), _wide(e), part)
		"onda":
			_disc(canvas, e.pos, float(s.radius), part, WARN)
		"rajada":
			_aims(canvas, e.pos, e.dir, int(s.shots), deg_to_rad(float(s.fan)), part)


## Mira tracejada de cada tiro. `centered` abre o leque para os dois lados.
static func _aims(canvas: CanvasItem, pos: Vector2, dir: Vector2, amount: int, fan: float, part: float, centered := true) -> void:
	for i in amount:
		var angle := 0.0 if amount == 1 else fan * (float(i) / (amount - 1) - (0.5 if centered else 0.0))
		var way := dir.rotated(angle)
		canvas.draw_dashed_line(pos + way * 14.0, pos + way * (24.0 + 50.0 * part), _edge(WARN, part), _thick(part), 4.0)


## Largura do golpe dado com o corpo.
static func _wide(e: Dictionary) -> float:
	return float(e.def.get("strike", e.def.get("radius", 8))) * 2.0


## Vulto de quem vai aparecer ali.
static func _ghost(canvas: CanvasItem, pos: Vector2, part: float) -> void:
	var tone := Color(GHOST, 0.25 + 0.4 * part)
	canvas.draw_circle(pos + Vector2(0, -14), 3.0, tone)
	canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-3, -11), pos + Vector2(3, -11), pos + Vector2(5, 0), pos + Vector2(-5, 0)]), tone)
	canvas.draw_arc(pos, 4.0 + 10.0 * part, 0.0, TAU, 24, Color(GHOST, 0.9), 1.0)


## O que o perfil está fazendo, em cima da cabeça: desenho, além da cor.
static func mood(canvas: CanvasItem, e: Dictionary, now: float) -> void:
	var top: Vector2 = (e.pos + Vector2(0, -28.0 - float(e.def.get("radius", 8)))).floor()
	match e.get("mood", ""):
		"furia":
			for i in 3:
				var rise := fmod(now * 1.6 + i / 3.0, 1.0)
				canvas.draw_rect(Rect2((e.pos + Vector2(-7 + i * 7, -14.0 - 16.0 * rise)).floor(), Vector2(3, 3)), Color("ff6e3a", 1.0 - rise))
		"roubo":
			canvas.draw_circle(top, 5.0, Color("1b1424"))
			canvas.draw_circle(top, 4.0, Color("b5793c"))
			canvas.draw_rect(Rect2(top + Vector2(-1, -2), Vector2(2, 4)), Color("ffcb54"))
		"fuga":
			for side: int in [-1, 1]:
				canvas.draw_rect(Rect2(top + Vector2(side * 7 - 1, 4 + int(now * 8.0) % 3), Vector2(2, 4)), Color("6fb7ee"))
		"ordem":
			canvas.draw_rect(Rect2(top + Vector2(-2, -6), Vector2(4, 11)), Color("1b1424"))
			canvas.draw_rect(Rect2(top + Vector2(-1, -5), Vector2(2, 6)), SPARK)
			canvas.draw_rect(Rect2(top + Vector2(-1, 2), Vector2(2, 2)), SPARK)
		"area":
			canvas.draw_arc(top, 4.0, now * 6.0, now * 6.0 + 4.5, 10, ROOT, 2.0)
		"laco":  # a linha por onde o fio vai puxar
			var from: Vector2 = e.pos + Vector2(0, -4)
			var blink := 0.6 + 0.4 * sin(now * 18.0)
			canvas.draw_line(from, from + e.dir * 104.0, Color(THREAD, 0.25), DungeonQuirks.ROPE * 2.0)
			canvas.draw_dashed_line(from, from + e.dir * 104.0, Color(THREAD, blink), 2.0, 5.0)
		"aberto":  # estrelas e seta para baixo: é a hora de bater
			var dip := 2.0 * sin(now * 10.0)
			canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -8 + dip), top + Vector2(6, -8 + dip), top + Vector2(0, dip)]), SPARK)
		"escudo":
			var around: Vector2 = e.pos + Vector2(0, -12)
			var wide := 22.0 + float(e.def.get("radius", 8))
			canvas.draw_circle(around, wide, Color("5fe0ff", 0.12))
			for i in 6:
				canvas.draw_arc(around, wide, TAU * i / 6.0 + now, TAU * i / 6.0 + now + 0.7, 8, Color("5fe0ff", 0.9), 2.0)
		"some":
			for i in 3:
				var rise := fmod(now * 1.2 + i / 3.0, 1.0)
				canvas.draw_circle((e.pos + Vector2(-5 + i * 5, -14.0 * rise)).floor(), 3.0 + 3.0 * rise, Color("b9b3c7", 0.55 * (1.0 - rise)))
		"busca":
			canvas.draw_arc(top, 3.0, 0.0, TAU, 12, SPARK, 1.0)
			canvas.draw_line(top + Vector2(2, 2), top + Vector2(5, 5), SPARK, 2.0)


## O mímico parado: uma caixa igual às outras, que pisca de vez em quando.
static func disguise(canvas: CanvasItem, e: Dictionary, now: float) -> void:
	var size := Vector2(CRATE.get_width() / 2.0, CRATE.get_height())
	var corner: Vector2 = (e.pos + Vector2(-size.x / 2.0, 8.0 - size.y)).floor()
	canvas.draw_texture_rect_region(CRATE, Rect2(corner, size), Rect2(Vector2.ZERO, size))
	if fmod(now + hash(e.id) % 30 / 10.0, 3.0) < 0.35:
		for side: int in [-3, 2]:
			canvas.draw_rect(Rect2((e.pos + Vector2(side, -2)).floor(), Vector2(2, 2)), WARN)


static func hazard(canvas: CanvasItem, h: Dictionary, now: float) -> void:
	if KingArt.hazard(canvas, h, now):
		return
	if h.kind == "espinhos":
		var rising: bool = h.delay > 0.0 and h.delay < RoomChallenge.SPIKE_WARN
		if rising:
			_disc(canvas, h.pos, h.radius, 1.0 - h.delay / RoomChallenge.SPIKE_WARN, WARN)
		_stamp(canvas, "espinhos", 32, 2 if h.delay <= 0.0 else int(rising), h.pos, 32.0, Color.WHITE)
	elif h.kind == BossHeralds.LEAVES_KIND:
		_leftover(canvas, h, now)
	elif h.kind == "vulto" and h.delay > 0.0:
		var near: float = 1.0 - h.delay / h.warn
		_disc(canvas, h.pos, h.radius, near, GHOST)
		_ghost(canvas, h.pos, near)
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
		_disc(canvas, h.pos, h.radius, 1.0 - h.delay / h.warn, ROOT if h.kind == "raiz" else (THREAD if h.kind == "fio" else WARN))
	elif h.kind == "onda":
		var crest := EnemyCombat.wave_radius(h)
		var fade: float = clampf(h.left / h.span * 1.6, 0.2, 1.0)
		canvas.draw_arc(h.pos, crest, 0.0, TAU, 48, Color(SPARK, 0.9 * fade), 3.0)
		canvas.draw_arc(h.pos, maxf(1.0, crest - 4.0), 0.0, TAU, 48, Color(WARN, 0.5 * fade), 3.0)
	elif h.kind.begins_with("runa_"):  # pise na acesa; as outras esperam a vez
		var lit: bool = h.kind.ends_with("_on")
		var tone := Color("5fe0ff") if lit else Color("56617a")
		if lit:
			canvas.draw_circle(h.pos, h.radius + 2.0 * sin(now * 6.0), Color(tone, 0.25))
		canvas.draw_arc(h.pos, h.radius, 0.0, TAU, 28, Color(tone, 0.95 if lit else 0.6), 2.0 if lit else 1.0)
		for i in int(h.kind.get_slice("_", 1)):  # tantos riscos quanto o número dela
			canvas.draw_rect(Rect2((h.pos + Vector2(-6 + i * 5, -5)).floor(), Vector2(3, 10)), tone)
	elif h.kind == "fio":  # fios esticados de lado a lado
		for i in 5:
			var way: Vector2 = Vector2.from_angle(TAU * i / 10.0 + 0.3) * h.radius
			canvas.draw_line(h.pos - way, h.pos + way, Color(THREAD, clampf(h.left / h.span * 2.0, 0.0, 1.0)), 1.0)
	elif h.kind == "raiz":
		for i in 7:  # raízes saindo do chão
			var at: Vector2 = h.pos + Vector2.from_angle(TAU * i / 7.0) * h.radius * (0.35 + 0.45 * (i % 2))
			var tall := 9.0 * clampf(h.left / h.span * 2.0, 0.0, 1.0)
			canvas.draw_line(at, at + Vector2(2 if i % 2 == 0 else -2, -tall), Color("1b1424"), 4.0)
			canvas.draw_line(at, at + Vector2(2 if i % 2 == 0 else -2, -tall), Color("7a5230"), 2.0)


## Elemento que um mob deixou no chão: brasas da cor dele subindo de um aro que
## pisca, para ler como coisa boa de pisar.
static func _leftover(canvas: CanvasItem, h: Dictionary, now: float) -> void:
	var colors: Array = LEFT.get(h.element, LEFT.fogo)
	var seen: float = 1.0 if h.left > 3.0 or fmod(now * 4.0, 1.0) < 0.6 else 0.35  # pisca antes de sumir
	canvas.draw_circle(h.pos, h.radius, Color(colors[1], 0.25 * seen))
	canvas.draw_arc(h.pos, h.radius + 2.0 * sin(now * 5.0), 0.0, TAU, 28, Color(colors[0], 0.9 * seen), 1.0)
	for i in 5:
		var rise := fmod(now * 1.3 + i * 0.37, 1.0)
		var at: Vector2 = (h.pos + Vector2(-8 + i * 4, 2.0 - 13.0 * rise)).floor()
		canvas.draw_rect(Rect2(at - Vector2.ONE, Vector2(4, 4)), Color(OUTLINE_TONE, (1.0 - rise) * seen))
		canvas.draw_rect(Rect2(at, Vector2(2, 2)), Color(colors[i % 2], (1.0 - rise * 0.6) * seen))


## Quem pisou no elemento: duas brasas rodando em volta enquanto durar.
static func lent(canvas: CanvasItem, pos: Vector2, element: String, now: float) -> void:
	var colors: Array = LEFT.get(element, LEFT.fogo)
	for i in 3:
		var at := (pos + Vector2(0, -7) + Vector2.from_angle(TAU * i / 3.0 + now * 4.0) * Vector2(12, 6)).floor()
		canvas.draw_rect(Rect2(at - Vector2.ONE, Vector2(4, 4)), OUTLINE_TONE)
		canvas.draw_rect(Rect2(at, Vector2(2, 2)), colors[i % 2])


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
			var at: Vector2 = e.pos + Vector2(0, -19) + Vector2.from_angle(TAU * i / 3.0 + now * 6.0) * Vector2(9, 3)
			canvas.draw_rect(Rect2(at.floor(), Vector2(2, 2)), Color("ffcb54"))


## No fim do aviso a borda clareia e engrossa: dá para ler sem depender da cor.
static func _edge(color: Color, part: float) -> Color:
	return Color(SPARK, 0.95) if part >= NOW else Color(color, 0.8)


static func _thick(part: float) -> float:
	return 2.0 if part >= NOW else 1.0


static func _disc(canvas: CanvasItem, pos: Vector2, radius: float, part: float, color: Color) -> void:
	canvas.draw_circle(pos, radius * clampf(part, 0.0, 1.0), Color(color, 0.22))
	canvas.draw_arc(pos, radius, 0.0, TAU, 36, _edge(color, part), _thick(part))


static func _slice(canvas: CanvasItem, pos: Vector2, angle: float, arc: float, reach: float, part: float) -> void:
	canvas.draw_colored_polygon(_fan(pos, angle, arc, reach * maxf(0.2, part)), Color(WARN, 0.25))
	var edge := _fan(pos, angle, arc, reach)
	edge.append(pos)
	canvas.draw_polyline(edge, _edge(WARN, part), _thick(part))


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
	canvas.draw_polyline(PackedVector2Array([pos - side, pos - side + tip, pos + side + tip, pos + side, pos - side]), _edge(WARN, part), _thick(part))
