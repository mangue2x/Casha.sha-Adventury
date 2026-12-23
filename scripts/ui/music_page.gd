class_name MusicPage
extends Control
## Módulo 09 — escolha da música de base, dentro de Configurações > Áudio.

const ROW := Vector2(608, 60)

var _tags: Array[Label] = []
var _note: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var y := 98
	for i in MusicManager.bases().size():
		var def: Dictionary = MusicManager.bases()[i]
		var b := MenuKit.button("", Rect2(Vector2(16, y), ROW), choose.bind(i), self)
		MenuKit.picture(MenuKit.icon("music_volume"), Rect2(14, 18, 24, 24), b)
		MenuKit.text(def.name, Rect2(52, 11, 400, 20), b)
		MenuKit.text(def.text, Rect2(52, 34, 400, 16), b, 8, MenuKit.GOLD)
		var tag := MenuKit.text("", Rect2(470, 22, 122, 20), b, 16, MenuKit.GOLD)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_tags.append(tag)
		if i == Settings.value("base_music"):
			MenuKit.focus_later(b)
		y += int(ROW.y) + 8
	_note = MenuKit.text("", Rect2(20, 324, 600, 16), self, 8, MenuKit.GOLD)
	_mark()


func choose(i: int) -> void:
	Settings.put("base_music", i)
	_mark()


func _mark() -> void:
	for i in _tags.size():
		_tags[i].text = "Em uso" if i == Settings.value("base_music") else ""
	_note.text = "Vai tocar quando você voltar à vila." if ModuleRegistry.get_module("world").map is DungeonMap \
		else "Toca na tela inicial, no salão, nas vilas e nos caminhos."
