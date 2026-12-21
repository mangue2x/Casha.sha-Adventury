extends Node2D
## Protótipo visual do título e lobby. Multiplayer permanece indisponível.

const BG := preload("res://assets/ui/abertura/fundo.png")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const PORTAL := preload("res://assets/lobby/portal.png")
const WALL := preload("res://assets/lobby/parede.png")
const BANNER := preload("res://assets/lobby/estandarte.png")
const HERO := preload("res://assets/characters/modular/exemplos/humano.png")
const FLOORS := [
	preload("res://assets/lobby/piso_0.png"), preload("res://assets/lobby/piso_1.png"),
	preload("res://assets/lobby/piso_2.png")
]
const STATIONS := [
	{"id":"personagem", "name":"Personagem", "pos":Vector2(120, 122), "tex":preload("res://assets/lobby/personagem.png")},
	{"id":"bau", "name":"Baú", "pos":Vector2(520, 122), "tex":preload("res://assets/lobby/bau.png")},
	{"id":"alquimia", "name":"Alquimia", "pos":Vector2(120, 228), "tex":preload("res://assets/lobby/alquimia.png")},
	{"id":"forja", "name":"Forja", "pos":Vector2(520, 228), "tex":preload("res://assets/lobby/forja.png")},
	{"id":"missoes", "name":"Missões", "pos":Vector2(220, 82), "tex":preload("res://assets/lobby/missoes.png")},
]
const PORTAL_POS := Vector2(320, 75)
const ART := "res://assets/ui/abertura/"
var lobby := false
var player_pos := Vector2(320, 280)
var hero: Texture2D = HERO
var elapsed := 0.0
var facing := 0
var moving := false
var ui := CanvasLayer.new()
var root := Control.new()
var popup: Control
var hint: Label
var touch_dir := Vector2.ZERO
var touch_group: Control


func _ready() -> void:
	add_child(ui)
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_title()


func clear_ui() -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	popup = null
	hint = null
	touch_group = null
	touch_dir = Vector2.ZERO


func caption(text: String, pos: Vector2, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("f4e7c9"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func center(l: Label) -> void:
	l.size.x = 640
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func box(state: String) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture = load(ART + "botao_" + state + ".png")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		b.set_texture_margin(side, 8)
	return b


func button(text: String, pos: Vector2, extent: Vector2, action: Callable, parent: Control = root) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = extent
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "pressed", "disabled", "focus"]:
		var asset: String = {"pressed":"pressionado", "disabled":"desativado", "focus":"foco"}.get(state, "normal")
		b.add_theme_stylebox_override(state, box(asset))
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func show_title() -> void:
	lobby = false
	clear_ui()
	caption("Casha.sha", Vector2(32, 70), 24)
	caption("Adventury", Vector2(32, 98), 24)
	var solo := button("Singleplayer", Vector2(32, 148), Vector2(220, 36), enter_lobby)
	var multi := button("Multiplayer - off", Vector2(32, 190), Vector2(220, 36), Callable())
	multi.disabled = true
	caption("v0.0.1", Vector2(12, 338), 8)
	solo.grab_focus()
	queue_redraw()


func enter_lobby() -> void:
	lobby = true
	player_pos = Vector2(320, 280)
	clear_ui()
	caption("Salão da Casha", Vector2(12, 8))
	button("Voltar", Vector2(552, 8), Vector2(80, 28), show_title)
	hint = caption("", Vector2(12, 336))
	if OS.has_feature("mobile"):
		touch_group = Control.new()
		root.add_child(touch_group)
		for entry in [["W",Vector2(44,252),Vector2.UP],["A",Vector2(8,286),Vector2.LEFT],
				["S",Vector2(44,286),Vector2.DOWN],["D",Vector2(80,286),Vector2.RIGHT]]:
			var b := button(entry[0], entry[1], Vector2(32,32), Callable(), touch_group)
			var dir: Vector2 = entry[2]
			b.button_down.connect(func(): touch_dir = dir)
			b.button_up.connect(func(): touch_dir = Vector2.ZERO)
		button("Usar", Vector2(552, 288), Vector2(80, 36), interact, touch_group)
	queue_redraw()


func _process(delta: float) -> void:
	if not lobby:
		return
	elapsed += delta
	if popup == null:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir == Vector2.ZERO:
			dir = touch_dir
		moving = dir != Vector2.ZERO
		if moving:
			if absf(dir.x) > absf(dir.y):
				facing = 2 if dir.x > 0 else 3
			else:
				facing = 0 if dir.y > 0 else 1
			var next := (player_pos + dir.normalized() * 85 * delta).clamp(Vector2(40, 54), Vector2(600, 316))
			var blocked := false
			for s in STATIONS:
				if next.distance_to(s.pos) < 20:
					blocked = true
			if not blocked:
				player_pos = next
		var target := nearby()
		if hint:
			hint.text = "E / Usar — " + str(target.get("name", "")) if not target.is_empty() else "Ande até uma estação ou ao portal."
	queue_redraw()


func nearby() -> Dictionary:
	if player_pos.distance_to(PORTAL_POS) < 42:
		return {"id":"portal", "name":"Portal"}
	for s in STATIONS:
		if player_pos.distance_to(s.pos) < 38:
			return s
	return {}


func interact() -> void:
	if not lobby or popup != null:
		return
	var target := nearby()
	if target.is_empty():
		return
	if target.id == "portal":
		get_tree().change_scene_to_file("res://scenes/main/main.tscn")
		return
	popup = ColorRect.new()
	(popup as ColorRect).color = Color(0.08, 0.05, 0.12, 0.92)
	popup.size = Vector2(640, 360)
	root.add_child(popup)
	var title := caption(str(target.name), Vector2(0, 60), 24)
	center(title)
	title.reparent(popup)
	if target.id == "personagem":
		for i in 6:
			var race: String = ["humano","sylvan","terrano","umbrano","feral","aquaris"][i]
			button(race.capitalize(), Vector2(144 + i%3*120, 112 + int(i/3)*42), Vector2(112, 36),
				func(): select_hero(race), popup)
	else:
		var note := caption("Estação reservada para a próxima etapa.", Vector2(0, 140))
		center(note)
		note.reparent(popup)
	var close := button("Fechar", Vector2(264, 258), Vector2(112, 36), close_popup, popup)
	close.grab_focus()


func select_hero(race: String) -> void:
	hero = load("res://assets/characters/modular/exemplos/" + race + ".png")
	close_popup()


func close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if popup:
				close_popup()
			elif lobby:
				show_title()
		elif event.keycode == KEY_E and lobby:
			interact()


func _draw() -> void:
	if not lobby:
		draw_texture(BG, Vector2.ZERO)
		draw_rect(Rect2(16, 58, 252, 178), Color(0.12, 0.08, 0.16, 0.86))
		return
	for y in 23:
		for x in 40:
			var variant := 0
			if (x * 7 + y * 11) % 13 == 0:
				variant = 1 + (x + y) % 2
			draw_texture(FLOORS[variant], Vector2(x * 16, y * 16))
	for x in 40:
		for y in 3:
			draw_texture(WALL, Vector2(x * 16, y * 16))
	for x in [216, 408]:
		draw_texture(BANNER, Vector2(x, 8))
	draw_line(Vector2(0, 48), Vector2(640, 48), Color("d5a451"), 2)
	var pf := int(elapsed * 6) % 4
	draw_texture_rect_region(PORTAL, Rect2(PORTAL_POS - Vector2(36, 36), Vector2(72,72)),
		Rect2(pf * 48, 0, 48, 48))
	for s in STATIONS:
		draw_texture_rect(s.tex, Rect2(s.pos - Vector2(24,24), Vector2(48,48)), false)
	var col := (int(elapsed * 8) % 4) + 2 if moving else int(elapsed * 2) % 2
	draw_texture_rect_region(hero, Rect2(player_pos - Vector2(16,16), Vector2(32,32)),
		Rect2(col * 16, facing * 16, 16, 16))
