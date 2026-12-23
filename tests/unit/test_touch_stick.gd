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
	s._input(g)
	check_eq(s.direction, Vector2.DOWN)
	t.pressed = false
	s._input(t)
	check_eq(s.direction, Vector2.ZERO)
	s.free()


func _press(s: TouchStick, at: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = at
	s._input(t)
	s._unhandled_input(t)


## O sistema às vezes engole o "soltou": o mesmo dedo recomeça do lugar novo.
func test_lost_release_restarts_with_the_next_touch() -> void:
	var s := TouchStick.new()
	_press(s, Vector2(50, 50))
	_press(s, Vector2(200, 90))
	check_eq(s._finger, 0)
	check_eq(s._origin, Vector2(200, 90))
	check_eq(s.direction, Vector2.ZERO)
	s.free()


func test_disabled_stick_drops_the_finger_and_ignores_touches() -> void:
	var s := TouchStick.new()
	_press(s, Vector2(50, 50))
	s.enabled = false
	check_eq(s._finger, -1)
	_press(s, Vector2(50, 50))
	check_eq(s._finger, -1)
	s.free()
