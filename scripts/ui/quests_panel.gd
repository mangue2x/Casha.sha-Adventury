class_name QuestsPanel
extends PagePanel
## Módulo 09 — missões em aberto, Primordial ativo e Livro de Memórias. Usado no
## quadro do salão e no menu.


func refresh() -> void:
	super()
	MenuKit.text("Missões", Rect2(16, 14, 300, 20), _page, 16, GOLD)
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 52)
	scroll.size = Vector2(592, 292)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	var quests := ModuleRegistry.get_module("quests")
	var open: Array = quests.open_quests(_pid)
	if open.is_empty():
		_box("missoes", "Missões", ["Nenhuma missão em aberto."], list)
	for quest: Dictionary in open:
		var step: Dictionary = quests.current_step(_pid, quest.id)
		var text: String = quests.step_text(_pid, quest)
		if not step.is_empty():
			text = "Etapa %d de %d. %s" % [quest.steps.find(step) + 1, quest.steps.size(), text]
		_box("missoes", quest.name, [text], list)
	var companions := ModuleRegistry.get_module("companions")
	var species: String = companions.active(_pid)
	var bond: Dictionary = companions.bonded(_pid, species)
	_box("primordial", "Primordial", ["Nenhum ainda." if bond.is_empty()
		else "%s, nível %d" % [DataRegistry.get_def("companions", species).name, int(bond.level)]], list)
	var transport := ModuleRegistry.get_module("transport")
	var places := []
	for stop in DataRegistry.list_defs("routes"):
		if transport.visited(_pid, stop.id):
			places.append("%s. %s" % [stop.name, stop.text])
	_box("lugar", "Regiões descobertas", places if not places.is_empty() else ["Nenhuma ainda."], list)
	var memories: Array = ModuleRegistry.get_module("character").sheet(_pid).journal.memories.slice(-5).map(
		func(memory: Dictionary) -> String: return memory.text)
	_box("memorias", "Livro de Memórias", memories if not memories.is_empty() else ["Em branco, por enquanto."], list)


func _box(icon_id: String, title: String, lines: Array, list: Node) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	frame.mouse_filter = Control.MOUSE_FILTER_PASS  # a roda do mouse chega à lista
	list.add_child(frame)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 4)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var art := MenuKit.picture(MenuKit.icon(icon_id), Rect2(0, 0, 24, 24), row)
	art.custom_minimum_size = Vector2(24, 24)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_row(title, texts, 16, GOLD)
	for line: String in lines:
		_row(line, texts, 8)


func _row(content: String, list: Node, font_size := 16, tint := Color("f4e7c9")) -> void:
	_text(content, Rect2(0, 0, 510, 12), list, font_size, tint).custom_minimum_size.x = 510
