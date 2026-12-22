class_name PerksPage
extends ScrollContainer
## Módulo 09 — lista das perks ativas na expedição, com efeito, penalidade e
## raridade. Só lê `combat.blessings.picks`; serve para qualquer painel.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const RARITIES := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário", "pendente": "Raridade a definir"}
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
		text("Nenhuma perk ativa.", list, 16)
		text("A cada %d andares concluídos, o grupo escolhe uma. Ela vale até o fim da expedição."
			% int(DataRegistry.get_def("balance", "bencaos").every), list)
	for pick: Array in picks:
		list.add_child(_row(pick))
	return page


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
	text(RARITIES[info.rarity], column, 8, COLORS[info.rarity])
	text(info.gain, column, 8, GAIN)
	if info.loss != "":
		text("Penalidade: " + info.loss, column, 8, LOSS)
	if not Blessings.is_owner(info.get("needs", {}), GameSession.local_player_id):
		text("Vale para outro personagem do grupo.", column, 8, COLORS.pendente)
	return panel


static func text(content: String, parent: Node, font_size := 8, tint := Color("f4e7c9")) -> Label:
	var l := Label.new()
	l.text = content
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
