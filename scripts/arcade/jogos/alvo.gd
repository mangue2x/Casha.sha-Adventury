extends ArcadeGame
## Acerte o alvo: latas nas prateleiras, um alvo dourado e o Caramelo passeando.

var cross := Vector2(200, 120)
var targets: Array[Dictionary] = []
var _wait := 0.0
var _shot := 0.0


func _step(delta: float) -> void:
	cross = (cross + aim() * float(tune.speed) * delta).clamp(Vector2(8, 8), FIELD - Vector2(8, 8))
	_shot = maxf(0.0, _shot - delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = float(tune.every)
		var spot := Vector2(40 + rng.randi_range(0, 5) * 64, 52 + rng.randi_range(0, 2) * 72)
		if not targets.any(func(t: Dictionary) -> bool: return t.at == spot):
			var luck := rng.randf()
			var life := lerpf(float(tune.life[0]), float(tune.life[1]), time / float(def.seconds))
			targets.append({"at": spot, "kind": "amigo" if luck < 0.15 else ("ouro" if luck > 0.88 else "lata"), "left": life, "life": life})
	for t in targets:
		t.left -= delta
	targets = targets.filter(func(t: Dictionary) -> bool: return t.left > 0.0)


func _press(key: String) -> void:
	if key == "action":
		shoot(cross)


func _tap(point: Vector2) -> void:
	cross = point
	shoot(point)


func shoot(point: Vector2) -> void:
	_shot = 0.12
	sounds.append("toque")
	for t in targets:
		var distance: float = point.distance_to(t.at)
		if distance <= 20.0:
			var points := int(tune.gold) if t.kind == "ouro" else (int(tune.center) if distance <= 8.0 else int(tune.points))
			add(-int(tune.friend) if t.kind == "amigo" else points, t.at)
			targets.erase(t)
			return


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("5a3a4a"))
	for i in 3:
		c.draw_rect(Rect2(0, 72 + i * 72, FIELD.x, 8), Color("a56b47"))
		c.draw_rect(Rect2(0, 80 + i * 72, FIELD.x, 3), INK)
	for t in targets:
		var rise := clampf(minf(t.life - t.left, t.left) * 8.0, 0.0, 1.0)
		if t.kind == "amigo":
			pet(c, "caramelo", t.at + Vector2(0, (1.0 - rise) * 20.0), 0, time, 1.6 * maxf(rise, 0.1))
			continue
		for ring: Array in [[18, CREAM if t.kind == "lata" else GOLD], [13, RED], [8, CREAM], [4, RED if t.kind == "lata" else GOLD]]:
			c.draw_circle(t.at, ring[0] * rise, ring[1])
	var tint := GOLD if _shot > 0.0 else TEAL
	c.draw_arc(cross, 9.0, 0, TAU, 16, tint, 2.0)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		c.draw_line(cross + d * 5.0, cross + d * 14.0, tint, 2.0)
