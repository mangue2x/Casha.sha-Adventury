class_name BeastArt
extends RefCounted
## Módulo 09 — golpes das formas do Estouro da Horda: as garras do Lobisomem, o
## tremor do Gorila e a língua do Sapo. Só desenho; o alcance vem do fato "move".
## Arte: tools/sprites/gen_cachorro_formas.py.

const CLAWS := preload("res://assets/effects/garras.png")
const QUAKE := preload("res://assets/effects/tremor.png")
const SMOKE := preload("res://assets/effects/estouro_fumaca.png")
const COLORS := {"lobisomem": Color("8d93d8"), "gorila": Color("ffb04a"), "sapo": Color("b8f06a")}
const CLAWS_REACH := 33.0  # raio do corte na arte
const QUAKE_REACH := 46.0


static func attack(on: Node2D, ground: Node2D, shape: String, fact: Dictionary, step: int) -> void:
	var dir: Vector2 = fact.dir
	match shape:
		"lobisomem":
			var both: bool = fact.weight == 2  # as duas garras se cruzam
			for side: int in ([1, -1] if both else [1 if step % 2 == 1 else -1]):
				var cut := _strip(on, CLAWS, 5, fact.pos + Vector2(0, -10), 0.22)
				cut.rotation = dir.angle()
				cut.scale = Vector2(1, side) * fact.range / CLAWS_REACH
		"gorila":
			var around: bool = fact.arc >= 360.0
			var at: Vector2 = fact.pos if around else fact.pos + dir * fact.range * 0.6
			_strip(ground, QUAKE, 6, at, 0.5 if around else 0.32).scale = Vector2.ONE * fact.range / QUAKE_REACH * (1.0 if around else 0.55)
		"sapo":
			_tongue(on, fact.pos + Vector2(0, -6), dir * fact.range)


static func smoke(on: Node2D, pos: Vector2) -> void:
	_strip(on, SMOKE, 6, pos + Vector2(0, -12), 0.36)


static func _strip(on: Node2D, art: Texture2D, frames: int, pos: Vector2, time: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = art
	s.hframes = frames
	s.position = pos
	on.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", frames - 1, time)
	t.tween_callback(s.queue_free)
	return s


## Estica depressa e volta mais devagar, com a ponta redonda.
static func _tongue(on: Node2D, from: Vector2, reach: Vector2) -> void:
	var root := Node2D.new()
	root.position = from
	on.add_child(root)
	var lines: Array[Line2D] = []
	for layer: Array in [[6.0, Color("1b1424")], [4.0, Color("c23a58")], [2.0, Color("ff8296")]]:
		var line := Line2D.new()
		line.width = layer[0]
		line.default_color = layer[1]
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
		root.add_child(line)
		lines.append(line)
	var stretch := func(part: float) -> void:
		for line in lines:
			line.set_point_position(1, reach * part)
	var t := root.create_tween()
	t.tween_method(stretch, 0.2, 1.0, 0.07)
	t.tween_interval(0.05)
	t.tween_method(stretch, 1.0, 0.0, 0.12)
	t.tween_callback(root.queue_free)
