class_name InventoryPanel
extends ColorRect
## Módulo 09 — inventário: editor das cinco poções, ingredientes e grimório.
## Usado no salão e na exploração. Só envia intenções; as regras ficam no
## módulo de alquimia.

signal closed

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const SCREEN := Vector2(640, 360)
const TABS := {"pocoes": "Poções", "ingredientes": "Ingredientes", "grimorio": "Grimório", "perks": "Perks"}
const GOLD := Color("ffcb54")
const ERRORS := {
	"not_enough_ingredients": "Faltam ingredientes.",
	"already_full": "O frasco já está cheio com essa receita.",
	"same_ingredient": "Escolha dois ingredientes diferentes.",
	"bad_name": "Escreva um nome.",
}
const MOD_TEXT := {
	"damage_pct": "Ataque %+d%%", "defense": "Bloqueio %+d%%", "crit_pct": "Crítico %+d%%", "haste_pct": "Cadência %+d%%",
	"speed_pct": "Velocidade %+d%%", "regen_pct": "Vida %+.1f%%/s", "shield_pct": "Escudo %d%% da vida",
	"sight_pct": "Visão das criaturas %+d%%",
}

var tab := "pocoes"
var slot := 0
## Receita em edição; só vale depois de preparar.
var primary := ""
var secondary := ""
var catalyst := ""
var message := ""

var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _pid: String = GameSession.local_player_id
var _page := Control.new()


func _ready() -> void:
	color = Color(0.08, 0.05, 0.12, 0.94)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	resized.connect(_center)
	_center()
	select_slot(slot)


## A página tem 640x360; em telas mais largas ela fica no centro.
func _center() -> void:
	_page.position = ((size - SCREEN) / 2.0).floor().max(Vector2.ZERO)


func select_slot(index: int) -> void:
	slot = index
	var potion: Dictionary = _alchemy.potions(_pid)[slot]
	primary = potion.primary
	secondary = potion.secondary
	catalyst = potion.catalyst
	message = ""
	refresh()


func show_tab(id: String) -> void:
	tab = id
	message = ""
	refresh()


func close() -> void:
	closed.emit()
	queue_free()


func refresh() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	var x := 16
	var step := floori(494.0 / TABS.size())
	for id: String in TABS:
		_button(TABS[id], Rect2(x, 8, step - 3, 32), show_tab.bind(id), id == tab)
		x += step
	_button("Fechar", Rect2(512, 8, 112, 32), close)
	match tab:
		"pocoes":
			_draw_potions()
		"ingredientes":
			_draw_ingredients()
		"grimorio":
			_draw_grimoire()
		"perks":
			_page.add_child(PerksPage.create(Rect2(16, 48, 608, 304)))


# --- Poções


func _draw_potions() -> void:
	var potions: Array = _alchemy.potions(_pid)
	for i in potions.size():
		var p: Dictionary = potions[i]
		var b := _button("", Rect2(16, 48 + i * 60, 160, 54), select_slot.bind(i), i == slot)
		_icon(FlaskArt.icon(p.flask, Color(_alchemy.COLORS[int(p.color)])), Rect2(6, 11, 32, 32), b)
		_text(p.name, Rect2(42, 8, 116, 14), b, 8)
		_text("%d de %d doses" % [int(p.doses), _max_doses()], Rect2(42, 28, 116, 14), b, 8)
	var potion: Dictionary = potions[slot]
	var field := LineEdit.new()
	field.text = potion.name
	field.max_length = _alchemy.NAME_MAX
	field.position = Vector2(186, 48)
	field.size = Vector2(216, 32)
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	field.text_submitted.connect(func(text: String) -> void: edit({"name": text}))
	field.focus_exited.connect(_save_name.bind(field, slot))
	_page.add_child(field)
	_button("Frasco", Rect2(408, 48, 90, 32), next_flask)
	_button("Cor", Rect2(504, 48, 60, 32), next_color)
	_icon(FlaskArt.icon(potion.flask, Color(_alchemy.COLORS[int(potion.color)])), Rect2(576, 44, 40, 40))
	_text("Essência principal", Rect2(186, 86, 300, 14), _page, 8)
	_ingredient_row(98, primary, pick_primary)
	_text("Segunda essência (toque de novo para tirar)", Rect2(186, 142, 430, 14), _page, 8)
	_ingredient_row(154, secondary, pick_secondary)
	var x := 186
	for c in DataRegistry.list_defs("catalysts"):
		_button(c.name, Rect2(x, 200, 142, 30), pick_catalyst.bind(c.id), c.id == catalyst)
		x += 146
	_text(preview_text(), Rect2(186, 236, 434, 72), _page, 8)
	var price: Dictionary = _alchemy.cost(primary, secondary)
	var parts := PackedStringArray()
	for id: String in price:
		parts.append("%d %s" % [price[id], DataRegistry.get_def("ingredients", id).name])
	_text(message if message != "" else "Gasta " + " e ".join(parts), Rect2(186, 318, 290, 30), _page, 8, GOLD)
	_button("Preparar", Rect2(484, 312, 140, 36), brew)


func _ingredient_row(y: int, selected: String, action: Callable) -> void:
	var i := 0
	for ingredient in DataRegistry.list_ids("ingredients"):
		var amount: int = _alchemy.count(_pid, ingredient)
		var b := _button("", Rect2(186 + i * 44, y, 42, 42), action.bind(ingredient), ingredient == selected)
		var icon := _icon(load("res://assets/ingredients/%s.png" % ingredient), Rect2(9, 4, 24, 24), b)
		icon.modulate = Color.WHITE if amount > 0 else Color(0.35, 0.35, 0.4)
		_text(str(amount), Rect2(0, 29, 38, 10), b, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		i += 1


func pick_primary(id: String) -> void:
	primary = id
	if secondary == id:
		secondary = ""
	message = ""
	refresh()


func pick_secondary(id: String) -> void:
	secondary = "" if id in [secondary, primary] else id
	message = ""
	refresh()


func pick_catalyst(id: String) -> void:
	catalyst = id
	message = ""
	refresh()


## O que a receita em edição faz. Combinação desconhecida não revela o segredo.
func preview_text() -> String:
	var info: Dictionary = _alchemy.recipe_info(_pid, {"primary": primary, "secondary": secondary, "catalyst": catalyst})
	var catalyst_text: String = DataRegistry.get_def("catalysts", catalyst).text
	if not _alchemy.knows(_pid, info.combo):
		return "Combinação desconhecida: prepare para descobrir.\n%s" % catalyst_text
	var parts := PackedStringArray()
	for key: String in info.mods:
		if MOD_TEXT.has(key):
			var value := float(info.mods[key])
			parts.append(MOD_TEXT[key] % (value if key == "regen_pct" else float(roundi(value))))
	if info.mods.has("slow_s"):
		parts.append("Arma causa lentidão")
	if info.mods.has("infuse"):
		parts.append("Arma com " + str(DataRegistry.get_def("elements", info.element).name))
	if info.heal_pct > 0.0:
		parts.append("Cura %d%%" % roundi(info.heal_pct))
	var title := "Essência pura"
	if info.combo != "":
		var combo := DataRegistry.get_def("combos", info.combo)
		title = "%s: %s" % [combo.name, combo.text]
	var rarity: String = {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "epica": "Épica"}[info.rarity]
	return "%s\n%s\n%s   Dura %d s   Volta em %d s" % [title, "   ".join(parts), rarity,
		roundi(info.duration), roundi(info.cooldown)]


func edit(changes: Dictionary) -> void:
	var payload := {"slot": slot}
	payload.merge(changes)
	GameSession.request("alchemy.edit", payload, _on_edited)


func _on_edited(r: Dictionary) -> void:
	message = "" if r.ok else ERRORS.get(r.error, "Não deu certo.")
	if r.ok:
		_checkpoint()
	refresh()


## Sair do campo também guarda o nome, sem refazer a tela no meio do toque.
func _save_name(field: LineEdit, of_slot: int) -> void:
	if field.text == _alchemy.potions(_pid)[of_slot].name:
		return
	GameSession.request("alchemy.edit", {"slot": of_slot, "name": field.text}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint())


func next_flask() -> void:
	var flasks: Array = _alchemy.FLASKS
	edit({"flask": flasks[(flasks.find(_alchemy.potions(_pid)[slot].flask) + 1) % flasks.size()]})


func next_color() -> void:
	edit({"color": (int(_alchemy.potions(_pid)[slot].color) + 1) % _alchemy.COLORS.size()})


func brew() -> void:
	GameSession.request("alchemy.brew",
		{"slot": slot, "primary": primary, "secondary": secondary, "catalyst": catalyst}, _on_brewed)


func _on_brewed(r: Dictionary) -> void:
	if not r.ok:
		message = ERRORS.get(r.error, "Não deu certo.")
	else:
		message = "Poção pronta!"
		if r.changes.discovered:
			message = "Descoberta: %s!" % DataRegistry.get_def("combos", r.changes.combo).name
		_checkpoint()
	refresh()


func _max_doses() -> int:
	return int(DataRegistry.get_def("balance", "alquimia").doses)


# --- Ingredientes


func _draw_ingredients() -> void:
	var i := 0
	for ingredient in DataRegistry.list_defs("ingredients"):
		var pos := Vector2(20 + i % 2 * 304, 52 + int(i / 2.0) * 52)
		_icon(load("res://assets/ingredients/%s.png" % ingredient.id), Rect2(pos, Vector2(32, 32)))
		_text("%s x%d" % [ingredient.name, _alchemy.count(_pid, ingredient.id)], Rect2(pos + Vector2(40, 0), Vector2(256, 16)), _page)
		_text("%s. %s" % [DataRegistry.get_def("elements", ingredient.element).name, ingredient.text],
			Rect2(pos + Vector2(40, 20), Vector2(256, 20)), _page, 8)
		i += 1
	_text("Colha nos arredores da vila ou derrote criaturas do mesmo elemento.", Rect2(20, 324, 600, 16), _page, 8, GOLD)


# --- Grimório


func _draw_grimoire() -> void:
	var book: Dictionary = _alchemy.grimoire(_pid)
	var combos := DataRegistry.list_defs("combos").filter(func(c: Dictionary) -> bool: return not c.elements.is_empty())
	# Favoritas primeiro, depois as conhecidas.
	var rank := func(c: Dictionary) -> int: return 0 if c.id in book.favorites else (1 if c.id in book.recipes else 2)
	combos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return rank.call(a) < rank.call(b) if rank.call(a) != rank.call(b) else a.id < b.id)
	for i in combos.size():
		var c: Dictionary = combos[i]
		var pos := Vector2(16 + i % 2 * 308, 48 + int(i / 2.0) * 48)
		if c.id not in book.recipes:
			_button("???", Rect2(pos, Vector2(300, 42)), Callable()).disabled = true
			continue
		var b := _button("", Rect2(pos, Vector2(204, 42)), use_recipe.bind(c.id))
		_text(c.name, Rect2(8, 6, 190, 14), b, 8, GOLD)
		_text(" + ".join(PackedStringArray(c.elements.map(func(e: String) -> String: return DataRegistry.get_def("elements", e).name))),
			Rect2(8, 24, 190, 14), b, 8)
		_button("Favorita" if c.id in book.favorites else "Marcar", Rect2(pos + Vector2(208, 0), Vector2(92, 42)),
			toggle_favorite.bind(c.id), c.id in book.favorites)
	var chaos: Array = book.recipes.filter(func(id: String) -> bool: return DataRegistry.get_def("combos", id).elements.is_empty())
	var last := PackedStringArray()
	for entry: Array in book.history.slice(-3):
		last.append(DataRegistry.get_def("combos", entry[2]).get("name", "Essência pura"))
	_text("Misturas caóticas: %d de %d.   Últimos preparos: %s" % [chaos.size(),
		DataRegistry.list_ids("combos").size() - combos.size(), ", ".join(last) if not last.is_empty() else "nenhum"],
		Rect2(16, 300, 608, 40), _page, 8)


## Leva uma receita conhecida para a poção em edição.
func use_recipe(combo_id: String) -> void:
	var elements: Array = DataRegistry.get_def("combos", combo_id).elements
	for ingredient in DataRegistry.list_defs("ingredients"):
		if ingredient.element == elements[0]:
			primary = ingredient.id
		elif ingredient.element == elements[1]:
			secondary = ingredient.id
	show_tab("pocoes")


func toggle_favorite(combo_id: String) -> void:
	GameSession.request("alchemy.favorite", {"combo": combo_id}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		refresh())


func _checkpoint() -> void:
	ModuleRegistry.get_module("save").checkpoint()


# --- Peças


func _button(text: String, rect: Rect2, action: Callable, selected := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16 if text.length() * 12 + 16 <= rect.size.x else 8)
	b.add_theme_color_override("font_color", GOLD if selected else Color("f4e7c9"))
	var look := "botao_pressionado" if selected else "botao"
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/%s.tres" % look))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.add_theme_stylebox_override("disabled", load("res://assets/ui/botao_desativado.tres"))
	if selected:
		var frame := ReferenceRect.new()
		frame.border_color = GOLD
		frame.border_width = 2.0
		frame.editor_only = false
		frame.size = rect.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(frame)
	if action.is_valid():
		b.pressed.connect(action)
	_page.add_child(b)
	return b


func _icon(texture: Texture2D, rect: Rect2, parent: Control = _page) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _text(text: String, rect: Rect2, parent: Control, font_size := 16, tint := Color("f4e7c9")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
