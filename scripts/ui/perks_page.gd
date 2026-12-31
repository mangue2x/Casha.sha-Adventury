class_name PerksPage
extends ScrollContainer
## Módulo 09 — lista das perks ativas na expedição, com efeito, penalidade e
## raridade. Só lê `combat.blessings.picks`; serve para qualquer painel.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const RARITIES := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário"}  # "pendente" não aparece
const COLORS := {"comum": Color("f4e7c9"), "raro": Color("6fb7ee"), "epico": Color("b98cff"), "lendario": Color("ffcb54"),
	"pendente": Color("c3b5cf")}
const GAIN := Color("9ce6d1")
const LOSS := Color("ff8f8f")


static func create(area: Rect2) -> PerksPage:
	var page := PerksPage.new()
	page.position = area.position
	page.size = area.size
	page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	page.add_child(list)
	var picks: Array = ModuleRegistry.get_module("combat").blessings.picks
	if picks.is_empty():
		text("Nenhum elixir ativo.", list, 16)
		text("A cada %d andares concluídos, o grupo escolhe uma. Ela vale até o fim da expedição."
			% int(DataRegistry.get_def("balance", "bencaos").every), list)
	for d: Dictionary in Synergies.active(picks, GameSession.local_player_id):
		list.add_child(_pair_row(d))
	for pick: Array in picks:
		list.add_child(_row(pick))
	_collection(list)
	return page


## Sinergia ativa: os dois frascos lado a lado.
static func _pair_row(d: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	panel.add_child(line)
	for perk: String in d.perks:
		var art := ElixirArt.create(hash(perk), 1)
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(art)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(column)
	text("Sinergia: " + d.name, column, 16, COLORS.lendario)
	text("%s + %s" % names(d), column, MenuKit.MEDIUM, COLORS.pendente)
	text(d.gain, column, MenuKit.MEDIUM, GAIN)
	return panel


## Todas as sinergias: as descobertas com o nome, as outras só com a conta.
static func _collection(list: Control) -> void:
	var found := Synergies.found(GameSession.local_player_id)
	var all := DataRegistry.list_defs("synergies")
	text("Sinergias descobertas: %d de %d" % [found.size(), all.size()], list, 16, COLORS.lendario)
	for d: Dictionary in all:
		if d.id in found:
			text("%s (%s + %s). %s" % ([d.name] + names(d) + [d.gain]), list)
	if found.size() < all.size():
		text("As outras aparecem quando você junta os dois elixires certos.", list, MenuKit.MEDIUM, COLORS.pendente)


static func names(d: Dictionary) -> Array:
	return d.perks.map(func(perk: String) -> String: return DataRegistry.get_def("perks", perk).name)


## O que o cartão conta sobre a dupla desta perk: a sinergia que ela fecha agora
## ou, se o jogador já a descobriu, com quem ela combina.
static func pair_text(id: String, picks: Array, pid: String) -> String:
	for d: Dictionary in Synergies.completed_by(id, picks):
		return "Sinergia com %s: %s" % [DataRegistry.get_def("perks", Synergies.other(d, id)).name, d.gain]
	for d: Dictionary in DataRegistry.list_defs("synergies"):
		if id in d.perks and d.id in Synergies.found(pid):
			return "Combina com %s." % DataRegistry.get_def("perks", Synergies.other(d, id)).name
	return ""


## O frasco daqui vem do id, então é sempre o mesmo para a mesma perk.
static func _row(pick: Array) -> Control:
	var info := Blessings.info(pick)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	panel.add_child(line)
	var art := ElixirArt.create(hash(pick[0]), 1)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(art)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(column)
	text(info.name, column, 16, COLORS[info.rarity])
	if RARITIES.has(info.rarity):
		text(RARITIES[info.rarity], column, MenuKit.MEDIUM, COLORS[info.rarity])
	text(info.gain, column, MenuKit.MEDIUM, GAIN)
	if info.loss != "":
		text("Penalidade: " + info.loss, column, MenuKit.MEDIUM, LOSS)
	if not Blessings.is_owner(info.get("needs", {}), GameSession.local_player_id):
		text("Vale para outro personagem do grupo.", column, MenuKit.MEDIUM, COLORS.pendente)
	return panel


static func text(content: String, parent: Node, font_size := MenuKit.MEDIUM, tint := Color("f4e7c9")) -> Label:
	var l := Label.new()
	l.text = content
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
