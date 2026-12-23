extends RefCounted
## Módulo 09 — desenho do Guardião das Rachaduras: poses e avisos dos golpes.
const DIR := "res://assets/dominios/taroba/missao/%s.png"
# Preload: um desenho direto não segura a textura, e ela sairia branca.
const LANE := preload("res://assets/dominios/taroba/missao/aviso_chifrada.png")
const CRACK := preload("res://assets/dominios/taroba/missao/aviso_bracos.png")
const FIRE := preload("res://assets/dominios/taroba/missao/fogo_anel.png")
const ARMS := preload("res://assets/dominios/taroba/bracos_surgir.png")
const Guardian := preload("res://scripts/combat/guardian.gd")


static func _stamp(on: CanvasItem, tex: Texture2D, frame: int, center: Vector2, side: int) -> void:
	var size := Vector2.ONE * side
	on.draw_texture_rect_region(tex, Rect2((center - size / 2.0).round(), size), Rect2(Vector2(frame * side, 0), size))


## Troca a folha do corpo pela do golpe: metade no aviso, metade no ataque.
static func pose(body: Sprite2D, e: Dictionary, states: Dictionary, time: float, walk: int) -> void:
	var sheet := ""
	var frame := 0
	var columns := 8
	if e.state in [states.PREPARE, states.ATTACK] and e.attack in Guardian.MOVES:
		sheet = "guardiao_" + str(e.attack)
		var total: float = maxf(0.01, e.span) if e.state == states.PREPARE else (Guardian.CHARGE_TIME if e.attack == "chifrada" else Guardian.CAST_TIME)
		frame = clampi(int((1.0 - e.timer / total) * 4.0), 0, 3) + (4 if e.state == states.ATTACK else 0)
	elif e.state == states.STUNNED:
		sheet = "guardiao_dano"
		columns = 2
		frame = int(time * 6.0) % 2
	body.frame = 0  # antes de mudar a grade, para o quadro nunca passar do fim
	body.texture = load("res://assets/creatures/guardiao.png" if sheet == "" else DIR % sheet)
	body.hframes = 7 if sheet == "" else columns
	body.frame = walk if sheet == "" else frame


## Avisos no chão, embaixo dos personagens.
static func draw_floor(on: CanvasItem, combat: GameModule, time: float) -> void:
	for e: Dictionary in combat.enemies.values():
		if not e.def.get("guardian", false) or e.state == combat.State.DEFEATED:
			continue
		on.draw_circle(e.pos + Vector2(0, -8), 26.0, Color(0.98, 0.38, 0.3, 0.10 + 0.04 * sin(time * 4.0)))
		if e.attack != "chifrada" or e.state not in [combat.State.PREPARE, combat.State.ATTACK]:
			continue
		var to: Vector2 = combat.guardian.lane_end(e)
		var length: float = e.pos.distance_to(to)
		var width: float = combat._radius(e) * 2.0
		on.draw_set_transform(e.pos, (to - e.pos).angle())
		on.draw_rect(Rect2(0, -width / 2.0, length, width), Color(0.78, 0.23, 0.28, 0.22))
		for y: float in [-width / 2.0, width / 2.0]:
			on.draw_line(Vector2(0, y), Vector2(length, y), Color("fa614c"), 1.0)
		var at := 0.0
		while at < length:
			var part := minf(16.0, length - at)
			on.draw_texture_rect_region(LANE, Rect2(at, -8, part, 16), Rect2(16 * (int(time * 12.0) % 8), 0, part, 16))
			at += part
		on.draw_set_transform(Vector2.ZERO)
	for crack: Dictionary in combat.guardian.cracks:
		if crack.left > 0.0:
			_stamp(on, CRACK, clampi(int((1.0 - crack.left / Guardian.CRACK_WARNING) * 8.0), 0, 7), crack.pos, 32)


## Braços e fogo, por cima dos personagens. O fogo só aparece dentro da sala.
static func draw(on: CanvasItem, combat: GameModule, time: float) -> void:
	for crack: Dictionary in combat.guardian.cracks:
		if crack.left <= 0.0:
			_stamp(on, ARMS, clampi(int(-crack.left / Guardian.CRACK_LINGER * 8.0), 0, 7), crack.pos + Vector2(0, -6), 32)
	var map: VillageMap = ModuleRegistry.get_module("world").map
	for ring: Dictionary in combat.guardian.rings:
		var amount := maxi(12, int(TAU * ring.radius / 11.0))
		for i in amount:
			var angle := TAU * i / amount
			var spot: Vector2 = ring.pos + Vector2.from_angle(angle) * ring.radius
			if rad_to_deg(absf(angle_difference(angle, ring.gap))) > ring.wide / 2.0 and map.plaza.has(VillageMap.cell_of(spot)):
				_stamp(on, FIRE, (int(time * 12.0) + i) % 8, spot + Vector2(0, -4), 16)


static func fall(parent: Node, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(DIR % "guardiao_derrota")
	s.hframes = 8
	s.position = pos
	s.offset = Vector2(0, -21)
	parent.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", 7, 1.0)
	t.tween_callback(s.queue_free)
