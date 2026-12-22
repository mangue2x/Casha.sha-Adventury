class_name FishingView
extends Node2D
## Módulo 09 — desenha a pesca de todos: pontos, vara, linha, boia e captura. Só
## lê o estado do módulo de pesca.

const ROD := preload("res://assets/vila/pesca/vara.png")
const FLOAT := preload("res://assets/vila/pesca/boia.png")
const CATCH := preload("res://assets/vila/pesca/captura.png")
const HAND := Vector2(0, -5)
## Ponta da vara em cada quadro de vara.png, a partir do cabo.
const TIPS: Array[Vector2] = [Vector2(-7, -12), Vector2(0, -15), Vector2(12, -11), Vector2(18, -4), Vector2(17, -7),
	Vector2(17, -6), Vector2(14, -10), Vector2(13, -12), Vector2(15, -10), Vector2(12, -12), Vector2(8, -14), Vector2(3, -15)]
const ROD_FRAMES := {"lancar": [0, 4], "esperar": [4, 2], "beliscar": [4, 2], "fisgar": [6, 2], "recolher": [8, 4],
	"escapou": [8, 4], "mostrar": [11, 1]}

## Nó com ordenação por profundidade, onde ficam as varas.
var bodies: Node2D

var _fishing: GameModule = ModuleRegistry.get_module("fishing")
var _world: GameModule = ModuleRegistry.get_module("world")
var _rigs: Dictionary = {}  # player_id -> {rod, bob, shine, fish}
var _time := 0.0


func refresh(delta: float) -> void:
	_time += delta
	for pid: String in _rigs.keys():
		if not _fishing.casts.has(pid):
			for node: Node in _rigs[pid].values():
				node.queue_free()
			_rigs.erase(pid)
	for pid: String in _fishing.casts:
		if _world.actor(pid).is_empty():
			continue
		if not _rigs.has(pid):
			_rigs[pid] = _new_rig()
		_draw_rig(pid, _fishing.casts[pid], _rigs[pid])
	queue_redraw()


func _new_rig() -> Dictionary:
	var rod := Sprite2D.new()
	rod.texture = ROD
	rod.hframes = 12
	rod.centered = false
	bodies.add_child(rod)
	var rig := {"rod": rod}
	for part: Array in [["bob", FLOAT, 6], ["shine", CATCH, 6], ["fish", null, 1]]:
		var s := Sprite2D.new()
		s.texture = part[1]
		s.hframes = part[2]
		s.z_index = 1
		add_child(s)
		rig[part[0]] = s
	return rig


func _draw_rig(pid: String, c: Dictionary, rig: Dictionary) -> void:
	var a: Dictionary = _world.actor(pid)
	var side := _side(c)
	var rod: Sprite2D = rig.rod
	rod.position = a.position + Vector2(0, 0.5)
	rod.offset = HAND + Vector2(-10 if side > 0 else -22, -16)
	rod.flip_h = side < 0
	rod.frame = _rod_frame(c)
	var bob: Sprite2D = rig.bob
	bob.visible = c.phase in ["esperar", "beliscar", "fisgar"] or (c.phase in ["lancar", "recolher", "escapou"])
	bob.position = _bob_point(pid, c)
	match c.phase:
		"beliscar":
			bob.frame = 2 + int(_time * 10.0) % 2
		"fisgar":
			bob.frame = 4 + int(_time * 6.0) % 2
		_:
			bob.frame = int(_time * 2.0) % 2
	var showing: bool = c.phase == "mostrar" and c.fish != ""
	var fish: Sprite2D = rig.fish
	fish.visible = c.fish != "" and c.phase in ["recolher", "mostrar"]
	rig.shine.visible = showing
	if fish.visible:
		fish.texture = ModuleRegistry.get_module("alchemy").item_icon(c.fish)
		fish.position = a.position + Vector2(0, -32) if showing else bob.position
		rig.shine.position = fish.position
		rig.shine.frame = mini(5, int((_fishing.TIMES.mostrar - c.left) * 12.0)) if c.left > _fishing.TIMES.mostrar - 1.0 else 5


func _side(c: Dictionary) -> int:
	var spot: Array = _world.map.fishing[c.spot]
	return 1 if spot[1].x > spot[0].x else -1


static func _rod_frame(c: Dictionary) -> int:
	var frames: Array = ROD_FRAMES[c.phase]
	if c.phase in ["esperar", "beliscar", "fisgar"]:
		return frames[0] + int(Time.get_ticks_msec() / (500.0 if c.phase == "esperar" else 120.0)) % int(frames[1])
	return frames[0] + clampi(int(_progress(c) * frames[1]), 0, frames[1] - 1)


## Quanto da fase já passou, de 0 a 1.
static func _progress(c: Dictionary) -> float:
	var total: float = ModuleRegistry.get_module("fishing").TIMES.get(c.phase, 1.0)
	return clampf(1.0 - c.left / total, 0.0, 1.0)


func _tip(pid: String, c: Dictionary) -> Vector2:
	var tip := TIPS[_rod_frame(c)]
	return _world.actor(pid).position + HAND + Vector2(tip.x * _side(c), tip.y)


## A boia voa até a água no lançamento e volta para a mão ao recolher.
func _bob_point(pid: String, c: Dictionary) -> Vector2:
	var water := VillageMap.center_of(_world.map.fishing[c.spot][1])
	match c.phase:
		"lancar":
			var t := _progress(c)
			return _tip(pid, c).lerp(water, t) - Vector2(0, sin(t * PI) * 18.0)
		"recolher", "escapou":
			return water.lerp(_world.actor(pid).position + HAND, _progress(c))
	return water


func _draw() -> void:
	if _world.map == null:
		return
	var used := {}
	for pid: String in _fishing.casts:
		var c: Dictionary = _fishing.casts[pid]
		used[c.spot] = true
		if c.phase == "mostrar" or _world.actor(pid).is_empty():
			continue
		var from := _tip(pid, c)
		var to := _bob_point(pid, c) + Vector2(0, -3)
		# Linha frouxa na espera, esticada na fisgada.
		var sag := 0.0 if c.phase in ["fisgar", "recolher"] else 6.0
		var points := PackedVector2Array()
		for i in 9:
			points.append(from.lerp(to, i / 8.0) + Vector2(0, sin(i / 8.0 * PI) * sag))
		draw_polyline(points, Color("f4e7c9"), 1.0)
		if c.phase == "fisgar":
			draw_rect(Rect2(_world.actor(pid).position + Vector2(-1, -36), Vector2(3, 8)), Color("ffcb54"))
			draw_rect(Rect2(_world.actor(pid).position + Vector2(-1, -26), Vector2(3, 3)), Color("ffcb54"))
	# Água borbulhando em cada ponto livre.
	for i: int in _world.map.fishing.size():
		if used.has(i):
			continue
		var center := VillageMap.center_of(_world.map.fishing[i][1])
		for k in 2:
			var t := fmod(_time * 0.5 + i * 0.3 + k * 0.5, 1.0)
			draw_arc(center, 2.0 + t * 6.0, 0.0, TAU, 14, Color(0.85, 0.95, 1.0, 0.8 * (1.0 - t)), 1.0)
