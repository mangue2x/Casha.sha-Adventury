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
		_row("Nenhuma missão em aberto.", list)
	for quest: Dictionary in open:
		_row(quest.name, list, 16, GOLD)
		var step: Dictionary = quests.current_step(_pid, quest.id)
		var text: String = quests.step_text(_pid, quest)
		if not step.is_empty():
			text = "Etapa %d de %d. %s" % [quest.steps.find(step) + 1, quest.steps.size(), text]
		_row(text, list, 8)
	var companions := ModuleRegistry.get_module("companions")
	var species: String = companions.active(_pid)
	var bond: Dictionary = companions.bonded(_pid, species)
	_row("Primordial", list, 16, GOLD)
	_row("Nenhum ainda." if bond.is_empty() else "%s, nível %d" % [DataRegistry.get_def("companions", species).name, int(bond.level)], list, 8)
	_row("Regiões descobertas", list, 16, GOLD)
	var transport := ModuleRegistry.get_module("transport")
	for stop in DataRegistry.list_defs("routes"):
		if transport.visited(_pid, stop.id):
			_row("%s. %s" % [stop.name, stop.text], list, 8)
	_row("Livro de Memórias", list, 16, GOLD)
	var memories: Array = ModuleRegistry.get_module("character").sheet(_pid).journal.memories
	if memories.is_empty():
		_row("Em branco, por enquanto.", list, 8)
	for memory: Dictionary in memories.slice(-5):
		_row(memory.text, list, 8)


func _row(content: String, list: Node, font_size := 16, tint := Color("f4e7c9")) -> void:
	_text(content, Rect2(0, 0, 580, 12), list, font_size, tint).custom_minimum_size.x = 572
