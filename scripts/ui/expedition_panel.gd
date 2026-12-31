class_name ExpeditionPanel
extends ColorRect
## Módulo 09 — escolha da expedição na entrada das ruínas. Só mostra as
## definições e avisa a escolha; quem começa a expedição é o módulo do mundo.

signal chosen(id: String)
signal closed

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const SCREEN := Vector2(640, 360)
const GOLD := Color("ffcb54")
const CREAM := Color("f4e7c9")
const GREEN := Color("9ce6d1")

var selected := ""

var _quests: GameModule = ModuleRegistry.get_module("quests")
var _pid: String = GameSession.local_player_id
var _here: Array = ModuleRegistry.get_module("world").expeditions_at(_pid)
var _page := Control.new()


func _ready() -> void:
	color = Color(0.08, 0.05, 0.12, 0.94)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	resized.connect(_center)
	_center()
	if _here.is_empty():
		_here = ModuleRegistry.get_module("world").expeditions_here()  # empurrado para longe da porta
	select(selected if _here.any(func(d: Dictionary) -> bool: return d.id == selected) else _here[0].id)


## A página tem 640x360; em telas mais largas ela fica no centro.
func _center() -> void:
	_page.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


func select(id: String) -> void:
	selected = id
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	_text("Expedições", Rect2(16, 12, 400, 20), 16, GOLD)
	_button("Voltar", Rect2(512, 8, 112, 32), func() -> void: closed.emit())
	var y := 52
	for def: Dictionary in _here:
		var b := _button("", Rect2(16, y, 236, 56), select.bind(def.id), def.id == selected)
		_text(def.name, Rect2(12, 10, 212, 12), MenuKit.MEDIUM, CREAM, b)
		_stars(int(def.stars), Vector2(12, 32), b)
		if not ModuleRegistry.get_module("world").missing_wins(_pid, def).is_empty():
			_text("Trancada", Rect2(120, 32, 104, 12), MenuKit.MEDIUM, Color("ff8a7a"), b).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		elif _quests.expeditions_done(_pid, def.id) > 0:
			_text("Concluída", Rect2(120, 32, 104, 12), MenuKit.MEDIUM, GREEN, b).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if def.id == selected:
			b.grab_focus()
		y += 64
	_draw_details(DataRegistry.get_def("expeditions", selected))


func _draw_details(def: Dictionary) -> void:
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	box.position = Vector2(264, 52)
	box.size = Vector2(360, 248)
	_page.add_child(box)
	_text(def.name, Rect2(16, 16, 328, 20), 16, GOLD, box)
	_text("Desafio", Rect2(16, 46, 100, 12), MenuKit.MEDIUM, CREAM, box)
	_stars(int(def.stars), Vector2(112, 44), box)
	_text(def.text, Rect2(16, 64, 328, 42), MenuKit.readable(def.text, Vector2(328, 42), 8), CREAM, box)
	_text("Chefe: " + str(DataRegistry.get_def("enemies", def.get("opens", def.boss)).name).get_slice(", ", 0), Rect2(16, 108, 328, 12), MenuKit.MEDIUM, CREAM, box)
	var floors := int(def.floors)
	_text("Andares: %d" % floors, Rect2(16, 126, 328, 12), MenuKit.MEDIUM, CREAM, box)
	if floors > 1:
		for i in floors:
			_text("%d. %s" % [i + 1, DungeonMap.FLOOR_NAMES[i]], Rect2(28, 142 + i * 14, 316, 12), MenuKit.MEDIUM, CREAM, box)
	var times: int = _quests.expeditions_done(_pid, def.id)
	var record := "Ainda não concluída" if times == 0 else ("Concluída 1 vez" if times == 1 else "Concluída %d vezes" % times)
	_text(record, Rect2(16, 204, 328, 12), MenuKit.MEDIUM, GREEN if times > 0 else CREAM, box)
	var missing: Array = ModuleRegistry.get_module("world").missing_wins(_pid, def)
	if not missing.is_empty():
		_text("Trancada. Falta vencer: %s." % " e ".join(missing), Rect2(16, 142, 328, 40), MenuKit.MEDIUM, Color("ff8a7a"), box)
		_button("Trancada", Rect2(264, 308, 360, 40), func() -> void: pass).disabled = true
		return
	_button("Escolher dificuldade", Rect2(264, 308, 360, 40), func() -> void: chosen.emit(selected))


func _stars(amount: int, pos: Vector2, parent: Node) -> void:
	var bar := HeartsBar.new().setup(HeartsBar.STAR, GOLD)
	bar.position = pos
	parent.add_child(bar)
	bar.show_points(amount * 2, 10)


func _text(text: String, rect: Rect2, font_size: int, tone: Color, parent: Node = _page) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tone)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.size = rect.size  # só depois da quebra de linha, que muda o tamanho mínimo
	return l


func _button(text: String, rect: Rect2, action: Callable, active := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/botao_pressionado.tres" if active or state == "pressed" else "res://assets/ui/botao.tres"))
	b.pressed.connect(action)
	_page.add_child(b)
	return b
