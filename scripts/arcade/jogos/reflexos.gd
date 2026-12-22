extends ArcadeGame
## Reflexos: quatro lâmpadas, uma por direção.

const TINTS := {"left": Color("3f7fd0"), "right": Color("d8433f"), "up": Color("ffcb54"), "down": Color("62a850")}

var lit := ""
var turn := 0
var _wait := 1.0
var _since := 0.0


func _step(delta: float) -> void:
	if lit == "":
		_wait -= delta
		if _wait <= 0.0:
			lit = DIRS.keys()[rng.randi() % 4]
			_since = 0.0
	else:
		_since += delta
		if _since > float(tune.limit):
			sounds.append("ruim")
			_next()


func _next() -> void:
	lit = ""
	_wait = rng.randf_range(float(tune.wait[0]), float(tune.wait[1]))
	turn += 1
	done = turn >= int(tune.rounds)


func _press(key: String) -> void:
	if not DIRS.has(key):
		return
	if key == lit:
		add(maxi(5, int(tune.best) - int(_since * float(tune.drop))), _spot(key))
		_next()
	else:
		add(-int(tune.early), _spot(key))


func _tap(point: Vector2) -> void:
	for key: String in DIRS:
		if point.distance_to(_spot(key)) < 40.0:
			_press(key)
			return


static func _spot(key: String) -> Vector2:
	return FIELD / 2.0 + Vector2(DIRS[key]) * Vector2(120, 76)


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("241a38"))
	for key: String in DIRS:
		var at := _spot(key)
		var on := key == lit
		if on:
			c.draw_circle(at, 44.0, Color(TINTS[key], 0.3))
		c.draw_circle(at, 34.0, INK)
		c.draw_circle(at, 30.0, TINTS[key] if on else (TINTS[key] as Color).darkened(0.7))
		arrow(c, at, Vector2(DIRS[key]), 14, CREAM if on else Color("4a3f60"))
	words(c, "%d de %d" % [mini(turn + 1, int(tune.rounds)), int(tune.rounds)], FIELD / 2.0 + Vector2(-60, 4), 120, CREAM, 16)
