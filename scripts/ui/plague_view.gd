extends DomainView
## Módulo 09 — desenho da Peste Negra: sala dentro de um queijo mofado, os quatro
## ratos, a Ratoeira, a Enxurrada, a Carroça da Peste e o que o Rodízio copia dos
## outros domínios. Só lê o estado do domínio.
const Plague := preload("res://scripts/combat/plague.gd")
const Wild := preload("res://scripts/combat/wild.gd")
const Judgment := preload("res://scripts/combat/judgment.gd")
const InfernoView := preload("res://scripts/ui/inferno_view.gd")
const OTHERS := {"robo_tv": "mendigo", "robo_lata": "mendigo", "robo_pneu": "mendigo", "alvo": "mendigo", "entulho": "mendigo",
	"impacto": "mendigo", "lobo_espectral": "cachorro_ouvido", "marca_medo": "cachorro_ouvido", "rugido": "cachorro_ouvido",
	"garras": "cachorro_ouvido", "serafim": "mariapolus", "juizo": "mariapolus", "chuva_marca": "taroba",
	"chuva_espada": "taroba", "mae": "crianca", "esfera": "crianca", "chama_principal": "clt"}
const BOTS := ["robo_tv", "robo_lata", "robo_pneu"]
const EFFECT_ART := {"contagio": ["contagio", 6], "some": ["rato_some", 5], "luz": ["juizo", 10]}
const RELIC_TIME := 0.8      # o prêmio do Rodízio aparece grande
const TRAP_DROP := 0.3
const MOTHER_IN := 0.4
const INK := Color("1b1424")
const SLIME := Color("74c436")
const SLIME_LIGHT := Color("c9ff6b")
const LANTERN := Vector2(23, -70)  # do pé do coletor até o lampião
const LOAD := Vector2(-22, -42)    # do pé da carroça até a boca dela

var _rats: Array[Sprite2D] = []
var _bots: Array[Sprite2D] = []
var _wolves: Array[Sprite2D] = []
var _seraphs: Array[Sprite2D] = []
var _mother: Sprite2D
var _trap: Sprite2D
var _cart: Sprite2D
var _collector: Sprite2D
var _flying := {}            # criatura -> corpo que voa para a carroça
var _heard := {}             # sons deste quadro que já tocaram
var _leaving := 0.0          # segundos desde que a carroça foi embora
var _stop := Vector2.ZERO    # onde a carroça para
var _mold: Array = []        # {pos, kind}
var _wall_mold: Array = []


func _init() -> void:
	root = "res://assets/dominios/ratao/"
	kind = "ratao"
	crate = "caixa_queijo"
	tone = Color(0.84, 0.8, 0.8)
	sizes = {"rato_da_peste": Vector2(24, 16), "ratoeira_isca": Vector2(96, 72), "coletor": Vector2(72, 88), "carroca_de_ossos": Vector2(144, 88),
		"onda_de_ratos": Vector2(80, 112), "mofo": Vector2(64, 44), "mofo_parede": Vector2(48, 36), "contagio": Vector2(48, 40),
		"rato_some": Vector2(24, 24), "reliquias": Vector2(20, 20), "caixa_queijo": Vector2(32, 32),
		"lobo_espectral": Vector2(32, 24), "rugido": Vector2(160, 112), "garras": Vector2(40, 40), "serafim": Vector2(40, 40),
		"juizo": Vector2(48, 144), "chuva_marca": Vector2(40, 28), "chuva_espada": Vector2(24, 48), "mae": Vector2(64, 64),
		"esfera": Vector2(32, 32), "chama_principal": Vector2(48, 48)}


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://assets/dominios/%s/%s.png" % [OTHERS.get(id, "ratao"), id])
	return _textures[id]


func _make_bodies(actors: Node2D) -> void:
	for i in Plague.RATS:
		_rats.append(_one(actors, "rato_da_peste"))
	for id: String in BOTS:
		_bots.append(_one(actors, id))
	for i in Wild.WOLVES:
		_wolves.append(_one(actors, "lobo_espectral"))
	for i in Judgment.SERAPHS:
		_seraphs.append(_one(actors, "serafim", 3.0))
	_mother = _one(actors, "mae")
	_mother.vframes = 2
	_mother.offset = Vector2(0, -30)
	_trap = _one(actors, "ratoeira_isca")
	_cart = _one(actors, "carroca_de_ossos")
	_collector = _one(actors, "coletor")


func _one(actors: Node2D, id: String, lift := 0.0) -> Sprite2D:
	_body(actors, id, lift)
	return _bodies[-1]


func _opened() -> void:
	_heard.clear()
	_leaving = 0.0
	_spread_mold()


func _ended() -> void:
	for id: String in _flying:
		_flying[id].queue_free()
	_flying.clear()


## Os mofos ficam sempre nos mesmos lugares desta sala, longe uns dos outros.
func _spread_mold() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_room)
	_mold.clear()
	_wall_mold.clear()
	var area := Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE).grow_individual(-34, -20, -34, -24)
	for i in 60:
		if _mold.size() >= clampi(roundi(_room.get_area() / 16.0), 3, 14) or not area.has_area():
			break
		var spot := (area.position + Vector2(rng.randf(), rng.randf()) * area.size).round()
		if _mold.all(func(m: Dictionary) -> bool: return m.pos.distance_to(spot) > 58.0):
			_mold.append({"pos": spot, "kind": _mold.size() % 3})
	var map: VillageMap = ModuleRegistry.get_module("world").map
	for x in range(_room.position.x + 1, _room.end.x - 1, 5):
		if range(x - 1, x + 2).all(func(i: int) -> bool: return not map.plaza.has(Vector2i(i, _room.position.y - 1))):
			_wall_mold.append({"pos": VillageMap.center_of(Vector2i(x, _room.position.y - 1)) + Vector2(0, 8), "kind": _wall_mold.size() % 3})


func _hear(key: String, sound: String) -> void:
	if not _heard.has(key):
		_heard[key] = true
		_sounds.hear({"type": sound})


func _live(dt: float) -> void:
	var state = _domain.plague
	var now: float = _domain.clock()
	_glide(state.spots, dt, func(i: int, _moving: bool) -> int: return (int(clock * 10.0) + i) % 4, _rats)
	for i in _rats.size():
		_rats[i].visible = _rats[i].visible and state.lives(i)
	var bots := PackedVector2Array(_domain.bots.map(func(b: Dictionary) -> Vector2: return b.pos) if _shown else [])
	_glide(bots, dt, func(_i: int, _moving: bool) -> int: return int(clock * 8.0) % 8, _bots)
	_glide(_domain.wild.wolves.spots if _shown else PackedVector2Array(), dt, func(i: int, moving: bool) -> int:
		return (int(clock * (12.0 if moving else 5.0)) + i) % 6, _wolves)
	_glide(_domain.judgment.seraphs.spots if _shown else PackedVector2Array(), dt, func(i: int, moving: bool) -> int:
		var cut := fposmod(clock + i * 0.4, 1.2)
		return 4 + int(cut / 0.1) if not moving and cut < 0.3 else (int(clock * 7.0) + i) % 4, _seraphs)
	_mother.visible = fighting() and state.copying() == "crianca"
	if _mother.visible:
		_jump()
	_set_trap(state)
	_drive(dt, now, state)
	if not fighting():
		return
	if state.turn >= 0 and state.age < 1.0:
		_hear("vez%d" % state.turn, "rugido" if state.copying() == "peludinho" else "synergy")
	if state.copying() == "taroba" and state.age >= Plague.SWORDS_AT:
		_hear("espadas%d" % state.turn, "trovao")
	if state.copying() == "mariapolus" and state.age >= Plague.LIGHT_AT:
		_hear("luz%d" % state.turn, "juizo")
	if state.wave >= 0.0:
		_hear("onda", "tremor")
	if state.effects.any(func(e: Dictionary) -> bool: return e.kind == "estalo"):
		_hear("estalo%d" % int(now / 30.0), "slam")
	if now >= Plague.CART_AT:
		_hear("carroca", "wave_last")


## A mãe cai do céu quando a vez da Criança começa e pula no meio da sala.
func _jump() -> void:
	var step := fposmod(_domain.mother.time * 8.0 + 12.0, 16.0)
	var high := 35.0 * maxf(0.0, 1.0 - pow((step - 7.5) / 4.5, 2.0))
	_mother.modulate.a = clampf(_domain.plague.age / MOTHER_IN, 0.0, 1.0) * 0.85
	_mother.frame = int(step)
	_mother.position = _domain.mother.center(_room)
	_mother.offset.y = -30.0 - roundf(high)


func _set_trap(state: RefCounted) -> void:
	_trap.visible = fighting() and not state.trap.is_empty()
	if not _trap.visible:
		return
	var eaten: float = 1.0 - state.trap.hp
	var fall := clampf((state.trap.left - Plague.TRAP_TIME + TRAP_DROP) / TRAP_DROP, 0.0, 1.0)
	_trap.frame = clampi(int(eaten * 5.0), 0, 4)
	_trap.position = state.trap.pos + Vector2(0, 14)
	_trap.offset = Vector2(int(clock * 12.0) % 2 if eaten > 0.0 else 0, 2.0 - 36.0 - fall * 90.0)


## A Carroça entra pela esquerda, para à vista do dono, recolhe e vai embora quando tudo acaba.
func _drive(dt: float, now: float, state: RefCounted) -> void:
	var here: bool = (fighting() and now >= Plague.CART_AT) or (not _shown and _closing > 0.0 and _heard.has("carroca"))
	_cart.visible = here
	_collector.visible = here
	if not here:
		return
	if not _heard.has("carroca"):
		var area := Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE)
		_stop = Vector2(maxf(area.position.x + 58.0, minf(origin.x - 112.0, area.end.x - 130.0)),
			clampf(origin.y + 26.0, area.position.y + 60.0, area.end.y - 12.0))
	var coming := 1.0
	if _shown:
		coming = clampf((now - Plague.CART_AT) / (Plague.CART_READY - Plague.CART_AT), 0.0, 1.0)
	else:
		_leaving += dt
	var rolling := coming < 1.0 or _leaving > 0.0
	_cart.position = _stop + Vector2(-120.0 * (1.0 - coming) + 130.0 * _leaving, 0)
	_cart.modulate.a = clampf(coming * 1.6, 0.0, 1.0) * (1.0 - _leaving / END_TIME)
	_collector.position = _cart.position + Vector2(84, 8)
	_collector.modulate.a = _cart.modulate.a
	var bumped: bool = state.grabs.any(func(g: Dictionary) -> bool: return now >= g.at + Plague.FLIGHT and now < g.at + Plague.FLIGHT + 0.3)
	_cart.frame = 4 + int(clock * 12.0) % 4 if bumped else (int(clock * 10.0) % 4 if rolling else 3)
	_collector.frame = int(clock * 8.0) % 4 if rolling else (5 + int(clock * 8.0) % 3 if state.flying_now(now) else 4)
	_reel(now, state)


## Cada doente solta do chão, gira e cai na carroça, na ponta da corrente verde.
func _reel(now: float, state: RefCounted) -> void:
	for grab: Dictionary in state.grabs:
		var part: float = (now - grab.at) / Plague.FLIGHT
		if part < 0.0 or part >= 1.0 or not _shown:
			if _flying.has(grab.id):
				_flying[grab.id].queue_free()
				_flying.erase(grab.id)
			continue
		if not _flying.has(grab.id):
			var pivot := Node2D.new()
			var body: Node2D = InfernoView.make_body(grab.type)
			pivot.add_child(body)
			add_child(pivot)
			pivot.modulate = Color(0.75, 1.15, 0.7)
			_flying[grab.id] = pivot
			if body is EnemyAnimationController:
				(body as EnemyAnimationController).refresh({"pos": Vector2.ZERO, "dir": Vector2.LEFT, "timer": 0.0, "span": 1.0, "attack": "",
					"def": DataRegistry.get_def("enemies", grab.type), "state": _combat.State.CHASE}, _combat.State, clock, 0.0, -1.0)
			body.position = Vector2(0, InfernoView._tall(DataRegistry.get_def("enemies", grab.type)) / 2.0)
		var pull := maxf(0.0, (part - 0.25) / 0.75)
		pull *= pull
		var pivot: Node2D = _flying[grab.id]
		pivot.position = grab.pos.lerp(_cart.position + LOAD, pull) + Vector2(sin(clock * 50.0) * 2.0 if part < 0.25 else 0.0, -8.0 - 46.0 * sin(pull * PI))
		pivot.rotation = -pull * TAU * 1.5
		pivot.scale = Vector2.ONE * (1.0 + 0.4 * sin(minf(1.0, part * 1.4) * PI))


func _paint_floor() -> void:
	var beat := int(clock * 2.0) % 2
	for mold: Dictionary in _mold:
		_stamp(floor_layer, "mofo", mold.pos, mold.kind * 2 + beat)
	for mold: Dictionary in _wall_mold:
		_stamp(floor_layer, "mofo_parede", mold.pos, mold.kind)
	if not fighting():
		return
	var state = _domain.plague
	if not state.trap.is_empty() and state.trap.get("left", 0.0) > 0.0:
		AttackInk.patch(floor_layer, state.trap.pos, Plague.TRAP_REACH,
			clampf(1.0 - state.trap.left / Plague.TRAP_TIME, 0.0, 1.0), Color(SLIME_LIGHT, 0.66), "runa")
	for effect: Dictionary in state.effects:
		if effect.kind == "estalo":
			_plant(floor_layer, "ratoeira_isca", effect.pos + Vector2(0, 16), 5 if effect.left > Plague.EFFECT_TIME * 0.7 else 6)
	match state.copying():
		"taroba":
			var part: float = 1.0 - (Plague.SWORDS_AT - state.age) / Plague.SWORDS_WARN
			if part >= 0.0 and part < 1.0:
				for foe: Dictionary in _domain.targets(_room):
					_stamp(floor_layer, "chuva_marca", foe.pos, int(part * 8.0))
		"crianca":
			floor_layer.draw_set_transform(_mother.position, 0.0, Vector2(1.0, 0.35))
			floor_layer.draw_circle(Vector2.ZERO, 24.0, Color(INK, 0.3))
			floor_layer.draw_set_transform(Vector2.ZERO)
			for id: int in _domain.mother.thrown():
				if not _domain.mother.is_spent(id):
					_stamp(floor_layer, "esfera", _domain.mother.ball(id, _room), (id + floori(id / 12.0) * 3) % 8)
		"clt":
			_stamp(floor_layer, "chama_principal", origin + Vector2(0, -20), int(clock * 8.0) % 8, Color(1, 1, 1, 0.75))


func _draw() -> void:
	var state = _domain.plague
	if not fighting():
		_draw_effects(state)
		return
	var frame := int(clock * 8.0)
	var now: float = _domain.clock()
	for foe: Dictionary in _domain.targets(_room):
		var level: int = state.stage(foe)
		if level >= 0 and not state.flying(foe.id, now):
			_stamp(self, "infeccao", foe.pos + Vector2(0, -_tall(foe) - 9), level * 4 + frame % 4)
	_draw_copy(state, frame)
	_draw_effects(state)
	if not state.trap.is_empty():
		_draw_life(state.trap)
	if state.wave >= 0.0:
		_draw_wave(state)
	for grab: Dictionary in state.grabs:
		if _flying.has(grab.id):
			_draw_chain(_collector.position + LANTERN, _flying[grab.id].position)
	_draw_relic(state)


func _draw_effects(state: RefCounted) -> void:
	for effect: Dictionary in state.effects:
		var part := clampf(1.0 - effect.left / Plague.EFFECT_TIME, 0.0, 0.999)
		match effect.kind:
			"luz":
				_plant(self, "juizo", effect.pos + Vector2(0, 5), int(part * 10.0))
			"tremor":
				_stamp(self, "contagio", effect.pos + Vector2(0, -6), int(part * 6.0), Color("ffe9a0"))
			"contagio", "some":
				var art: Array = EFFECT_ART[effect.kind]
				_stamp(self, art[0], effect.pos + Vector2(0, -6), int(part * art[1]))


## O que os outros domínios desenham na frente dos atores.
func _draw_copy(state: RefCounted, frame: int) -> void:
	match state.copying():
		"mendigo":
			for bot: Dictionary in _domain.bots:
				if bot.beam > 0.0:
					AttackInk.cut(self, bot.pos.lerp(bot.aim, 0.5), (bot.aim - bot.pos) * 0.5, 2.5,
						clampf(bot.beam / 0.16, 0.0, 1.0), SLIME_LIGHT)
			for drop: Dictionary in _domain.rain:
				if drop.delay > 0.0:
					_stamp(self, "alvo", drop.pos, frame % 8)
					_stamp(self, "entulho", drop.pos - Vector2(0, drop.delay * 100.0), frame % 8)
				else:
					_stamp(self, "impacto", drop.pos, frame % 8)
		"peludinho":
			if state.age < RELIC_TIME:
				_stamp(self, "rugido", origin + Vector2(0, -8), int(state.age / RELIC_TIME * 8.0), Color.WHITE, 1.4)
			for foe: Dictionary in _domain.targets(_room):
				if _domain.wild.marks.has(foe.id):
					_stamp(self, "marca_medo", foe.pos + Vector2(11, -_tall(foe) - 9), frame % 8)
			for effect: Dictionary in _domain.wild.effects:
				if effect.kind == "garras":
					_stamp(self, "garras", effect.pos + Vector2(0, -8), int(clampf(1.0 - effect.left / Wild.EFFECT_TIME, 0.0, 0.999) * 6.0))
		"taroba":
			var left: float = Plague.SWORDS_AT - state.age
			if left > 0.0 and left <= Plague.SWORDS_WARN:
				var fall := clampf(1.0 - left / 0.2, 0.0, 1.0)
				for foe: Dictionary in _domain.targets(_room):
					_plant(self, "chuva_espada", foe.pos + Vector2(0, 2.0 - (_tall(foe) + 12.0) * (1.0 - fall * fall)), frame % 4,
						Color(1, 1, 1, clampf((Plague.SWORDS_WARN - left) / 0.25, 0.0, 1.0)))


func _draw_life(trap: Dictionary) -> void:
	var at: Vector2 = (trap.pos + Vector2(-30, -62)).round()
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(64, 9)), Color.WHITE)
	draw_rect(Rect2(at - Vector2.ONE, Vector2(62, 7)), INK)
	draw_rect(Rect2(at, Vector2(roundf(60.0 * trap.hp), 5)), SLIME)
	draw_rect(Rect2(at, Vector2(roundf(60.0 * trap.hp), 1)), SLIME_LIGHT)


func _draw_wave(state: RefCounted) -> void:
	var area := Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE)
	var size := _size("onda_de_ratos")
	var rows := maxi(1, ceili((area.size.y - 16.0) / 88.0))
	for column in 2:
		for i in rows:
			var y := area.position.y + 48.0 + (area.size.y - 88.0) * (i / maxf(1.0, rows - 1.0)) if rows > 1 else area.get_center().y
			var x: float = state.front(_room) - size.x * (0.3 + 0.55 * column)
			if x > area.position.x - 24.0:
				_stamp(self, "onda_de_ratos", Vector2(x, y), (int(clock * 12.0) + i * 3 + column) % 8)


func _draw_chain(from: Vector2, to: Vector2) -> void:
	var amount := maxi(2, int(from.distance_to(to) / 5.0))
	for i in amount + 1:
		var part := float(i) / amount
		var at := from.lerp(to, part) + Vector2(0, -14.0 * sin(part * PI))
		var wide := 2.5 if (i + int(clock * 12.0)) % 2 else 1.5
		draw_circle(at, wide + 1.0, Color("1f3a1c"))
		draw_circle(at, wide, SLIME_LIGHT)


## O prêmio da vez salta da cabeça; com o Poder pronto, o próximo fica esperando.
func _draw_relic(state: RefCounted) -> void:
	if state.turn >= 0 and state.age < RELIC_TIME:
		var part: float = state.age / RELIC_TIME
		_stamp(self, "reliquias", origin + Vector2(0, -44 - 12.0 * part), state.turn % 6, Color(1, 1, 1, 1.0 - part * part), 1.6)
	elif state.copying() == "" and _domain.clock() < Plague.CART_AT:
		_stamp(self, "reliquias", origin + Vector2(0, -36 + roundf(1.5 * sin(clock * 5.0))), (state.turn + 1) % 6, Color(1, 1, 1, 0.9))
