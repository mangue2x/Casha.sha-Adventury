extends ArcadeGame
## Corrida de aratus: esquerda e direita, alternando.

const NAMES := ["Você", "Pata Torta", "Zé Beira", "Dona Pinça"]

var place := [0.0, 0.0, 0.0, 0.0]
var speed := 0.0
var last := ""
var stun := 0.0
var rank := 0


func _step(delta: float) -> void:
	stun = maxf(0.0, stun - delta)
	speed -= speed * float(tune.drag) * delta
	var ahead := 1
	for i in 3:
		place[i + 1] += float(tune.rivals[i]) * delta * (1.0 + 0.25 * sin(time * (1.3 + i * 0.4) + i))
		ahead += 1 if place[i + 1] >= float(tune.length) else 0
	place[0] += speed * delta
	score = int(place[0] / float(tune.length) * 100.0)
	if place[0] >= float(tune.length):
		rank = ahead
		score = clampi(600 - int(time * 10.0) + (int(tune.places[rank - 1]) if rank <= 3 else 0), 100, int(def.max))
		sounds.append("bom")
		done = true


func _press(key: String) -> void:
	if key not in ["left", "right"] or stun > 0.0:
		return
	if key == last:
		stun = 0.35
		speed *= 0.6
		sounds.append("ruim")
		return
	last = key
	speed += float(tune.push)


func _tap(point: Vector2) -> void:
	_press("left" if point.x < FIELD.x / 2.0 else "right")


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("d9b878"))
	for i in 5:
		c.draw_line(Vector2(0, 24 + i * 44), Vector2(FIELD.x, 24 + i * 44), Color("b8935a"), 2.0)
	for y in 11:
		for x in 2:
			c.draw_rect(Rect2(372 + x * 8, 24 + y * 16, 8, 16), CREAM if (x + y) % 2 else INK)
	for i in 4:
		var at := Vector2(24 + minf(1.0, place[i] / float(tune.length)) * 340.0, 46 + i * 44)
		pet(c, "aratu", at, 1, time * (0.3 + (speed if i == 0 else float(tune.rivals[i - 1])) / 40.0), 1.6)
		words(c, NAMES[i], Vector2(at.x - 40, at.y - 14), 80, Color("a02434") if i == 0 else INK)
	for k: String in ["left", "right"]:
		var next: bool = k != last and stun <= 0.0
		arrow(c, Vector2(170 if k == "left" else 230, 220), Vector2(DIRS[k]), 12, GOLD if next else Color("8a6a48"))
	if stun > 0.0:
		words(c, "Tropeçou!", Vector2(150, 206), 100, RED)
