extends ArcadeGame
## Ritmo: as notas caem no tempo da música do salão (ArcadeMusic).

const LANES := ["left", "down", "up", "right"]
const TINTS := [Color("6fffe0"), Color("ffcb54"), Color("ff7ab8"), Color("9857d8")]
const LINE := 204.0

var notes: Array[Dictionary] = []  # {at, lane, hit: "", "perfeito", "bom" ou "errou"}
var combo := 0
var best := 0
var _flash := {}


func _start() -> void:
	var step := 16
	for i in int(tune.notes):
		notes.append({"at": step * ArcadeMusic.STEP, "lane": rng.randi_range(0, 3), "hit": ""})
		step += 4 if rng.randf() < 0.7 else 2 + 4 * (i % 2)


func _step(delta: float) -> void:
	for lane: int in _flash.keys():
		_flash[lane] -= delta
		if _flash[lane] <= 0.0:
			_flash.erase(lane)
	for n in notes:
		if n.hit == "" and time - n.at > float(tune.good):
			n.hit = "errou"
			combo = 0
	done = notes.back().hit != "" and time > float(notes.back().at) + 0.6


func _press(key: String) -> void:
	var lane := LANES.find(key)
	if lane < 0:
		return
	_flash[lane] = 0.12
	for n in notes:
		if n.hit == "" and n.lane == lane:
			var off := absf(time - n.at)
			if off <= float(tune.good):
				var perfect := off <= float(tune.perfect)
				n.hit = "perfeito" if perfect else "bom"
				combo += 1
				best = maxi(best, combo)
				add(int(tune.points[0 if perfect else 1]), Vector2(_x(lane), LINE - 16))
				return
			break
	combo = 0


func _tap(point: Vector2) -> void:
	_press(LANES[clampi(int((point.x - 80.0) / 60.0), 0, 3)])


static func _x(lane: int) -> float:
	return 110.0 + lane * 60.0


func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FIELD), Color("1d1430"))
	for i in 4:
		c.draw_rect(Rect2(_x(i) - 27, 0, 54, FIELD.y), Color(TINTS[i], 0.28 if _flash.has(i) else 0.1))
		arrow(c, Vector2(_x(i), LINE), Vector2(DIRS[LANES[i]]), 16, (TINTS[i] as Color).darkened(0.0 if _flash.has(i) else 0.55))
	c.draw_line(Vector2(82, LINE), Vector2(318, LINE), CREAM, 1.0)
	for n in notes:
		var y: float = LINE - (n.at - time) / float(tune.fall) * LINE
		if n.hit == "" and y > -16.0:
			arrow(c, Vector2(_x(n.lane), y), Vector2(DIRS[LANES[n.lane]]), 14, TINTS[n.lane])
	if combo > 2:
		words(c, "%d seguidas" % combo, Vector2(318, 120), 80, GOLD)
	pet(c, "frajola", Vector2(44, 180), 6, time * 1.0, 2.0)
