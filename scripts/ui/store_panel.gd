class_name StorePanel
extends PagePanel
## Módulo 09 — mercearia e baú: vitrine de pilhas à esquerda e, à direita, a
## escolhida com a quantidade, o total e o espaço livre. Cada aba devolve as
## pilhas: {id, kind, icon, title, text, max, unit, verb, order}. `max` é quanto
## dá para mover agora e `why`, o motivo quando é 0. Nenhuma regra fica aqui.

const COLUMNS := 6
const ROWS := 4
const FILTERS := {"": "Tudo", "ingredients": "Essências", "fish": "Peixes", "foods": "Comidas", "materials": "Materiais", "tools": "Pesca", "seals": "Selos", "weapons": "Armas"}
const ERRORS := {"not_enough_items": "Você não tem tudo isso.", "not_enough_coins": "Moedas insuficientes.",
	"full": "Não cabe na bolsa. Ficou tudo no lugar.", "no_room": "Não cabe no baú. Ficou tudo no lugar.",
	"too_far": "Chegue mais perto do balcão.", "bad_amount": "Escolha uma quantidade.", "not_sold_here": "Isso não se vende aqui.",
	"not_bought_here": "Isso ninguém compra aqui.", "equipped": "Tire a arma da mão primeiro.", "in_forge": "Essa arma está na forja.",
	"permanent": "Essa arma é sua para sempre.", "old_offer": "Essa oferta já saiu."}
const RARITY_TINTS := {"comum": Color("c9d3de"), "raro": Color("6fb7ff"), "epico": Color("d08cff"), "lendario": Color("ffb545")}

var tabs: Dictionary = {}  # nome -> Callable que devolve as pilhas
var tab := ""
var filter := ""
var page := 0
var selected := ""
var amount := 1
var place := ""
var asking := false  # compra com moedas: o primeiro toque pergunta, o segundo confirma
var footer: Callable  # texto do rodapé

var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _homes: GameModule = ModuleRegistry.get_module("homes")
var _shops: GameModule = ModuleRegistry.get_module("shops")
var _forge: GameModule = ModuleRegistry.get_module("forge")
var _waiting := false  # um pedido por vez: dois toques não valem dois


static func market(at_place: String, first := "Comprar") -> StorePanel:
	var p := StorePanel.new()
	p.place = at_place
	var shop := DataRegistry.get_def("places", at_place)
	p.tabs = {"Comprar": p._goods}
	if not shop.get("buys", []).is_empty():
		p.tabs["Vender"] = p._bag_to_sell
	if shop.get("deals", false):
		p.tabs["Ofertas"] = p._deals
	if not shop.get("services", []).is_empty():
		p.tabs["Serviços"] = p._offers
	p.tab = first if p.tabs.has(first) else "Comprar"
	return p


static func chest() -> StorePanel:
	var p := StorePanel.new()
	p.tabs = {"Guardar": p._bag_to_keep, "Retirar": p._chest_items}
	p.tab = "Guardar"
	return p


func show_tab(id: String) -> void:
	asking = false
	tab = id
	page = 0
	selected = ""
	amount = 1
	message = ""
	refresh()


func show_filter(id: String) -> void:
	asking = false
	filter = id
	page = 0
	selected = ""
	amount = 1
	refresh()


func select(id: String) -> void:
	asking = false
	selected = id
	amount = 1
	message = ""
	refresh()


func turn(step: int) -> void:
	asking = false
	page += step
	selected = ""
	refresh()


func change(step: int) -> void:
	asking = false
	amount += step
	refresh()


func refresh() -> void:
	super()
	var x := 16
	var step := mini(146, floori(512.0 / tabs.size()))
	for id: String in tabs:
		_button(id, Rect2(x, 8, step - 4, 32), show_tab.bind(id), id == tab)
		x += step
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	var all: Array = tabs[tab].call()
	var kinds := {"": true}
	for s: Dictionary in all:
		kinds[s.kind] = true
	if not kinds.has(filter):
		filter = ""
	x = 16
	for id: String in FILTERS:
		if kinds.has(id) and kinds.size() > 2:
			# Botão baixo: a letra grande sairia por baixo.
			_button(FILTERS[id], Rect2(x, 46, 88, 24), show_filter.bind(id), id == filter).add_theme_font_size_override("font_size", 8)
			x += 90
	_draw_keeper()
	var list := all.filter(func(s: Dictionary) -> bool: return filter in ["", s.kind])
	var pages := maxi(1, ceili(list.size() / float(COLUMNS * ROWS)))
	page = clampi(page, 0, pages - 1)
	var shown := list.slice(page * COLUMNS * ROWS, (page + 1) * COLUMNS * ROWS)
	_purse(Vector2(16, 334))
	_text(message, Rect2(190, 338, 434, 14), _page, 8, GOLD)
	if shown.is_empty():
		_text("Nada por aqui ainda.", Rect2(24, 90, 260, 40), _page)
		return
	var stack: Dictionary = shown[0]
	for s: Dictionary in shown:
		if s.id == selected:
			stack = s
	selected = stack.id
	for i in shown.size():
		var s: Dictionary = shown[i]
		var b := _button("", Rect2(16 + i % COLUMNS * 47, 78 + floori(i / float(COLUMNS)) * 50, 45, 48), select.bind(s.id), s.id == selected)
		_icon(s.icon, Rect2(6, 4, 32, 32), b).modulate = Color.WHITE if s.max > 0 else Color(0.45, 0.45, 0.5)
		if s.get("have", 0) > 0:
			_text("x%d" % s.have, Rect2(4, 36, 38, 10), b, 8)
	if pages > 1:
		_button("Antes", Rect2(16, 284, 64, 30), turn.bind(-1)).disabled = page == 0
		_text("%d/%d" % [page + 1, pages], Rect2(92, 294, 40, 14), _page, 8)
		_button("Mais", Rect2(128, 284, 64, 30), turn.bind(1)).disabled = page == pages - 1
	_draw_stack(stack)


## Retrato de quem atende. Morador sem retrato próprio aparece de frente.
func _draw_keeper() -> void:
	var npc := DataRegistry.get_def("npcs", DataRegistry.get_def("places", place).get("keeper", ""))
	if npc.is_empty():
		return
	var face := CharacterComposer.npc_portrait(npc.id)
	if face == null:
		face = CharacterComposer.npc_frames(npc.id).get_frame_texture("idle_down", 0)
	_text(npc.name, Rect2(420, 56, 164, 12), _page, 8, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_icon(face, Rect2(592, 44, 32, 32))


## Raridade do item, ou "" para o que não tem.
static func rarity_of(item: String) -> String:
	var d: Dictionary = ModuleRegistry.get_module("alchemy").item_def(item)
	if d.has("rarity"):
		return d.rarity
	if d.has("tier"):
		return ["comum", "raro", "epico", "lendario"][int(d.tier)]
	return "raro" if d.get("kind", "") == "refinado" else "comum"


func _draw_stack(s: Dictionary) -> void:
	amount = clampi(amount, 1, maxi(1, s.max))
	_icon(s.icon, Rect2(312, 80, 48, 48))
	_text(s.title, Rect2(370, 80, 254, 40), _page, 16, GOLD)
	if s.has("rarity"):
		_text(Seals.rarity_text(s) if Seals.MARKS.has(s.rarity) else InventoryPanel.RARITIES[s.rarity], Rect2(370, 118, 200, 12), _page, 8,
			Seals.TINTS[s.rarity] if Seals.MARKS.has(s.rarity) else RARITY_TINTS[s.rarity])
	_text(s.text, Rect2(312, 134, 312, 66), _page, 8)
	var single: bool = s.kind in ["weapons", "services"]
	if not single:
		var x := 312
		for step: Array in [["-10", -10], ["-1", -1], ["+1", 1], ["+10", 10], ["Tudo", 9999]]:
			_button(step[0], Rect2(x, 206, 60, 34), change.bind(step[1])).disabled = s.max < 1 or (step[1] < 0 and amount <= 1) or (step[1] > 0 and amount >= s.max)
			x += 63
	var unit := int(s.get("unit", 0))
	var facts := PackedStringArray()
	if not single:
		facts.append("Quantidade: %d de %d" % [amount if s.max > 0 else 0, s.max])
	if unit > 0:
		facts.append("Total: %d x %d = %d moedas" % [amount, unit, amount * unit])
	facts.append(s.space)
	_text("\n".join(facts), Rect2(312, 246, 312, 40), _page, 8)
	if s.max < 1:
		_text(s.why, Rect2(312, 280, 312, 14), _page, 8, Color("ff8f7a"))
	_button(("Confirmar venda" if s.get("rare", false) else "Confirmar compra") if asking else s.verb, Rect2(312, 294, 312, 38), press.bind(s), asking).disabled = s.max < 1 or _waiting


## Gastar moedas ou vender algo raro pede um segundo toque.
func press(s: Dictionary) -> void:
	if s.get("spends", false) and not asking:
		asking = true
		message = "%d moedas. Você fica com %d." % [amount * int(s.unit), _shops.coins(_pid) - amount * int(s.unit)]
		refresh()
		return
	if s.get("rare", false) and not asking:
		asking = true
		message = "Isso é difícil de achar. Vender %d por %d moedas?" % [amount, amount * int(s.unit)]
		refresh()
		return
	send(s)


func send(s: Dictionary) -> void:
	if _waiting:
		return
	asking = false
	_waiting = true
	var intent: Array = s.order.call(amount)
	GameSession.request(intent[0], intent[1], func(r: Dictionary) -> void:
		_waiting = false
		if r.ok:
			_checkpoint()
		if not is_inside_tree():
			return
		message = s.done.call(r.changes) if r.ok else ERRORS.get(r.error, "Não deu certo.")
		amount = 1
		refresh())


# --- Pilhas


func _limit(item: String) -> int:
	return _alchemy.stack_limit(_pid, item)


## O que esta parte da bolsa tem, com o texto de cada item.
func _stack(item: String, more: Dictionary) -> Dictionary:
	var d: Dictionary = _alchemy.item_def(item)
	if d.has("catalyst"):
		return {"id": item, "kind": "seals", "icon": Seals.icon(item, 64), "title": d.name, "rarity": d.rarity, "text": InventoryPanel.effect_text(d)}.merged(more)
	return {"id": item, "kind": _alchemy.item_kind(item), "icon": _alchemy.item_icon(item), "title": d.name, "rarity": rarity_of(item),
		"text": "\n".join([d.text, InventoryPanel.food_text(d) if d.has("heal_pct") else tool_text(d)]).strip_edges()}.merged(more)


## O que a vara ou a isca muda na pesca.
static func tool_text(d: Dictionary) -> String:
	var parts := PackedStringArray()
	for f: Array in [["wait_pct", "Espera %+d%%"], ["window_pct", "Tempo para puxar %+d%%"], ["luck_pct", "Chance de peixe raro %+d%%"]]:
		if d.get("fishing", {}).has(f[0]):
			parts.append(f[1] % int(d.fishing[f[0]]))
	return "   ".join(parts)


func _goods() -> Array:
	return _homes.goods(place).map(func(d: Dictionary) -> Dictionary:
		var have: int = _alchemy.count(_pid, d.id)
		var each: int = _homes.pack(d.id)
		var price: int = _homes.price_of(d)
		var room := floori((_limit(d.id) - have) / float(each))
		var afford := floori(_shops.coins(_pid) / float(price))
		return _stack(d.id, {"have": have, "unit": price, "max": mini(room, afford), "verb": "Comprar", "spends": true,
			"why": "Sua bolsa não cabe mais disso." if room < 1 else "Moedas insuficientes.",
			"space": "Você tem %d. Cabem mais %d na bolsa." % [have, room] if each == 1
				else "Vem com %d cargas. Você tem %d na bolsa." % [each, have],
			"order": func(n: int) -> Array: return ["homes.buy", {"item": d.id, "amount": n}],
			"done": func(c: Dictionary) -> String: return "Comprou %d por %d moedas." % [c.amount, c.coins]}))


## Materiais raros que chegaram com a última expedição, um de cada.
func _deals() -> Array:
	var n: int = _homes.trips(_pid)
	return _homes.deals(_pid).map(func(d: Dictionary) -> Dictionary:
		var price: int = _homes.deal_price(d)
		var full: bool = _alchemy.count(_pid, d.id) >= _limit(d.id)
		var gone: bool = _homes.deal_taken(_pid, d.id)
		return _stack(d.id, {"have": _alchemy.count(_pid, d.id), "unit": price, "verb": "Comprar", "spends": true,
			"max": 0 if gone or full or _shops.coins(_pid) < price else 1,
			"why": "Você já levou esta." if gone else "Sua bolsa não cabe mais disso." if full else "Moedas insuficientes.",
			"space": "Um de cada por vez. A banca muda a cada expedição vencida.",
			"order": func(_n: int) -> Array: return ["homes.deal", {"item": d.id, "n": n}],
			"done": func(c: Dictionary) -> String: return "%s é seu por %d moedas." % [d.name, c.coins]}))


## Serviços deste balcão. Por enquanto, ampliar a bolsa.
func _offers() -> Array:
	var level: int = _alchemy.bag_level(_pid)
	var step: Dictionary = _alchemy.next_bag(_pid)
	var row := {"id": "bolsa", "kind": "services", "icon": load("res://assets/interiores/mochila.png"), "title": "Ampliar a bolsa",
		"verb": "Ampliar", "text": "Aumenta quanto cabe de cada item.", "space": "Hoje cabem %d de cada." % _alchemy.stack_limit(_pid, "")}
	if step.is_empty():
		return [row.merged({"max": 0, "why": "Sua bolsa já está no tamanho máximo."})]
	return [row.merged({"unit": step.coins, "spends": true, "max": 1 if _shops.coins(_pid) >= int(step.coins) else 0, "why": "Moedas insuficientes.",
		"space": "Hoje cabem %d de cada. Passam a caber %d." % [_alchemy.stack_limit(_pid, ""), int(step.stack)],
		"order": func(_n: int) -> Array: return ["alchemy.expand", {"level": level}],
		"done": func(c: Dictionary) -> String: return "Agora cabem %d de cada item." % c.stack}, true)]


func _bag_to_sell() -> Array:
	var out: Array = []
	for kind: String in DataRegistry.get_def("places", place).get("buys", []):
		for d in DataRegistry.list_defs(kind):
			var have: int = _alchemy.count(_pid, d.id)
			if have > 0:
				out.append(_stack(d.id, {"have": have, "unit": d.price, "max": have, "verb": "Vender", "why": "", "rare": rarity_of(d.id) != "comum" or d.get("kind", "") == "chefe",
					"space": "Você tem %d." % have,
					"order": func(n: int) -> Array: return ["shops.sell", {"item": d.id, "amount": n}],
					"done": func(c: Dictionary) -> String: return "Vendeu %d por %d moedas." % [c.amount, c.coins]}))
	return out


func _bag_to_keep() -> Array:
	var out: Array = []
	var cap := int(_homes.rules().chest_stack)
	for kind: String in _homes.STORED_KINDS:
		for d in DataRegistry.list_defs(kind):
			var have: int = _alchemy.count(_pid, d.id)
			if have > 0:
				var inside: int = _homes.stored(_pid, d.id)
				out.append(_stack(d.id, {"have": have, "max": mini(have, cap - inside), "verb": "Guardar", "why": "O baú não cabe mais disso.",
					"space": "No baú: %d de %d." % [inside, cap], "order": _move.bind(d.id, true),
					"done": func(c: Dictionary) -> String: return "Guardou %d." % c.amount}))
	return out + _weapons(true)


func _chest_items() -> Array:
	var out: Array = []
	for kind: String in _homes.STORED_KINDS:
		for d in DataRegistry.list_defs(kind):
			var inside: int = _homes.stored(_pid, d.id)
			if inside > 0:
				var room := _limit(d.id) - int(_alchemy.count(_pid, d.id))
				out.append(_stack(d.id, {"have": inside, "max": mini(inside, room), "verb": "Retirar", "why": "Sua bolsa não cabe mais disso.",
					"space": "Cabem mais %d na bolsa." % room, "order": _move.bind(d.id, false),
					"done": func(c: Dictionary) -> String: return "Retirou %d." % c.amount}))
	return out + _weapons(false)


func _move(n: int, item: String, keep: bool) -> Array:
	return ["homes.store", {"item": item, "amount": n, "keep": keep}]


func _weapons(keep: bool) -> Array:
	var rules: Dictionary = DataRegistry.get_def("balance", "ferraria")
	var list: Array = _forge.weapons(_pid) if keep else _forge.trade.chest(_pid)
	var target: int = (_forge.trade.chest(_pid) if keep else _forge.weapons(_pid)).size()
	var cap: int = int(rules.max_stored) if keep else _forge.most_weapons(_pid)
	return list.map(func(w: Dictionary) -> Dictionary:
		var look: Dictionary = _forge.stats(w)
		var err: String = _forge.trade.release_error(_pid, w) if keep else ""
		var state := SmithTrade.condition(w)
		return {"id": w.instance_id, "kind": "weapons", "icon": ForgePanel.weapon_icon(look), "title": look.name,
			"text": "Dano %s   Gasta %s%s" % [ForgePanel.damage_text(float(look.damage) * int(look.pellets)), ForgePanel.drain_text(look.cost), "" if state == "" else "   " + state],
			"max": 1 if err == "" and target < cap else 0, "why": ERRORS.get(err, "Não cabem mais armas."),
			"verb": "Guardar" if keep else "Retirar", "space": "%s: %d de %d armas." % ["No baú" if keep else "Com você", target, cap],
			"order": func(_n: int) -> Array: return ["forge.store", {"weapon": w.instance_id, "keep": keep}],
			"done": func(_c: Dictionary) -> String: return "Guardada no baú." if keep else "Está com você."})
