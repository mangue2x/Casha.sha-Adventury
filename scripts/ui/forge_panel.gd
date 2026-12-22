class_name ForgePanel
extends PagePanel
## Módulo 09 — balcão da ferraria. À esquerda, a vitrine da aba; à direita, o
## que está escolhido e o botão que pede ao host. Cada aba é uma função que
## devolve as peças: {id, icon, title, tint, text, dim, button, ready, intent,
## payload, done}. Nenhuma regra fica aqui.

const COLUMNS := 6
const ROWS := 5
const SOURCES := {"nivel": "nível %d de ferreiro", "pergaminho": "pergaminho de expedição", "missao": "missão do Ferreiro"}
const ERRORS := {
	"not_enough_coins": "Moedas insuficientes.", "not_enough_items": "Faltam materiais.",
	"level_too_low": "Você ainda não tem nível para essa arma.", "smith_level_too_low": "Seu ofício ainda não chega lá.",
	"no_room": "Não cabem mais armas.", "full": "Sua bolsa não cabe mais disso.",
	"too_far": "Chegue mais perto do balcão.", "unknown_recipe": "Você não conhece essa receita.",
}

var tabs := {"Comprar": _buy_pieces, "Fabricar": _craft_pieces, "Receitas": _recipe_pieces}
var tab := "Comprar"
var page := 0
var selected := ""
var asking := false  # o primeiro toque pergunta; o segundo confirma

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


func show_tab(id: String) -> void:
	tab = id
	page = 0
	selected = ""
	asking = false
	message = ""
	refresh()


func select(id: String) -> void:
	selected = id
	asking = false
	message = ""
	refresh()


func turn(step: int) -> void:
	page += step
	selected = ""
	asking = false
	refresh()


func refresh() -> void:
	super()
	var width := int(508.0 / tabs.size()) - 2
	var x := 16
	for id: String in tabs:
		_button(id, Rect2(x, 8, mini(width, 130), 30), show_tab.bind(id), id == tab)
		x += mini(width, 130) + 2
	_button("Fechar", Rect2(530, 8, 94, 30), close)
	_draw_shelf(tabs[tab].call())
	_draw_footer()


func _draw_shelf(pieces: Array) -> void:
	var per_page := COLUMNS * ROWS
	var pages := maxi(1, ceili(pieces.size() / float(per_page)))
	page = clampi(page, 0, pages - 1)
	var shown := pieces.slice(page * per_page, (page + 1) * per_page)
	if shown.is_empty():
		_text("Nada por aqui ainda.", Rect2(24, 60, 260, 40), _page)
		return
	var piece: Dictionary = shown[0]
	for p: Dictionary in shown:
		if p.id == selected:
			piece = p
	selected = piece.id
	for i in shown.size():
		var p: Dictionary = shown[i]
		var b := _button("", Rect2(16 + i % COLUMNS * 45, 46 + int(i / float(COLUMNS)) * 44, 43, 42), select.bind(p.id), p.id == selected)
		_icon(p.icon, Rect2(5, 5, 32, 32), b).modulate = Color(0.4, 0.4, 0.45) if p.get("dim", false) else Color.WHITE
	if pages > 1:
		_button("Antes", Rect2(16, 268, 64, 30), turn.bind(-1)).disabled = page == 0
		_text("%d/%d" % [page + 1, pages], Rect2(92, 278, 40, 14), _page, 8)
		_button("Mais", Rect2(128, 268, 64, 30), turn.bind(1)).disabled = page == pages - 1
	_draw_piece(piece)


func _draw_piece(piece: Dictionary) -> void:
	_icon(piece.icon, Rect2(300, 48, 48, 48))
	_text(piece.title, Rect2(358, 48, 266, 40), _page, 16, piece.get("tint", GOLD))
	_text(piece.text, Rect2(300, 104, 324, 180), _page, 8)
	if piece.has("button"):
		var label: String = "Confirmar" if asking else piece.button
		_button(label, Rect2(300, 304, 324, 40), press.bind(piece), asking).disabled = not piece.ready


func _draw_footer() -> void:
	var face := AtlasTexture.new()
	face.atlas = CharacterComposer.npc_sheet("ferreiro")
	face.region = Rect2(0, 0, 16, 16)
	_icon(face, Rect2(16, 304, 40, 40))
	var smith: Dictionary = _forge.smith(_pid)
	var goal: int = _forge.smith_goal(int(smith.level))
	_text(message if message != "" else "Toque numa peça para ver de perto.", Rect2(64, 304, 228, 20), _page, 8, GOLD)
	_text("Moedas: %d   Ferreiro nível %d%s" % [ModuleRegistry.get_module("shops").coins(_pid), int(smith.level),
		" (%d/%d)" % [int(smith.xp), goal] if goal > 0 else ""], Rect2(64, 330, 228, 14), _page, 8)


func press(piece: Dictionary) -> void:
	if not asking:
		asking = true
		refresh()
		return
	asking = false
	GameSession.request(piece.intent, piece.payload, func(r: Dictionary) -> void:
		message = piece.done.call(r.changes) if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if is_inside_tree():
			refresh())


# --- Abas


func _buy_pieces() -> Array:
	var level := int(ModuleRegistry.get_module("character").sheet(_pid).progression.level)
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	var out: Array = []
	for m in DataRegistry.list_defs("materials"):
		if int(m.buy) > 0:
			out.append({"id": m.id, "icon": _alchemy.item_icon(m.id), "title": m.name, "dim": coins < int(m.buy),
				"text": "%s\n\nVocê tem %d.\n\nPreço: %d moedas%s" % [m.text, _alchemy.count(_pid, m.id), int(m.buy), _short(coins, int(m.buy))],
				"button": "Comprar por %d" % int(m.buy), "ready": coins >= int(m.buy), "intent": "forge.buy", "payload": {"id": m.id},
				"done": func(_r: Dictionary) -> String: return "%s na bolsa." % m.name})
	for w in DataRegistry.list_defs("weapons"):
		if int(w.price) < 1:
			continue
		var locked := int(w.min_level) > level
		out.append({"id": w.id, "icon": weapon_icon(w), "title": w.name, "dim": locked or coins < int(w.price),
			"text": "%s\n\nPreço: %d moedas%s%s" % [weapon_text(w, _in_hand()), int(w.price), _short(coins, int(w.price)),
				"\nSó a partir do nível %d." % int(w.min_level) if locked else ""],
			"button": "Comprar por %d" % int(w.price), "ready": not locked and coins >= int(w.price),
			"intent": "forge.buy", "payload": {"id": w.id},
			"done": func(_r: Dictionary) -> String: return "%s é sua! Equipe na Forja do salão." % w.name})
	return out


func _craft_pieces() -> Array:
	var level: int = _forge.smith_level(_pid)
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	var out: Array = []
	for m in DataRegistry.list_defs("materials"):
		if not m.has("refine") or not m.available:
			continue
		var cost := {m.refine.from: m.refine.amount}
		var ready: bool = level >= int(m.refine.smith_level) and coins >= int(m.refine.coins) and _alchemy.can_pay(_pid, cost)
		out.append({"id": m.id, "icon": _alchemy.item_icon(m.id), "title": m.name, "dim": not ready, "ready": ready,
			"text": "Refinar. %s\n\nVocê tem %d.\n\n%s%s" % [m.text, _alchemy.count(_pid, m.id), _cost_text(cost, int(m.refine.coins), coins),
				"\nPede nível %d de ferreiro." % int(m.refine.smith_level) if level < int(m.refine.smith_level) else ""],
			"button": "Refinar", "intent": "forge.refine", "payload": {"item": m.id},
			"done": func(_r: Dictionary) -> String: return "%s pronto." % m.name})
	for r in DataRegistry.list_defs("recipes"):
		if not _forge.knows(_pid, r):
			continue
		var w := DataRegistry.get_def("weapons", r.weapon)
		var ready: bool = level >= int(r.smith_level) and coins >= int(r.coins) and _alchemy.can_pay(_pid, r.materials)
		out.append({"id": r.id, "icon": weapon_icon(w), "title": w.name, "dim": not ready, "ready": ready,
			"text": "%s\n\n%s\nOfício: +%d de experiência%s" % [weapon_text(w, _in_hand()), _cost_text(r.materials, int(r.coins), coins), int(r.xp),
				"\nPede nível %d de ferreiro." % int(r.smith_level) if level < int(r.smith_level) else ""],
			"button": "Fabricar", "intent": "forge.craft", "payload": {"recipe": r.id},
			"done": func(c: Dictionary) -> String:
				return "%s pronta!%s" % [w.name, " Você subiu para o nível %d de ferreiro!" % _forge.smith_level(_pid) if int(c.levels) > 0 else ""]})
	return out


## Todas as receitas; as que faltam dizem de onde vêm.
func _recipe_pieces() -> Array:
	var out: Array = []
	for r in DataRegistry.list_defs("recipes"):
		var w := DataRegistry.get_def("weapons", r.weapon)
		var known: bool = _forge.knows(_pid, r)
		var parts := PackedStringArray()
		for item: String in r.materials:
			parts.append("%d %s" % [int(r.materials[item]), _alchemy.item_def(item).name])
		var source: String = SOURCES[r.source]
		out.append({"id": r.id, "icon": weapon_icon(w), "title": w.name, "dim": not known,
			"tint": GOLD if known else Color("aebed5"),
			"text": "%s\n\n%s\n\nGasta %s e %d moedas.\nNível de ferreiro: %d." % [w.description,
				"Receita conhecida." if known else "Falta aprender: %s." % (source % int(r.smith_level) if "%d" in source else source),
				", ".join(parts), int(r.coins), int(r.smith_level)]})
	return out


# --- Textos


func _in_hand() -> Dictionary:
	return ModuleRegistry.get_module("combat").weapon(_pid)


static func weapon_icon(w: Dictionary) -> Texture2D:
	return load("res://assets/weapons/mao/%s.png" % w.sprite)


## Atributos da arma, com a diferença para `other`, se houver.
static func weapon_text(w: Dictionary, other := {}) -> String:
	var category: String = DataRegistry.get_def("balance", "maestria").names[w.category]
	var element := ""
	if w.element == "afinidade":
		element = "   Elemento da sua afinidade"
	elif w.element != "":
		element = "   Elemento %s" % DataRegistry.get_def("elements", w.element).name
	var lines := PackedStringArray([w.description, "%s%s" % [category, element]])
	var damage := float(w.damage) * int(w.pellets)
	var versus := " (na mão: %s)"
	lines.append("Dano %s%s" % [CharacterRules.hearts_text(roundi(damage)),
		"" if other.is_empty() else versus % CharacterRules.hearts_text(roundi(float(other.damage) * int(other.pellets)))])
	lines.append("Alcance %d%s" % [int(w.range), "" if other.is_empty() else versus % int(other.range)])
	lines.append("Um golpe a cada %.2f s%s" % [float(w.interval), "" if other.is_empty() else versus % ("%.2f s" % float(other.interval))])
	if int(w.cost) > 0:
		lines.append("Gasta %d de Alcoolismo" % int(w.cost))
	return "\n".join(lines)


func _cost_text(materials: Dictionary, price: int, coins: int) -> String:
	var parts := PackedStringArray()
	for item: String in materials:
		parts.append("%s %d/%d" % [_alchemy.item_def(item).name, _alchemy.count(_pid, item), int(materials[item])])
	return "Gasta %s\nCusto: %d moedas%s" % [", ".join(parts), price, _short(coins, price)]


static func _short(coins: int, price: int) -> String:
	return "" if coins >= price else " (faltam %d)" % (price - coins)
