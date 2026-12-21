extends TestCase
## Direcional de toque: zona morta, direção e limite aceito por core.move.


func test_small_drag_is_ignored() -> void:
	check_eq(TouchStick.direction_for(Vector2(100, 100), Vector2(103, 100)), Vector2.ZERO)


func test_full_drag_points_to_finger() -> void:
	check_eq(TouchStick.direction_for(Vector2(100, 100), Vector2(100 + TouchStick.RADIUS, 100)), Vector2.RIGHT)


func test_long_drag_never_exceeds_one() -> void:
	var d := TouchStick.direction_for(Vector2.ZERO, Vector2(900, -700))
	check(d.length() <= 1.001, "comprimento %f" % d.length())
	check(d.x > 0.0 and d.y < 0.0, "sentido errado: %s" % d)


func test_touch_drag_and_release() -> void:
	var s := TouchStick.new()
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = Vector2(50, 50)
	s._unhandled_input(t)
	var g := InputEventScreenDrag.new()
	g.index = 0
	g.position = Vector2(50, 50 + TouchStick.RADIUS)
	s._unhandled_input(g)
	check_eq(s.direction, Vector2.DOWN)
	t.pressed = false
	s._input(t)
	check_eq(s.direction, Vector2.ZERO)
	s.free()
