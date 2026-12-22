extends ArcadeGame
## Corrida de obstáculos: pular pedra, abaixar em galho.

const GROUND := 196.0
const ME := 70.0

static var PAW: Texture2D = load("res://assets/pets/pata.png")

var height := 0.0
var fall := 0.0
var duck := 0.0
var lives := 3
var things: Array[Dictionary] = []  # {x, high, state}
var _wait := 1.2
var _hurt := 0.0
var _way := 0.0


func _start() -> void:
	lives = int(tune.lives)


func pace() -> float:
	return time / float(def.seconds)


func _step(delta: float) -> void:
	var speed := lerpf(float(tune.speed[0]), float(tune.speed[1]), pace())
	_way += speed * delta
	_hurt = maxf(0.0, _hurt - delta)
	duck = maxf(0.0, duck - delta)
	if held.has("down") and height <= 0.0:
		duck = maxf(duck, 0.05)
	if height > 0.0 or fall > 0.0:
		fall -= 900.0 * delta
		height = maxf(0.0, height + fall * delta)
		if height <= 0.0:
			fall = 0.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = lerpf(float(tune.gap[0]), float(tune.gap[1]), pace()) * rng.randf_range(0.9, 1.25)
		things.append({"x": FIELD.x + 20.0, "high": rng.randf() < 0.4, "state": ""})
	for t in things:
		t.x -= speed * delta
		if t.state == "" and absf(t.x - ME) < 14.0 and (duck <= 0.0 if t.high else height < 20.0):
			t.state = "bateu"
			lives -= 1
			_hurt = 0.5
			sounds.append("ruim")
		elif t.state == "" and t.x < ME - 16.0:
			t.state = "passou"
			add(int(tune.points), Vector2(ME, GROUND - 50))
	things = things.filter(func(t: Dictionary) -> bool: return t.x > -30.0)
	done = lives <= 0


func _press(key: String) -> void:
	if key in ["up", "action"] and height <= 0.0:
		fall = 330.0
		height = 0.1
		duck = 0.0
		sounds.append("toque")
	elif key == "down":
		if height > 0.0:
			fall = minf(fall, -420.0)
		duck = 0.5


func _tap(point: Vector2) -> void:
	_press("down" if point.y > FIELD.y / 2.0 else "up")


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("8fd0ee"))
	for i in 6:
		var x := fposmod(i * 90.0 - _way * 0.3, 540.0) - 70.0
		c.draw_circle(Vector2(x, GROUND), 44.0, Color("5f9a6a"))
	c.draw_rect(Rect2(0, GROUND, FIELD.x, FIELD.y - GROUND), Color("a56b47"))
	c.draw_rect(Rect2(0, GROUND, FIELD.x, 5), Color("62a850"))
	for i in 12:
		c.draw_rect(Rect2(fposmod(i * 40.0 - _way, 480.0) - 40.0, GROUND + 16 + i % 3 * 8, 14, 2), Color("8a5739"))
	for t in things:
		if t.high:
			c.draw_rect(Rect2(t.x - 5, 0, 10, GROUND - 40), Color("63402f"))
			c.draw_circle(Vector2(t.x, GROUND - 40), 14.0, Color("3f7a3c"))
		else:
			c.draw_circle(Vector2(t.x, GROUND - 6), 13.0, Color("6d7391"))
			c.draw_circle(Vector2(t.x - 3, GROUND - 10), 6.0, Color("a7adc4"))
	c.draw_rect(Rect2(0, GROUND + 5, FIELD.x, 4), Color("8a5739"))
	if _hurt <= 0.0 or int(time * 16.0) % 2 == 0:
		var low := duck > 0.0 and height <= 0.0
		pet(c, "caramelo", Vector2(ME, GROUND - (10 if low else 18) - height), 5 if low else (4 if height > 0.0 else 1), time * 1.4, 1.8)
	for i in int(tune.lives):
		c.draw_texture_rect(PAW, Rect2(8 + i * 18, 8, 14, 9), false, Color.WHITE if i < lives else Color(0, 0, 0, 0.4))
