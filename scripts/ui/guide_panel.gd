class_name GuidePanel
extends PagePanel
## Módulo 09 — o Guia do menu: como o jogo funciona, um assunto por página
## (data/guide.json). Só lê.

var topic := "poderes"


func refresh() -> void:
	super()
	MenuKit.text("Guia", Rect2(16, 14, 120, 20), _page, 16, GOLD)
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	var y := 52.0
	for d: Dictionary in DataRegistry.list_defs("guide"):
		_button(d.name, Rect2(16, y, 150, 32), show_topic.bind(d.id), d.id == topic).name = "Assunto_" + str(d.id)
		y += 37.0
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	frame.position = Vector2(178, 52)
	frame.size = Vector2(446, 292)
	_page.add_child(frame)
	var now := DataRegistry.get_def("guide", topic)
	_text(now.name, Rect2(16, 12, 414, 20), frame, 16, GOLD)
	var body := _text(words(now), Rect2(16, 40, 414, 240), frame, 16)
	body.add_theme_constant_override("line_spacing", 2)


func show_topic(id: String) -> void:
	topic = id
	refresh()


## O texto da página, com a parte que muda enquanto os poderes estão emprestados.
static func words(d: Dictionary) -> String:
	var extra := str(d.get("lending" if Unlocks.lending else "earned", ""))
	return str(d.text).replace("\n", "\n\n") + ("\n\n" + extra if extra != "" else "")
