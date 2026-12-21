class_name PowerArt
extends RefCounted
## Módulo 09 — efeitos dos Poderes de Raça que ficam fora do corpo do jogador.

const RUNES := preload("res://assets/effects/runas.png")
const ANGEL := preload("res://assets/effects/anjo.png")
const RUNE_STEP := 0.14
const GOLD := Color("ffcb54")


## Ícone próprio de um poder, com o nome da linhagem dona dele, ou null.
static func icon(power: String) -> Texture2D:
	for l in DataRegistry.list_defs("lineages"):
		var path := "res://assets/ui/poder_%s.png" % l.id
		if l.power == power and ResourceLoader.exists(path):
			return load(path)
	return null


static func draw(on: CanvasItem, p: Dictionary, pos: Vector2, time: float) -> void:
	match p.power:
		"invocacao":
			_angel(on, p, time)
	if p.copied:
		for i in 3:
			var t := fposmod(time * 0.8 + i / 3.0, 1.0)
			var note := pos + Vector2(sin(i * 2.1 + time) * 14.0, -14.0 - t * 18.0)
			var color := Color(GOLD, 1.0 - t)
			on.draw_rect(Rect2(note, Vector2(3, 2)), color)
			on.draw_rect(Rect2(note + Vector2(2, -5), Vector2(1, 6)), color)


## Camada do chão, por baixo dos personagens: as runas da Invocação abrem, pulsam
## e se apagam na ordem inversa.
static func draw_floor(on: CanvasItem, p: Dictionary) -> void:
	if p.power != "invocacao":
		return
	var passed: float = float(RacePowers.def("invocacao").duration) - p.power_left
	var step := int(passed / RUNE_STEP)
	if step > 5:
		step = 4 + int(passed / 0.4) % 2
	step = clampi(mini(step, int(p.power_left / RUNE_STEP)), 0, 5)
	on.draw_texture_rect_region(RUNES, Rect2((p.zone - Vector2(40, 40)).round(), Vector2(80, 80)), Rect2(80 * step, 0, 80, 80))


## O anjo sobe do centro quando as runas acendem e desce antes de elas se apagarem.
static func _angel(on: CanvasItem, p: Dictionary, time: float) -> void:
	var lit := RUNE_STEP * 6.0
	var passed: float = float(RacePowers.def("invocacao").duration) - p.power_left
	var up := clampf(minf(passed - lit, p.power_left - lit) / 0.6, 0.0, 1.0)
	if up > 0.0:
		var at: Vector2 = p.zone + Vector2(-16, -16 - up * 34.0 + sin(time * 3.0) * 2.0 * up)
		on.draw_texture_rect_region(ANGEL, Rect2(at.round(), Vector2(32, 32)), Rect2(32 * (int(time / 0.14) % 4), 0, 32, 32), Color(1, 1, 1, up))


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
