class_name KingArt
extends RefCounted
## Módulo 09 — corpo e golpes do Rei do Jokenpô (scripts/enemies/rei_jokenpo.gd). A
## folha muda com a mão da rodada; a coluna, com a pose. Só lê estado.

const SHEETS := "res://assets/enemies/rei_jokenpo/%s.png"
const EFFECTS := "res://assets/effects/jo/%s.png"
const COLUMNS := {"vazio": 9, "tesoura": 9, "pedra": 16, "papel": 15, "jokenpo": 10}
const HAND_COLUMN := {"pedra": 6, "papel": 7, "tesoura": 8}
## Colunas de cada momento: as de preparar se alternam; a do golpe fica até a pose mudar.
const POSES := {
	"vazio": {"prepara": [6, 6], "golpe": [7, 7], "preso": [8, 8]},
	"tesoura": {"prepara": [6, 6], "golpe": [7, 7], "preso": [8, 8]},
	"pedra": {"prepara": [10, 10], "golpe": [11, 11], "meteoro_prepara": [13, 14], "meteoro_golpe": [15, 15]},
	"papel": {"prepara": [12, 13], "golpe": [14, 14]},
}
const RED := Color("ff5a4a")
const WINE := Color("d0445c")
const DARK := Color("1b1424")
const PALE := Color("fff1a6")
const ROCK := Vector2(28, 34)
static var _art := {}  # guarda a textura: o desenho acontece depois, e solta ela já teria sumido

const FALL_S := 0.45  # quanto o meteoro leva do alto até a marca


static func is_king(e: Dictionary) -> bool:
	return e.type == ReiJokenpo.TYPE


## Durante a Dobradura nada além da sombra pode entregar o verdadeiro.
static func hiding(e: Dictionary) -> bool:
	return is_king(e) and (ReiJokenpo.is_copy(e) or (e.attack == "dobradura" and e.pose != "cansado"))


static func pose(body: Sprite2D, e: Dictionary, now: float) -> void:
	var moving: bool = body.position.distance_squared_to(e.pos) > 0.01
	if moving:
		body.set_meta("walked", now)
	body.position = e.pos
	body.flip_h = false
	var name: String = "vazio" if e.hand in ["", "tres"] else e.hand
	var column := 0
	if e.pose == "joken":
		name = "jokenpo"
		column = _joken_column(e)
	elif POSES[name].has(e.pose):
		var poses: Dictionary = POSES[name]
		column = poses.get(e.attack + "_" + e.pose, poses[e.pose])[int(now * 6.0) % 2]
	elif now - float(body.get_meta("walked", -1.0)) < 0.12:
		column = 2 + int(now * 8.0) % 4
	else:
		column = int(now * 2.0) % 2
	body.frame = 0  # antes de mudar as colunas, para o quadro nunca passar do fim
	body.texture = load(SHEETS % name)
	body.vframes = 4
	body.hframes = COLUMNS[name]
	body.frame = _row(e.dir) * body.hframes + column
	body.offset = Vector2(0, 4.0 - body.texture.get_height() / 8.0)
	if e.pose == "cansado":
		body.offset.y += roundf(absf(sin(now * 5.0)))  # ofegante


## Jo (0 e 1), ken (2 e 3), a mão fecha (4), abre (5) e mostra o que saiu.
static func _joken_column(e: Dictionary) -> int:
	var part := clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)
	if HAND_COLUMN.has(e.hand):
		return HAND_COLUMN[e.hand]
	return mini(int(part / 0.7 * 6.0), 5)


static func _row(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y):
		return 2 if dir.x > 0.0 else 3
	return 0 if dir.y >= 0.0 else 1


## Sombra do Rei. As cópias não têm: é a dica de quem é o verdadeiro.
static func shadow(canvas: CanvasItem, e: Dictionary) -> void:
	if ReiJokenpo.is_copy(e):
		return
	canvas.draw_set_transform(e.pos + Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
	canvas.draw_circle(Vector2.ZERO, 19.0, Color(0.05, 0.02, 0.06, 0.7))
	canvas.draw_set_transform(Vector2.ZERO)


## Os golpes no chão. false se o perigo não é dele.
static func hazard(canvas: CanvasItem, h: Dictionary, now: float) -> bool:
	if h.kind not in ["rocha", "meteoro", "corte", "retalho", "fila", "lamina"]:
		return false
	var part := clampf(1.0 - h.delay / maxf(0.01, h.warn), 0.0, 1.0)
	var gone := clampf(1.0 - h.left / maxf(0.01, h.span), 0.0, 0.999)
	var falling: bool = h.delay > 0.0
	match h.kind:
		"rocha":
			if falling:
				EnemyArt._disc(canvas, h.pos, h.radius, part, RED)
				canvas.draw_line(h.pos + Vector2(-6, 2), h.pos + Vector2(1, -2), Color(DARK, part), 1.0)
				canvas.draw_line(h.pos + Vector2(1, -2), h.pos + Vector2(7, 3), Color(DARK, part), 1.0)
			else:
				canvas.draw_circle(h.pos, h.radius * 0.8, Color(DARK, 0.45 * (1.0 - gone)))
				_frame(canvas, "pilar", 5, mini(4, int(gone * 6.0)), h.pos + Vector2(0, -11), ROCK)
		"meteoro":
			if falling:
				canvas.draw_circle(h.pos, h.radius * (0.35 + 0.65 * part), Color(0.05, 0.02, 0.06, 0.25 + 0.4 * part))
				canvas.draw_arc(h.pos, h.radius, 0.0, TAU, 36, EnemyArt._edge(RED, part), EnemyArt._thick(part))
			else:
				canvas.draw_circle(h.pos, h.radius * 0.8, Color(DARK, 0.5 * (1.0 - gone)))
				canvas.draw_arc(h.pos, h.radius * (0.6 + 0.4 * gone), 0.0, TAU, 36, Color("ff8a3a", 1.0 - gone), 3.0)
				_frame(canvas, "impacto_rei", 4, int(gone * 4.0), h.pos + Vector2(0, -8), Vector2(96, 96))
		"corte":
			_cut(canvas, h.pos, h.way, h.radius, falling, part, gone, now)
		"lamina":  # metade do Tesourão: espera na ponta e atravessa girando
			_cut(canvas, h.pos, h.way, h.radius * 0.7, falling, part, gone, now)
		"retalho":
			if falling:
				EnemyArt._disc(canvas, h.pos, h.radius, part, RED)
			for i in 9:
				var way := Vector2.from_angle(PI * i / 9.0 + 0.2)
				var side: Vector2 = way.orthogonal() * h.radius * (0.55 * sin(i * 2.7))
				var half: Vector2 = way * sqrt(maxf(1.0, h.radius * h.radius - side.length_squared()))
				if falling:
					canvas.draw_line(h.pos + side - half, h.pos + side - half + half * 2.0 * part, Color(WINE, 0.55), 1.0)
				else:
					_cut(canvas, h.pos + side, half, 5.0, false, 1.0, clampf(gone * 1.3 - i * 0.03, 0.0, 0.999), now)
		"fila":
			if falling:
				canvas.draw_set_transform(h.pos, h.way.angle())
				var lane := Rect2(-h.way.length(), -h.radius - 1.0, h.way.length() * 2.0, h.radius * 2.0 + 2.0)
				canvas.draw_rect(lane, Color(RED, 0.08 + 0.14 * part))
				for y: float in [lane.position.y, lane.end.y]:
					canvas.draw_dashed_line(Vector2(lane.position.x, y), Vector2(lane.end.x, y), EnemyArt._edge(RED, part), 1.0, 5.0)
				canvas.draw_set_transform(Vector2.ZERO)
	return true


## Pontilhado no aviso; no golpe, uma lâmina que afina nas pontas e some.
static func _cut(canvas: CanvasItem, pos: Vector2, way: Vector2, width: float, falling: bool, part: float, gone: float, now: float) -> void:
	if falling:
		canvas.draw_line(pos - way, pos + way, Color(RED, 0.1 + 0.12 * part), width * 2.0)
		canvas.draw_dashed_line(pos - way, pos + way, EnemyArt._edge(RED, part), EnemyArt._thick(part), 6.0)
		var at := pos - way + way * 2.0 * fmod(now * 1.5, 1.0)  # um brilho corre pela linha
		canvas.draw_circle(at, 2.0, PALE)
		return
	var side: Vector2 = way.orthogonal().normalized() * width * (1.0 - gone)
	for layer: Array in [[1.5, DARK], [1.0, WINE], [0.45, Color.WHITE]]:
		var wide: Vector2 = side * float(layer[0])
		if wide.length() > 0.3:
			canvas.draw_colored_polygon(PackedVector2Array([pos - way, pos + wide, pos + way, pos - wide]), Color(layer[1], 1.0 - gone * 0.5))


## O punho em chamas, por cima dos corpos.
static func falling(canvas: CanvasItem, h: Dictionary) -> void:
	if h.kind == "lamina":
		_half(canvas, h)
		return
	if h.kind != "meteoro" or h.delay <= 0.0 or h.delay > FALL_S:
		return
	var art := _effect("meteoro")
	var size := art.get_size() * 1.5
	var high: float = h.delay / FALL_S
	canvas.draw_texture_rect(art, Rect2((h.pos + Vector2(-size.x / 2.0, 10.0 - size.y - 210.0 * high)).round(), size), false)


## Cada metade do Tesourão no caminho dela.
static func _half(canvas: CanvasItem, h: Dictionary) -> void:
	var gone := clampf(1.0 - h.left / maxf(0.01, h.span), 0.0, 1.0)
	var at: Vector2 = h.pos - h.way
	if h.delay > 0.0:  # treme mais perto da hora
		at += h.way.orthogonal().normalized() * sin(h.delay * 60.0) * 1.5 * (1.0 - h.delay / h.warn)
	else:
		at += h.way * 2.0 * minf(1.0, gone * 1.6)
	var art := _effect("meia_tesoura")
	canvas.draw_set_transform(at + Vector2(0, -6), h.way.angle())
	canvas.draw_texture(art, -art.get_size() / 2.0)
	canvas.draw_set_transform(Vector2.ZERO)


## Quadro de um subchefe da Corte, ou -1 para o andar de sempre.
static func court_frame(e: Dictionary, now: float) -> int:
	match e.pose:
		"prepara": return 4
		"golpe": return 5 if e.type != "pedregao" else 4
		"bola": return 6 if e.type == "papelao" else 5 + int(now * 14.0) % 2
		"cansado": return 0
	return -1


static func _effect(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load(EFFECTS % name)
	return _art[name]


static func plane() -> Texture2D:
	return _effect("aviao")


static func _frame(canvas: CanvasItem, name: String, frames: int, frame: int, at: Vector2, size: Vector2) -> void:
	var art := _effect(name)
	var cell := Vector2(art.get_width() / float(frames), art.get_height())
	canvas.draw_texture_rect_region(art, Rect2((at - size / 2.0).round(), size), Rect2(Vector2(frame * cell.x, 0), cell))


static func show_fact(on: Node2D, fact: Dictionary) -> bool:
	match fact.fx:
		"rei_mao":
			JoArt.effect(on, "brilho", fact.pos + Vector2(0, -28), 14.0, 0.0, false, 1.4)
		"quebrou":
			JoArt.effect(on, "impacto", fact.pos + Vector2(0, -16), 12.0, 0.0, false, 1.6)
			JoArt.effect(on, "folhas" if fact.hand == "papel" else "brilho", fact.pos + Vector2(0, -16), 12.0, 0.0, false, 1.4)
		"parte", "junta":
			JoArt.effect(on, "brilho", fact.pos + Vector2(0, -12), 14.0, 0.0, false, 1.2)
		"rocha", "corte", "retalho", "fila", "lamina":
			pass  # o próprio perigo mostra; o evento é para o som
		_:
			return false
	return true
