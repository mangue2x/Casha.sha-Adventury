class_name EntrosaArt
extends RefCounted
## Módulo 09 — corpo, falas e golpes do Entrosa (scripts/enemies/entrosa.gd). Só lê
## estado. O corpo tem 96 pontos e entra pela metade, com o ponto fino dos jogadores.

const SHEET := preload("res://assets/enemies/entrosa/entrosa.png")
const HAND := preload("res://assets/effects/entrosa/maozona.png")
const BOTTLE := preload("res://assets/effects/entrosa/garrafa.png")
const CROWD := preload("res://assets/effects/entrosa/roda.png")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const COLUMNS := 8
const CROWD_ROWS := 14
## Quadros da folha: 0 a 3 dança, 4 a 7 corrida e os de um quadro só.
const POSES := {"chama": 13, "toca": 13, "enjoo": 10, "vomita": 11, "caido": 12, "selfie": 14, "triste": 15, "chora": 15,
	"traido": 15, "devolve": 15, "cade": 15, "zerado": 8, "abraco": 13, "vacuo": 15}
const LINES := {
	"pedido:chama": "Aceita, vai!", "pedido:grude": "Agora é pra sempre, viu?", "pedido:vacuo": "Visualizou e não respondeu...",
	"pedido:abraco": "Vem cá, abraço!", "time:chama": "Mudei: sou do SEU time!", "time:aliado": "Amigo não bate!",
	"toca:chama": "Toca aqui, parceiro!", "toca:toca": "Toca aqui, parceiro!", "junto:chama": "Pulseirinha da amizade!",
	"junto:enjoo": "Peraí... segura que vem...", "junto:zerado": "Ufa. Tô zerado!", "empresta:chama": "Me empresta aí rapidinho?",
	"empresta:danca": "É assim que usa, né?!", "rodinha:chama": "Todo mundo juntinho!", "rodinha:selfie": "Digam AMIGOOO!",
	"chora": "Era só ter aceitado...", "traido": "Isso é jeito de tratar amigo?", "devolve": "Eu ia devolver...",
	"cade": "Ué... cadê você na foto?", "caido": "Que força, hein..."}
const INK := Color("1a1024")
const PAPER := Color("fffaf0")
const GOLD := Color("ffd23f")
const GREEN := Color("6fe04b")
const RED := Color("ff5a5a")
const SKY := Color("4fc3ff")
const HEART := Color("ff4d6d")
const HEART_ROWS := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
const BEADS := [Color("ff5a5a"), Color("ffd23f"), Color("6fe04b"), Color("4fc3ff"), Color("b57bff"), Color("ff9a3c")]
const KINDS := ["aceitar", "recusar", "garrafada", "maozona", "jato", "vomito", "giro", "abraco", "roda", "flash"]


static func pose(body: Sprite2D, e: Dictionary, now: float) -> void:
	if body.position.distance_squared_to(e.pos) > 0.01:
		body.set_meta("walked", now)
	body.position = e.pos
	body.frame = 0
	body.texture = SHEET
	body.hframes = COLUMNS
	body.vframes = 2
	body.offset = Vector2(0, -40)
	body.scale *= 0.5
	body.flip_h = e.dir.x < 0.0
	var walking: bool = now - float(body.get_meta("walked", -1.0)) < 0.12
	if e.pose == "danca":
		body.frame = int(now * 7.0) % 4
	elif POSES.has(e.pose):
		body.frame = POSES[e.pose]
	elif walking or e.pose in ["grude", "aliado"]:
		body.frame = 4 + int(now * 9.0) % 4
	else:
		body.frame = int(now * 5.0) % 4


## O que ele fala agora, ou vazio.
static func line(e: Dictionary) -> String:
	return LINES.get("%s:%s" % [e.attack, e.pose], LINES.get(e.pose, ""))


## Por cima dos corpos: a pulseira, a arma emprestada, os corações e o balão.
static func over(on: CanvasItem, e: Dictionary, combat: GameModule, world: GameModule, now: float) -> void:
	if e.state == combat.State.DEFEATED:
		return
	var friend: Vector2 = world.actor(e.hand).get("position", Vector2.INF) if e.hand != "" else Vector2.INF
	var top: Vector2 = e.pos + Vector2(0, -48)
	if e.attack == "junto" and friend != Vector2.INF and e.pose != "":
		_rope(on, friend + Vector2(3, -6), e.pos + Vector2(-8, -17), e.pose != "zerado")
	if e.attack == "empresta" and e.pose == "danca" and friend != Vector2.INF:
		var item: Dictionary = combat.held(e.hand)
		if not item.is_empty():
			var angle := now * 9.0
			var art := WeaponArt.texture("mao", combat._forge().stats(item))
			on.draw_set_transform(e.pos + Vector2(cos(angle) * 24.0, -18.0 + sin(angle) * 13.0), angle + PI / 4.0)
			on.draw_texture(art, -art.get_size() / 2.0)
			on.draw_set_transform(Vector2.ZERO)
	if e.pose == "aliado":
		_tag(on, top + Vector2(0, -2), "ALIADO?", SKY)
	if e.pose == "grude":
		for i in 5:
			var rise := fposmod(now * 0.8 + i / 5.0, 1.0)
			heart(on, e.pos + Vector2(sin(i * 2.4) * 17.0, -14.0 - rise * 28.0), Color(HEART, 1.0 - rise))
	elif e.pose == "caido":
		for i in 4:
			var at := Vector2.from_angle(now * 4.0 + i * PI / 2.0) * Vector2(12, 4)
			on.draw_rect(Rect2((e.pos + Vector2(0, -20) + at).round(), Vector2(2, 2)), GOLD)
	elif e.pose == "chora":
		for side: float in [-1.0, 1.0]:
			var fall := fposmod(now * 2.0 + side * 0.25, 1.0)
			on.draw_rect(Rect2((e.pos + Vector2(side * 6.0 - 1.0, -30.0 + fall * 24.0)).round(), Vector2(2, 3)), SKY)
	var said := line(e)
	if said != "":
		balloon(on, top + Vector2(0, -8 if e.pose != "aliado" else -14), said)


static func heart(on: CanvasItem, at: Vector2, color: Color) -> void:
	for y in HEART_ROWS.size():
		for x in 7:
			if HEART_ROWS[y][x] == "1":
				on.draw_rect(Rect2(at.round() + Vector2(x - 3, y - 3), Vector2.ONE), color)


static func balloon(on: CanvasItem, at: Vector2, text: String) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var box := Rect2((at - Vector2(wide / 2.0 + 4.0, 13.0)).round(), Vector2(wide + 8.0, 12.0))
	on.draw_rect(box.grow(1.0), INK)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -1), at + Vector2(4, -1), at + Vector2(0, 5)]), INK)
	on.draw_rect(box, PAPER)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -2), at + Vector2(3, -2), at + Vector2(0, 3)]), PAPER)
	on.draw_string(FONT, box.position + Vector2(4, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("2b1a3a"))


static func _tag(on: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	on.draw_rect(Rect2((at - Vector2(wide / 2.0 + 3.0, 9.0)).round(), Vector2(wide + 6.0, 11.0)), INK)
	_word(on, at, text, color)


static func _word(on: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var from := (at - Vector2(wide / 2.0, 0)).round()
	on.draw_string_outline(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, INK)
	on.draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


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
			var size: float = h.radius + 1.5 * sin(now * 8.0)
			on.draw_circle(h.pos, size + 1.5, INK)
			on.draw_circle(h.pos, size, Color("2c8f3a") if yes else Color("a3211c"))
			on.draw_arc(h.pos, h.radius - 4.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - part), 32, GREEN if yes else RED, 2.0)
			_word(on, h.pos + Vector2(0, 3), "ACEITAR" if yes else "RECUSAR", Color.WHITE)
		"garrafada", "maozona":
			if coming:
				AttackInk.patch(on, h.pos, h.radius, part, RED if h.kind == "garrafada" else GOLD, "queda")
				if h.kind == "maozona":  # o anel fecha na hora do cumprimento
					var now_: bool = h.delay <= float(Entrosa.rules().toca.window)
					on.draw_arc(h.pos, h.radius * (1.0 + 1.4 * (1.0 - part)), 0.0, TAU, 40, GREEN if now_ else Color.WHITE, 2.0)
			else:
				on.draw_arc(h.pos, h.radius * (0.7 + 0.5 * gone), 0.0, TAU, 36, Color(RED if h.kind == "garrafada" else GOLD, 1.0 - gone), 3.0)
		"giro":
			if coming:
				AttackInk.patch(on, h.pos, h.radius, part, RED, "costura")
			else:
				for i in 3:
					on.draw_arc(h.pos, h.radius * (0.5 + 0.2 * i), gone * 9.0 + i, gone * 9.0 + i + 2.4, 20, Color(1, 1, 1, 1.0 - gone), 2.0)
		"abraco":
			if coming:
				AttackInk.patch(on, h.pos, h.radius, part, HEART, "queda")
			else:
				for i in 8:
					heart(on, h.pos + Vector2.from_angle(TAU * i / 8.0) * h.radius * (0.3 + 0.7 * gone), Color(HEART, 1.0 - gone))
		"jato":
			var way: Vector2 = h.way
			if coming:
				AttackInk.corridor(on, h.pos - way, way.normalized(), way.length() * 2.0, h.radius * 2.0, part, Color("c6e058"))
			else:
				_jet(on, h.pos - way, h.pos + way, 1.0 - gone * 0.6, now)
		"vomito":
			if coming:
				return true
			var seen := minf(1.0, h.left)
			_oval(on, h.pos, h.radius + 2.0, Color(Color("4a6a20"), seen))
			_oval(on, h.pos, h.radius, Color(Color("9cc232"), seen))
			_oval(on, h.pos + Vector2(-2, -1), h.radius * 0.6, Color(Color("c6e058"), seen))
			for i in 3:
				on.draw_rect(Rect2((h.pos + Vector2.from_angle(i * 2.3 + h.pos.x) * h.radius * 0.5 * Vector2(1, Entrosa.FLAT)).round(), Vector2(2, 2)),
					Color([Color("ff9a3c"), GOLD, Color("e8483a")][i], seen))
		"roda":
			if coming:
				_word(on, h.pos + (h.way as Vector2) * Vector2(1, Entrosa.FLAT) + Vector2(0, 2), "BRECHA", GREEN if int(now * 5.0) % 2 else Color.WHITE)
		"flash":
			if coming:
				var red := int(now * (10.0 if h.delay < 1.0 else 5.0)) % 2 == 0
				var half := Vector2(h.radius + 8.0, (h.radius + 8.0) * Entrosa.FLAT)
				for x: float in [-1.0, 1.0]:
					for y: float in [-1.0, 1.0]:
						var corner: Vector2 = h.pos + half * Vector2(x, y)
						on.draw_line(corner, corner - Vector2(x * 12.0, 0), RED if red else Color.WHITE, 2.0)
						on.draw_line(corner, corner - Vector2(0, y * 10.0), RED if red else Color.WHITE, 2.0)
				_word(on, h.pos + Vector2(0, -h.radius * Entrosa.FLAT - 12.0), str(clampi(ceili(h.delay), 1, 3)), GOLD)
			elif Settings.value("flashes"):
				_oval(on, h.pos, h.radius + 10.0, Color(1, 1, 1, 0.9 * (1.0 - gone)))
	return true


static func _jet(on: CanvasItem, from: Vector2, to: Vector2, thick: float, now: float) -> void:
	var steps := maxi(2, int(from.distance_to(to) / 4.0))
	for layer in 2:
		for i in steps:
			var part := i / float(steps)
			var size := (3.0 + 5.0 * part) * thick + (1.5 if layer == 0 else 0.0)
			var at := from.lerp(to, part) + Vector2(sin(now * 40.0 + i), -9.0 * (1.0 - part * part) + cos(now * 33.0 + i * 2.0))
			on.draw_rect(Rect2((at - Vector2.ONE * size).round(), Vector2.ONE * size * 2.0), Color("4a6a20") if layer == 0 else Color("b6d63c"))
			if layer == 1 and i % 3 == int(now * 12.0) % 3:
				on.draw_rect(Rect2(at.round(), Vector2(2, 2)), [Color("ff9a3c"), GOLD, Color("e6f58a")][i % 3])


## Por cima dos corpos: a mão e a garrafa caindo, e a turma da roda.
static func falling(on: CanvasItem, h: Dictionary, now: float) -> void:
	match h.kind:
		"maozona":
			var high: float = clampf(h.delay / h.warn, 0.0, 1.0)
			if h.delay > 0.0 or h.left > h.span * 0.5:
				on.draw_texture(HAND, (h.pos + Vector2(-HAND.get_width() / 2.0, -HAND.get_height() + 8.0 - 150.0 * (1.0 - pow(1.0 - high, 2.0)))).round(), Color(1, 1, 1, 0.92))
		"garrafada":
			if h.delay < 0.5 and (h.delay > 0.0 or h.left > h.span * 0.4):
				var lean: float = -1.5 * clampf(h.delay / 0.3, 0.0, 1.0)
				on.draw_set_transform(h.pos + Vector2(46, 4), lean - PI / 2.0 + 0.1)
				on.draw_texture(BOTTLE, Vector2(-BOTTLE.get_width() / 2.0, -BOTTLE.get_height()))
				on.draw_set_transform(Vector2.ZERO)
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
