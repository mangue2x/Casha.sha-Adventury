extends ArcadeGame
## Labirinto: sempre tem um caminho só entre dois pontos.

const SIZE := Vector2i(19, 11)
const CELL := 20.0
const MARGIN := Vector2(10, 10)

var open := {}      # Vector2i -> true
var me := Vector2i.ONE
var exit := SIZE - Vector2i(2, 2)
var fruits := {}
var _wait := 0.0


func _start() -> void:
	var stack: Array[Vector2i] = [me]
	open[me] = true
	while not stack.is_empty():
		var at: Vector2i = stack.back()
		var ways := DIRS.values().filter(func(d: Vector2i) -> bool:
			return Rect2i(Vector2i.ZERO, SIZE).has_point(at + d * 2) and not open.has(at + d * 2))
		if ways.is_empty():
			stack.pop_back()
			continue
		var d: Vector2i = ways[rng.randi() % ways.size()]
		open[at + d] = true
		open[at + d * 2] = true
		stack.append(at + d * 2)
	while fruits.size() < int(tune.fruits):
		var cell := Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 4)) * 2 + Vector2i.ONE
		if cell != me and cell != exit:
			fruits[cell] = true


func _step(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		for key: String in DIRS:
			if held.has(key):
				_go(DIRS[key])
				return


func _press(key: String) -> void:
	if DIRS.has(key):
		_go(DIRS[key])


## Tocar anda um passo para o lado do toque.
func _tap(point: Vector2) -> void:
	var way := point - (MARGIN + (Vector2(me) + Vector2(0.5, 0.5)) * CELL)
	_go(Vector2i(int(signf(way.x)), 0) if absf(way.x) > absf(way.y) else Vector2i(0, int(signf(way.y))))


func _go(d: Vector2i) -> void:
	if not open.has(me + d) or d == Vector2i.ZERO:
		return
	me += d
	_wait = float(tune.step)
	var at := MARGIN + (Vector2(me) + Vector2(0.5, 0.5)) * CELL
	if fruits.erase(me):
		add(int(tune.fruit), at)
	if me == exit and fruits.is_empty():
		add(int(tune.exit) + int(left) * int(tune.second), at)
		done = true


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("2f5a34"))
	for cell: Vector2i in open:
		c.draw_rect(Rect2(MARGIN + Vector2(cell) * CELL, Vector2(CELL, CELL)), Color("c9a06a"))
	c.draw_rect(Rect2(MARGIN + Vector2(exit) * CELL, Vector2(CELL, CELL)), GOLD if fruits.is_empty() else Color("7a5a48"))
	words(c, "SAI", MARGIN + Vector2(exit) * CELL + Vector2(0, 14), CELL, INK)
	for cell: Vector2i in fruits:
		var at := MARGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		c.draw_circle(at, 6.0 + sin(time * 5.0), Color("f07a30"))
		c.draw_rect(Rect2(at + Vector2(-1, -9), Vector2(3, 4)), Color("3f7a3c"))
	pet(c, "caramelo", MARGIN + (Vector2(me) + Vector2(0.5, 0.35)) * CELL, 0, time, 0.9)
