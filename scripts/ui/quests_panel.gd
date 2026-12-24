class_name QuestsPanel
extends PagePanel
## Módulo 09 — o diário do aventureiro: missões em aberto, amizades, Primordial
## ativo e Livro de Memórias numa página, os Rumores em outra e as Armaduras na
## terceira. Usado no quadro do salão e no menu.

const TABS := ["Missões", "Rumores", "Armaduras"]

var tab := "Missões"


func refresh() -> void:
	super()
	MenuKit.text("Diário", Rect2(16, 14, 120, 20), _page, 16, GOLD)
	for i in TABS.size():
		MenuKit.button(TABS[i], Rect2(124 + i * 124, 8, 120, 32), _show.bind(TABS[i]), _page, null, TABS[i] == tab)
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
	if tab == "Rumores":
		return _rumors(list)
	if tab == "Armaduras":
		return _armors(list)
	var quests := ModuleRegistry.get_module("quests")
	var open: Array = quests.open_quests(_pid)
	if open.is_empty():
		_box(MenuKit.icon("missoes"), "Missões", ["Nenhuma missão em aberto."], list)
	for quest: Dictionary in open:
		var step: Dictionary = quests.current_step(_pid, quest.id)
		var text: String = quests.step_text(_pid, quest)
		if not step.is_empty():
			text = "Etapa %d de %d. %s" % [quest.steps.find(step) + 1, quest.steps.size(), text]
		_box(MenuKit.icon("missoes"), quest.name, [text], list)
	var friends := DataRegistry.list_defs("patrons").filter(func(p: Dictionary) -> bool: return quests.friendship(_pid, p.id) > 0) \
		.map(func(p: Dictionary) -> String: return "%s: %d de 5" % [DataRegistry.get_def("npcs", p.id).name, quests.friendship(_pid, p.id)])
	if not friends.is_empty():
		_box(MenuKit.icon("memorias"), "Amizades no Bora Bora", friends, list)
	var companions := ModuleRegistry.get_module("companions")
	var species: String = companions.active(_pid)
	var bond: Dictionary = companions.bonded(_pid, species)
	_box(MenuKit.icon("primordial"), "Primordial", ["Nenhum ainda." if bond.is_empty()
		else "%s, nível %d" % [DataRegistry.get_def("companions", species).name, int(bond.level)]], list)
	var transport := ModuleRegistry.get_module("transport")
	var places := []
	for stop in DataRegistry.list_defs("routes"):
		if transport.visited(_pid, stop.id):
			places.append("%s. %s" % [stop.name, stop.text])
	_box(MenuKit.icon("lugar"), "Regiões descobertas", places if not places.is_empty() else ["Nenhuma ainda."], list)
	var memories: Array = ModuleRegistry.get_module("character").sheet(_pid).journal.memories.slice(-5).map(
		func(memory: Dictionary) -> String: return memory.text)
	_box(MenuKit.icon("memorias"), "Livro de Memórias", memories if not memories.is_empty() else ["Em branco, por enquanto."], list)


func _show(id: String) -> void:
	tab = id
	message = ""
	refresh()


## Onde encontrar cada conjunto, quanto falta para o molde e a peça por escolher.
func _armors(list: Node) -> void:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	Armor.prepare(sheet)
	if message != "":
		_row(message, list, 8, GOLD)
	var kits := DataRegistry.list_defs("armors")
	kits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var waits: Array = sheet.inventory.armor_choices
		return int(a.order) - 100 * int(a.id in waits) < int(b.order) - 100 * int(b.id in waits))
	for kit: Dictionary in kits:
		var mold := Armor.has_mold(sheet, kit.id)
		var seen := Armor.SLOTS.keys().filter(func(slot: String) -> bool: return "%s_%s" % [kit.id, slot] in sheet.inventory.armor_looks).size()
		var lines := ["%s. %s." % [kit.origin, kit.unlock]]
		if not mold:
			lines.append("Molde: %d de %d. Ele vem com uma peça à sua escolha." % [ArmorSources.progress(sheet, kit.id), ArmorSources.needed(kit.id)])
		else:
			var material := DataRegistry.get_def("materials", kit.material)
			lines.append("Você tem o molde. Peças descobertas: %d de 5. %s: %d%s" % [seen, material.name, ModuleRegistry.get_module("alchemy").count(_pid, kit.material),
				", mais 1 por %s." % kit.again if kit.has("again") else ", à venda na ferraria."])
		var texts := _box(Armor.icon("%s_peitoral" % kit.id), "%s, %s" % [kit.name, InventoryPanel.RARITIES[kit.rarity].to_lower()], lines, list)
		if kit.id in sheet.inventory.armor_choices:
			_row("Escolha a peça que vem com o molde:", texts, 8, GOLD)
			var row := HBoxContainer.new()
			texts.add_child(row)
			for slot: String in Armor.SLOTS:
				var b := MenuKit.button(Armor.SLOTS[slot], Rect2(0, 0, 98, 32), choose.bind(kit.id, slot), row)
				b.custom_minimum_size = Vector2(98, 32)


func choose(set_id: String, slot: String) -> void:
	GameSession.request("armor.choose", {"set": set_id, "slot": slot}, func(r: Dictionary) -> void:
		message = "%s é sua! Vista na Ficha, em Armaduras." % Armor.def("%s_%s" % [set_id, slot]).name if r.ok \
			else "Não cabem mais armaduras com você." if r.error == "armor_full" else "Não deu certo."
		refresh())


## Quem contou, o que disse e o que o jogador descobriu.
func _rumors(list: Node) -> void:
	var module := ModuleRegistry.get_module("rumors")
	var heard: Array = module.heard(_pid)
	if heard.is_empty():
		_box(MenuKit.icon("memorias"), "Nenhum rumor", ["Converse com os frequentadores do Bora Bora e pergunte o que o povo anda dizendo."], list)
	heard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.state == "" and b.state != "")
	for r: Dictionary in heard:
		var ending: String = "Por conferir. " + r.def.hint if r.state == "" else "%s. %s" % [module.TRUTHS[r.state], r.def.result]
		_box(MenuKit.icon("lugar" if r.state == "" else "memorias"), r.def.name,
			["%s, por %s" % [r.def.topic, DataRegistry.get_def("npcs", r.def.npc).name], "\"%s\"" % r.def.text, ending], list)


## Retorna a coluna de textos, para acrescentar o que mais couber.
func _box(icon: Texture2D, title: String, lines: Array, list: Node) -> VBoxContainer:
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
	var art := MenuKit.picture(icon, Rect2(0, 0, 24, 24), row)
	art.custom_minimum_size = Vector2(24, 24)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_row(title, texts, 16, GOLD)
	for line: String in lines:
		_row(line, texts, 8)
	return texts


func _row(content: String, list: Node, font_size := 16, tint := Color("f4e7c9")) -> void:
	_text(content, Rect2(0, 0, 510, 12), list, font_size, tint).custom_minimum_size.x = 510
