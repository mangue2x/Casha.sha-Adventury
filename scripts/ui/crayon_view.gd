extends Node2D
## Módulo 09 — desenho de Eu Vou Contar Pra Minha Mãe. Papel, céu, giz e bolinhas
## ficam atrás dos atores, e a mãe entra na ordem de profundidade deles. Só lê o
## estado do domínio.
const ROOT := "res://assets/dominios/crianca/"
const SKY := Vector2(320, 52)
const SKY_DOWN := 14.0     # quanto o céu desce sobre a primeira fila do piso
const FALL_TIME := 0.5     # a mãe cai do céu no fim da entrada
const FALL := 130.0
const FADE_TIME := 0.6
const POP_TIME := 0.4
const FAINT := 0.45        # a mãe clareia quando tem alguém atrás dela

const PAPER := Color(0.84, 0.8, 0.76)  # papel mais escuro, para o texto e os avisos aparecerem

var floor_layer := Node2D.new()
var body := Sprite2D.new()
var clock := 0.0
var origin := Vector2.ZERO
var scene: DomainScene
var _room := Rect2i()
var _shown := false
var _fade := 0.0
var _seen := PackedByteArray()
var _pops: Array = []  # {pos, left}
var _domain
var _textures := {}


func install(ground: Node2D, actors: Node2D, combat: GameModule) -> void:
	_domain = combat.domain
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)
	body.texture = _tex("mae")
	body.hframes = 8
	body.vframes = 2
	body.offset = Vector2(0, -30)
	body.visible = false
	actors.add_child(body)


func refresh(dt: float, world: GameModule) -> void:
	var on: bool = _domain.kind(_domain.owner) == "crianca" and _domain.room.has_area()
	if on and not _shown:
		_room = _domain.room
		_seen = PackedByteArray()
		_pops.clear()
	_fade = FADE_TIME if on else maxf(0.0, _fade - dt)
	_shown = on
	visible = _fade > 0.0
	floor_layer.visible = visible
	body.visible = on and _domain.intro < FALL_TIME
	if not visible:
		return
	if _domain.clash <= 0.0:
		clock += dt
	for pop: Dictionary in _pops:
		pop.left -= dt
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p.left > 0.0)
	if on:
		origin = world.actor(_domain.owner).get("position", origin)
		_burst()
		_jump(world)
	# No fim, o círculo fecha. Se outro domínio toma a sala, o papel só clareia.
	modulate.a = 1.0 if _domain.owner == "" else _fade / FADE_TIME
	floor_layer.modulate.a = modulate.a
	floor_layer.queue_redraw()
	queue_redraw()


## As bolinhas gastas desde o último quadro estouram onde estavam.
func _burst() -> void:
	var state = _domain.mother
	if _seen.size() == state.used.size():
		for id in state.thrown():
			if state.is_spent(id) and not _seen[id >> 3] & (1 << (id & 7)):
				_pops.append({"pos": state.ball(id, _room), "left": POP_TIME})
	_seen = state.used.duplicate()


## A folha tem 16 quadros por pulo; o 12 é o momento em que ela bate no chão.
func _jump(world: GameModule) -> void:
	var step := fposmod(_domain.mother.time * 8.0 + 12.0, 16.0)
	var height := 35.0 * maxf(0.0, 1.0 - pow((step - 7.5) / 4.5, 2.0))
	if _domain.intro > 0.0:
		step = 8.0
		height = _domain.intro / FALL_TIME * FALL
	body.frame = int(step)
	body.position = _domain.mother.center(_room)
	body.offset.y = -30.0 - roundf(height)
	var cover := Rect2(body.position + Vector2(-28, -60 - height), Vector2(56, 56))
	var hidden: bool = _domain.targets(_room).any(func(foe: Dictionary) -> bool: return cover.has_point(foe.pos)) \
		or world.player_ids().any(func(pid: String) -> bool: return cover.has_point(world.actor(pid).get("position", Vector2.INF)))
	body.modulate.a = move_toward(body.modulate.a, FAINT if hidden else 1.0, 0.1)


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(ROOT + id + ".png")
	return _textures[id]


func _stamp(on: Node2D, id: String, at: Vector2, frame: int, side := 16, tint := Color.WHITE) -> void:
	var tex := _tex(id)
	var columns := maxi(1, floori(tex.get_width() / float(side)))
	var size := Vector2.ONE * side
	on.draw_texture_rect_region(tex, Rect2(at.round(), size),
		Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * side, size), tint)


func closing() -> float:
	return 0.0 if _shown else _fade


func _paint() -> void:
	var frame := int(clock * 8.0) % 8
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var ring := _room.grow(1)
	for y in range(_room.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			if _room.has_point(cell):
				_stamp(floor_layer, "piso", Vector2(cell * 16), posmod(hash(cell), 56), 16, PAPER)
			elif not map.plaza.has(cell):
				_stamp(floor_layer, "giz", Vector2(cell * 16), posmod(x + y * 3, 8))
	var area := Rect2(_room.position * 16, _room.size * 16)
	_paint_sky(area, frame)
	if _room.size.x >= 8 and _room.size.y >= 7:
		_stamp(floor_layer, "casa", Vector2(area.position.x + 2, area.end.y - 34), 0, 32)
		_stamp(floor_layer, "flor", Vector2(area.position.x + 32, area.end.y - 33), frame, 32)
		_stamp(floor_layer, "bicho", area.end - Vector2(34, 33), frame, 32)
	if not _shown or _domain.intro > 0.0:
		return
	var state = _domain.mother
	floor_layer.draw_set_transform(state.center(_room), 0.0, Vector2(1.0, 0.35))
	floor_layer.draw_circle(Vector2.ZERO, 24.0, Color(0.19, 0.13, 0.24, 0.3))
	floor_layer.draw_set_transform(Vector2.ZERO)
	var thrown: int = state.thrown()
	for id in thrown:
		if not state.is_spent(id):
			var at: Vector2 = state.ball(id, _room)
			if id >= thrown - 24:
				var before: Vector2 = state.ball(id, _room, 0.2)
				var drift := before.distance_to(at)
				if drift > 0.3:
					AttackInk.projectile(floor_layer, at, before.direction_to(at), drift,
						Color("f8d783") if id % 2 == 0 else Color("a4d4ca"), "gelo", false)
			_stamp(floor_layer, "esfera", at - Vector2(16, 16), (id + floori(id / 12.0) * 3) % 8, 32)


## O arco-íris fica no meio; nas pontas o céu se repete.
func _paint_sky(area: Rect2, frame: int) -> void:
	var tex := _tex("ceu")
	var left := area.position.x - 16.0
	var wide := area.size.x + 32.0
	var from := (SKY.x - wide) / 2.0
	var x := 0.0
	while x < wide:
		var inside := fposmod(from + x, SKY.x)
		var part := minf(SKY.x - inside, wide - x)
		floor_layer.draw_texture_rect_region(tex, Rect2(left + x, area.position.y + SKY_DOWN - SKY.y, part, SKY.y),
			Rect2(frame * SKY.x + inside, 0, part, SKY.y))
		x += part


func _draw() -> void:
	for pop: Dictionary in _pops:
		_stamp(self, "impacto", pop.pos - Vector2(16, 16), clampi(int((1.0 - pop.left / POP_TIME) * 8.0), 0, 7), 32)
	if not _shown or _domain.intro > 0.0:
		return
	var frame := int(clock * 8.0) % 8
	_stamp(self, "aura", origin - Vector2(16, 22), frame, 32)
	var since := fposmod(_domain.mother.time, _domain.mother.JUMP)
	if since < 0.5:
		for side: float in [-28.0, 28.0]:
			_stamp(self, "impacto", _domain.mother.center(_room) + Vector2(side - 16, -18), clampi(int(since * 16.0), 0, 7), 32)
