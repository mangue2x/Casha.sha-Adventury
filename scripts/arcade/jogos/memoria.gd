extends ArcadeGame
## Memória: dez pares de bichos.

const COLUMNS := 5
const CARD := Vector2(62, 50)
const FACES := ["caramelo", "frajola", "carijo", "macaco", "sapo", "capivara", "tatu", "aratu", "coruja", "raposa"]

var cards: Array[String] = []
var open := {}      # carta -> true (virada ou já achada)
var turned: Array[int] = []
var cursor := 0
var _hide := 0.0


func _start() -> void:
	for i in int(tune.pairs):
		cards.append(FACES[i])
		cards.append(FACES[i])
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := cards[i]
		cards[i] = cards[j]
		cards[j] = kept


func _step(delta: float) -> void:
	if _hide > 0.0:
		_hide -= delta
		if _hide <= 0.0:
			for i in turned:
				open.erase(i)
			turned.clear()


func _press(key: String) -> void:
	if key == "action":
		flip(cursor)
	elif DIRS.has(key):
		var rows := ceili(cards.size() / float(COLUMNS))
		var at: Vector2i = Vector2i(cursor % COLUMNS, floori(cursor / float(COLUMNS))) + DIRS[key]
		cursor = posmod(at.x, COLUMNS) + posmod(at.y, rows) * COLUMNS


func _tap(point: Vector2) -> void:
	for i in cards.size():
		if Rect2(_corner(i), CARD).has_point(point):
			cursor = i
			flip(i)


func flip(i: int) -> void:
	if _hide > 0.0 or open.has(i):
		return
	open[i] = true
	turned.append(i)
	sounds.append("toque")
	if turned.size() < 2:
		return
	if cards[turned[0]] == cards[turned[1]]:
		add(int(tune.points), _corner(i) + CARD / 2.0)
		turned.clear()
		if open.size() == cards.size():
			score = mini(int(def.max), score + int(left) * int(tune.second))
			done = true
	else:
		add(-int(tune.miss), _corner(i) + CARD / 2.0)
		_hide = float(tune.show)


func _corner(i: int) -> Vector2:
	return Vector2(25 + i % COLUMNS * 72, 10 + floori(i / float(COLUMNS)) * 56)


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("2b4a45"))
	for i in cards.size():
		var box := Rect2(_corner(i), CARD)
		c.draw_rect(box, CREAM if open.has(i) else Color("86324a"))
		c.draw_rect(box, GOLD if i == cursor else INK, false, 3.0 if i == cursor else 2.0)
		if open.has(i):
			pet(c, cards[i], box.get_center(), 0, time, 1.8)
		else:
			words(c, "?", box.position + Vector2(0, 32), CARD.x, GOLD, 16)
