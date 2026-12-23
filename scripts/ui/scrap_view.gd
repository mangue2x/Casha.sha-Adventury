extends Node2D
## A camada do piso fica atrás dos atores. Robôs e entulho ficam na frente.
const ROOT := "res://assets/dominios/mendigo/"
var floor_layer := Node2D.new()
var textures := {}
var domain
var clock := 0.0
var painted := Rect2i()
var origin := Vector2.ZERO


func install(ground: Node2D, state) -> void:
	domain = state
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)


func _tex(id: String) -> Texture2D:
	if not textures.has(id):
		textures[id] = load(ROOT + id + ".png")
	return textures[id]


func _stamp(layer: Node2D, id: String, pos: Vector2, index: int, side := 16) -> void:
	var tex := _tex(id)
	var cols := maxi(1, tex.get_width() / side)
	var size := Vector2.ONE * side
	var src := Vector2(index % cols, floori(float(index) / cols)) * side
	layer.draw_texture_rect_region(tex, Rect2(pos.round(), size), Rect2(src, size))


func refresh(dt: float, world: GameModule) -> void:
	visible = domain.kind(domain.owner) == "mendigo" and domain.room.has_area()
	floor_layer.visible = visible
	if not visible:
		return
	if domain.clash <= 0:
		clock += dt
	origin = world.actor(domain.owner).get("position", VillageMap.center_of(domain.room.get_center()))
	if painted != domain.room:
		painted = domain.room
		floor_layer.queue_redraw()
	floor_layer.modulate.a = 1.0 - float(domain.intro) * 0.5
	queue_redraw()


func _paint() -> void:
	var inside := painted
	for y in range(inside.position.y, inside.end.y):
		for x in range(inside.position.x, inside.end.x):
			var cell := Vector2i(x, y)
			_stamp(floor_layer, "piso", Vector2(cell * 16), posmod(hash(cell), 56))
	var area := Rect2(inside.position * 16, inside.size * 16)
	floor_layer.draw_rect(area, Color("14583c44"))
	floor_layer.draw_rect(area, Color("96fa72"), false, 1.0)
	if inside.size.x >= 6 and inside.size.y >= 5:
		_stamp(floor_layer, "barris", area.position, 0, 32)
		_stamp(floor_layer, "sucata", area.end - Vector2(32, 32), 0, 32)
		_stamp(floor_layer, "vazamento", Vector2(area.position.x, area.end.y - 32), 2, 32)


func _draw() -> void:
	if not visible or domain == null:
		return
	var frame := int(clock * 8) % 8
	if domain.intro > 0:
		draw_arc(origin, 6 + 110 * (2.0 - domain.intro), 0, TAU, 48, Color("bfff7e"), 2)
	var corner := Vector2(domain.room.position) * 16
	var extent := Vector2(domain.room.size) * 16
	_stamp(self, "tv", corner + Vector2(extent.x - 32, -12), frame, 32)
	_stamp(self, "fumaca", corner + Vector2(0, -17), frame, 32)
	_stamp(self, "aura", origin - Vector2(8, 12), frame)
	for i in domain.bots.size():
		var bot: Dictionary = domain.bots[i]
		if bot.beam > 0:
			draw_line(bot.pos, bot.aim, Color("d4ff61"), 1.5)
		_stamp(self, ["robo_tv", "robo_lata", "robo_pneu"][i], bot.pos - Vector2(8, 8), frame)
	for drop: Dictionary in domain.rain:
		var at: Vector2 = drop.pos - Vector2(8, 8)
		if drop.delay > 0:
			draw_arc(drop.pos, domain.RADIUS, 0, TAU, 24, Color("a3ff8055"), 1)
			_stamp(self, "alvo", at, frame)
			_stamp(self, "entulho", at - Vector2(0, drop.delay * 100.0), frame)
		else:
			_stamp(self, "impacto", at, frame)
