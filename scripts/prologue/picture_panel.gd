class_name PicturePanel
extends PagePanel
## Módulo 09 — um quadro ou uma foto vista de perto, com os pixels inteiros.

var _picture: Texture2D
var _title := ""


static func create(title: String, picture: Texture2D) -> PicturePanel:
	var p := PicturePanel.new()
	p._title = title
	p._picture = picture
	return p


func refresh() -> void:
	super()
	_text(_title, Rect2(0, 18, SCREEN.x, 20), _page, 16, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var room := Vector2(420, 250)
	var times := maxf(1.0, floorf(minf(room.x / _picture.get_width(), room.y / _picture.get_height())))
	var extent := _picture.get_size() * times
	_icon(_picture, Rect2(((SCREEN - extent) / 2.0 - Vector2(0, 4)).floor(), extent)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var b := _button("Fechar", Rect2(240, 318, 160, 32), close)
	b.focus_mode = Control.FOCUS_ALL
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()
