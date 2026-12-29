class_name ArcadeGame
extends RefCounted
## Módulo 08 — base dos minijogos do arcade. Cada jogo só conhece o tempo, as
## teclas e o campo de 400x240: não lê nem muda nada do mundo.

const FIELD := Vector2(400, 240)
const DIRS := {"left": Vector2i.LEFT, "right": Vector2i.RIGHT, "up": Vector2i.UP, "down": Vector2i.DOWN}
const INK := Color("1b1424")
const GOLD := Color("ffcb54")
const CREAM := Color("f4e7c9")
const RED := Color("d8433f")
const TEAL := Color("6fffe0")
const PINK := Color("ff7ab8")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const GAMES := ["pescaria", "aratus", "memoria", "alvo", "labirinto", "reflexos", "ritmo", "obstaculos"]

## O desenho não segura a textura: sem guardar aqui, o pet sai branco.
static var _sheets := {}

var def: Dictionary
var tune: Dictionary
var rng := RandomNumberGenerator.new()
var time := 0.0
var left := 0.0
var score := 0
var done := false
var held := {}          # tecla -> true
var sounds: Array[String] = []  # "bom", "ruim" ou "toque", para a tela tocar
var floats: Array[Array] = []   # [ponto, texto, cor, tempo]


static func create(id: String, seed_value: int) -> ArcadeGame:
	var g: ArcadeGame = load("res://scripts/arcade/jogos/%s.gd" % id).new()
	g.def = DataRegistry.get_def("arcade_games", id)
	g.tune = g.def.tune
	g.rng.seed = seed_value
	g.left = float(g.def.seconds)
	g._start()
	return g


func advance(delta: float) -> void:
	if done:
		return
	time += delta
	left = maxf(0.0, left - delta)
	for f in floats:
		f[3] += delta
	floats = floats.filter(func(f: Array) -> bool: return f[3] < 0.8)
	_step(delta)
	if left <= 0.0:
		done = true


func press(key: String) -> void:
	held[key] = true
	if not done:
		_press(key)


func release(key: String) -> void:
	held.erase(key)


func tap(point: Vector2) -> void:
	if not done:
		_tap(point)


func add(points: int, at: Vector2) -> void:
	score = clampi(score + points, 0, int(def.max))
	sounds.append("bom" if points > 0 else "ruim")
	floats.append([at, "%+d" % points, GOLD if points > 0 else RED, 0.0])


func aim() -> Vector2:
	var v := Vector2.ZERO
	for key: String in DIRS:
		if held.has(key):
			v += Vector2(DIRS[key])
	return v.normalized()


# --- Cada jogo escreve os seus


func _start() -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _press(_key: String) -> void:
	pass


func _tap(_point: Vector2) -> void:
	pass


func draw(_c: CanvasItem) -> void:
	pass


# --- Peças de desenho


func draw_floats(c: CanvasItem) -> void:
	for f in floats:
		words(c, f[1], f[0] + Vector2(-20, -12 - f[3] * 20.0), 40, f[2])


static func words(c: CanvasItem, text: String, at: Vector2, width: float, tint := CREAM, font_size := 8) -> void:
	c.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, tint)


## Um quadro de uma folha de pet, com o centro no ponto.
static func pet(c: CanvasItem, species: String, at: Vector2, row: int, t: float, zoom := 2.0, flip := false) -> void:
	var size := Vector2(24, 24) * zoom
	var box := Rect2(at - size / 2.0, size)
	if flip:
		box = Rect2(at + Vector2(size.x, -size.y) / 2.0, Vector2(-size.x, size.y))
	if not _sheets.has(species):
		_sheets[species] = ModuleRegistry.get_module("pets").texture(species, 0)
	c.draw_texture_rect_region(_sheets[species], box, Rect2(int(t * 8.0) % 8 * 24, row * 24, 24, 24))


static func arrow(c: CanvasItem, at: Vector2, dir: Vector2, size: float, tint: Color) -> void:
	var side := dir.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at + dir * size, at + side * size * 0.8, at + side * size * 0.3, at + side * size * 0.3 - dir * size,
		at - side * size * 0.3 - dir * size, at - side * size * 0.3, at - side * size * 0.8]), tint)
