extends Node2D
## A camada do piso fica atrás dos atores. Robôs e entulho ficam na frente.
const ROOT := "res://assets/dominios/mendigo/"
var floor_layer := Node2D.new()
var _warning_layer: Node2D
var textures := {}
var domain
var clock := 0.0
var painted := Rect2i()
var origin := Vector2.ZERO
var scene: DomainScene
var _closing := 0.0
var _shown := false


func install(ground: Node2D, state) -> void:
	domain = state
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)
	_warning_layer = Node2D.new()
	ground.add_child(_warning_layer)
	_warning_layer.draw.connect(_paint_warnings)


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
	var on: bool = domain.kind(domain.owner) == "mendigo" and domain.room.has_area()
	_closing = maxf(0.0, _closing - dt)
	if _shown and not on and domain.owner == "":
		_closing = DomainScene.CLOSE
	elif domain.owner != "":
		_closing = 0.0
	_shown = on
	visible = on or _closing > 0.0
	floor_layer.visible = visible
	_warning_layer.visible = on
	if not visible:
		return
	if not on:
		queue_redraw()
		return
	if domain.clash <= 0:
		clock += dt
	origin = world.actor(domain.owner).get("position", VillageMap.center_of(domain.room.get_center()))
	if painted != domain.room:
		painted = domain.room
		floor_layer.queue_redraw()
	_warning_layer.queue_redraw()
	queue_redraw()


## Segundos que faltam para o cenário sumir, depois do fim.
func closing() -> float:
	return _closing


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


func _paint_warnings() -> void:
	if not _shown or domain.intro > 0.0:
		return
	for drop: Dictionary in domain.rain:
		if drop.delay > 0.0:
			AttackInk.patch(_warning_layer, drop.pos, domain.RADIUS, clampf(1.0 - drop.delay / 0.65, 0.0, 1.0),
				Color("cce570"), "pedra")


func _draw() -> void:
	if not visible or not _shown or domain == null or domain.intro > 0.0:
		return
	var frame := int(clock * 8) % 8
	var corner := Vector2(domain.room.position) * 16
	var extent := Vector2(domain.room.size) * 16
	_stamp(self, "tv", corner + Vector2(extent.x - 32, -12), frame, 32)
	_stamp(self, "fumaca", corner + Vector2(0, -17), frame, 32)
	_stamp(self, "aura", origin - Vector2(8, 12), frame)
	for i in domain.bots.size():
		var bot: Dictionary = domain.bots[i]
		if bot.beam > 0:
			AttackInk.cut(self, bot.pos.lerp(bot.aim, 0.5), (bot.aim - bot.pos) * 0.5, 2.5,
				clampf(bot.beam / 0.16, 0.0, 1.0), Color("cce570"))
		_stamp(self, ["robo_tv", "robo_lata", "robo_pneu"][i], bot.pos - Vector2(8, 8), frame)
	for drop: Dictionary in domain.rain:
		var at: Vector2 = drop.pos - Vector2(8, 8)
		if drop.delay > 0:
			_stamp(self, "alvo", at, frame)
			_stamp(self, "entulho", at - Vector2(0, drop.delay * 100.0), frame)
		else:
			_stamp(self, "impacto", at, frame)
