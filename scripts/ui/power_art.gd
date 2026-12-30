class_name PowerArt
extends RefCounted
## Módulo 09 — efeitos dos Poderes de Raça que ficam fora do corpo do jogador.

const RUNES := preload("res://assets/effects/runas.png")
const ANGEL := preload("res://assets/effects/anjo.png")
const HAND := preload("res://assets/effects/mao_leve.png")
const SCRAP := preload("res://assets/effects/sucata.png")
const PIECES := 5
const PASSIVES := preload("res://assets/ui/passivas.png")
const COFFEE := preload("res://assets/effects/cafezinho.png")
const RUNE_STEP := 0.14
const HAND_TIME := 0.9
const GOLD := Color("ffcb54")


## Ícone próprio de um poder, com o nome da linhagem dona dele, ou null.
static func icon(power: String) -> Texture2D:
	for l in DataRegistry.list_defs("lineages"):
		var path := "res://assets/ui/poder_%s.png" % l.id
		if l.power == power and ResourceLoader.exists(path):
			return load(path)
	return null


## Ícone de uma passiva: coluna `icon` da folha de 16x16. null sem passiva.
static func passive_icon(passive: String) -> Texture2D:
	if not DataRegistry.has_def("passives", passive):
		return null
	var art := AtlasTexture.new()
	art.atlas = PASSIVES
	art.region = Rect2(16 * int(DataRegistry.get_def("passives", passive).icon), 0, 16, 16)
	return art


## Poder copiado fica dourado. Vale para o corpo e para os efeitos.
static func tint(p: Dictionary) -> Color:
	return Color(str(RacePowers.def(RacePowers.COPY).tint)) if p.get("copied", false) else Color.WHITE


## `ally` é onde está o dono do poder copiado; INF quando o poder foi sorteado.
static func draw(on: CanvasItem, p: Dictionary, pos: Vector2, time: float, ally := Vector2.INF) -> void:
	if JoArt.drawing(p):
		JoArt.draw_hand(on, p, pos, time)
	match p.power:
		"hora_extra":
			if p.get("weak", false):
				_coffee(on, p, pos)
		"invocacao":
			_angel(on, p, time)
		"robo_lixo":
			for i in int(p.get("scraps", 0)):
				var turn := TAU * i / PIECES + time * 2.6
				_piece(on, i, pos + Vector2(cos(turn) * 27.0, -14.0 + sin(turn) * 11.0))
	if p.copied:
		_hand(on, p, pos, ally if ally.is_finite() else pos + Vector2(30, 0))
		for i in 3:
			var t := fposmod(time * 0.8 + i / 3.0, 1.0)
			var note := pos + Vector2(sin(i * 2.1 + time) * 14.0, -14.0 - t * 18.0)
			var color := Color(GOLD, 1.0 - t)
			on.draw_rect(Rect2(note, Vector2(3, 2)), color)
			on.draw_rect(Rect2(note + Vector2(2, -5), Vector2(1, 6)), color)


## A xícara do Cafezinho sobe na frente do rosto no primeiro segundo e depois fica
## soltando fumaça em cima da cabeça.
static func _coffee(on: CanvasItem, p: Dictionary, pos: Vector2) -> void:
	var passed: float = RacePowers.time_of(p) - p.power_left
	var lift := smoothstep(0.9, 1.3, passed)
	var at := pos + Vector2(lerpf(3.0, 0.0, lift), lerpf(-3.0, -17.0, lift))
	var frame := int(passed / 0.16) % 4
	on.draw_texture_rect_region(COFFEE, Rect2((at - Vector2(4, 10)).round(), Vector2(9, 10)), Rect2(9 * frame, 0, 9, 10), tint(p))


static func _piece(on: CanvasItem, index: int, at: Vector2) -> void:
	on.draw_texture_rect_region(SCRAP, Rect2((at - Vector2(5, 5)).round(), Vector2(10, 10)), Rect2(10 * (index % PIECES), 0, 10, 10))


## Peças do Ferro-Velho a caminho de alguém, com um rastro curto.
static func scrap(on: CanvasItem, flying: Array) -> void:
	for i in flying.size():
		var s: Dictionary = flying[i]
		if float(s.get("wait", 0.0)) > 0.0:
			continue
		var part := clampf(1.0 - float(s.left) / PowerUpgrades.SCRAP_S, 0.0, 1.0)
		var at: Vector2 = s.from.lerp(s.aim, part) + Vector2(0, -8.0 - 16.0 * sin(part * PI))
		AttackInk.projectile(on, at, s.from.direction_to(s.aim), minf(21.0, s.from.distance_to(s.aim) * part),
			Color("dab06c"), "terra", false)
		_piece(on, i, at)


## A mão sai do Ratão, fecha na faísca do aliado e volta com ela.
static func _hand(on: CanvasItem, p: Dictionary, pos: Vector2, target: Vector2) -> void:
	var d := RacePowers.of(p)
	var passed: float = RacePowers.time_of(p) + float(d.get("call", {}).get("seconds", 0.0)) - p.power_left
	if passed < 0.0 or passed >= HAND_TIME:
		return
	var t := passed / HAND_TIME
	var reach := 1.0 - absf(t * 2.0 - 1.0)
	var column := 3 if t > 0.6 else (2 if t > 0.45 else (1 if t > 0.25 else 0))
	on.draw_set_transform((pos.lerp(target, reach) + Vector2(0, -8)).round(), 0.0, Vector2(-1 if target.x < pos.x else 1, 1))
	on.draw_texture_rect_region(HAND, Rect2(-8, -8, 16, 16), Rect2(16 * column, 0, 16, 16))
	on.draw_set_transform(Vector2.ZERO)


## Camada do chão, por baixo dos personagens: as runas da Invocação abrem, pulsam
## e se apagam na ordem inversa.
static func draw_floor(on: CanvasItem, p: Dictionary) -> void:
	if p.power != "invocacao":
		return
	var passed: float = RacePowers.time_of(p) - p.power_left
	var step := int(passed / RUNE_STEP)
	if step > 5:
		step = 4 + int(passed / 0.4) % 2
	step = clampi(mini(step, int(p.power_left / RUNE_STEP)), 0, 5)
	var side := Vector2.ONE * RacePowers.zone_of(p)
	on.draw_texture_rect_region(RUNES, Rect2((p.zone - side / 2.0).round(), side), Rect2(80 * step, 0, 80, 80), tint(p))


## O anjo sobe do centro quando as runas acendem e desce antes de elas se apagarem.
static func _angel(on: CanvasItem, p: Dictionary, time: float) -> void:
	var lit := RUNE_STEP * 6.0
	var passed: float = RacePowers.time_of(p) - p.power_left
	var up := clampf(minf(passed - lit, p.power_left - lit) / 0.6, 0.0, 1.0)
	if up > 0.0:
		var at: Vector2 = p.zone + Vector2(-16, -16 - up * 34.0 + sin(time * 3.0) * 2.0 * up)
		on.draw_texture_rect_region(ANGEL, Rect2(at.round(), Vector2(32, 32)), Rect2(32 * (int(time / 0.14) % 4), 0, 32, 32), Color(tint(p), up))


## Bigorna Viva, que pula ao bater, e Drone de Sucata.
static func turret(on: CanvasItem, kind: String, pos: Vector2, time: float) -> void:
	var dark := Color("2b2438")
	var steel := Color("8d97a8")
	on.draw_circle(pos, 6.0, Color(0, 0, 0, 0.25))
	if kind == "ferreiro":
		var base := pos + Vector2(0, -absf(sin(time * PI)) * 7.0)
		on.draw_rect(Rect2(base + Vector2(-10, -15), Vector2(20, 8)), dark)
		on.draw_rect(Rect2(base + Vector2(-9, -14), Vector2(18, 5)), steel)
		on.draw_rect(Rect2(base + Vector2(-4, -8), Vector2(8, 5)), dark)
		on.draw_rect(Rect2(base + Vector2(-7, -4), Vector2(14, 4)), Color("5b6170"))
		for x: float in [-4.0, 3.0]:
			on.draw_rect(Rect2(base + Vector2(x, -13), Vector2(2, 2)), GOLD)
		return
	var body := pos + Vector2(0, -20 + sin(time * 5.0) * 2.0)
	var blade := 5.0 + absf(sin(time * 30.0)) * 4.0
	on.draw_line(body + Vector2(-blade, -5), body + Vector2(blade, -5), Color(steel, 0.8), 1.0)
	on.draw_rect(Rect2(body + Vector2(-5, -4), Vector2(10, 8)), dark)
	on.draw_rect(Rect2(body + Vector2(-4, -3), Vector2(8, 6)), Color("b0703c"))
	on.draw_rect(Rect2(body + Vector2(-1, -1), Vector2(3, 3)), Color("8ffdf2") if int(time * 6.0) % 2 == 0 else GOLD)
