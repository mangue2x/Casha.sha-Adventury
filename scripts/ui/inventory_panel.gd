class_name InventoryPanel
extends PagePanel
## Módulo 09 — bolsa: os cinco selos dos atalhos, poderes, álbum dos rótulos, ingredientes, grimório, registro
## de peixes e comidas.
## Usado no salão e na exploração. Só envia intenções; as regras ficam no
## módulo de alquimia.

const TABS := {"selos": "Selos", "poderes": "Poderes", "album": "Álbum", "ingredientes": "Ingredientes", "grimorio": "Grimório", "peixes": "Peixes",
	"comidas": "Comidas", "materiais": "Materiais", "perks": "Elixires"}
const RARITIES := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário"}
const ERRORS := {
	"not_enough_ingredients": "Faltam ingredientes.",
	"already_full": "O selo já está com todas as cargas.",
	"same_ingredient": "Escolha dois ingredientes diferentes.",
	"bad_name": "Escreva um nome.",
	"mixed_charges": "Gaste antes as cargas da mistura desse atalho.",
	"unknown_seal": "Esse atalho guarda um selo desconhecido.",
	"not_enough_items": "Você não tem mais esse selo na bolsa.",
	"full": "A bolsa não tem lugar para as cargas do atalho.",
	"not_in_world": "Só dá para comer durante a exploração.",
	"down": "Levante antes de comer.",
}
const MOD_TEXT := {
	"damage_pct": "Ataque %+d%%", "defense": "Bloqueio %+d%%", "crit_pct": "Crítico %+d%%", "haste_pct": "Cadência %+d%%",
	"speed_pct": "Velocidade %+d%%", "regen_pct": "Vida %+.1f%%/s", "shield_pct": "Escudo %d%% da vida",
	"sight_pct": "Visão das criaturas %+d%%",
}

## O que cada aba guarda, para marcar o que chegou desde a última olhada.
const KINDS := {"album": "seals", "ingredientes": "ingredients", "peixes": "fish", "comidas": "foods", "materiais": "materials"}
const ORDERS := ["Preço", "Nome", "Mais cargas"]
const MATERIALS_PER_PAGE := 14
const FRESH := Color("8fd66a")

## Pessoa e aventura -> itens que ela já viu na bolsa. Só vale enquanto o jogo está aberto.
static var _looked: Dictionary = {}
## Aba e páginas da última bolsa fechada.
static var _place: Dictionary = {}

var tab := "selos"
var slot := 0
var food_page := 0
var material_page := 0
## Receita em edição; só vale depois de preparar.
var primary := ""
var secondary := ""
var catalyst := ""
## Página do álbum e rótulo aberto nela.
var album_page := 0
var label_id := ""
var search := ""
var order := 0  # posição em ORDERS
var only_mine := false
## Espaço aberto na aba Poderes, e se a bolsa abriu para o tutorial do primeiro poder.
var power_slot := "passiva"
var lesson := false
var _shelf: Control  # a grade do álbum, refeita a cada letra sem mexer no campo

var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


## A bolsa como estava quando foi fechada.
static func reopen() -> InventoryPanel:
	var p := InventoryPanel.new()
	for key: String in _place:
		p.set(key, _place[key])
	return p


## O que já está na bolsa quando a pessoa chega não conta como novo.
static func remember() -> void:
	var key := _owner_key()
	if not _looked.has(key):
		_looked[key] = {}
		for id: String in KINDS:
			_mark_seen(id)


static func _owner_key() -> String:
	return "%s %s" % [ModuleRegistry.get_module("save").campaign.get("campaign_id", ""), GameSession.local_player_id]


static func _mark_seen(of_tab: String) -> void:
	if not KINDS.has(of_tab):
		return
	var alchemy := ModuleRegistry.get_module("alchemy")
	var seen: Dictionary = _looked.get_or_add(_owner_key(), {})
	for id: String in DataRegistry.list_ids(KINDS[of_tab]):
		if alchemy.count(GameSession.local_player_id, id) > 0:
			seen[id] = true
		else:
			seen.erase(id)


func is_fresh(item: String) -> bool:
	return _alchemy.count(_pid, item) > 0 and not _looked.get(_owner_key(), {}).has(item)


func has_fresh(of_tab: String) -> bool:
	return KINDS.has(of_tab) and Array(DataRegistry.list_ids(KINDS[of_tab])).any(is_fresh)


func _ready() -> void:
	remember()
	_load_slot(0)
	if Unlocks.of(ModuleRegistry.get_module("character").sheet(_pid)).get("tutorial", "") == Unlocks.WAITING:
		lesson = true
		tab = "poderes"
		power_slot = PowersPage.filled_slot(_pid)
		GameSession.request("character.powers_seen", {})
	elif ModuleRegistry.get_module("character").must_swap(_pid):  # a aula da praça
		lesson = true
		tab = "poderes"
		power_slot = "especial"
	super()


func close() -> void:
	_mark_seen(tab)
	_place = {"tab": tab, "food_page": food_page, "material_page": material_page, "album_page": album_page, "label_id": label_id,
		"order": order, "only_mine": only_mine}
	super()


func select_slot(index: int) -> void:
	_load_slot(index)
	refresh()


func _load_slot(index: int) -> void:
	slot = index
	var potion: Dictionary = _alchemy.potions(_pid)[slot]
	if Seals.of(potion) == "":
		potion = Seals.def(_alchemy.STARTERS[0])
	primary = potion.primary
	secondary = potion.secondary
	catalyst = potion.catalyst
	message = ""


func show_tab(id: String) -> void:
	if id != tab:
		_mark_seen(tab)
		lesson = false
	tab = id
	message = ""
	refresh()


func refresh() -> void:
	super()
	var x := 16
	# Cada aba tem a largura do próprio nome, mais a mesma folga.
	var spare := floori((513.0 - 6.0 * "".join(TABS.values()).length()) / TABS.size())
	for id: String in TABS:
		var step: int = 6 * str(TABS[id]).length() + spare
		var b := _button("", Rect2(x, 8, step - 3, 32), show_tab.bind(id), id == tab)
		var title := _text(TABS[id], Rect2(0, 12, step - 3, 10), b, 8, GOLD if id == tab else Color("f4e7c9"))
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if id != tab and has_fresh(id):
			_dot(Vector2(step - 12, 4), b)
		if lesson and id == "poderes":
			b.modulate = Color(1.35, 1.25, 0.9)
		x += step
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	match tab:
		"selos":
			_draw_seals()
		"poderes":
			_page.add_child(PowersPage.create(self, power_slot, lesson))
		"album":
			_draw_album()
		"ingredientes":
			_draw_ingredients()
		"grimorio":
			_draw_grimoire()
		"peixes":
			_draw_fish()
		"comidas":
			_draw_foods()
		"materiais":
			_draw_materials()
		"perks":
			_page.add_child(PerksPage.create(Rect2(16, 48, 608, 304)))


## Ponto de "chegou algo novo".
func _dot(at: Vector2, parent: Control) -> void:
	var dot := ColorRect.new()
	dot.name = "Novo"
	dot.color = FRESH
	dot.position = at
	dot.size = Vector2(5, 5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dot)


func _amount_tint(item: String, usual: Color) -> Color:
	return FRESH if is_fresh(item) else usual


func _amount_text(title: String, item: String) -> String:
	return "%s x%d%s" % [title, _alchemy.count(_pid, item), "   novo" if is_fresh(item) else ""]


# --- Selos


func _draw_seals() -> void:
	var potions: Array = _alchemy.potions(_pid)
	for i in potions.size():
		var p: Dictionary = potions[i]
		var b := _button("", Rect2(16, 48 + i * 60, 160, 54), select_slot.bind(i), i == slot)
		if Seals.is_empty(p):
			_text("Vazio", Rect2(42, 20, 116, 14), b, 8)
			continue
		var seal := Seals.def(Seals.of(p))
		_icon(Seals.icon(Seals.of(p)), Rect2(6, 11, 32, 32), b)
		_text(seal.get("name", p.name), Rect2(42, 4, 116, 22), b, 8)
		var spare: int = _alchemy.count(_pid, Seals.of(p)) if Seals.is_pure(p) else 0
		_text("%d cargas%s" % [int(p.doses), ", bolsa %d" % spare if spare > 0 else ""], Rect2(42, 32, 116, 14), b, 8)
	var potion: Dictionary = potions[slot]
	var field := LineEdit.new()
	field.text = potion.name
	field.max_length = _alchemy.NAME_MAX
	field.position = Vector2(186, 48)
	field.size = Vector2(216, 32)
	field.tooltip_text = "Apelido do selo"
	field.editable = not Seals.is_empty(potion)
	field.placeholder_text = "Sem bebida"
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	field.text_submitted.connect(func(text: String) -> void: edit({"name": text}))
	field.focus_exited.connect(_save_name.bind(field, slot))
	_page.add_child(field)
	var chosen := Seals.def(Seals.of(potion))
	if chosen.is_empty() or [_alchemy.combo_for(primary, secondary), catalyst] != [_alchemy.combo_for(potion.primary, potion.secondary), potion.catalyst] \
			or (secondary == "" and primary != potion.primary):
		chosen = Seals.def(Seals.for_recipe(primary, secondary, catalyst))
	var known: bool = _alchemy.knows(_pid, _alchemy.combo_for(primary, secondary))
	_text(chosen.name if known else "Rótulo por descobrir", Rect2(412, 48, 156, 34), _page, 8, GOLD)
	_icon(Seals.icon(chosen.id), Rect2(580, 46, 32, 32)).modulate = Color.WHITE if known else Color(0.12, 0.09, 0.18)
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
		parts.append("%dx %s" % [price[id], DataRegistry.get_def("ingredients", id).name])
	_text(message if message != "" else "Gasta " + " e ".join(parts), Rect2(186, 318, 290, 30), _page, 8, GOLD)
	_button("Carregar", Rect2(484, 312, 140, 36), brew)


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
	if not _alchemy.knows(_pid, _alchemy.combo_for(primary, secondary)):
		return "Combinação desconhecida: carregue para descobrir.\n%s" % DataRegistry.get_def("catalysts", catalyst).text
	return effect_text({"primary": primary, "secondary": secondary, "catalyst": catalyst})


## Efeito de um selo ou de uma receita nas mãos do jogador deste aparelho.
static func effect_text(recipe: Dictionary) -> String:
	var info: Dictionary = ModuleRegistry.get_module("alchemy").recipe_info(GameSession.local_player_id, recipe)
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
	if info.guard_pct > 0.0:
		parts.append("Repõe %d%% do escudo" % roundi(info.guard_pct))
	var title := "Essência pura"
	if info.combo != "":
		var combo := DataRegistry.get_def("combos", info.combo)
		title = "%s: %s" % [combo.name, combo.text]
	return "%s\n%s\nDura %d s   Volta em %d s" % [title, "   ".join(parts),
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


func brew() -> void:
	GameSession.request("alchemy.brew",
		{"slot": slot, "primary": primary, "secondary": secondary, "catalyst": catalyst}, _on_brewed)


func _on_brewed(r: Dictionary) -> void:
	if not r.ok:
		message = ERRORS.get(r.error, "Não deu certo.")
	else:
		message = "Selo carregado!"
		if r.changes.discovered:
			message = "Descoberta: %s!" % DataRegistry.get_def("combos", r.changes.combo).name
		_checkpoint()
	refresh()


# --- Álbum


const ALBUM_COLUMNS := 8
const ALBUM_CELLS := 40


## Os 95 rótulos, do mais barato ao mais caro. Os que faltam ficam na sombra.
func _draw_album() -> void:
	var field := LineEdit.new()
	field.name = "Busca"
	field.placeholder_text = "Buscar rótulo"
	field.text = search
	field.max_length = 24
	field.position = Vector2(16, 48)
	field.size = Vector2(130, 32)
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 8)
	field.text_changed.connect(find_label)
	_page.add_child(field)
	_button("Ordem: %s" % ORDERS[order], Rect2(150, 48, 118, 32), turn_order).add_theme_font_size_override("font_size", 8)
	_button("Só os meus", Rect2(272, 48, 92, 32), toggle_mine, only_mine).add_theme_font_size_override("font_size", 8)
	_shelf = Control.new()
	_page.add_child(_shelf)
	if label_id == "":
		var first := labels().slice(album_page * ALBUM_CELLS)
		label_id = (first if not first.is_empty() else DataRegistry.list_defs("seals"))[0].id
	_fill_album()
	_draw_label(Seals.def(label_id), label_id in _alchemy.album(_pid))


## Rótulos que a busca e os filtros deixam passar. O nome de um que falta não aparece na busca.
func labels() -> Array:
	var owned: Array = _alchemy.album(_pid)
	var wanted := _plain(search)
	var list := DataRegistry.list_defs("seals").filter(func(s: Dictionary) -> bool:
		return (not only_mine or _alchemy.count(_pid, s.id) > 0) and (wanted == "" or (s.id in owned and wanted in _plain(s.name))))
	var place := {}
	for i in list.size():
		place[list[i].id] = i
	if order == 1:
		# Os que faltam ficam no fim, para a ordem não entregar o nome.
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if (a.id in owned) != (b.id in owned):
				return a.id in owned
			return _plain(a.name) < _plain(b.name) if a.id in owned and a.name != b.name else place[a.id] < place[b.id])
	elif order == 2:
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x: int = _alchemy.count(_pid, a.id)
			var y: int = _alchemy.count(_pid, b.id)
			return x > y if x != y else place[a.id] < place[b.id])
	return list


## Texto sem maiúsculas nem acentos.
static func _plain(text: String) -> String:
	var out := text.strip_edges().to_lower()
	for pair: Array in [["áàâã", "a"], ["éê", "e"], ["í", "i"], ["óôõ", "o"], ["úü", "u"], ["ç", "c"]]:
		for letter: String in pair[0]:
			out = out.replace(letter, pair[1])
	return out


func find_label(text: String) -> void:
	search = text
	album_page = 0
	_fill_album()


func turn_order() -> void:
	order = (order + 1) % ORDERS.size()
	turn_album(-album_page)


func toggle_mine() -> void:
	only_mine = not only_mine
	turn_album(-album_page)


func _fill_album() -> void:
	for old in _shelf.get_children():
		_shelf.remove_child(old)
		old.queue_free()
	var seals := labels()
	var owned: Array = _alchemy.album(_pid)
	var pages := maxi(1, ceili(seals.size() / float(ALBUM_CELLS)))
	album_page = clampi(album_page, 0, pages - 1)
	var shown := seals.slice(album_page * ALBUM_CELLS, (album_page + 1) * ALBUM_CELLS)
	if shown.is_empty():
		_text("Nenhum rótulo com esse nome." if search != "" else "Você ainda não tem cargas de nenhum rótulo.",
			Rect2(24, 100, 330, 40), _shelf, 8)
	for i in shown.size():
		var seal: Dictionary = shown[i]
		@warning_ignore("integer_division")
		var b := _button("", Rect2(16 + i % ALBUM_COLUMNS * 44, 86 + i / ALBUM_COLUMNS * 43, 42, 41), open_label.bind(seal.id), seal.id == label_id, _shelf)
		_icon(Seals.icon(seal.id), Rect2(5, 3, 32, 32), b).modulate = Color.WHITE if seal.id in owned else Color(0.12, 0.09, 0.18)
		var amount: int = _alchemy.count(_pid, seal.id)
		if is_fresh(seal.id):
			_dot(Vector2(4, 4), b)
		if amount > 0:
			_text(str(amount), Rect2(0, 29, 39, 10), b, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_button("Antes", Rect2(16, 312, 80, 36), turn_album.bind(-1), false, _shelf).disabled = album_page == 0
	_button("Mais", Rect2(284, 312, 80, 36), turn_album.bind(1), false, _shelf).disabled = album_page == pages - 1
	_text("%d de %d rótulos\nPágina %d de %d" % [owned.size(), DataRegistry.list_ids("seals").size(), album_page + 1, pages],
		Rect2(100, 316, 180, 26), _shelf, 8, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _draw_label(seal: Dictionary, known: bool) -> void:
	_icon(Seals.icon(seal.id, 256), Rect2(440, 46, 112, 112)).modulate = Color.WHITE if known else Color(0.12, 0.09, 0.18)
	_text(seal.name if known else "Rótulo que falta", Rect2(376, 160, 248, 18), _page, 16 if seal.name.length() < 21 else 8, GOLD)
	_text("%d   %s   %s" % [int(seal.number), Seals.rarity_text(seal), " e ".join(PackedStringArray(seal.sellers))],
		Rect2(376, 180, 248, 12), _page, 8, Seals.TINTS[seal.rarity])
	_text(effect_text(seal), Rect2(376, 198, 248, 66), _page, 8)
	var amount: int = _alchemy.count(_pid, seal.id)
	_text(message if message != "" else ("Pôr no atalho. Na bolsa: %d cargas" % amount if amount > 0 else "Nenhuma carga na bolsa."),
		Rect2(376, 288, 248, 22), _page, 8, GOLD)
	for i in _alchemy.SLOTS:
		_button(str(i + 1), Rect2(376 + i * 50, 312, 46, 36), equip.bind(i)).disabled = amount == 0


func open_label(id: String) -> void:
	label_id = id
	message = ""
	refresh()


func turn_album(step: int) -> void:
	album_page += step
	label_id = ""
	message = ""
	refresh()


func equip(index: int) -> void:
	GameSession.request("alchemy.equip", {"slot": index, "seal": label_id}, func(r: Dictionary) -> void:
		var text: String = "Selo no atalho %d." % (index + 1) if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok:
			_checkpoint()
			_load_slot(index)
		message = text
		refresh())


# --- Ingredientes


func _draw_ingredients() -> void:
	var i := 0
	for ingredient in DataRegistry.list_defs("ingredients"):
		var pos := Vector2(20 + i % 2 * 304, 52 + int(i / 2.0) * 52)
		_icon(load("res://assets/ingredients/%s.png" % ingredient.id), Rect2(pos, Vector2(32, 32)))
		_text(_amount_text(ingredient.name, ingredient.id), Rect2(pos + Vector2(40, 0), Vector2(256, 16)), _page, 16,
			_amount_tint(ingredient.id, Color("f4e7c9")))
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
	_text("Misturas caóticas: %d de %d.   Últimas cargas: %s" % [chaos.size(),
		DataRegistry.list_ids("combos").size() - combos.size(), ", ".join(last) if not last.is_empty() else "nenhum"],
		Rect2(16, 300, 608, 40), _page, 8)


## Leva uma receita conhecida para o selo em edição.
func use_recipe(combo_id: String) -> void:
	var elements: Array = DataRegistry.get_def("combos", combo_id).elements
	for ingredient in DataRegistry.list_defs("ingredients"):
		if ingredient.element == elements[0]:
			primary = ingredient.id
		elif ingredient.element == elements[1]:
			secondary = ingredient.id
	show_tab("selos")


func toggle_favorite(combo_id: String) -> void:
	GameSession.request("alchemy.favorite", {"combo": combo_id}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		refresh())


# --- Peixes e comidas


## Registro das espécies. As que faltam aparecem só como sombra.
func _draw_fish() -> void:
	var record: Dictionary = ModuleRegistry.get_module("fishing").record(_pid)
	var y := 50
	for f in DataRegistry.list_defs("fish"):
		var known: bool = record.has(f.id)
		_icon(_alchemy.item_icon(f.id), Rect2(24, y, 40, 40)).modulate = Color.WHITE if known else Color(0.12, 0.09, 0.18)
		_text(f.name if known else "???", Rect2(80, y, 260, 18), _page)
		_text("%s. %s" % [RARITIES[f.rarity], f.text if known else "Ainda não descoberto."], Rect2(80, y + 22, 340, 18), _page, 8)
		if known:
			_text("Pescados: %d\nNa bolsa: %d\nVale %d moedas" % [int(record[f.id]), _alchemy.count(_pid, f.id), int(f.price)],
				Rect2(440, y, 184, 44), _page, 8)
		y += 52
	_text("Espécies descobertas: %d de %d. Pesque no lago da vila." % [record.size(), DataRegistry.list_ids("fish").size()],
		Rect2(20, 324, 600, 16), _page, 8, GOLD)


func _draw_foods() -> void:
	var y := 50
	# Primeiro o que está na bolsa.
	var all := DataRegistry.list_defs("foods")
	var have := all.filter(func(f: Dictionary) -> bool: return _alchemy.count(_pid, f.id) > 0)
	all = have + all.filter(func(f: Dictionary) -> bool: return f not in have)
	var pages := ceili(all.size() / 5.0)
	food_page = clampi(food_page, 0, pages - 1)
	for f in all.slice(food_page * 5, food_page * 5 + 5):
		var amount: int = _alchemy.count(_pid, f.id)
		_icon(_alchemy.item_icon(f.id), Rect2(24, y, 40, 40)).modulate = Color.WHITE if amount > 0 else Color(0.35, 0.35, 0.4)
		_text(_amount_text(f.name, f.id), Rect2(80, y, 420, 18), _page, 16, _amount_tint(f.id, Color("f4e7c9")))
		_text(food_text(f), Rect2(80, y + 22, 420, 22), _page, 8)
		_button("Comer", Rect2(520, y + 2, 104, 36), eat.bind(f.id)).disabled = amount == 0
		y += 52
	_text(message if message != "" else "Cozinhe no fogareiro, ou compre no mercado.",
		Rect2(20, 324, 400, 16), _page, 8, GOLD)
	_button("Antes", Rect2(430, 314, 64, 34), turn_foods.bind(-1)).disabled = food_page == 0
	_text("%d/%d" % [food_page + 1, pages], Rect2(504, 324, 40, 14), _page, 8)
	_button("Mais", Rect2(548, 314, 64, 34), turn_foods.bind(1)).disabled = food_page == pages - 1


func turn_foods(step: int) -> void:
	food_page += step
	refresh()


## Só os materiais que o jogador tem.
func _draw_materials() -> void:
	var i := 0
	var mine := DataRegistry.list_defs("materials").filter(func(m: Dictionary) -> bool: return _alchemy.count(_pid, m.id) > 0)
	var pages := maxi(1, ceili(mine.size() / float(MATERIALS_PER_PAGE)))
	material_page = clampi(material_page, 0, pages - 1)
	for m: Dictionary in mine.slice(material_page * MATERIALS_PER_PAGE, (material_page + 1) * MATERIALS_PER_PAGE):
		var pos := Vector2(20 + i % 2 * 304, 50 + int(i / 2.0) * 34)
		_icon(_alchemy.item_icon(m.id), Rect2(pos, Vector2(24, 24)))
		_text(_amount_text(m.name, m.id), Rect2(pos + Vector2(32, 0), Vector2(266, 12)), _page, 8, _amount_tint(m.id, GOLD))
		_text(m.text, Rect2(pos + Vector2(32, 13), Vector2(266, 12)), _page, 8)
		i += 1
	_text("Materiais viram armas na ferraria da vila." if i > 0 else "Nenhum material ainda. Criaturas deixam minério, e a ferraria vende.",
		Rect2(20, 324, 400, 24), _page, 8, GOLD)
	if pages > 1:
		_button("Antes", Rect2(430, 314, 64, 34), turn_materials.bind(-1)).disabled = material_page == 0
		_text("%d/%d" % [material_page + 1, pages], Rect2(504, 324, 40, 14), _page, 8)
		_button("Mais", Rect2(548, 314, 64, 34), turn_materials.bind(1)).disabled = material_page == pages - 1


func turn_materials(step: int) -> void:
	material_page += step
	refresh()


static func food_text(food: Dictionary) -> String:
	var parts := PackedStringArray()
	if int(food.heal_pct) > 0:
		parts.append("Cura %d%%" % int(food.heal_pct))
	for key: String in food.mods:
		parts.append(MOD_TEXT[key] % float(food.mods[key]))
	return "%s por %d s" % ["  ".join(parts), int(food.duration_s)]


func eat(id: String) -> void:
	GameSession.request("alchemy.eat", {"food": id}, func(r: Dictionary) -> void:
		message = "Que delícia!" if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok:
			_checkpoint()
		refresh())
