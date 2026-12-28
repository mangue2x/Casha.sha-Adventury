extends DomainView
## Módulo 09 — desenho de O Bicho Vai Pegar: mata fechada à noite, a lua vermelha na
## poça, lobos, rugido, língua e o Lobo da Lua. Só lê o estado do domínio.
const Wild := preload("res://scripts/combat/wild.gd")
const ROAR_TIME := 0.8
const SNAP_TIME := 0.5       # os dentes fecham na tela
const EFFECT_ART := {"garras": ["garras", 6], "tremor": ["tremor", 8], "soco": ["tremor", 8]}
const TONGUE := Color("f0607c")
const TONGUE_TIP := Color("ff9ab0")
const INK := Color("1b1424")
const MOUTH := Vector2(0, -22)

var _shade := GradientTexture2D.new()
var _snap := 0.0
var _last := 0.0
var _roared := 0
var _heard := 0
var _licking := false


func _init() -> void:
	root = "res://assets/dominios/cachorro_ouvido/"
	kind = "peludinho"
	crate = "caixa_totem"
	sizes = {"poca_lua": Vector2(96, 56), "nevoa": Vector2(96, 24), "lobo_espectral": Vector2(32, 24), "aura": Vector2(24, 24),
		"rugido": Vector2(160, 112), "garras": Vector2(40, 40), "tremor": Vector2(96, 64), "lobo_da_lua": Vector2(128, 112),
		"caixa_totem": Vector2(32, 48)}
	# Luar vermelho no meio e mata escura nas bordas.
	_shade.gradient = Gradient.new()
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_shade.gradient.colors = PackedColorArray([Color(0.63, 0.08, 0.16, 0.12), Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.5)])
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 0.5)
	_shade.width = 128
	_shade.height = 128


func _make_bodies(actors: Node2D) -> void:
	for i in Wild.WOLVES:
		_body(actors, "lobo_espectral")


func _opened() -> void:
	_snap = 0.0
	_last = 0.0
	_roared = 0
	_heard = 0


## Matar todo mundo com a mordida acaba com o domínio no mesmo quadro.
func _ended() -> void:
	if _last >= Wild.MOON_BITE - 0.15 and _snap <= 0.0:
		_bite()


func _bite() -> void:
	_snap = SNAP_TIME
	_sounds.hear({"type": "mordida"})


func _live(dt: float) -> void:
	_snap = maxf(0.0, _snap - dt)
	var wild = _domain.wild
	_glide(wild.wolves.spots, dt, func(i: int, moving: bool) -> int:
		return (int(clock * (12.0 if moving else 5.0)) + i) % 6)
	if not fighting():
		return
	var now: float = _domain.clock()
	if now >= Wild.MOON_BITE and _last < Wild.MOON_BITE:
		_bite()
	_last = now
	var roars := floori(now / Wild.ROAR)
	if roars > _roared:
		_sounds.hear({"type": "rugido"})
	_roared = roars
	var quakes: int = wild.effects.filter(func(e: Dictionary) -> bool: return e.kind != "garras").size()
	if quakes > _heard:
		_sounds.hear({"type": "tremor"})
	_heard = quakes
	if wild.tongue != "" and not _licking:
		_sounds.hear({"type": "linguada"})
	_licking = wild.tongue != ""


func _paint_floor() -> void:
	_stamp(floor_layer, "poca_lua", _center(), int(clock * 6.0) % 8)
	if not fighting():
		return
	for effect: Dictionary in _domain.wild.effects:
		if effect.kind != "garras":
			_effect(floor_layer, effect)
	_stamp(floor_layer, "aura", origin + Vector2(0, -6), int(clock * 8.0) % 8)


func _effect(on: Node2D, effect: Dictionary) -> void:
	var art: Array = EFFECT_ART[effect.kind]
	var part := clampf(1.0 - effect.left / Wild.EFFECT_TIME, 0.0, 0.999)
	_stamp(on, art[0], effect.pos + (Vector2(0, -8) if effect.kind == "garras" else Vector2.ZERO), int(part * art[1]), Color.WHITE,
		0.6 if effect.kind == "soco" else 1.0)


func _draw() -> void:
	var area := Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE)
	if fighting():
		_draw_fight(area)
	if _snap > 0.0:
		_draw_teeth(area)


func _draw_fight(area: Rect2) -> void:
	var wild = _domain.wild
	var now: float = _domain.clock()
	var frame := int(clock * 8.0) % 8
	for foe: Dictionary in _domain.targets(_room):
		if wild.marks.has(foe.id):
			_stamp(self, "marca_medo", foe.pos + Vector2(0, -_tall(foe) - 8), frame)
		if foe.id == wild.tongue:
			var from := origin + MOUTH
			var to: Vector2 = foe.pos + Vector2(0, -7)
			AttackInk.cut(self, from.lerp(to, 0.5), (to - from) * 0.5, 4.0, 0.94, TONGUE)
			AttackInk.crease(self, to, from.direction_to(to), 5.0, TONGUE_TIP)
	for effect: Dictionary in wild.effects:
		if effect.kind == "garras":
			_effect(self, effect)
	var since := Wild.since_roar(now)
	if since < ROAR_TIME:
		_stamp(self, "rugido", origin + Vector2(0, -8), int(since / ROAR_TIME * 8.0), Color.WHITE, 1.4)
	var step := _size("nevoa").x
	for row in 3:
		var y := area.position.y + area.size.y * (0.2 + 0.32 * row)
		var x := area.position.x + fposmod(clock * (6.0 + 3.0 * row) + row * 40.0, step) - step
		while x < area.end.x:
			var left := maxf(x, area.position.x)
			var wide := minf(x + step, area.end.x) - left
			if wide > 0.0:
				draw_texture_rect_region(_tex("nevoa"), Rect2(left, y - 12.0, wide, 24), Rect2(frame * step + left - x, 0, wide, 24), Color(1, 1, 1, 0.35))
			x += step
	draw_texture_rect(_shade, area, false)
	if now >= Wild.MOON_RISE and now < Wild.MOON_BITE:
		_draw_moon(now - Wild.MOON_RISE)


## A cabeça sobe da poça, uiva e cresce até morder.
func _draw_moon(age: float) -> void:
	var span := Wild.MOON_BITE - Wild.MOON_RISE
	var up := clampf(age / 0.6, 0.0, 1.0)
	var grow := clampf((age - 1.5) / (span - 1.5), 0.0, 1.0)
	var size := _size("lobo_da_lua")
	var frame := int(clock * 6.0) % 2 + (0 if age < 0.7 else (2 if grow <= 0.0 else 4))
	if grow > 0.0:
		frame = 4
	var wide := size * (1.0 + grow * 0.8)
	var foot := _center() + Vector2(0, 12.0 + grow * 40.0)
	draw_texture_rect_region(_tex("lobo_da_lua"), Rect2((foot - Vector2(wide.x / 2.0, wide.y * up)).round(), Vector2(wide.x, wide.y * up)),
		Rect2(frame * size.x, 0, size.x, size.y * up), Color(1, 1, 1, 0.92))


## Os dentes fecham sobre a sala, de cima e de baixo.
func _draw_teeth(area: Rect2) -> void:
	var part := _snap / SNAP_TIME
	draw_rect(area, Color(0.94, 0.29, 0.26, 0.4 * part))
	var reach := area.size.y * 0.5 * minf(1.0, part * 1.4)
	var amount := maxi(4, roundi(area.size.x / 32.0))
	var wide := area.size.x / amount
	for i in amount:
		var x := area.position.x + i * wide
		var long := reach * (1.0 if i % 2 == 0 else 0.8)
		for tooth: Array in [[area.position.y, long], [area.end.y, -long]]:
			var points := PackedVector2Array([Vector2(x + 1, tooth[0]), Vector2(x + wide - 1, tooth[0]), Vector2(x + wide / 2.0, tooth[0] + tooth[1])])
			if absf(tooth[1]) > 2.0:
				draw_colored_polygon(points, Color.WHITE)
				points.append(points[0])
				draw_polyline(points, Color("174a66"), 1.5)
