class_name ForgePanel
extends PagePanel
## Módulo 09 — balcão da ferraria. À esquerda, a vitrine da aba; à direita, o
## que está escolhido e o botão que pede ao host. Cada aba é uma função que
## devolve as peças: {id, icon, title, tint, text, dim, button, ready, intent,
## payload, done}. Nenhuma regra fica aqui.

const COLUMNS := 6
const ROWS := 5
const SOURCES := {"nivel": "nível %d de ferreiro", "pergaminho": "pergaminho de expedição", "missao": "missão na vila", "regiao": "missão de uma região que ainda não abriu"}
const ERRORS := {
	"not_enough_coins": "Moedas insuficientes.", "not_enough_items": "Faltam materiais.",
	"level_too_low": "Você ainda não tem nível para essa arma.", "smith_level_too_low": "Seu ofício ainda não chega lá.",
	"no_room": "Não cabem mais armas no baú.", "full": "Sua bolsa não cabe mais disso.",
	"too_far": "Chegue mais perto do balcão.", "unknown_recipe": "Você não conhece essa receita.",
	"already_forging": "Termine primeiro a forja que já começou.", "already_fused": "Essa arma já foi fundida.",
	"bad_name": "O nome precisa de 3 a 24 letras.", "bad_element": "Escolha uma essência.",
	"no_slots": "Essas habilidades não cabem juntas.", "two_actives": "Só cabe uma habilidade ativa por arma.",
	"equipped": "Tire a arma da mão primeiro.", "in_forge": "Essa arma está na forja.",
	"worthless": "Isso não rende nada.", "not_worn": "Essa arma já está inteira.", "not_owned": "Essa arma não está com você.",
	"armor_full": "Não cabem mais armaduras com você.",
	"permanent": "Essa arma é sua para sempre.", "max_boost": "Essa arma já está no reforço máximo.", "old_offer": "Esse reforço já foi feito.", "no_change": "Nada mudou.", "bad_look": "Essa peça não combina com a arma.",
}

var tabs := {"Comprar": _buy_pieces, "Vender": _sell_pieces, "Fabricar": _craft_pieces, "Fundir": _fuse_pieces,
	"Reforçar": _boost_pieces, "Reparar": _repair_pieces, "Desmontar": _scrap_pieces, "Receitas": _recipe_pieces}
var tab := "Comprar"
var place := "ferraria"
var keeper := "ferreiro"  # rosto no rodapé
var page := 0
var selected := ""
var asking := false  # o primeiro toque pergunta; o segundo confirma
var _asked := ""     # qual botão da peça está perguntando
## Fusão em montagem: {weapon, element, skills, name, page, shown}. Vazio na vitrine.
var plan := {}
## Visual em montagem: {weapon, name, look}. Vazio fora da personalização.
var style := {}

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


## Banca que só vende armas, numa vila sem ferraria.
static func market(id: String, npc: String) -> ForgePanel:
	var p := ForgePanel.new()
	p.place = id
	p.keeper = npc
	p.tabs = {"Comprar": p._buy_pieces}
	return p


func show_tab(id: String) -> void:
	tab = id
	plan = {}
	style = {}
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
	# Cada aba ocupa conforme o tamanho do nome.
	var letters := 0
	for id: String in tabs:
		letters += id.length() + 4
	var x := 16
	for id: String in tabs:
		var width := mini(160, int(508.0 * (id.length() + 4) / letters) - 2)
		var b := _button(id, Rect2(x, 8, 10, 30), show_tab.bind(id), id == tab)
		for state in ["normal", "hover", "pressed"]:  # margem fina: oito nomes cabem sem encostar na borda
			var look: StyleBox = b.get_theme_stylebox(state).duplicate()
			look.content_margin_left = 3
			look.content_margin_right = 3
			b.add_theme_stylebox_override(state, look)
		b.size = Vector2(width, 30)
		if b.get_child_count() > 0:
			b.get_child(0).size = b.size
		x += width + 2
	_button("Fechar", Rect2(530, 8, 94, 30), close)
	if not style.is_empty():
		_draw_style()
	elif plan.is_empty():
		_draw_shelf(tabs[tab].call())
	else:
		_draw_plan()
	_draw_footer()


func _draw_shelf(pieces: Array) -> void:
	var per_page := COLUMNS * ROWS
	var pages := maxi(1, ceili(pieces.size() / float(per_page)))
	page = clampi(page, 0, pages - 1)
	var shown := pieces.slice(page * per_page, (page + 1) * per_page)
	var top := 46
	if tab == "Fundir":  # poucas peças: sobra altura para o nome
		_text("Fusão Alcoólica", Rect2(16, top, 276, 20), _page, 16, GOLD)
		top += 26
	if shown.is_empty():
		_text("Nada por aqui ainda.", Rect2(24, top + 14, 260, 40), _page)
		return
	var piece: Dictionary = shown[0]
	for p: Dictionary in shown:
		if p.id == selected:
			piece = p
	selected = piece.id
	for i in shown.size():
		var p: Dictionary = shown[i]
		var b := _button("", Rect2(16 + i % COLUMNS * 45, top + int(i / float(COLUMNS)) * 44, 43, 42), select.bind(p.id), p.id == selected)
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
	if not piece.has("button"):
		return
	# Uma peça pode ter um segundo botão, como "Vender tudo".
	var actions: Array = [piece] + ([piece.merged(piece.second, true)] if piece.has("second") else [])
	var width := 324.0 / actions.size()
	for i in actions.size():
		var sure: bool = asking and _asked == actions[i].button
		_button("Confirmar" if sure else actions[i].button, Rect2(300 + i * width, 304, width - i * 2, 40),
			press.bind(actions[i]), sure).disabled = not actions[i].ready


func _draw_footer() -> void:
	var face := AtlasTexture.new()
	face.atlas = CharacterComposer.npc_sheet(keeper)
	face.region = Rect2(0, 0, 16, 16)
	_icon(face, Rect2(16, 304, 40, 40))
	var smith: Dictionary = _forge.smith(_pid)
	var goal: int = _forge.smith_goal(int(smith.level))
	_text(message if message != "" else "Toque numa peça para ver de perto." if plan.is_empty() and style.is_empty()
		else "Dê um nome e escolha como a arma vai ficar.", Rect2(64, 304, 228, 20), _page, 8, GOLD)
	_purse(Vector2(64, 327), false)
	_text("Ferreiro nível %d%s" % [int(smith.level), " (%d/%d)" % [int(smith.xp), goal] if goal > 0 else ""], Rect2(156, 332, 142, 14), _page, 8)


func press(piece: Dictionary) -> void:
	if piece.has("open"):
		piece.open.call()
		return
	if not asking or _asked != piece.button:
		asking = true
		_asked = piece.button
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
		if int(m.buy) > 0 and place == "ferraria":
			out.append({"id": m.id, "icon": _alchemy.item_icon(m.id), "title": m.name, "dim": coins < int(m.buy),
				"text": "%s\n\nVocê tem %d.\n\nPreço: %d moedas%s" % [m.text, _alchemy.count(_pid, m.id), int(m.buy), _short(coins, int(m.buy))],
				"button": "Comprar por %d" % int(m.buy), "ready": coins >= int(m.buy), "intent": "forge.buy", "payload": {"id": m.id},
				"done": func(_r: Dictionary) -> String: return "%s na bolsa." % m.name})
	if place == "ferraria":
		out.append_array(_armor_pieces(coins))
	var shelf := DataRegistry.list_defs("weapons")
	shelf.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a.min_level), int(a.price)] < [int(b.min_level), int(b.price)])
	for w in shelf:
		if int(w.price) < 1 or WeaponStock.shop(w.id) != place:
			continue
		var locked := int(w.min_level) > level
		out.append({"id": w.id, "icon": weapon_icon(w), "title": w.name, "dim": locked or coins < int(w.price),
			"text": "%s\n\nPreço: %d moedas%s%s" % [weapon_text(w, _in_hand()), int(w.price), _short(coins, int(w.price)),
				"\nSó a partir do nível %d." % int(w.min_level) if locked else ""],
			"button": "Comprar por %d" % int(w.price), "ready": not locked and coins >= int(w.price),
			"intent": "forge.buy", "payload": {"id": w.id},
			"done": func(r: Dictionary) -> String: return "%s é sua!%s" % [w.name, stored_text(r)]})
	return out


func _armor_pieces(coins: int) -> Array:
	var out: Array = []
	for kit in DataRegistry.list_defs("armors"):
		if int(kit.price) < 1:
			continue
		for slot: String in Armor.SLOTS:
			var d := Armor.def("%s_%s" % [kit.id, slot])
			var had := Armor.owned(ModuleRegistry.get_module("character").sheet(_pid)).filter(
				func(p: Dictionary) -> bool: return p.def_id == d.id).size()
			out.append({"id": d.id, "icon": Armor.icon(d.id), "title": d.name, "dim": coins < d.price, "ready": coins >= d.price,
				"text": "%s%s\n\nPreço: %d moedas%s" % [ArmorPanel.bonus_text(Armor.piece_bonus({"def_id": d.id})),
					"\n\nVocê já tem esta peça (%d)." % had if had > 0 else "", d.price, _short(coins, d.price)],
				"button": "Comprar por %d" % d.price, "intent": "armor.buy", "payload": {"id": d.id},
				"done": func(_r: Dictionary) -> String: return "Pronto! Vista na Ficha, em Armaduras.",
				"second": {"button": "Provar", "ready": true, "open": func() -> void: add_child(ArmorPanel.trying(kit.id))}})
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
				return "%s pronta!%s%s" % [w.name, stored_text(c), " Você subiu para o nível %d de ferreiro!" % _forge.smith_level(_pid) if int(c.levels) > 0 else ""]})
	return out


## Armas que ainda podem ser fundidas ou a forja que ficou pela metade.
func _fuse_pieces() -> Array:
	var job: Dictionary = _forge.fusion.pending(_pid)
	if not job.is_empty():
		var base: Dictionary = _forge.stats(_forge.find(_pid, job.weapon))
		return [{"id": "forja", "icon": weapon_icon(base), "title": job.name, "ready": true, "button": "Continuar a forja",
			"text": "Esta forja já foi paga e espera por você. Nada se perde se você sair antes do fim.", "open": play}]
	var out: Array = []
	for w: Dictionary in _forge.weapons(_pid):
		var look: Dictionary = _forge.stats(w)
		if w.get("fused", false):
			out.append({"id": w.instance_id, "icon": weapon_icon(look), "title": w.name, "ready": true, "button": "Personalizar",
				"text": fused_text(w), "open": start_style.bind(w.instance_id)})
			continue
		if _forge.fusion.base_error(w) != "":
			continue
		out.append({"id": w.instance_id, "icon": weapon_icon(look), "title": look.name, "ready": true, "button": "Usar como base",
			"text": weapon_text(look) + "\n\nA arma base é consumida e vira a arma nova. Cada arma só pode ser fundida uma vez.",
			"open": start_plan.bind(w.instance_id)})
	return out


## Materiais e armas que a ferraria compra do jogador.
func _sell_pieces() -> Array:
	var out: Array = []
	for m in DataRegistry.list_defs("materials"):
		var amount: int = _alchemy.count(_pid, m.id)
		if amount < 1:
			continue
		var piece := {"id": m.id, "icon": _alchemy.item_icon(m.id), "title": "%s x%d" % [m.name, amount], "ready": true,
			"text": "%s\n\nA ferraria paga %d moedas por unidade." % [m.text, int(m.price)],
			"button": "Vender 1 por %d" % int(m.price), "intent": "shops.sell", "payload": {"item": m.id, "amount": 1},
			"done": func(c: Dictionary) -> String: return "Vendido por %d moedas." % int(c.coins)}
		if amount > 1:
			piece["second"] = {"button": "Tudo por %d" % (int(m.price) * amount), "payload": {"item": m.id, "amount": amount}}
		out.append(piece)
	for w: Dictionary in _forge.weapons(_pid) + _forge.trade.chest(_pid):
		var price := SmithTrade.sell_price(w)
		out.append(_own_piece(w, _release_text(w, "A ferraria paga %d moedas. A venda não tem volta." % price if price > 0
			else "A ferraria não paga por armas que vieram de graça."), {"button": "Vender por %d" % price, "ready": price > 0 and _free(w),
			"intent": "forge.sell", "done": func(c: Dictionary) -> String: return "Vendida por %d moedas." % int(c.coins)}))
	return out


## Armas fundidas, as mais gastas primeiro.
func _repair_pieces() -> Array:
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	var worn: Array = _forge.weapons(_pid).filter(func(w: Dictionary) -> bool: return w.get("fused", false))
	worn.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.durability) / float(a.max_durability) < float(b.durability) / float(b.max_durability))
	return worn.map(func(w: Dictionary) -> Dictionary:
		var price := SmithTrade.repair_cost(w)
		return _own_piece(w, "Está inteira." if price == 0 else "Conserto: %d moedas%s" % [price, _short(coins, price)],
			{"button": "Consertar por %d" % price if price > 0 else "Inteira", "ready": price > 0 and coins >= price, "intent": "forge.repair",
			"done": func(_c: Dictionary) -> String: return "%s está inteira de novo." % w.name}))


## Armas com a pessoa que ainda ganham dano por moedas e metal.
func _boost_pieces() -> Array:
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	var list: Array = _forge.weapons(_pid).filter(func(w: Dictionary) -> bool: return SmithTrade.can_boost(w))
	return list.map(func(w: Dictionary) -> Dictionary:
		var plus := SmithTrade.plus_of(w)
		var step := SmithTrade.next_boost(w)
		if step.is_empty():
			return _own_piece(w, "Reforço máximo: +%d%% de dano." % SmithTrade.boost_pct(plus), {"button": "No máximo", "ready": false,
				"intent": "forge.boost", "done": func(_c: Dictionary) -> String: return ""})
		return _own_piece(w, "Reforço %d de %d: o dano passa de +%d%% para +%d%%.\n%s\nFundir a arma mantém o reforço. Vender não devolve." % [plus + 1,
			SmithTrade.boosts().size(), SmithTrade.boost_pct(plus), SmithTrade.boost_pct(plus + 1), _cost_text(step.materials, int(step.coins), coins)],
			{"button": "Reforçar por %d" % int(step.coins), "ready": coins >= int(step.coins) and _alchemy.can_pay(_pid, step.materials),
			"intent": "forge.boost", "payload": {"weapon": w.instance_id, "plus": plus},
			"done": func(c: Dictionary) -> String: return "%s ficou mais forte!" % _forge.stats(c.weapon).name}))


func _scrap_pieces() -> Array:
	return (_forge.weapons(_pid) + _forge.trade.chest(_pid)).map(func(w: Dictionary) -> Dictionary:
		var back := SmithTrade.scrap(w)
		var text := "Armas que vieram de graça não rendem material."
		if not back.materials.is_empty():
			text = "Devolve %s.\nOfício: +%d de experiência.\nA arma se perde." % [_list_text(back.materials), int(back.xp)]
		return _own_piece(w, _release_text(w, text), {"button": "Desmontar", "ready": not back.materials.is_empty() and _free(w),
			"intent": "forge.dismantle", "done": func(c: Dictionary) -> String: return "Você recebeu %s." % _list_text(c.materials)}))


## Uma arma do jogador na vitrine, com o que a aba acrescenta.
func _own_piece(w: Dictionary, note: String, extra: Dictionary) -> Dictionary:
	var look: Dictionary = _forge.stats(w)
	return {"id": w.instance_id, "icon": weapon_icon(look), "title": look.name, "dim": not extra.ready,
		"tint": Color(DataRegistry.get_def("forge_rarities", w.rarity).color) if w.get("fused", false) else GOLD,
		"text": "%s%s\n\n%s" % ["Está no baú. " if w in _forge.trade.chest(_pid) else "", note, fused_text(w) if w.get("fused", false) else weapon_text(look)],
		"payload": {"weapon": w.instance_id}}.merged(extra, true)


func _free(w: Dictionary) -> bool:
	return _forge.trade.release_error(_pid, w) == ""


func _release_text(w: Dictionary, text: String) -> String:
	return text if _free(w) else ERRORS[_forge.trade.release_error(_pid, w)]


func _list_text(materials: Dictionary) -> String:
	var parts := PackedStringArray()
	for item: String in materials:
		parts.append("%d %s" % [int(materials[item]), _alchemy.item_def(item).name])
	return " e ".join(parts)


## O que aconteceu com a arma que deu lugar à nova, se alguma foi para o baú.
static func stored_text(changes: Dictionary) -> String:
	return "" if changes.get("stored", "") == "" else " %s foi para o baú." % changes.stored


## Baú das armas, no salão e no armazém da vila.
static func chest_panel() -> CounterPanel:
	var forge := ModuleRegistry.get_module("forge")
	var pid := GameSession.local_player_id
	var holder: Array[CounterPanel] = []  # a função guarda uma cópia; a lista é a mesma
	var rows := func(keep: bool) -> Array:
		var list: Array = forge.weapons(pid) if keep else forge.trade.chest(pid)
		return list.map(func(w: Dictionary) -> Dictionary:
			var look: Dictionary = forge.stats(w)
			var err: String = forge.trade.release_error(pid, w) if keep else ""
			var state := SmithTrade.condition(w)
			return {"icon": weapon_icon(look), "title": look.name, "button": "Guardar" if keep else "Retirar", "enabled": err == "",
				"text": ERRORS[err] if err != "" else "Dano %s%s" % [damage_text(float(look.damage) * int(look.pellets)), "" if state == "" else "   " + state],
				"action": func() -> void: holder[0].order("forge.store", {"weapon": w.instance_id, "keep": keep},
					func(c: Dictionary) -> String: return "Guardada no baú." if keep else "Está com você." + stored_text(c), ERRORS)})
	holder.append(CounterPanel.create("Você anda com duas armas. As outras ficam no baú.", {"Guardar": rows.bind(true), "Retirar": rows.bind(false)}))
	return holder[0]


## Receitas das armas já liberadas; as que faltam dizem de onde vêm.
func _recipe_pieces() -> Array:
	var out: Array = []
	for r in DataRegistry.list_defs("recipes"):
		var w := DataRegistry.get_def("weapons", r.weapon)
		var known: bool = _forge.knows(_pid, r)
		var from := WeaponStock.origin(r.weapon)
		if from.is_empty() and not known:
			continue  # reservada para outra região
		var parts := PackedStringArray()
		for item: String in r.materials:
			parts.append("%d %s" % [int(r.materials[item]), _alchemy.item_def(item).name])
		var source: String = SOURCES.pergaminho if not from.is_empty() and r in _forge.scrolls(from.stop) else SOURCES[r.source]
		if not from.is_empty() and from.stop != "vila_inicial":
			source += ", em " + str(DataRegistry.get_def("routes", from.stop).name)
		out.append({"id": r.id, "icon": weapon_icon(w), "title": w.name, "dim": not known,
			"tint": GOLD if known else Color("aebed5"),
			"text": "%s\n\n%s\n\nGasta %s e %d moedas.\nNível de ferreiro: %d." % ["%s\n%s" % [w.description, drink_text(w)] if w.has("drink") else w.description,
				"Receita conhecida." if known else "Falta aprender: %s." % (source % int(r.smith_level) if "%d" in source else source),
				", ".join(parts), int(r.coins), int(r.smith_level)]})
	return out


# --- Fusão


func start_plan(weapon_id: String) -> void:
	var look: Dictionary = _forge.stats(_forge.find(_pid, weapon_id))
	plan = {"weapon": weapon_id, "element": "fogo" if int(_rarity().slots) > 0 else "", "skills": [], "page": 0, "shown": "",
		"name": str(look.name).trim_suffix(SmithTrade.mark(_forge.find(_pid, weapon_id))).left(Fusion.NAME_MAX)}
	message = ""
	refresh()


func _rarity() -> Dictionary:
	return _forge.best_rarity(_forge.master_for(_pid))


func pick_element(id: String) -> void:
	plan.element = id
	asking = false
	refresh()


## Tocar põe ou tira a habilidade. O que não cabe só mostra o motivo.
func pick_skill(id: String) -> void:
	asking = false
	plan.shown = id
	message = ""
	if id in plan.skills:
		plan.skills.erase(id)
	else:
		var wanted: Array = plan.skills + [id]
		var err := Fusion.skills_error(_rarity(), wanted)
		if err == "":
			plan.skills = wanted
			var needs: Array = Fusion.skill(id).elements
			if not needs.is_empty() and plan.element not in Fusion.elements_of("", wanted):
				plan.element = needs[0]
		else:
			message = ERRORS.get(err, "Não cabe.")
	refresh()


func turn_skills(step: int) -> void:
	plan.page += step
	refresh()


func _draw_plan() -> void:
	var rarity := _rarity()
	var base: Dictionary = DataRegistry.get_def("weapons", _forge.find(_pid, plan.weapon).def_id)
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	_icon(weapon_icon(base), Rect2(16, 46, 48, 48))
	_name_field(plan, Rect2(72, 46, 216, 28))
	_text("Raridade: %s" % rarity.name, Rect2(72, 80, 216, 12), _page, 8, Color(rarity.color))
	var ranks: Array = DataRegistry.get_def("balance", "ferraria").ranks
	var worst := Fusion.forged(base, rarity, float(ranks[0].quality))
	var usual := Fusion.forged(base, rarity, 0.0)
	var top := Fusion.forged(base, rarity, float(ranks[-1].quality_max))
	var materials: Dictionary = _forge.fusion.cost(_pid, rarity, plan.element, plan.skills)
	var kinds := Fusion.elements_of(plan.element, plan.skills)
	_text("Dano %s, vira %s\n  conforme a forja: de %s a %s\nDurabilidade %d\n  conforme a forja: de %d a %d\nElemento: %s\n\n%s" % [
		damage_text(base.damage), damage_text(usual.damage), damage_text(worst.damage), damage_text(top.damage),
		usual.durability, worst.durability, top.durability,
		"nenhum" if kinds.is_empty() else " e ".join(PackedStringArray(kinds.map(func(e: String) -> String: return DataRegistry.get_def("elements", e).name))),
		_cost_text(materials, int(rarity.coins), coins)], Rect2(16, 102, 276, 196), _page, 8)
	if int(rarity.slots) > 0:
		_draw_choices(rarity)
	else:
		_text("A fusão comum reforça a arma, mas não tem elemento nem habilidade.\n\nSuba no ofício e faça as missões do Ferreiro para liberar as raridades com magia.",
			Rect2(304, 60, 320, 80), _page, 8)
	var ready: bool = _alchemy.can_pay(_pid, materials) and coins >= int(rarity.coins)
	_button("Trocar base", Rect2(304, 304, 100, 40), show_tab.bind("Fundir"))
	_button("Confirmar" if asking else "Fundir", Rect2(410, 304, 214, 40), fuse, asking).disabled = not ready


func _draw_choices(rarity: Dictionary) -> void:
	_text("Essência principal", Rect2(304, 44, 320, 12), _page, 8, GOLD)
	var i := 0
	for essence in DataRegistry.list_defs("ingredients"):
		var b := _button("", Rect2(304 + i * 32, 56, 31, 32), pick_element.bind(essence.element), essence.element == plan.element)
		_icon(_alchemy.item_icon(essence.id), Rect2(7, 7, 16, 16), b)
		i += 1
	var used := 0
	for id: String in plan.skills:
		used += int(Fusion.skill(id).slots)
	var known := DataRegistry.list_defs("weapon_skills").filter(func(s: Dictionary) -> bool:
		return Fusion.order_of(s.rarity) <= int(rarity.order))
	var pages := ceili(known.size() / 10.0)
	plan.page = clampi(plan.page, 0, pages - 1)
	_text("Habilidades: %d de %d espaços" % [used, int(rarity.slots)], Rect2(304, 96, 200, 12), _page, 8, GOLD)
	if pages > 1:
		_button("Mais %d/%d" % [plan.page + 1, pages], Rect2(544, 88, 80, 22), func() -> void: turn_skills(1 if plan.page < pages - 1 else -plan.page))
	i = 0
	for s: Dictionary in known.slice(plan.page * 10, plan.page * 10 + 10):
		_button(s.name, Rect2(304 + i % 2 * 161, 114 + int(i / 2.0) * 28, 159, 27), pick_skill.bind(s.id), s.id in plan.skills) \
			.add_theme_font_size_override("font_size", 8)
		i += 1
	if plan.shown != "":
		_text(skill_text(Fusion.skill(plan.shown)), Rect2(304, 256, 320, 44), _page, 8)


func fuse() -> void:
	if not asking:
		asking = true
		refresh()
		return
	asking = false
	GameSession.request("forge.fuse", {"weapon": plan.weapon, "element": plan.element, "skills": plan.skills, "name": plan.name},
		func(r: Dictionary) -> void:
			if not is_inside_tree():
				return
			if r.ok:
				plan = {}
				play()
			else:
				message = ERRORS.get(r.error, "Não deu certo.")
				refresh())


# --- Personalização


const PART_NAMES := {"modelo": "Forma", "cor": "Cor", "cabo": "Cabo", "enfeite": "Enfeite", "efeito": "Efeito"}


func start_style(weapon_id: String) -> void:
	var w: Dictionary = _forge.find(_pid, weapon_id)
	style = {"weapon": weapon_id, "name": w.name, "look": w.get("look", {}).duplicate()}
	message = ""
	refresh()


func turn_part(part: String, step: int) -> void:
	var options := Fusion.choices(_forge.find(_pid, style.weapon), part)
	style.look[part] = options[posmod(options.find(style.look.get(part, "")) + step, options.size())]
	asking = false
	refresh()


func _draw_style() -> void:
	var w: Dictionary = _forge.find(_pid, style.weapon)
	var preview: Dictionary = _forge.stats(w).merged({"look": style.look}, true)
	_icon(WeaponArt.texture("mao", preview), Rect2(76, 60, 128, 128))
	_name_field(style, Rect2(32, 204, 216, 28))
	_text("O visual não muda os atributos nem as habilidades.", Rect2(16, 244, 260, 24), _page, 8)
	var i := 0
	for part: String in Fusion.PARTS:
		var id: String = style.look.get(part, "")
		var label := "Original"
		if id != "":
			label = DataRegistry.get_def("weapons" if part == "modelo" else "weapon_looks", id).name
		var y := 52 + i * 44
		_text(PART_NAMES[part], Rect2(304, y, 320, 12), _page, 8, GOLD)
		_button("Antes", Rect2(304, y + 12, 60, 28), turn_part.bind(part, -1))
		var name := _text(label, Rect2(368, y + 20, 190, 14), _page, 8)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button("Mais", Rect2(564, y + 12, 60, 28), turn_part.bind(part, 1))
		i += 1
	var cost := Fusion.restyle_cost(w)
	_button("Voltar", Rect2(304, 304, 100, 40), show_tab.bind("Fundir"))
	_button("Confirmar" if asking else ("Aplicar de graça" if cost == 0 else "Aplicar: %d moedas" % cost),
		Rect2(410, 304, 214, 40), restyle, asking).disabled = cost > ModuleRegistry.get_module("shops").coins(_pid)


func restyle() -> void:
	if not asking:
		asking = true
		refresh()
		return
	asking = false
	GameSession.request("forge.restyle", style, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		message = "Ficou a sua cara!" if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok:
			style = {}
		refresh())


## Campo do nome da arma, que escreve em `into.name`.
func _name_field(into: Dictionary, rect: Rect2) -> void:
	var field := LineEdit.new()
	field.text = into.name
	field.max_length = Fusion.NAME_MAX
	field.position = rect.position
	field.size = rect.size
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 8)
	field.text_changed.connect(func(text: String) -> void: into.name = text)
	_page.add_child(field)


## Abre o minigame da forja pendente por cima do balcão.
func play() -> void:
	var game := ForgeGamePanel.new()
	_page.hide()
	game.closed.connect(func() -> void:
		_page.show()
		show_tab("Fundir"))
	add_child(game)


# --- Textos


## Dano em corações, com até duas casas.
## Alcoolismo gasto por ataque: "2" ou "1,5".
static func drain_text(cost: float) -> String:
	return ("%.1f" % cost).trim_suffix(".0").replace(".", ",")


static func damage_text(points: float) -> String:
	return String.num(points / 2.0, 2).replace(".", ",")


## Velocidade de ataque, em golpes por segundo.
static func pace_text(w: Dictionary) -> String:
	return ("%.1f/s" % (1.0 / float(w.interval))).replace(".", ",")


static func skill_text(s: Dictionary) -> String:
	var kinds := PackedStringArray(s.elements.map(func(e: String) -> String: return DataRegistry.get_def("elements", e).name))
	return "%s%s. %s%s" % ["Ativa" if s.active else "Passiva", "" if kinds.is_empty() else ", " + " e ".join(kinds), s.text,
		" Recarga de %d s." % int(s.recharge) if s.active else ""]


## Ficha de uma arma fundida.
static func fused_text(w: Dictionary) -> String:
	var look: Dictionary = ModuleRegistry.get_module("forge").stats(w)
	var lines := PackedStringArray(["%s   Rank %s (%s%%)" % [DataRegistry.get_def("forge_rarities", w.rarity).name, w.rank, ("%+.1f" % float(w.quality)).replace(".", ",")],
		"Base: %s" % DataRegistry.get_def("weapons", w.def_id).name,
		"Dano %s   Velocidade %s   Crítico %d%%   Alcoolismo gasto %d" % [damage_text(float(w.damage) * SmithTrade.boost_mult(w)), pace_text(look), int(look.crit_pct), int(look.cost)],
		"Durabilidade %d/%d (%s)" % [ceili(float(w.durability)), int(w.max_durability), SmithTrade.condition(w).to_lower()]])
	if SmithTrade.is_broken(w):
		lines.append("Quebrada: causa só %d%% do dano até o conserto." % int(float(DataRegistry.get_def("balance", "ferraria").broken_mult) * 100.0))
	lines.append("Maestria da arma %d (%d vitórias)" % [ModuleRegistry.get_module("combat")._mastery_for(int(w.mastery)), int(w.mastery)])
	if w.element != "":
		lines.append("Elemento %s" % DataRegistry.get_def("elements", w.element).name)
	if look.has("drink"):
		lines.append(drink_text(look))
	for id: String in w.skills:
		lines.append("%s: %s" % [Fusion.skill(id).name, skill_text(Fusion.skill(id))])
	var day := Time.get_date_dict_from_unix_time(int(w.made_at))
	lines.append("Feita por %s em %02d/%02d/%d" % [w.maker, day.day, day.month, day.year])
	return "\n".join(lines)


func _in_hand() -> Dictionary:
	return ModuleRegistry.get_module("combat").weapon(_pid)


static func weapon_icon(w: Dictionary) -> Texture2D:
	return WeaponArt.texture("mao", w)


## O que muda na arma de uma bebida enquanto ela faz efeito, ou "".
static func drink_text(w: Dictionary) -> String:
	return "" if not w.has("drink") else "Bebendo %s: %s." % [Seals.def(w.drink).name, w.drink_text]


## Atributos da arma, com a diferença para `other`, se houver.
static func weapon_text(w: Dictionary, other := {}) -> String:
	var category: String = DataRegistry.get_def("balance", "maestria").names[w.category]
	var element := ""
	if w.element == "afinidade":
		element = "   Elemento da sua afinidade"
	elif w.element != "":
		element = "   Elemento %s" % DataRegistry.get_def("elements", w.element).name
	var lines := PackedStringArray([w.description])
	if w.has("drink"):
		lines.append(drink_text(w))
	lines.append("%s%s" % [category, element])
	var damage := float(w.damage) * int(w.pellets)
	var versus := " (na mão: %s)"
	lines.append("Dano %s%s" % [damage_text(damage),
		"" if other.is_empty() else versus % damage_text(float(other.damage) * int(other.pellets))])
	lines.append("Alcance %d%s" % [int(w.range), "" if other.is_empty() else versus % int(other.range)])
	lines.append("Velocidade %s%s" % [pace_text(w), "" if other.is_empty() else versus % pace_text(other)])
	lines.append("Crítico %d%%%s" % [int(w.crit_pct), "" if other.is_empty() else versus % ("%d%%" % int(other.crit_pct))])
	lines.append("Alcoolismo gasto %d%s" % [int(w.cost), "" if other.is_empty() else versus % int(other.cost)])
	return "\n".join(lines)


func _cost_text(materials: Dictionary, price: int, coins: int) -> String:
	var parts := PackedStringArray()
	for item: String in materials:
		parts.append("%s %d/%d" % [_alchemy.item_def(item).name, _alchemy.count(_pid, item), int(materials[item])])
	var bottles := materials.keys().any(func(item: String) -> bool: return _alchemy.item_kind(item) == "seals")
	return "Gasta %s%s\nCusto: %d moedas%s" % [", ".join(parts), "\nSó contam as garrafas da bolsa, não as dos atalhos." if bottles else "",
		price, _short(coins, price)]


static func _short(coins: int, price: int) -> String:
	return "" if coins >= price else " (faltam %d)" % (price - coins)
