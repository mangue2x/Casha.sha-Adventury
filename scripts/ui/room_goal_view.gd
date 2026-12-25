class_name RoomGoalView
extends Node2D
## Módulo 09 — desenha o objetivo da sala: jaula, cristal, alavancas, placas,
## tochas, portal, a mira do alvo marcado e o escuro. Só lê RoomGoals.view.

const ART := "res://assets/masmorras/objetivos/%s.png"
const CELL := 32.0
const FRAMES := 8
const GOLD := Color("ffcb54")
const DARK := Color("1b1424")
const LIFE := Color("6fe3ff")
## Uma cor e uma forma para cada placa: quem não distingue as cores vê a forma.
const PLATES := [Color("ff6b5a"), Color("6fb7ee"), Color("8fd66a"), Color("ffcb54")]
const HERO_LIGHT := 74.0
const TORCH_LIGHT := 96.0
const DARK_EXTENT := Vector2(800, 480)

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _ground: Node2D
var _shade := ColorRect.new()
var _time := 0.0
var _art := {}  # segura as texturas: soltas, elas somem antes de aparecer na tela


func install(ground: Node2D) -> void:
	_ground = ground
	ground.draw.connect(_draw_marks)
	_shade.size = DARK_EXTENT
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/escuridao.gdshader")
	material.set_shader_parameter("extent", DARK_EXTENT)
	_shade.material = material
	_shade.hide()
	add_child(_shade)


func refresh(camera: Vector2, delta: float) -> void:
	_time += delta
	queue_redraw()
	var view: Dictionary = _combat.goals.view
	_shade.visible = view.get("id", "") == "escuridao" and view.count < view.total
	if not _shade.visible:
		return
	_shade.position = (camera - DARK_EXTENT / 2.0).round()
	var lights: Array[Vector3] = []
	for pid: String in _world.player_ids():
		_light(lights, _world.actor(pid).position, HERO_LIGHT)
	for m: Dictionary in view.marks:
		_light(lights, m.pos, TORCH_LIGHT if m.on else 20.0)
	while lights.size() < 8:
		lights.append(Vector3.ZERO)
	(_shade.material as ShaderMaterial).set_shader_parameter("lights", lights.slice(0, 8))


func _light(out: Array[Vector3], at: Vector2, radius: float) -> void:
	var spot := at - _shade.position
	out.append(Vector3(spot.x, spot.y, radius))


func _draw_marks() -> void:
	var view: Dictionary = _combat.goals.view
	for i in view.get("marks", []).size():
		var m: Dictionary = view.marks[i]
		match m.kind:
			"placa":
				_plate(m, i)
			"alavanca":
				_piece("alavanca", m.pos, 7 if m.on else 0)
			"tocha":
				_piece("tocha", m.pos, int(_time * 8.0) % FRAMES, Color.WHITE if m.on else Color(0.45, 0.42, 0.55))
			"portal":
				_piece("portal", m.pos, int(_time * 10.0) % FRAMES)
			"cristal":
				_ground.draw_arc(m.pos, 14.0 + sin(_time * 3.0), 0.0, TAU, 24, Color(LIFE, 0.5), 1.0)
				_piece("cristal", m.pos, int(_time * 6.0) % FRAMES, Color(1.0, 0.55 + 0.45 * m.part, 0.55 + 0.45 * m.part))
			"jaula":
				if not m.on:
					var folk := Hd.sheet("res://assets/characters/aprendiz_ardor.png")
					_ground.draw_texture_rect_region(folk, Rect2(m.pos - Vector2(8, 11), Vector2(16, 16)), Rect2(int(_time * 2.0) % 2 * 16, 0, 16, 16))
					_piece("grade", m.pos, -1)


func _texture(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = load(path)
	return _art[path]


## Um quadro da folha, com o pé no ponto. Quadro -1 usa a imagem inteira.
func _piece(art: String, at: Vector2, frame: int, tint := Color.WHITE) -> void:
	var sheet := _texture(ART % art)
	var from := Rect2(maxi(frame, 0) * CELL, 0, CELL, CELL)
	_ground.draw_texture_rect_region(sheet, Rect2((at - Vector2(16, 22)).round(), Vector2(CELL, CELL)), from, tint)


## Placa de chão. Acende na vez dela e fica com um brilho fraco depois de pisada.
func _plate(m: Dictionary, i: int) -> void:
	var tone: Color = PLATES[i % PLATES.size()]
	var lit: bool = m.part > 0.5
	_ground.draw_rect(Rect2(m.pos - Vector2(12, 12), Vector2(24, 24)), DARK)
	_ground.draw_rect(Rect2(m.pos - Vector2(11, 11), Vector2(22, 22)), tone if lit else tone.darkened(0.35 if m.on else 0.62))
	if lit or m.on:
		_ground.draw_rect(Rect2(m.pos - Vector2(14, 14), Vector2(28, 28)), Color(tone, 1.0 if lit else 0.5), false, 2.0)
	var ink := Color.WHITE if lit else Color(1, 1, 1, 0.55)
	match i % PLATES.size():
		0:
			_ground.draw_colored_polygon(PackedVector2Array([m.pos + Vector2(0, -6), m.pos + Vector2(6, 5), m.pos + Vector2(-6, 5)]), ink)
		1:
			_ground.draw_circle(m.pos, 5.0, ink)
		2:
			_ground.draw_rect(Rect2(m.pos - Vector2(5, 5), Vector2(10, 10)), ink)
		3:
			_ground.draw_rect(Rect2(m.pos - Vector2(6, 2), Vector2(12, 4)), ink)
			_ground.draw_rect(Rect2(m.pos - Vector2(2, 6), Vector2(4, 12)), ink)


## Por cima das criaturas: progresso, vida do cristal e a mira do alvo.
func _draw() -> void:
	for m: Dictionary in _combat.goals.view.get("marks", []):
		match m.kind:
			"alvo":
				var at: Vector2 = m.pos + Vector2(0, -8)
				var turn := _time * 1.5
				for k in 4:
					draw_arc(at, 17.0, turn + k * PI / 2.0, turn + k * PI / 2.0 + 0.8, 6, DARK, 4.0)
					draw_arc(at, 17.0, turn + k * PI / 2.0, turn + k * PI / 2.0 + 0.8, 6, GOLD, 2.0)
			"cristal":
				var bar := Rect2(m.pos + Vector2(-16, -30), Vector2(32, 5))
				draw_rect(bar, DARK)
				draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(30.0 * m.part, 3)), LIFE)
			"jaula", "alavanca", "tocha", "portal":
				if not m.on:
					draw_arc(m.pos, RoomGoals.TOUCH, 0.0, TAU, 28, Color(GOLD, 0.28 + 0.12 * sin(_time * 4.0)), 1.0)
					if m.part > 0.0:
						draw_arc(m.pos, 17.0, -PI / 2.0, TAU * m.part - PI / 2.0, 28, GOLD, 3.0)
