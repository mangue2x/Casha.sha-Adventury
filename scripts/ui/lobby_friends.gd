class_name LobbyFriends
extends RefCounted
## Módulo 09 — os amigos do Salão da Casha (data/friends.json): respiram, passeiam
## perto do lugar deles, viram para quem chega e acenam. As folhas saem de
## tools/sprites/modelo02/gerar.py.

const ART := "res://assets/lobby/amigos/%s.png"
const SPEED := 22.0
const STRIDE := 7.0        # quadros por segundo andando
const GESTURE_S := 0.2     # cada quadro do gesto
const GESTURE_LOOPS := 3
const PERSONAL := 26.0     # ninguém chega mais perto do que isto do jogador
const BODY := 18.0
const TALK := 36.0
const GESTURE_CELL := Vector2(24, 20)
const USE_COLUMN := 6      # quatro quadros de uso, na folha de ações
const GESTURE_PAD := Vector2(4, 4)

var all: Array = []        # {def, at, goal, state, left, time, facing, walk, gesture, line}
var _time := 0.0
var _near := ""
var _character: GameModule = ModuleRegistry.get_module("character")


func _init() -> void:
	for d in DataRegistry.list_defs("friends"):
		var home := Vector2(d.at[0], d.at[1])
		all.append({"def": d, "at": home, "goal": home, "state": "parado", "left": randf_range(1.0, 6.0), "time": randf() * 3.0, "facing": 0,
			"walk": Hd.sheet(ART % d.id), "gesture": Hd.sheet(ART % (d.id + "_gesto")), "line": 0, "look": {}, "moves": null})
	dress()


## Quem ganhou um perfil do Ateliê troca de folha; quem perdeu volta à dele.
func dress() -> void:
	for f: Dictionary in all:
		var look: Dictionary = _character.friend_look(f.def.id)
		if look == f.look:
			continue
		f.look = look
		f.walk = Hd.sheet(ART % f.def.id) if look.is_empty() else Casual.sheet(look)
		f.moves = null if look.is_empty() else Casual.sheet(look, true)


static func home(f: Dictionary) -> Vector2:
	return Vector2(f.def.at[0], f.def.at[1])


func blocks(point: Vector2) -> bool:
	return all.any(func(f: Dictionary) -> bool: return point.distance_to(f.at) < BODY)


## O amigo mais perto, ao alcance da conversa, ou {}.
func near(point: Vector2) -> Dictionary:
	var best := {}
	var reach := TALK
	for f: Dictionary in all:
		if point.distance_to(f.at) < reach:
			reach = point.distance_to(f.at)
			best = f
	return best


func tick(delta: float, player: Vector2) -> void:
	_time += delta
	dress()
	var close := near(player)
	var id: String = close.def.id if not close.is_empty() else ""
	if id != _near:
		_near = id
		if id != "":  # chegou agora: cumprimenta com o gesto e troca de fala
			close.line = (int(close.line) + 1) % close.def.lines.size()
			_act(close)
	for f: Dictionary in all:
		_live(f, delta, player)


func _act(f: Dictionary) -> void:
	f.state = "gesto"
	f.facing = 0
	f.time = 0.0
	f.left = GESTURE_S * 4.0 * GESTURE_LOOPS


func _live(f: Dictionary, delta: float, player: Vector2) -> void:
	f.time += delta
	f.left -= delta
	if f.state == "andando":
		var next: Vector2 = f.at.move_toward(f.goal, SPEED * delta)
		if next.distance_to(player) < PERSONAL and next.distance_to(player) < f.at.distance_to(player):
			f.left = 0.0  # espera a pessoa passar
		else:
			f.at = next
		if f.at == f.goal or f.left <= 0.0:
			_rest(f)
		return
	if f.def.id == _near and f.state == "parado":
		var gap: Vector2 = player - f.at
		f.facing = (2 if gap.x > 0 else 3) if absf(gap.x) > absf(gap.y) else (0 if gap.y > 0 else 1)
		return
	if f.left > 0.0:
		return
	if f.state == "gesto":
		_rest(f)
	elif randf() < 0.5:
		_act(f)
	else:
		var roam := Vector2(f.def.roam[0], f.def.roam[1])
		f.goal = home(f) + Vector2(randf_range(-roam.x, roam.x), randf_range(-roam.y, roam.y)).round()
		f.state = "andando"
		f.left = 6.0
		var gap: Vector2 = f.goal - f.at
		f.facing = (2 if gap.x > 0 else 3) if absf(gap.x) > absf(gap.y) else (0 if gap.y > 0 else 1)


func _rest(f: Dictionary) -> void:
	f.state = "parado"
	f.facing = 0
	f.left = randf_range(2.0, 7.0)


## Quem está mais embaixo na tela aparece na frente do jogador.
func draw(on: CanvasItem, player_y: float, front: bool, font: Font) -> void:
	var order := all.filter(func(f: Dictionary) -> bool: return (f.at.y > player_y) == front)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.y < b.at.y)
	for f: Dictionary in order:
		var corner: Vector2 = (f.at - Vector2(16, 16)).round()
		if f.state == "gesto" and f.moves != null:  # o gesto próprio tem a roupa antiga
			var use := USE_COLUMN + int(f.time / GESTURE_S) % 4
			on.draw_texture_rect_region(f.moves, Rect2(corner, Vector2(32, 32)), Rect2(use * 16, 0, 16, 16))
		elif f.state == "gesto":
			var step := int(f.time / GESTURE_S) % 4
			on.draw_texture_rect_region(f.gesture, Rect2(corner - GESTURE_PAD * 2.0, GESTURE_CELL * 2.0), Rect2(Vector2(step * GESTURE_CELL.x, 0), GESTURE_CELL))
		else:
			var column := 2 + int(f.time * STRIDE) % 4 if f.state == "andando" else int(f.time * 1.6) % 2
			on.draw_texture_rect_region(f.walk, Rect2(corner, Vector2(32, 32)), Rect2(column * 16, f.facing * 16, 16, 16))
		if f.def.id == _near:
			var wide := font.get_string_size(f.def.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			on.draw_string(font, f.at + Vector2(-wide / 2.0, -21).round(), f.def.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffcb54"))


static func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for d in DataRegistry.list_defs("friends"):
		for path: String in [ART % d.id, ART % (d.id + "_gesto")]:
			if not ResourceLoader.exists(path):
				errs.append("amigo sem desenho: " + path)
		if d.lines.is_empty():
			errs.append("amigo calado: " + d.id)
	return errs
