class_name EntrosaArt
extends RefCounted
## Módulo 09 — corpo, falas e golpes do Entrosa (scripts/enemies/entrosa.gd). Só lê
## estado. O corpo tem 96 pontos e entra pela metade, com o ponto fino dos jogadores.

const SHEET := preload("res://assets/enemies/entrosa/entrosa.png")
const HAND := preload("res://assets/effects/entrosa/maozona.png")
const CROWD := preload("res://assets/effects/entrosa/roda.png")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const DUO := preload("res://assets/effects/entrosa/olorff_duplo.png")   # 0 a 3 parado, alto, voo, desce, cravado
const COLUMNS := 8
const CROWD_ROWS := 14
## Quadros da folha: 0 a 3 dança, 4 a 7 corrida e os de um quadro só.
const POSES := {"chama": 13, "toca": 13, "enjoo": 10, "vomita": 11, "caido": 12, "selfie": 14, "triste": 15, "chora": 15,
	"traido": 15, "devolve": 15, "cade": 15, "convida": 8, "zerado": 8, "abraco": 13, "vacuo": 15}
const LINES := {
	"pedido:chama": "Aceita, vai!", "pedido:grude": "ELE ACEITOU!", "pedido:vacuo": "Visualizou e não respondeu...",
	"pedido:abraco": "Vem cá, abraço!", "time:chama": "Mudei: sou do SEU time!", "time:aliado": "A gente contra ele!",
	"toca:chama": "Toca aqui, parceiro!", "toca:toca": "Toca aqui, parceiro!", "junto:chama": "Pulseirinha da amizade!",
	"junto:enjoo": "Peraí... segura que vem...", "junto:zerado": "Ufa. Tô zerado!", "empresta:chama": "Me empresta aí rapidinho?",
	"empresta:danca": "É assim que usa, né?!", "rodinha:chama": "Todo mundo juntinho!", "rodinha:selfie": "Olha a foto! Digam AMIGOOO!",
	"chora": "Era só ter aceitado...", "traido": "Isso é jeito de tratar amigo?", "devolve": "Eu ia devolver...",
	"cade": "Ué... cadê você na foto?", "toca:caido": "Que mão forte, hein..."}
const INK := Color("1a1024")
const PAPER := Color("fffaf0")
const GOLD := Color("ffd23f")
const GREEN := Color("6fe04b")
const RED := Color("ff5a5a")
const SKY := Color("4fc3ff")
const HEART := Color("ff4d6d")
const HEART_ROWS := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
const BEADS := [Color("ff5a5a"), Color("ffd23f"), Color("6fe04b"), Color("4fc3ff"), Color("b57bff"), Color("ff9a3c")]
const CHAPTERS := {"pedido:grude": [[0.0, "ELE ACEITOU!"], [0.9, "Agora é pra sempre, viu?"], [2.7, "Tá indo aonde? Vou junto!"]]}
const KINDS := ["aceitar", "recusar", "garrafada", "maozona", "jato", "vomito", "giro", "abraco", "roda", "flash"]


## O que este aparelho já viu de cada um: desde quando está na pose e no golpe, de onde
## saltou, a arma que pegou e onde anda o cavaleiro. É só desenho.
static var _seen := {}


static func _watch(e: Dictionary, now: float) -> Dictionary:
	var m: Dictionary = _seen.get(e.id, {})
	if m.is_empty() or now < float(m.now):
		m = {"pose": "", "at": now, "act": "", "act_at": now, "pos": e.pos, "from": e.pos, "jump": -9.0, "knight": Vector2.INF, "item": {}, "friend": "", "poke": -9.0, "hp": e.hp}
		_seen[e.id] = m
	if m.pose != e.pose:
		if e.pose == "chama":
			m.act_at = now
		m.pose = e.pose
		m.at = now
	m.act = e.attack
	if e.pos.distance_to(m.pos) > 24.0:  # foi jogado longe: o corpo voa até lá
		m.from = m.pos
		m.jump = now
	m.pos = e.pos
	m.now = now
	if e.hand != "":
		m.friend = e.hand
	return m


## Há quanto tempo ele começou o golpe.
static func act_age(e: Dictionary) -> float:
	var m: Dictionary = _seen.get(e.id, {})
	return 99.0 if m.is_empty() else float(m.now) - float(m.act_at)


static func _age(m: Dictionary) -> float:
	return float(m.now) - float(m.at)


## Alguém tentou bater no aliado.
static func poked(e: Dictionary) -> void:
	if _seen.has(e.id):
		_seen[e.id].poke = _seen[e.id].now


static func pose(body: Sprite2D, e: Dictionary, now: float) -> void:
	if body.position.distance_squared_to(e.pos) > 0.01:
		body.set_meta("walked", now)
	var m := _watch(e, now)
	var fly := clampf((now - float(m.jump)) / 0.45, 0.0, 1.0)
	body.position = (m.from as Vector2).lerp(e.pos, fly) + Vector2(0, -sin(fly * PI) * 16.0) if fly < 1.0 else e.pos
	body.frame = 0
	body.texture = SHEET
	body.hframes = COLUMNS
	body.vframes = 2
	body.offset = Vector2(0, -40)
	body.scale *= 0.5
	body.flip_h = e.dir.x < 0.0
	var walking: bool = now - float(body.get_meta("walked", -1.0)) < 0.12
	if e.pose == "danca" or (e.pose == "aliado" and not walking):
		body.frame = int(now * 7.0) % 4
	elif e.pose == "chama" and e.attack in ["pedido", "toca", "empresta", "convite"]:
		body.frame = 13 if int(now * 4.0) % 2 else 8
	elif e.pose == "chama" and e.attack == "rodinha":
		body.frame = int(now * 7.0) % 4
	elif POSES.has(e.pose) and not (e.pose == "caido" and fly < 0.7):
		body.frame = POSES[e.pose]
		if e.pose == "enjoo":
			body.offset.x = 3.0 * (int(now * 20.0) % 2)
	elif walking or e.pose in ["grude", "aliado", "entra", "corre"]:
		body.frame = 4 + int(now * 9.0) % 4
	else:
		body.frame = int(now * 5.0) % 4


## O que ele fala agora, ou vazio.
static func line(e: Dictionary, age := 0.0) -> String:
	var key := "%s:%s" % [e.attack, e.pose]
	var said: String = LINES.get(key, LINES.get(e.pose, ""))
	for part: Array in CHAPTERS.get(key, []):
		if age >= float(part[0]):
			said = part[1]
	return said


## Por cima dos corpos: a pulseira, o cavaleiro, a arma emprestada, os corações e o balão.
static func over(on: CanvasItem, e: Dictionary, combat: GameModule, world: GameModule, now: float) -> void:
	if e.state == combat.State.DEFEATED:
		_seen.erase(e.id)
		return
	var m := _watch(e, now)
	var age := _age(m)
	var hazards: Array = combat.brain.combat.hazards
	var friend: Vector2 = world.actor(m.friend).get("position", Vector2.INF) if m.friend != "" else Vector2.INF
	var top: Vector2 = e.pos + Vector2(0, -44)
	if e.attack == "junto" and friend != Vector2.INF and e.pose in ["enjoo", "vomita", "zerado", "chama", "caido"] and (e.pose != "chama" or age > 0.5):
		var hand: Vector2 = e.pos + (Vector2(-5, -7) if e.pose == "caido" else Vector2(-8, -17))
		var taut: bool = e.pose == "caido" or (e.pose == "zerado" and friend.distance_to(e.pos) > float(Entrosa.rules().junto.rope) - 4.0)
		_rope(on, friend + Vector2(3, -5), hand, not taut)
		if taut and (e.pose == "zerado" or age < 0.5):
			_word(on, friend + Vector2(0, -24), "PUXA!", GOLD)
	if e.pose == "vomita":
		_stream(on, e, hazards, now)
	if e.attack == "empresta":
		_borrowed(on, e, m, combat, friend, age, now)
	if e.attack == "time":
		_knight(on, e, m, combat, hazards, now)
	match e.pose:
		"aliado":
			_tag(on, top + Vector2(0, -2), "ALIADO?", SKY)
		"grude":
			for i in 5:
				var rise := fposmod(now * 0.8 + i / 5.0, 1.0)
				heart(on, e.pos + Vector2(sin(i * 2.4) * 17.0, -14.0 - rise * 28.0), Color(HEART, 1.0 - rise))
			if age < 0.9 and friend != Vector2.INF:
				on.draw_set_transform(friend + Vector2(0, -24.0 - age * 9.0), 0.0, Vector2.ONE * 1.6)
				heart(on, Vector2.ZERO, HEART)
				on.draw_set_transform(Vector2.ZERO)
		"caido", "traido":
			if e.pose == "caido" and now - float(m.jump) > 0.4:
				for i in 4:
					var at := Vector2.from_angle(now * 4.0 + i * PI / 2.0) * Vector2(12, 4)
					on.draw_rect(Rect2((e.pos + Vector2(8, -22) + at).round(), Vector2(2, 2)).grow(0.5), INK)
					on.draw_rect(Rect2((e.pos + Vector2(8, -22) + at).round(), Vector2(2, 2)), GOLD)
			_word(on, e.pos + Vector2(0, -34 if e.pose == "caido" else 12), "GUARDA ABERTA!", GREEN)
		"chora":
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var fall := fposmod(now * 1.6 + i / 3.0, 1.0)
					var at: Vector2 = e.pos + Vector2(side * (5.0 + fall * 13.0), -29.0 - sin(fall * PI) * 7.0 + fall * 26.0)
					on.draw_rect(Rect2(at.round(), Vector2(2, 3)).grow(0.5), Color("2f7fb0"))
					on.draw_rect(Rect2(at.round(), Vector2(2, 3)), SKY)
	if e.pose == "devolve" and age < 0.6:
		_word(on, e.pos + Vector2(-14, 6), "POU!", GOLD, 16)
	if e.attack == "toca" and e.pose == "caido" and age < 1.2:
		_five(on, (friend if friend != Vector2.INF else m.from) as Vector2, e.pos, age)
	var said := line(e, age)
	for part: Array in CHAPTERS.get("%s:%s" % [e.attack, e.pose], []):
		if age >= float(part[0]):
			m["said_at"] = float(part[0])
	var spoken: float = age - float(m.get("said_at", 0.0) if e.pose == "grude" else 0.0)
	if e.pose == "aliado":
		spoken = age
		if now - float(m.poke) < 1.6:
			said = "Ô! Amigo não bate!"
			spoken = 9.0
	if e.attack == "toca" and e.pose == "caido" and age < 0.7:
		said = ""
	elif e.attack == "toca" and e.pose == "toca":
		spoken = 9.0
	if (e.pose == "caido" and e.attack != "toca") or (e.pose == "selfie" and age > 1.9):  # depois só a contagem
		said = ""
	if said != "":
		balloon(on, top + Vector2(0, -8 if e.pose != "aliado" else -14), said, spoken)


## A espada sai da mão do amigo, gira em volta dele e volta no soco.
static func _borrowed(on: CanvasItem, e: Dictionary, m: Dictionary, combat: GameModule, friend: Vector2, age: float, now: float) -> void:
	if e.pose == "danca" and e.hand != "":
		m.item = combat.held(e.hand)
	if (m.item as Dictionary).is_empty() or friend == Vector2.INF:
		return
	var art := WeaponArt.texture("mao", combat._forge().stats(m.item))
	var spot := Vector2.INF
	var turn := 0.0
	if e.pose == "danca":
		var raised: Vector2 = e.pos + Vector2(13, -38)
		if age < 0.4:
			spot = friend.lerp(raised, age / 0.4) + Vector2(0, -8 - sin(age / 0.4 * PI) * 15.0)
			turn = age / 0.4 * TAU * 2.0
		elif age < 0.8:
			spot = raised
		else:
			var a := (age - 0.8) * 9.0
			spot = e.pos + Vector2(cos(a) * 24.0, -18.0 + sin(a) * 13.0)
			turn = a + PI / 4.0
			for ink: Array in [[4.0, Color(1, 1, 1, 0.35)], [2.0, Color.WHITE]]:
				on.draw_set_transform(e.pos + Vector2(0, -18), 0.0, Vector2(1, 0.62))
				on.draw_arc(Vector2.ZERO, 29.0, a - 1.75, a, 16, ink[1], ink[0])
				on.draw_set_transform(Vector2.ZERO)
	elif e.pose == "devolve" and age < 0.4:
		spot = (e.pos as Vector2).lerp(friend, age / 0.4) + Vector2(0, -14 - sin(age / 0.4 * PI) * 20.0)
		turn = age / 0.4 * TAU * 2.0
	if spot != Vector2.INF:
		on.draw_set_transform(spot, turn, Vector2.ONE * 1.25)
		on.draw_texture(art, -art.get_size() / 2.0)
		on.draw_set_transform(Vector2.ZERO)


## O Olorff, de duas garrafas: espera ao lado da pista e salta em cima da marca.
static func _knight(on: CanvasItem, e: Dictionary, m: Dictionary, combat: GameModule, hazards: Array, now: float) -> void:
	var room: Dictionary = combat.room_of(e.id)
	var middle: Vector2 = VillageMap.center_of(room.rect.get_center()) if not room.is_empty() else e.pos
	var rest: Vector2 = middle + Vector2(100, 12)
	if m.knight == Vector2.INF or act_age(e) < 0.02:
		m.knight = rest
	var show := clampf(act_age(e) / 0.35, 0.0, 1.0)
	var over_: bool = e.pose not in ["chama", "aliado"]
	if over_:
		show = 1.0 - clampf((_age(m) - 1.2) / 0.5, 0.0, 1.0)
	if show <= 0.0 or e.pose == "":
		return
	var h := {}
	for one: Dictionary in hazards:
		if one.kind == "garrafada":
			h = one
	var frame := int(now * 4.0) % 4
	var at: Vector2 = m.knight
	var high := 0.0
	var left := true
	if not h.is_empty():
		left = h.pos.x < rest.x
		var land: Vector2 = h.pos + Vector2(46.0 if left else -46.0, 4.0)
		if h.delay > 0.0:
			var jump := clampf(1.0 - h.delay / 0.38, 0.0, 1.0)
			if h.delay < 1.0:
				frame = 4
				if jump == 0.0:
					balloon(on, at + Vector2(-34, -78), "CHEGA!")
			if jump > 0.0:
				var from: Vector2 = at
				frame = 4 if jump < 0.6 else 5
				at = from.lerp(land, smoothstep(0.0, 1.0, jump))
				high = sin(jump * PI) * 34.0
				for i in 3:  # o vulto do salto
					var back := maxf(0.0, jump - 0.13 * (i + 1))
					_duo(on, from.lerp(land, smoothstep(0.0, 1.0, back)), frame, left, sin(back * PI) * 34.0, Color(1.0, 0.45, 0.5, 0.34 - i * 0.1))
		else:
			m.knight = land
			at = land
			frame = 6
	else:
		m.knight = (m.knight as Vector2).lerp(rest, 0.12)
		if (m.knight as Vector2).distance_to(rest) > 6.0:
			at = m.knight
			high = 3.0 * absf(sin(now * 14.0))
	on.draw_set_transform(at, 0.0, Vector2(1, 0.3))
	on.draw_circle(Vector2.ZERO, 24.0, Color(0.02, 0.01, 0.04, 0.4 * show))
	on.draw_set_transform(Vector2.ZERO)
	_duo(on, at, frame, left, high, Color(1, 1, 1, show))
	if not h.is_empty() and h.delay <= 0.0:  # o rastro sai das duas garrafas e morre no chão
		var gone := clampf(1.0 - h.left / h.span, 0.0, 1.0)
		var way := -1.0 if left else 1.0
		for ink: Array in [[Color("8a172b"), 9.0, 58.0], [Color("f0485a"), 6.0, 58.0], [Color("ffe0c8"), 2.5, 60.0]]:
			var trail := PackedVector2Array()
			for i in 15:
				var a := lerpf(-2.3 + gone * 1.6, 0.55, i / 14.0)
				trail.append(at + Vector2(way * cos(a) * float(ink[2]), -34.0 + sin(a) * float(ink[2])))
			on.draw_polyline(trail, Color(ink[0], 1.0 - gone), float(ink[1]) * (1.0 - gone * 0.6))


static func _duo(on: CanvasItem, at: Vector2, frame: int, left: bool, high: float, tint: Color) -> void:
	on.draw_set_transform(at - Vector2(0, high), 0.0, Vector2(-0.5 if left else 0.5, 0.5))
	on.draw_texture_rect_region(DUO, Rect2(-160, -220, 320, 320), Rect2(frame % 4 * 320, floorf(frame / 4.0) * 320, 320, 320), tint)
	on.draw_set_transform(Vector2.ZERO)


## O cumprimento devolvido: a mão vai embora e o estalo abre.
static func _five(on: CanvasItem, at: Vector2, to: Vector2, age: float) -> void:
	if age < 0.7:
		var k := age / 0.7
		on.draw_texture_rect(HAND, Rect2((at.lerp(to, k * 0.6) + Vector2(0, -HAND.get_height() / 2.0 - 17.0 - k * 110.0) - Vector2(HAND.get_width() / 4.0, 0)).round(), HAND.get_size() / 2.0), false)
	if age < 0.45:
		var r := 20.0 + 150.0 * age
		_oval(on, at + Vector2(0, -17), r, Color(1, 1, 1, 1.0 - age), 2.5)
		for i in 10:
			var way := Vector2.from_angle(i * PI / 5.0) * Vector2(1, 0.75)
			on.draw_line(at + Vector2(0, -17) + way * r * 0.5, at + Vector2(0, -17) + way * r * 0.9, GOLD, 2.0)
	_word(on, at + Vector2(0, -78.0 - age * 6.0), "NA MOSCA!", GREEN, 16)


## Um jato só, que varre a sala: o ângulo corre entre um golpe e o seguinte.
static func _stream(on: CanvasItem, e: Dictionary, hazards: Array, now: float) -> void:
	var last := {}
	var next := {}
	for h: Dictionary in hazards:
		if h.kind != "jato":
			continue
		if h.delay <= 0.0 and (last.is_empty() or h.left > last.left):
			last = h
		elif h.delay > 0.0 and (next.is_empty() or h.delay < next.delay):
			next = h
	if last.is_empty():
		return
	var way: Vector2 = last.way
	var far: float = way.length() * 2.0 + 14.0
	var angle := way.angle()
	if not next.is_empty():
		var step: float = float(Entrosa.rules().junto.spray) / float(Entrosa.rules().junto.jets)
		var k := clampf(1.0 - next.delay / step, 0.0, 1.0)
		angle = lerp_angle(angle, (next.way as Vector2).angle(), k)
		far = lerpf(far, (next.way as Vector2).length() * 2.0 + 14.0, k)
	_jet(on, e.pos + Vector2(1, -19), e.pos + Vector2.from_angle(angle) * far, 1.0, now)


static func heart(on: CanvasItem, at: Vector2, color: Color) -> void:
	for y in HEART_ROWS.size():
		for x in 7:
			if HEART_ROWS[y][x] == "1":
				on.draw_rect(Rect2(at.round() + Vector2(x - 3, y - 3), Vector2.ONE), color)


static func balloon(on: CanvasItem, at: Vector2, text: String, age := 9.0) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var box := Rect2((at - Vector2(wide / 2.0 + 4.0, 13.0)).round(), Vector2(wide + 8.0, 12.0))
	on.draw_rect(box.grow(1.0), INK)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -1), at + Vector2(4, -1), at + Vector2(0, 5)]), INK)
	on.draw_rect(box, PAPER)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -2), at + Vector2(3, -2), at + Vector2(0, 3)]), PAPER)
	on.draw_string(FONT, box.position + Vector2(4, 9), text.left(int(age * 30.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("2b1a3a"))


static func _tag(on: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	on.draw_rect(Rect2((at - Vector2(wide / 2.0 + 3.0, 9.0)).round(), Vector2(wide + 6.0, 11.0)), INK)
	_word(on, at, text, color)


static func _word(on: CanvasItem, at: Vector2, text: String, color: Color, size := 8) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := (at - Vector2(wide / 2.0, 0)).round()
	for side: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1)]:  # letra de pixel não tem contorno próprio
		on.draw_string(FONT, from + side * (size / 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, color.a))
	on.draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Miçangas coloridas; bamba enquanto ele não está sendo puxado.
static func _rope(on: CanvasItem, from: Vector2, to: Vector2, loose: bool) -> void:
	var last := from
	for i in range(1, 13):
		var part := i / 12.0
		var at := from.lerp(to, part) + Vector2(0, sin(part * PI) * (9.0 if loose else 2.0))
		on.draw_line(last, at, INK, 3.0)
		on.draw_line(last, at, BEADS[i % BEADS.size()], 1.5)
		last = at


static func _oval(on: CanvasItem, at: Vector2, radius: float, color: Color, line_width := 0.0) -> void:
	on.draw_set_transform(at, 0.0, Vector2(1.0, Entrosa.FLAT))
	if line_width > 0.0:
		on.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, color, line_width)
	else:
		on.draw_circle(Vector2.ZERO, radius, color)
	on.draw_set_transform(Vector2.ZERO)


## Os golpes no chão. false se o perigo não é dele.
static func hazard(on: CanvasItem, h: Dictionary, now: float) -> bool:
	if h.kind not in KINDS:
		return false
	var part := clampf(1.0 - h.delay / maxf(0.01, h.warn), 0.0, 1.0)
	var gone := clampf(1.0 - h.left / maxf(0.01, h.span), 0.0, 1.0)
	var coming: bool = h.delay > 0.0
	match h.kind:
		"aceitar", "recusar":
			if not coming:
				return true
			var yes: bool = h.kind == "aceitar"
			var size: float = h.radius * 0.95 + 1.5 * sin(now * 8.0)
			_oval(on, h.pos, size + 1.5, INK)
			_oval(on, h.pos, size, Color("2c8f3a") if yes else Color("a3211c"))
			_oval(on, h.pos, h.radius - 6.0, GREEN if yes else RED, 1.5)
			_word(on, h.pos + Vector2(0, 3), "ACEITAR" if yes else "RECUSAR", Color.WHITE)
		"garrafada", "maozona":
			var red: bool = h.kind == "garrafada"
			if coming:
				_oval(on, h.pos, h.radius, Color(RED, 0.2 + 0.3 * part) if red else Color(0.04, 0.02, 0.06, 0.25 + 0.3 * part))
				_oval(on, h.pos, h.radius, Color("ffb0a0") if red else Color.WHITE, 1.2)
				if red:
					_oval(on, h.pos, h.radius * part, Color(RED, 0.8), 1.2)
				else:  # o anel fecha na hora do cumprimento
					var now_: bool = h.delay <= float(Entrosa.rules().toca.window)
					_oval(on, h.pos, h.radius * (1.0 + 1.4 * (1.0 - part)), GREEN if now_ else GOLD, 2.5)
			else:
				_oval(on, h.pos, h.radius * (0.7 + 0.6 * gone), Color(RED if red else GOLD, 1.0 - gone), 3.0)
				for i in 8:
					var way: Vector2 = Vector2.from_angle(i * PI / 4.0 + 0.3) * Vector2(1, Entrosa.FLAT) * h.radius
					on.draw_line(h.pos + way * (0.5 + 0.5 * gone), h.pos + way * (0.9 + 0.5 * gone), Color(1, 1, 1, 1.0 - gone), 1.5)
		"giro":
			if coming:
				_oval(on, h.pos, h.radius, Color(RED, 0.1 + 0.2 * part))
				_oval(on, h.pos, h.radius, Color("ffb0a0"), 1.2)
				_oval(on, h.pos, h.radius * part, Color(RED, 0.8), 1.2)
			else:
				on.draw_set_transform(h.pos, 0.0, Vector2(1.0, Entrosa.FLAT))
				for i in 3:
					on.draw_arc(Vector2.ZERO, h.radius * (0.7 + 0.13 * i), gone * 9.0 + i * 2.1, gone * 9.0 + i * 2.1 + 1.7, 20, Color(1, 1, 1, 1.0 - gone), 3.0 - i * 0.6)
				on.draw_set_transform(Vector2.ZERO)
		"abraco":
			if coming:
				_oval(on, h.pos, h.radius, Color(HEART, 0.12 + 0.25 * part))
				_oval(on, h.pos, h.radius, Color("ffc0cc"), 1.2)
				_oval(on, h.pos, h.radius * part, HEART, 1.2)
			else:
				for i in 10:
					heart(on, h.pos + Vector2.from_angle(TAU * i / 10.0) * Vector2(1, Entrosa.FLAT) * h.radius * (0.3 + 0.8 * gone) - Vector2(0, 12.0 * gone), Color(HEART, 1.0 - gone))
		"jato":
			if coming:  # por onde ele vai passar: pingos clareando no chão
				var way: Vector2 = h.way
				for i in 7:
					_oval(on, h.pos - way + way * 2.0 * (i + 0.5) / 7.0, 2.0 + i * 0.7, Color(Color("e6f58a"), 0.15 + 0.5 * part))
		"vomito":
			pass  # as poças se juntam numa só: puddles()
		"roda":
			if coming:
				_word(on, h.pos + (h.way as Vector2) * Vector2(1, Entrosa.FLAT) + Vector2(0, 2), "BRECHA", GREEN if int(now * 5.0) % 2 else Color.WHITE)
		"flash":
			if coming:
				var red := int(now * (10.0 if h.delay < 1.0 else 5.0)) % 2 == 0
				var half := Vector2(100, 70).lerp(Vector2(58, 40), smoothstep(0.0, 0.25, part))
				for x: float in [-1.0, 1.0]:
					for y: float in [-1.0, 1.0]:
						var corner: Vector2 = h.pos + Vector2(0, -6) + half * Vector2(x, y)
						on.draw_line(corner, corner - Vector2(x * 12.0, 0), RED if red else Color.WHITE, 2.0)
						on.draw_line(corner, corner - Vector2(0, y * 10.0), RED if red else Color.WHITE, 2.0)
				_word(on, h.pos + Vector2(0, -50.0), str(clampi(ceili(h.delay / h.warn * 3.0), 1, 3)), GOLD, 24)
			elif Settings.value("flashes"):
				_oval(on, h.pos, h.radius + 10.0, Color(1, 1, 1, 0.9 * (1.0 - gone)))
	return true


## As poças todas de uma vez, contorno primeiro, para virarem uma mancha só.
static func puddles(on: CanvasItem, hazards: Array) -> void:
	var list := hazards.filter(func(h: Dictionary) -> bool: return h.kind == Entrosa.PUDDLE and h.delay <= 0.0)
	if list.is_empty():
		return
	for layer: Array in [[1.8, "4a6a20"], [0.0, "9cc232"], [-4.5, "c6e058"]]:
		for h: Dictionary in list:
			var grown: float = minf(1.0, (h.span - h.left) * 5.0) * minf(1.0, h.left * 2.0)
			var size: float = (h.radius + float(layer[0])) * grown
			_oval(on, h.pos + (Vector2(-1.5, -2) if layer[0] < 0.0 else Vector2.ZERO), maxf(0.0, size), Color(layer[1]))
	for h: Dictionary in list:
		for i in 3:
			on.draw_rect(Rect2((h.pos + Vector2.from_angle(i * 2.3 + h.pos.x) * h.radius * 0.5 * Vector2(1, Entrosa.FLAT)).round(), Vector2(2, 2)), Color([Color("ff9a3c"), GOLD, Color("e8483a")][i], minf(1.0, h.left)))


static func _jet(on: CanvasItem, from: Vector2, to: Vector2, thick: float, now: float) -> void:
	var steps := maxi(2, int(from.distance_to(to) / 3.0))
	for layer in 4:
		for i in steps:
			var part := i / float(steps)
			var size := (2.6 + 5.6 * part) * thick
			var at := from.lerp(to, part) + Vector2(sin(now * 40.0 + i) * 0.7, -9.0 * sin(part * PI) + cos(now * 33.0 + i * 2.0) * 0.7)
			match layer:
				0: on.draw_rect(Rect2((at - Vector2.ONE * (size + 1.2)).round(), Vector2.ONE * (size + 1.2) * 2.0), Color("4a6a20"))
				1: on.draw_rect(Rect2((at - Vector2.ONE * size).round(), Vector2.ONE * size * 2.0), Color("b6d63c"))
				2:
					on.draw_rect(Rect2((at + Vector2(-size, size * 0.35)).round(), Vector2(size * 2.0, size * 0.6)), Color("8fb32e"))
					on.draw_rect(Rect2((at + Vector2(-size * 0.8, -size * 0.8)).round(), Vector2(size * 1.2, size * 0.7)), Color("e6f58a"))
				3:
					if (i + int(now * 24.0)) % 5 == 0:
						on.draw_rect(Rect2((at + Vector2(sin(i * 3.1), cos(i * 5.3)) * size * 0.7).round(), Vector2(2, 2)), [Color("ff9a3c"), GOLD, Color("e8483a")][i % 3])
	for i in 7:  # o que respinga onde ele bate
		var fly := fposmod(now * 3.0 + i / 7.0, 1.0)
		on.draw_rect(Rect2((to + Vector2(cos(i * 2.4) * 16.0 * fly, -sin(fly * PI) * 11.0 + 4.0)).round(), Vector2(2, 2)), Color("c6e058"))


## Por cima dos corpos: a mão caindo e a turma da roda.
static func falling(on: CanvasItem, h: Dictionary, now: float) -> void:
	match h.kind:
		"maozona":
			var high: float = clampf(h.delay / h.warn, 0.0, 1.0)
			if h.delay > 0.0 or h.left > h.span * 0.5:
				on.draw_texture_rect(HAND, Rect2((h.pos + Vector2(-HAND.get_width() / 4.0, -HAND.get_height() / 2.0 + 8.0 - 170.0 * (1.0 - pow(1.0 - high, 3.0)))).round(), HAND.get_size() / 2.0), false)
		"roda":
			if h.delay > 0.0:
				_crowd(on, h, now)


static func _crowd(on: CanvasItem, h: Dictionary, now: float) -> void:
	var hole: float = (h.way as Vector2).angle()
	var ring: float = (h.way as Vector2).length()
	var gap := float(Entrosa.rules().rodinha.gap) + 0.08
	var people: Array = []
	for i in CROWD_ROWS:
		people.append([Vector2.from_angle(hole + gap + i * (TAU - gap * 2.0) / (CROWD_ROWS - 1)) * ring * Vector2(1, Entrosa.FLAT), i])
	people.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	for one: Array in people:
		var at: Vector2 = h.pos + one[0] + Vector2(0, -absf(sin(now * 8.0 + one[1])) * 2.0)
		var column := (0 if one[0].x < 0.0 else 2) + int(now * 8.0 + one[1]) % 2
		on.draw_texture_rect_region(CROWD, Rect2(at + Vector2(-8, -14), Vector2(16, 16)), Rect2(column * 32, one[1] * 32, 32, 32))


static func show_fact(on: Node2D, fact: Dictionary) -> bool:
	match fact.fx:
		"palma":
			JoArt.effect(on, "impacto", fact.pos + Vector2(0, -16), 12.0, 0.0, false, 1.8)
			JoArt.effect(on, "brilho", fact.pos + Vector2(0, -16), 14.0, 0.0, false, 1.4)
		"foto":
			JoArt.effect(on, "brilho", fact.pos + Vector2(0, -16), 14.0, 0.0, false, 1.6)
		_:
			return fact.fx in KINDS  # o próprio perigo mostra; o evento é para o som
	return true
