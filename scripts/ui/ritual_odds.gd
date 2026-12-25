class_name RitualOdds
extends PagePanel
## Módulo 09 — as chances do Ritual da Casha, lidas da própria tabela do sorteio.

const NOTE := "O ritual não custa nada e acontece uma vez. A família é permanente nesta campanha.\nUm nome parecido com o de uma família já nasce nela. A aparência e o tempo de espera não mudam nada."


func refresh() -> void:
	super()
	MenuKit.text("Chances do ritual", Rect2(16, 14, 400, 20), _page, 16, GOLD)
	MenuKit.focus_later(MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page))
	var x := 14
	for r in DataRegistry.list_defs("family_rarities"):
		var tint := Color(r.color)
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
		frame.position = Vector2(x, 48)
		frame.size = Vector2(150, 268)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(frame)
		for line: Array in [[r.name, 58], [RitualCeremony.chance_text(int(r.chance_bp)), 78]]:
			MenuKit.text(line[0], Rect2(x, line[1], 150, 20), _page, 16, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var y := 104
		for f in DataRegistry.list_defs("families"):
			if f.rarity != r.id:
				continue
			MenuKit.picture(Crest.of(f.id, 16), Rect2(x + 10, y, 16, 16), _page)
			MenuKit.text(f.name, Rect2(x + 30, y + 4, 76, 10), _page, 8)
			MenuKit.text(RitualCeremony.chance_text(int(f.chance_bp)), Rect2(x + 100, y + 4, 42, 10), _page, 8, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			y += 20
		x += 154
	var note := MenuKit.text(NOTE, Rect2(16, 324, 608, 30), _page, 8, GOLD)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_constant_override("line_spacing", 5)
