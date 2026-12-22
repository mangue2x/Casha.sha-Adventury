extends ArcadeGame
## Pescaria cronometrada: barco em cima, peixes embaixo.

const TOP := 56.0
const BOTTOM := 232.0

var boat := 200.0
var goal := 200.0
var depth := 0.0      # 0: linha recolhida
var going := false
var caught := -1
var fishes: Array[Dictionary] = []
var _wait := 0.0


func _step(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = float(tune.every)
		var kind := mini(4, int(absf(rng.randfn(0.0, 1.6))))
		var right := rng.randf() < 0.5
		fishes.append({"kind": kind, "x": -14.0 if right else FIELD.x + 14.0, "y": TOP + 26.0 + kind * 32.0 + rng.randf_range(-8, 8),
			"speed": (rng.randf_range(38, 62) + kind * 12.0) * (1.0 if right else -1.0)})
	for f in fishes:
		f.x += f.speed * delta
	fishes = fishes.filter(func(f: Dictionary) -> bool: return f.x > -20.0 and f.x < FIELD.x + 20.0)
	if depth <= 0.0:
		if held.has("left") or held.has("right"):
			goal = clampf(boat + aim().x * 40.0, 20.0, FIELD.x - 20.0)
		boat = move_toward(boat, goal, 170.0 * delta)
	if going:
		depth += 190.0 * delta
		for f in fishes:
			if Vector2(f.x, f.y).distance_to(Vector2(boat, TOP + depth)) < 13.0:
				caught = f.kind
				fishes.erase(f)
				going = false
				sounds.append("toque")
				break
		if TOP + depth >= BOTTOM:
			going = false
	elif depth > 0.0:
		depth -= 230.0 * delta
		if depth <= 0.0:
			depth = 0.0
			if caught >= 0:
				add(int(tune.points[caught]), Vector2(boat, TOP - 20))
				caught = -1


func _press(key: String) -> void:
	if key == "action" and depth <= 0.0:
		depth = 0.1
		going = true
		goal = boat


## Tocar leva o barco até ali; tocar em cima do barco ou embaixo dele joga o anzol.
func _tap(point: Vector2) -> void:
	if depth <= 0.0:
		if absf(point.x - boat) < 24.0:
			_press("action")
		else:
			goal = clampf(point.x, 20.0, FIELD.x - 20.0)


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, FIELD.x, TOP), Color("8fd0ee"))
	for i in 4:
		c.draw_rect(Rect2(0, TOP + i * 48, FIELD.x, 48), Color("2f78b8").darkened(i * 0.16))
	for i in 14:
		c.draw_rect(Rect2(i * 30 + sin(time * 2.0 + i) * 4.0, TOP, 16, 2), Color("bfe6f6"))
	var hook := Vector2(boat, TOP + depth)
	c.draw_line(Vector2(boat, TOP - 16), hook, CREAM, 1.0)
	for f in fishes:
		_fish(c, f.kind, Vector2(f.x, f.y), f.speed < 0.0)
	if caught >= 0:
		_fish(c, caught, hook + Vector2(0, 8), false)
	c.draw_arc(hook + Vector2(-2, 2), 3.0, 0.0, PI, 6, GOLD, 2.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(boat - 24, TOP - 8), Vector2(boat + 24, TOP - 8), Vector2(boat + 16, TOP + 4), Vector2(boat - 16, TOP + 4)]), Color("63402f"))
	pet(c, "caramelo", Vector2(boat - 8, TOP - 22), 0, time, 1.0)


func _fish(c: CanvasItem, kind: int, at: Vector2, flip: bool) -> void:
	var box := Rect2(at - Vector2(12, 12), Vector2(24, 24))
	if flip:
		box = Rect2(at + Vector2(12, -12), Vector2(-24, 24))
	c.draw_texture_rect(ModuleRegistry.get_module("alchemy").item_icon(tune.fish[kind]), box, false)
