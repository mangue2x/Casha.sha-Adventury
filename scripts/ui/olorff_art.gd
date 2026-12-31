class_name OlorffArt
extends RefCounted
## Módulo 09 — corpo, rastros e golpes do Comandante Olorff e do Orlof (scripts/enemies/
## olorff.gd). Só lê estado. As folhas saem dos geradores do vídeo aprovado: um ponto
## delas vale meio ponto do mundo. O rastro de cada corte é a área que a garrafa varreu.

const BODY := preload("res://assets/enemies/olorff/olorff.png")
const STONE := preload("res://assets/enemies/olorff/pedra.png")
const POUR := preload("res://assets/enemies/olorff/escorrido.png")
const LIQUID := preload("res://assets/enemies/olorff/orlof.png")
const WIDE := preload("res://assets/enemies/olorff/orlof_giro.png")
const WALK := preload("res://assets/enemies/olorff/andar.png")        # 12 da passada, 8 da corrida, 8 parado
const DUO := preload("res://assets/enemies/olorff/duplo.png")        # na revanche: as mesmas folhas, com duas garrafas
const DUO_WALK := preload("res://assets/enemies/olorff/duplo_andar.png")
const SAD := 13
const CROSSED := 14
const STONE_WALK := preload("res://assets/enemies/olorff/pedra_andar.png")
const RIPPLE := preload("res://assets/shaders/orlof_furo.gdshader")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const CELL := Vector2(268, 270)      # pés em (134, 220)
const LIQUID_CELL := Vector2(360, 270)  # pés em (180, 240)
const WIDE_CELL := Vector2(448, 270)
const FRAMES := {"agacha": 4, "alto": 5, "cravado": 6, "voo": 7, "corre": 8, "jato": 9, "cansado": 10, "aberto": 10,
	"ajoelha": 11, "fala": 11, "ordem": 12, "vira0": 13, "vira": 14}
## Onde começa cada movimento na folha do Orlof, e quantos quadros tem.
const FLOW := {"parado": [0, 8], "ergue": [8, 10], "urro": [18, 4], "soco1": [22, 11], "soco2": [33, 11], "ergue_punhos": [44, 4],
	"martelo": [48, 2], "denso_martelo": [50, 4], "denso_gancho": [54, 4], "denso_rodada": [58, 4], "gancho": [62, 6], "derrete": [68, 5],
	"abre_bracos": [73, 3], "anda": [76, 8]}
const STRIDE := 36.7   # o chão que uma passada inteira percorre: 2 x 22 / 0,6 pontos finos
const RUN := 75.0
const DOWN := 15
const UP := 28
const SPIN := 41
## Mão e ângulo da garrafa ao longo de um corte: [u, x, y, graus].
const CUTS := {
	"desce": [[0.0, -14.0, -112.0, -212.0], [0.3, 6.0, -124.0, -118.0], [0.55, 36.0, -100.0, -42.0], [0.78, 45.0, -64.0, 22.0], [1.0, 38.0, -40.0, 62.0]],
	"sobe": [[0.0, -18.0, -40.0, 168.0], [0.3, 8.0, -30.0, 98.0], [0.55, 40.0, -44.0, 28.0], [0.78, 45.0, -80.0, -36.0], [1.0, 26.0, -114.0, -104.0]]}
const TRAIL := [["8a172b", 0.59, 0.0], ["f0485a", 0.78, 0.35], ["ffffff", 0.96, 0.8]]
const WATER := [["5f7fb4", 0.6, 0.0], ["dfeaf8", 0.75, 0.35], ["ffffff", 0.94, 0.8]]
const RED := Color("f0485a")
const BLOOD := Color("c4233b")
const WHITE := Color("ffffff")
const PALE := Color("b9cfea")
const BLUE := Color("5f7fb4")
const NIGHT := Color("16233f")
const WINE := Color("521022")
const GREEN := Color("6fe04b")
const GOLD := Color("ffd23f")
const HOLE_S := 0.55

static var _holes: Array = []      # [criatura, ponto, quando]
static var _says: Dictionary = {}  # criatura -> até quando fala do gelo


# --- Corpo


static func pose(body: Sprite2D, e: Dictionary, now: float) -> void:
	if not body.has_meta("olorff"):
		body.set_meta("olorff", true)
		body.material = null
		body.region_enabled = true
		body.hframes = 1
		var back := Node2D.new()
		back.name = "Rastro"
		back.show_behind_parent = true
		body.add_child(back)
		back.draw.connect(func() -> void: _behind(back, body.get_meta("e"), body.get_meta("now")))
		var front := Node2D.new()
		front.name = "Frente"
		body.add_child(front)
		front.draw.connect(func() -> void: _front(front, body.get_meta("e"), body.get_meta("now")))
	body.set_meta("e", e)
	body.set_meta("now", now)
	var moved: bool = body.position.distance_squared_to(e.pos) > 0.01
	if moved:
		body.set_meta("walked", now)
		var gone: float = body.position.distance_to(e.pos)
		if gone < 30.0:  # a passada anda com o chão, para o pé não escorregar
			body.set_meta("road", float(body.get_meta("road", 0.0)) + gone)
	body.position = e.pos
	body.scale *= 0.5
	body.flip_h = e.dir.x < 0.0
	body.offset = Vector2(0, -85.0 - lift(e))
	body.self_modulate = Color.WHITE
	if Olorff.twin(e) and _staged(body, e, now):
		pass
	elif Olorff.is_statue(e):
		_stone(body, e)
	elif e.raged and e.pose != "inverte":
		_liquid(body, e, now)
	else:
		_armor(body, e, now)
	if Olorff.twin(e):
		body.texture = DUO if body.texture == BODY else DUO_WALK if body.texture == WALK else body.texture
	body.get_node("Rastro").queue_redraw()
	body.get_node("Frente").queue_redraw()


## As poses da volta e do roubo. false quando ele está só lutando.
static func _staged(body: Sprite2D, e: Dictionary, now: float) -> bool:
	match e.pose:
		"vazio", "escurece":
			_cell(body, BODY, 0, CELL)
			body.self_modulate.a = 0.0
		"nasce":  # sobe do chão, dos pés à cabeça
			_cell(body, WALK, 20, CELL)
			var seen := roundf(50.0 + 220.0 * minf(1.0, Olorff.part(e) * 1.25))
			body.region_rect.position.y += CELL.y - seen
			body.region_rect.size.y = seen
			body.offset.y = 50.0 - seen / 2.0
		"titulo":
			_cell(body, BODY, CROSSED, CELL)
		"abraco", "risca", "nome", "festa", "minha":
			if e.pose == "abraco" and Olorff.part(e) < 0.8:
				_cell(body, WALK, 20 + int(now * 7.0) % 8, CELL)
			else:
				_cell(body, BODY, SAD, CELL)
		"sai":
			if Olorff.part(e) > 0.8:
				_cell(body, BODY, SAD, CELL)
			else:
				_cell(body, WALK, int(fposmod(float(body.get_meta("road", 0.0)) / STRIDE, 1.0) * 12.0), CELL)
		_:
			return false
	return true


static func _cell(body: Sprite2D, sheet: Texture2D, index: int, cell: Vector2) -> void:
	body.texture = sheet
	var columns := int(sheet.get_width() / cell.x)
	body.region_rect = Rect2(Vector2(index % columns, index / columns) * cell, cell)


static func _time(e: Dictionary) -> float:
	return maxf(0.0, e.span - e.timer)


## Altura do salto, em pontos finos.
static func lift(e: Dictionary) -> float:
	var k := Olorff.part(e)
	match e.pose:
		"voa": return (260.0 if e.side == 0 else 70.0) * minf(1.0, minf(4.0 * k, (1.0 - k) * 5.0))
		"jato": return 14.0
		"desce": return 200.0 * (1.0 - smoothstep(0.0, 1.0, k))
	return 0.0


## [giro do corte, força do rastro] em cada instante, ou vazio.
static func cut(e: Dictionary) -> Array:
	var t := _time(e)
	var hit := -1.0
	match e.pose:
		"voa": hit = e.span
		"crava": hit = 0.0
		"corta_desce", "corta_sobe", "corta": hit = e.span - Olorff.TAIL
	if hit < 0.0 or (e.pose == "crava" and e.attack != "bote") or (e.pose == "voa" and t < hit - 0.12):
		return []
	if t < hit - 0.12:
		return [0.1 * clampf(t / maxf(0.01, hit - 0.12), 0.0, 1.0), 0.0]
	if t < hit + 0.08:
		return [0.1 + 0.9 * (t - hit + 0.12) / 0.2, 1.0]
	return [1.0, maxf(0.0, 1.0 - (t - hit - 0.08) / 0.16)]


static func _spin(e: Dictionary) -> float:
	return 150.0 + 760.0 * minf(1.0, _time(e) / maxf(0.01, e.span - 0.07))


static func _armor(body: Sprite2D, e: Dictionary, now: float) -> void:
	var jitter := float(int(now * 24.0) % 2 * 2 - 1)
	var swing := cut(e)
	if not swing.is_empty():
		_cell(body, BODY, (UP if e.pose == "corta_sobe" else DOWN) + roundi(swing[0] * 12.0), CELL)
		return
	match e.pose:
		"desperta":
			_cell(body, STONE, 3 if _time(e) > 0.3 else 2, CELL)
			body.flip_h = false
			body.offset.x = jitter * Olorff.part(e)
		"voa":
			_cell(body, BODY, FRAMES.voo, CELL)
		"crava":
			_cell(body, BODY, FRAMES.cravado, CELL)
		"finta":
			_cell(body, BODY, DOWN + int(now * 20.0) % 2, CELL)
			body.offset.x = jitter
		"giro":
			var g := wrapf(_spin(e), -180.0, 180.0)
			var turned := absf(g) > 90.0
			if turned:
				g = 180.0 - g if g > 0.0 else -180.0 - g
			body.flip_h = turned
			_cell(body, BODY, SPIN + roundi((g + 90.0) / 10.0), CELL)
		"agita":
			_cell(body, BODY, FRAMES.alto, CELL)
			body.offset.x = jitter * 2.0
		"corre":
			_cell(body, WALK, 12 + int(fposmod(float(body.get_meta("road", 0.0)) / RUN + now * 0.8, 1.0) * 8.0), CELL)
		"abre":
			var t := _time(e)
			_cell(body, BODY, FRAMES.alto if t < 0.45 else (FRAMES.vira0 if t < 0.62 else FRAMES.vira), CELL)
		"despeja":
			_cell(body, POUR, mini(9, int(Olorff.part(e) * 10.0)), CELL)
		"gota":
			_cell(body, POUR, 9, CELL)
		"inverte":  # vira pedra e a parede o leva de volta
			_cell(body, STONE, 0, CELL)
			var gone := smoothstep(0.12, 0.72, _time(e))
			body.position = (e.pos as Vector2).lerp(SalaoView.niche(e.pos), gone)
			body.visible = gone < 1.0
		_:
			if FRAMES.has(e.pose):
				_cell(body, BODY, FRAMES[e.pose], CELL)
			elif now - float(body.get_meta("walked", -1.0)) < 0.12:
				_cell(body, WALK, int(fposmod(float(body.get_meta("road", 0.0)) / STRIDE, 1.0) * 12.0), CELL)
			else:
				_cell(body, WALK, 20 + int(now * 7.0) % 8, CELL)


static func _stone(body: Sprite2D, e: Dictionary) -> void:
	var swing := cut(e)
	if not swing.is_empty():
		_cell(body, STONE, 5 + roundi(swing[0] * 12.0), CELL)
		return
	if e.pose == "anda" and body.has_meta("road"):
		_cell(body, STONE_WALK, int(fposmod(float(body.get_meta("road")) / STRIDE, 1.0) * 12.0), CELL)
		return
	_cell(body, STONE, 1 if e.pose == "anda" else 0, CELL)
	if e.pose == "sobe_terra":  # só o que já saiu do chão
		var seen := 4.0 + 214.0 * smoothstep(0.0, 1.0, Olorff.part(e))
		body.region_rect.size.y = seen
		body.offset.y = -seen / 2.0


static func _liquid(body: Sprite2D, e: Dictionary, now: float) -> void:
	var k := Olorff.part(e)
	var t := _time(e)
	body.offset = Vector2(0, -105)
	# As folhas do Orlof olham para a esquerda.
	body.flip_h = e.dir.x > 0.0
	var move := "parado"
	var frame := int(now * 9.0) % 8
	match e.pose:
		"ergue":
			move = "ergue"
			frame = mini(9, int(k * 10.0))
		"urro":
			if t < 1.7:
				move = "urro"
				frame = int(now * 12.0) % 4
		"soco1", "soco2":  # arma, dispara em jorro, bate e volta pingando
			var hit: float = e.span - 0.25
			var gap: float = e.spot.y - e.pos.y
			var low := 0 if gap < -20.0 else (1 if gap < -4.0 else 2)
			move = e.pose
			if t < hit - 0.09:
				frame = 0 if t < hit * 0.5 else int(now * 14.0) % 2
			else:
				frame = 2 + low * 3 + (0 if t < hit - 0.02 else (1 if t < hit + 0.1 else 2))
		"ergue_punhos":
			move = "ergue_punhos"
			frame = 3 if e.timer < 0.07 else (0 if k < 0.25 else (1 if k < 0.5 else 2))
		"martelo":
			move = "martelo"
			frame = 0 if t < 0.09 else 1
		"denso_martelo", "denso_gancho", "denso_rodada":
			move = e.pose
			frame = int(now * 6.0) % 4
		"derrete":
			move = "derrete"
			frame = mini(4, int(k * 5.0))
		"afunda":
			move = "gancho"
			frame = 3 - mini(3, int(k * 4.0))
		"poca", "mira":
			body.visible = false
		"gancho":
			move = "gancho"
			frame = mini(3, int(t / 0.04)) if t < 0.2 else 3 + int(now * 10.0) % 3
		"abre_bracos":
			move = "abre_bracos"
			frame = mini(2, int(k * 3.5))
		"rodada", "para":
			body.flip_h = false
			var round_ := int(fposmod(_arms(e), 180.0) / 15.0) % 12
			_cell(body, WIDE, mini(2, int(t / 0.05)) if t < 0.15 and e.pose == "rodada" else 3 + round_, WIDE_CELL)
			_pierce(body, e, now)
			return
		_:
			if now - float(body.get_meta("walked", -1.0)) < 0.12:
				move = "anda"
	_cell(body, LIQUID, FLOW[move][0] + frame, LIQUID_CELL)
	_pierce(body, e, now)


## O tiro abre o corpo de verdade: o furo é transparente, e a onda corre por ele inteiro.
static func _pierce(body: Sprite2D, e: Dictionary, now: float) -> void:
	var list: Array[Vector4] = []
	for hole: Array in _holes:
		var k: float = (now - hole[2]) / HOLE_S
		if hole[0] == e.id and k >= 0.0 and k < 1.0 and list.size() < 4:
			list.append(Vector4(hole[1].x * 2.0, hole[1].y * 2.0, k, 1.0 if hole[1].x < 0.0 else -1.0))
	if list.is_empty():
		body.material = null
		return
	while list.size() < 4:
		list.append(Vector4(0, 0, -1, 0))
	if body.material == null:
		var ink := ShaderMaterial.new()
		ink.shader = RIPPLE
		body.material = ink
	body.material.set_shader_parameter("holes", list)
	body.material.set_shader_parameter("flip", -1.0 if body.flip_h else 1.0)


static func _arms(e: Dictionary) -> float:
	return Olorff.swing_angle(1.0 if e.pose == "para" else Olorff.part(e))


# --- Rastros, atrás do corpo


## Faixa entre duas linhas de pontos, sem depender de o contorno se cruzar.
static func strip(on: CanvasItem, outer: PackedVector2Array, inner: PackedVector2Array, color: Color) -> void:
	if outer.size() < 2 or color.a <= 0.0:
		return
	var points := outer.duplicate()
	points.append_array(inner)
	var order := PackedInt32Array()
	var n := outer.size()
	for i in n - 1:
		order.append_array([i, i + 1, n + i, i + 1, n + i + 1, n + i])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), order, points, PackedColorArray([color]))


## `samples`: [punho, direção da lâmina], do mais velho ao mais novo.
static func _blade(on: CanvasItem, samples: Array, tip: float, force: float) -> void:
	for layer: Array in TRAIL:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in samples.size():
			var wide: float = (tip - 30.0) * (1.0 - layer[2]) * pow((i + 1.0) / samples.size(), 0.8)
			outer.append(samples[i][0] + samples[i][1] * tip)
			inner.append(samples[i][0] + samples[i][1] * (tip - wide))
		strip(on, outer, inner, Color(Color(layer[0]), layer[1] * force))


static func _hold(kind: String, u: float) -> Array:
	var keys: Array = CUTS[kind]
	for i in keys.size() - 1:
		if u <= keys[i + 1][0]:
			var k: float = (u - keys[i][0]) / (keys[i + 1][0] - keys[i][0])
			return [Vector2(lerpf(keys[i][1], keys[i + 1][1], k), lerpf(keys[i][2], keys[i + 1][2], k)), deg_to_rad(lerpf(keys[i][3], keys[i + 1][3], k))]
	return [Vector2(keys[-1][1], keys[-1][2]), deg_to_rad(keys[-1][3])]


static func _behind(on: Node2D, e: Dictionary, now: float) -> void:
	var side := -1.0 if e.dir.x < 0.0 else 1.0
	var high := Vector2(0, -lift(e))
	var swing := cut(e)
	if not swing.is_empty() and swing[1] > 0.0:
		var tail: float = 0.5 + 0.5 * swing[1] if swing[0] < 1.0 else 0.5 * swing[1]
		var samples: Array = []
		for i in 25:
			var v: float = swing[0] - tail * (1.0 - i / 24.0)
			if v >= 0.0:
				var held := _hold("sobe" if e.pose == "corta_sobe" else "desce", v)
				samples.append([held[0] * Vector2(side, 1) + high, Vector2(cos(held[1]) * side, sin(held[1]))])
		_blade(on, samples, 80.0, swing[1])
	match e.pose:
		"giro":
			var g := _spin(e)
			var tail := minf(300.0, g - 150.0)
			var samples: Array = []
			for i in 41:
				var a := deg_to_rad(g - tail * (1.0 - i / 40.0))
				samples.append([Vector2(24.0 * cos(a), -62.0 + 9.0 * sin(a)), Vector2(cos(a), 0.36 * sin(a))])
			_blade(on, samples, 84.0, 1.0 if e.timer > 0.1 else 0.5)
		"corre":
			on.draw_texture_rect_region(DUO if Olorff.twin(e) else BODY, Rect2(Vector2(-134.0 - 30.0 * side, -220), CELL * Vector2(side, 1)), Rect2(Vector2(8 % 15, 0) * CELL, CELL), Color(1, 1, 1, 0.35))
		"jato":
			for i in 9:
				var y := -62.0 + (i - 4) * 5.0 + (int(now * 30.0 + i) % 3) * 3.0
				on.draw_line(Vector2(-side * 34.0, -62.0), Vector2(-side * (64.0 + 9.0 * i), y), WHITE if i % 2 else Color("9fd0ff"), 3.0)
		"rodada", "para":
			_sweep(on, e, false)
		"sobe_terra":
			on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.34))
			on.draw_circle(Vector2.ZERO, 34.0, Color("8c6a4a"))
			on.draw_circle(Vector2.ZERO, 28.0, Color("2a1a14"))
			on.draw_set_transform(Vector2.ZERO)


## O rastro de bebida dos braços; metade passa atrás do corpo, metade na frente.
static func _sweep(on: Node2D, e: Dictionary, front: bool) -> void:
	var k := Olorff.part(e) if e.pose == "rodada" else 1.0
	var reach := (74.0 + 116.0 * smoothstep(0.0, 0.4, _time(e))) if e.pose == "rodada" else 190.0 * (1.0 - Olorff.part(e))
	var speed := 50.0 + 95.0 * k
	var g := _arms(e)
	for turn: float in [0.0, 180.0]:
		if (sin(deg_to_rad(g + turn - speed / 2.0)) > 0.0) != front:
			continue
		for layer: Array in WATER:
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 17:
				var a := deg_to_rad(g + turn - speed * (1.0 - i / 16.0))
				var way := Vector2(cos(a), 0.34 * sin(a))
				outer.append(Vector2(0, -66) + way * (reach + 8.0))
				inner.append(Vector2(0, -66) + way * (reach + 8.0 - 44.0 * i / 16.0 * (1.0 - layer[2])))
			strip(on, outer, inner, Color(Color(layer[0]), layer[1]))


static func _front(on: Node2D, e: Dictionary, now: float) -> void:
	var side := -1.0 if e.dir.x < 0.0 else 1.0
	match e.pose:
		"rodada", "para":
			_sweep(on, e, true)
		"desperta":
			var k := Olorff.part(e)
			var luck := RandomNumberGenerator.new()
			luck.seed = 7
			for i in 14:
				var at := Vector2(luck.randf_range(-20, 20), luck.randf_range(-105, -8))
				if luck.randf() < k:
					var next := at + Vector2(luck.randf_range(-14, 14), luck.randf_range(4, 14))
					on.draw_polyline(PackedVector2Array([at, next, next + Vector2(luck.randf_range(-10, 10), 9)]), Color("ffe0de"), 2.0)
			if _time(e) > 0.3:
				var glow := 14.0 + 6.0 * sin(now * 9.0)
				on.draw_line(Vector2(6, -110), Vector2(6 + glow, -112), Color("ff6d80"), 2.0)
		"escurece":
			var lit := smoothstep(0.5, 0.9, Olorff.part(e))
			for eye: float in [-1.0, 1.0]:
				on.draw_line(Vector2(4.0 + eye * 9.0, -112.0 - 3.0), Vector2(4.0 + eye * 3.0, -110.0), Color(Color("ff5a46"), lit), 1.0 + 2.0 * lit)
		"nasce":
			_burst(on, Vector2(0, -30), Olorff.part(e), [Color("8f1a18"), Color("ff7a5c"), Color("2c0a16")], 44, 5)
		"quebra":
			_burst(on, Vector2(0, -50), _time(e) / 0.7, [Color("a83c4a"), Color("2c0a16"), Color("701a2c")], 40, 3)
		"agita":
			for i in int(_time(e) * 9.0):
				on.draw_arc(Vector2(sin(i * 12.9 + int(now * 12.0)) * 15.0, -168.0 + cos(i * 7.3 + int(now * 12.0)) * 22.0), 2.0, 0.0, TAU, 8, Color("8ab8e8"), 1.0)
		"pedra", "anda", "corta":
			if e.pose != "pedra" or e.timer < 0.25:
				var u: float = cut(e)[0] if not cut(e).is_empty() else 0.0
				on.draw_line(Vector2(side * (4.0 + 16.0 * u), -111.0 + 24.0 * u), Vector2(side * (11.0 + 16.0 * u), -111.0 + 24.0 * u), Color("ff3048"), 3.0)
		"sobe_terra":
			var luck := RandomNumberGenerator.new()
			luck.seed = hash(e.id)
			for i in 12:
				var u := fposmod(Olorff.part(e) + luck.randf(), 1.0)
				on.draw_rect(Rect2(Vector2(luck.randf_range(-44, 44), -200.0 * u * (1.0 - u) * luck.randf()), Vector2(5, 5)), Color(["8c6a4a", "5a3c28", "c9a27a"][i % 3]))
	if e.raged and e.pose != "inverte":
		for hole: Array in _holes:
			var k: float = (now - hole[2]) / HOLE_S
			if hole[0] == e.id and k >= 0.0 and k < 1.0:
				_spurt(on, hole[1] * 2.0, k, 1.0 if hole[1].x < 0.0 else -1.0)


## A bebida que o tiro arranca do outro lado: três línguas que esticam, afinam e viram pingos.
static func _spurt(on: CanvasItem, at: Vector2, k: float, way: float) -> void:
	var out := Vector2(way * 18.0, at.y)
	for i in 3:
		var lean: float = [-0.5, 0.05, 0.42][i]
		var far: float = [44.0, 74.0, 50.0][i] * (1.0 - pow(1.0 - minf(1.0, k * 2.6), 2.0))
		var fat: float = [6.0, 8.0, 5.5][i] * maxf(0.0, 1.0 - k * 1.9)
		var fall := 60.0 * k * k
		if fat > 2.0:
			for layer: Array in [[1.5, "2b4684"], [0.0, "dce9f9"], [-2.5, "ffffff"]]:
				var up := PackedVector2Array()
				var down := PackedVector2Array()
				for j in 9:
					var u := j / 8.0
					var spot := out + Vector2(way * far * u, lean * far * u + fall * u * u + 3.0 * sin(u * 7.0 - k * 22.0 + i) * u)
					var half := maxf(0.0, fat * (1.0 - u * 0.75) + layer[0])
					up.append(spot - Vector2(0, half))
					down.append(spot + Vector2(0, half))
				strip(on, up, down, Color(layer[1]))
		var luck := RandomNumberGenerator.new()
		luck.seed = i + 11
		for j in 5:
			var speed := luck.randf_range(0.7, 1.7)
			var spot := (out + Vector2(way * far * speed, lean * far * speed + luck.randf_range(-9, 9) + 95.0 * k * k)).round()
			var size := luck.randf_range(2.0, 5.0) * (1.0 - k)
			if k > 0.08 and size > 1.0:
				on.draw_circle(spot, size, WHITE if j % 2 else Color("dce9f9"))


static func _burst(on: CanvasItem, at: Vector2, k: float, tones: Array, amount: int, key: int) -> void:
	if k < 0.0 or k >= 1.0:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = key
	for i in amount:
		var way := Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(20, 130) * k
		var size := luck.randf_range(3, 9)
		on.draw_rect(Rect2(at + way * Vector2(1, 0.7) + Vector2(0, luck.randf_range(-50, 50) * (1.0 - k) + 70.0 * k * k), Vector2(size, size)), tones[i % tones.size()])


# --- No chão


static func oval(on: CanvasItem, at: Vector2, radius: float, color: Color, line_width := 0.0) -> void:
	on.draw_set_transform(at, 0.0, Vector2(1.0, Olorff.FLAT))
	if line_width > 0.0:
		on.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, color, line_width)
	else:
		on.draw_circle(Vector2.ZERO, radius, color)
	on.draw_set_transform(Vector2.ZERO)


static func target(on: CanvasItem, at: Vector2, radius: float, k: float, now: float) -> void:
	oval(on, at, radius, Color(BLOOD, 0.27 + 0.35 * k))
	oval(on, at, radius, WHITE if k > 0.8 and int(now * 20.0) % 2 else RED, 1.5)
	oval(on, at, radius * (1.0 + 1.2 * (1.0 - k)), Color(1, 1, 1, 0.66), 1.0)


static func wave(on: CanvasItem, at: Vector2, k: float, radius: float) -> void:
	if k < 0.0 or k >= 1.0:
		return
	var size := radius * (0.25 + 0.75 * pow(k, 0.6))
	oval(on, at, size, Color(Color("2f6fd8"), 1.0 - k), 5.0)
	oval(on, at, size, Color(1, 1, 1, 1.0 - k), 2.0)
	for i in 9:
		var a := i * TAU / 9.0 + at.x
		on.draw_polyline(PackedVector2Array([at + Vector2(cos(a), sin(a) * 0.5) * size * 0.2, at + Vector2(cos(a + 0.1), sin(a + 0.1) * 0.5) * size * 0.5, at + Vector2(cos(a - 0.05), sin(a - 0.05) * 0.5) * size * 0.8]), Color(Color("3a2030"), 1.0 - k), 1.0)


## Riscos de bebida que espirram para todo lado.
static func drops(on: CanvasItem, at: Vector2, k: float, amount: int, reach: float) -> void:
	if k < 0.0 or k >= 1.0:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = int(at.x) * 7 + int(at.y)
	for i in amount:
		var way := Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(0.4, 1.0) * reach
		var high := luck.randf_range(15, 45)
		var spot := func(u: float) -> Vector2: return at + way * u * Vector2(1, 0.5) - Vector2(0, high * 4.0 * u * (1.0 - u))
		on.draw_line(spot.call(k), spot.call(maxf(0.0, k - 0.09)), WHITE if i % 2 else Color("5a9cf0"), 1.5 if i % 3 == 0 else 1.0)


static func splash(on: CanvasItem, at: Vector2, k: float, side: float, amount: int, reach: float, key: int) -> void:
	if k < 0.0 or k >= 1.0:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = key
	for i in amount:
		var a := luck.randf_range(-0.9, 0.9)
		var far := reach * luck.randf_range(0.3, 1.0) * k
		on.draw_circle(at + Vector2(side * cos(a) * far, sin(a) * far + reach * 0.8 * k * k), 5.0 * (1.0 - k) * luck.randf_range(0.5, 1.0) + 1.0, WHITE if i % 3 else PALE)


## Bebida no chão, com a borda que ondula.
static func puddle(on: CanvasItem, at: Vector2, radius: float, now: float) -> void:
	if radius < 1.0:
		return
	for layer: Array in [[1.0, 1.0, "5f7fb4"], [1.0, 0.0, "c9dcf2"], [0.86, -0.5, "e8f1fb"]]:
		var points := PackedVector2Array()
		for i in 48:
			var a := i * TAU / 48.0
			points.append(at + Vector2(cos(a) * (radius * layer[0] + sin(a * 5.0 + now * 3.0) * minf(3.0, radius * 0.08) + sin(a * 3.0 - now * 2.0) * minf(2.5, radius * 0.07)),
				layer[1] + sin(a) * (radius * layer[0] * 0.36 + sin(a * 4.0 + now * 2.6) * minf(1.5, radius * 0.05))))
		on.draw_colored_polygon(points, Color(layer[2]))
	for i in 3:
		var k := fposmod(now * 0.5 + i / 3.0, 1.0)
		on.draw_set_transform(at, 0.0, Vector2(1, 0.36))
		on.draw_arc(Vector2.ZERO, radius * k * 0.8, 0.0, TAU, 32, WHITE if i % 2 else Color("a9c4e6"), 1.0)
		on.draw_set_transform(Vector2.ZERO)
	on.draw_line(at + Vector2(-radius * 0.55, -radius * 0.16), at + Vector2(-radius * 0.2, -radius * 0.24), WHITE, 1.5)


static func _flame(on: CanvasItem, at: Vector2, now: float, size: float) -> void:
	var lean := sin(now * 13.0 + at.x)
	var high := (6.5 + 2.0 * sin(now * 9.0 + at.x * 1.7)) * size
	for layer: Array in [[3.5, 1.0, "3f7fe0"], [1.6, 0.62, "d8f2ff"]]:
		var half: float = layer[0] * size
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-half, 0), at + Vector2(-half + lean * 0.5, -high * 0.45 * layer[1]), at + Vector2(lean, -high * layer[1]), at + Vector2(half, -high * 0.4 * layer[1]), at + Vector2(half, 0)]), Color(layer[2]))


## Sombra, reflexo e poça embaixo dele. true quando este desenho toma o lugar do comum.
static func under(on: CanvasItem, e: Dictionary, now: float) -> bool:
	if Olorff.is_statue(e):
		oval(on, e.pos, maxf(5.0, 12.0 - lift(e) * 0.03), Color(0.05, 0.03, 0.08, 0.35))
		return true
	if not Olorff.is_one(e):
		return false
	var side := -1.0 if e.dir.x < 0.0 else 1.0
	var spill: Vector2 = e.pos + Olorff.SPILL * Vector2(side, 1)
	if not e.raged:
		if e.pose in ["vazio", "escurece"]:
			return true
		oval(on, e.pos, maxf(5.0, 15.0 - lift(e) * 0.045), Color(0.05, 0.03, 0.08, 0.35))
		if e.pose == "despeja":
			var k := Olorff.part(e)
			puddle(on, spill, 64.0 * pow(k, 0.6) if _time(e) > 0.25 else 0.0, now)
		elif e.pose == "gota":
			puddle(on, spill, 64.0, now)
		return true
	match e.pose:
		"inverte":
			puddle(on, spill, 64.0 + 5.0 * sin(now * 5.0), now)
			if _time(e) > 0.8:
				_boil(on, spill, now)
		"ergue":
			puddle(on, e.pos, 64.0 - 20.0 * smoothstep(0.0, 0.7, Olorff.part(e)), now)
			if _time(e) < 0.3:
				_boil(on, e.pos, now)
		"poca", "mira":
			for i in range(3, 0, -1):
				puddle(on, e.pos - e.dir * i * 7.0, 15.0 - i * 2.0, now + i)
			puddle(on, e.pos, 23.0 + 2.0 * sin(now * 14.0), now)
		_:
			oval(on, e.pos + Vector2(0, 2), 47.0, Color(NIGHT, 0.8))
			for i in 2:  # ondas que saem da poça
				var out := fposmod(now * 0.6 + i * 0.5, 1.0)
				on.draw_set_transform(e.pos + Vector2(0, 2), 0.0, Vector2(1, 0.2))
				on.draw_arc(Vector2.ZERO, 40.0 + 20.0 * out, 0.0, TAU, 40, Color(PALE, 0.7 * (1.0 - out)), 1.5)
				on.draw_set_transform(Vector2.ZERO)
	if e.pose == "rodada":
		on.draw_set_transform(e.pos + Vector2(0, -4), 0.0, Vector2(1, 0.45))
		on.draw_arc(Vector2.ZERO, 98.0, 0.0, TAU, 60, Color(RED, 0.6), 1.5)
		on.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(GREEN, 0.5), 1.5)
		on.draw_set_transform(Vector2.ZERO)
	return true


static func _boil(on: CanvasItem, at: Vector2, now: float) -> void:
	for i in 14:
		var u := fposmod(now * 1.8 + i * 0.37, 1.0)
		if u < 0.85:
			var spot := at + Vector2(sin(i * 5.1) * 35.0, cos(i * 3.7) * 7.0 - 2.5 * u)
			on.draw_circle(spot, 2.0 + 4.0 * u, BLUE)
			on.draw_circle(spot, 1.4 + 4.0 * u, Color("f3f8ff"))


## Os golpes no chão. false se o perigo não é dele.
static func hazard(on: CanvasItem, h: Dictionary, now: float) -> bool:
	if not str(h.kind).begins_with("ol_"):
		return false
	var coming: bool = h.delay > 0.0
	var k := clampf(1.0 - h.delay / maxf(0.01, h.warn), 0.0, 1.0)
	var gone := clampf(1.0 - h.left / maxf(0.01, h.span), 0.0, 1.0)
	var way: Vector2 = h.get("way", Vector2.ZERO)
	match h.kind:
		"ol_bote", "ol_soco", "ol_martelo", "ol_gancho":
			if coming:
				target(on, h.pos, h.radius, k, now)
			else:
				var far: float = h.radius * {"ol_bote": 1.7, "ol_soco": 1.8, "ol_martelo": 2.1, "ol_gancho": 1.8}[h.kind]
				wave(on, h.pos, gone, far)
				drops(on, h.pos, gone, 40 if h.kind == "ol_martelo" else 24, far)
		"ol_corte":
			if coming and k > 0.35:
				on.draw_set_transform(h.pos, 0.0, Vector2(1, Olorff.FLAT))
				on.draw_line(-way, way, Color(BLOOD, 0.35 * k), h.radius * 1.6)
				on.draw_set_transform(Vector2.ZERO)
		"ol_giro":
			if coming:
				if h.delay < 0.45:
					target(on, h.pos, h.radius, 1.0 - h.delay / 0.45, now)
			else:
				wave(on, h.pos, gone, h.radius * 1.5)
		"ol_jato":
			var from: Vector2 = h.pos - way
			if coming:
				on.draw_line(from, h.pos + way, Color(BLOOD, 0.16 + 0.24 * k), h.radius)
				on.draw_line(from, h.pos + way, Color(RED, 0.4 + 0.5 * k), 1.0)
			else:
				_wet(on, from, from + way * 2.0 * clampf(0.5 + (h.span - h.left) * 3.0, 0.0, 1.0))
		Olorff.FIRE:
			if not coming:
				var steps := maxi(2, int(way.length() * 2.0 / 8.0))
				var size: float = minf(1.0, h.left * 2.0) * minf(1.0, (h.span - h.left) * 5.0 + 0.2) * 1.25
				_wet(on, h.pos - way, h.pos + way)
				for i in steps:
					_flame(on, h.pos - way + way * 2.0 * (i + 0.5) / steps + Vector2(0, sin(i * 2.1) * 2.0), now, size)
	return true


static func _wet(on: CanvasItem, from: Vector2, to: Vector2) -> void:
	var steps := maxi(1, int(from.distance_to(to) / 8.0))
	for i in steps + 1:
		var at := from.lerp(to, i / float(steps))
		on.draw_set_transform(at, 0.0, Vector2(1, 0.42))
		on.draw_circle(Vector2.ZERO, 6.0, Color("b8d8f4"))
		on.draw_set_transform(Vector2.ZERO)
		on.draw_line(at + Vector2(-3, -1), at + Vector2(1.5, -1), WHITE, 1.0)


# --- Por cima de tudo


static func word(on: CanvasItem, at: Vector2, text: String, color: Color, edge: Color, size := 8) -> void:
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := (at - Vector2(wide / 2.0, 0)).round()
	on.draw_string_outline(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, edge)
	on.draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func over(on: CanvasItem, e: Dictionary, now: float) -> void:
	if Olorff.is_statue(e):
		return
	var k := Olorff.part(e)
	var t := _time(e)
	var side := -1.0 if e.dir.x < 0.0 else 1.0
	var top: Vector2 = e.pos + Vector2(0, -72)
	match e.pose:
		"voa":
			if e.hand == "2" and k > 0.38 and k < 0.8:
				word(on, e.pos + Vector2(0, -20), "ESPERE...", WHITE, WINE)
		"finta":
			word(on, top, "...", WHITE, WINE, 16)
		"cansado":
			word(on, top + Vector2(0, 8), "AGORA!", GREEN, Color("1a3a10"))
		"agita":
			if t > 0.3:
				word(on, top + Vector2(-34 * side, -14), "CHAC CHAC", WHITE, WINE)
		"jato":
			pass
		"ajoelha":
			if t < 1.4:
				word(on, top + Vector2(0, 10), "IMUNE", Color("c9c4d0"), WINE)
		"aberto":
			word(on, top + Vector2(0, 16), "SEM ESCUDO!", GREEN, Color("1a3a10"))
		"abre":
			if t < 0.55:
				word(on, top + Vector2(28 * side, -18), "POC!", WHITE, BLOOD, 16)
			var spot: Vector2 = e.pos + Vector2((10 + 60 * k) * side, -75.0 - 360.0 * k * (1.0 - k) * 0.5 + 30.0 * k)
			on.draw_rect(Rect2(spot - Vector2(2.5, 3), Vector2(5, 6)), Color("3a2418"))
			on.draw_rect(Rect2(spot - Vector2(1.5, 2), Vector2(3, 4)), Color("c9a27a"))
			drops(on, e.pos + Vector2(8 * side, -75), k, 16, 30.0)
		"despeja", "gota":
			_stream(on, e, side, t, now)
		"rodada":
			if k > 0.55:
				word(on, e.pos + Vector2(0, 24), "COLADO NELE NÃO PEGA", GREEN, Color("1a3a10"))
	if Olorff.dense(e):
		word(on, e.pos + Vector2(0, -84), "CORPO DENSO!", GOLD, WINE)
	if e.pose == "urro":
		wave(on, e.pos, t / 0.8, 165.0)
		drops(on, e.pos + Vector2(0, -30), t / 0.7, 40, 130.0)
	if e.pose == "ergue":
		for j in 3:
			splash(on, e.pos + Vector2((j - 1) * 25, -10), (t - 0.1 - j * 0.12) / 0.7, [-1.0, 0.2, 1.0][j], 12, 45.0, j)
	if e.raged:
		for hole: Array in _holes:
			var age: float = now - hole[2]
			if hole[0] == e.id and age >= 0.0 and age < 0.9:
				word(on, e.pos + Vector2(0, -97.0 - age * 7.0), "ATRAVESSOU", PALE, NIGHT)
				break
		if now < _says.get(e.id, -1.0):
			EntrosaArt.balloon(on, top + Vector2(0, -6), "Destilado nunca congela!")


## Toda a bebida saindo da garrafa, da boca até a poça.
static func _stream(on: CanvasItem, e: Dictionary, side: float, t: float, now: float) -> void:
	var mouth: Vector2 = e.pos + Vector2(17 * side, -44)
	var floor_: Vector2 = e.pos + Olorff.SPILL * Vector2(side, 1)
	var ending: bool = e.pose == "gota"
	if ending and t >= 0.12:
		var k := clampf((t - 0.15) / 0.35, 0.0, 1.0)
		if k < 1.0:
			var at := mouth.lerp(floor_, k * k)
			on.draw_circle(at, 2.0, WHITE)
			on.draw_line(at, at + Vector2(0, -5), BLUE, 1.0)
		return
	var fall := 1.0 if ending else minf(1.0, t / 0.28)
	var wide := 2.0 if ending else maxf(1.0, (1.5 + 8.5 * clampf((t - 0.2) / 0.8, 0.0, 1.0)) * (1.0 - clampf((t - 2.1) / 0.6, 0.0, 0.8)))
	var from := mouth.lerp(floor_, clampf(t / 0.12, 0.0, 1.0)) if ending else mouth
	var to := mouth.lerp(floor_, pow(fall, 1.6))
	for layer: Array in [[-1.18, 1.18, "5f7fb4"], [-1.0, 1.0, "d7e6f7"], [-0.75, -0.1, "ffffff"]]:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in 27:
			var thick := wide * (0.45 + 0.55 * minf(1.0, i / 6.0)) * (1.0 + 0.16 * sin(i * 0.8 - now * 26.0))
			var at := from.lerp(to, i / 26.0) + Vector2(1.2 * sin(i * 0.35 - now * 14.0), 0)
			left.append(at + Vector2(thick * layer[0], 0))
			right.append(at + Vector2(thick * layer[1], 0))
		strip(on, left, right, Color(layer[2]))
	if fall >= 1.0:
		for j in 16:
			var k := fposmod(now * 2.4 + j * 0.61, 1.0)
			var a := PI + fposmod(j * 2.17, PI)
			on.draw_circle(floor_ + Vector2(cos(a) * (12.0 + j) * k * (1.0 + wide / 7.0), -34.0 * k * (1.0 - k) * (0.6 + 0.05 * j)), 1.0 + (j % 3) * 0.5, WHITE if j % 3 else Color("a9c4e6"))


static func show_fact(on: Node2D, fact: Dictionary, now: float) -> bool:
	if not str(fact.fx).begins_with("ol_"):
		return false
	match fact.fx:
		"ol_furo":
			_holes = _holes.filter(func(hole: Array) -> bool: return now - hole[2] < 1.0 and now >= hole[2])
			_holes.append([fact.hand, fact.pos, now])
		"ol_gelo":
			_says[fact.hand] = now + 2.4
		"ol_poc":
			if on.has_method("_text"):
				var l: Label = on._text("POC!", fact.pos + Vector2(0, -84), WHITE, 16)
				l.add_theme_color_override("font_outline_color", BLOOD)
	return true
