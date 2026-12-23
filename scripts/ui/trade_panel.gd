class_name TradePanel
extends PagePanel
## Módulo 09 — mesa de troca entre dois jogadores. À esquerda, o que posso dar;
## à direita, as duas ofertas. Só envia pedidos: quem troca é o host.

const COLUMNS := 6
const ROWS := 4
const ERRORS := {
	"offer_changed": "A oferta mudou. Confira de novo.", "empty_trade": "Coloque algo na mesa primeiro.",
	"bad_offer": "Não cabe mais nada na oferta.", "not_enough_items": "Falta material para essa troca.",
	"no_room": "Cada um só anda com duas armas. Troque uma pela outra.", "full": "Um de vocês não tem espaço para esse material.",
}

var page := 0
var details := ""

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _seen := {}  # última troca desenhada


func _process(_delta: float) -> void:
	var d: Dictionary = _forge.deals.open_deal(_pid)
	if d.is_empty():
		close()
	elif d != _seen:
		refresh()


## O X desiste da troca inteira.
func give_up() -> void:
	GameSession.request("trade.cancel", {})


func refresh() -> void:
	super()
	var d: Dictionary = _forge.deals.open_deal(_pid)
	_seen = d.duplicate(true)
	if d.is_empty():
		return
	var friend := PlayerTrade.other(d, _pid)
	var friend_name: String = ModuleRegistry.get_module("character").sheet(friend).get("identity", {}).get("name", "seu amigo")
	_text("Troca com " + friend_name, Rect2(16, 14, 480, 20), _page, 16, GOLD)
	_button("Desistir", Rect2(510, 8, 114, 30), give_up)
	_draw_shelf(d.offers[_pid])
	_draw_coins(d.offers[_pid])
	_text("Você dá", Rect2(310, 42, 200, 12), _page, 8, GOLD)
	_draw_offer(d.offers[_pid], _pid, 54, true)
	_text("%s dá%s" % [friend_name, "   (confirmou)" if d.ready[friend] else ""], Rect2(310, 102, 314, 12), _page, 8,
		Color("8fd66a") if d.ready[friend] else GOLD)
	_draw_offer(d.offers[friend], friend, 114, false)
	_text(details, Rect2(310, 161, 314, 140), _page, 8).add_theme_constant_override("line_spacing", 2)
	_text(message if message != "" else "Toque para pôr na mesa. Toque na mesa para tirar.", Rect2(16, 334, 284, 20), _page, 8, GOLD)
	var ready: bool = d.ready[_pid]
	_button("Esperando" if ready else "Confirmar", Rect2(310, 304, 314, 40), confirm, ready).disabled = ready


## Armas e materiais que ainda não estão na mesa.
func _draw_shelf(offer: Dictionary) -> void:
	var pieces: Array = []
	for w: Dictionary in _forge.weapons(_pid):
		if w.instance_id not in offer.weapons and _forge.trade.release_error(_pid, w) in ["", "equipped"]:
			pieces.append({"icon": ForgePanel.weapon_icon(_forge.stats(w)), "text": weapon_details(w), "add": add_weapon.bind(w.instance_id)})
	for m in DataRegistry.list_defs("materials"):
		var left: int = _alchemy.count(_pid, m.id) - int(offer.materials.get(m.id, 0))
		if left > 0:
			pieces.append({"icon": _alchemy.item_icon(m.id), "text": m.name, "amount": left, "add": add_material.bind(m.id, 1)})
	var pages := maxi(1, ceili(pieces.size() / float(COLUMNS * ROWS)))
	page = clampi(page, 0, pages - 1)
	var i := 0
	for p: Dictionary in pieces.slice(page * COLUMNS * ROWS, (page + 1) * COLUMNS * ROWS):
		_slot(p, Vector2(16 + i % COLUMNS * 47, 46 + int(i / float(COLUMNS)) * 46), p.add)
		i += 1
	if pages > 1:
		_button("Antes", Rect2(16, 234, 64, 28), turn.bind(-1)).disabled = page == 0
		_text("%d/%d" % [page + 1, pages], Rect2(92, 244, 40, 14), _page, 8)
		_button("Mais", Rect2(128, 234, 64, 28), turn.bind(1)).disabled = page == pages - 1


func _draw_coins(offer: Dictionary) -> void:
	var mine: int = ModuleRegistry.get_module("shops").coins(_pid)
	_text("Moedas na mesa: %d de %d" % [int(offer.coins), mine], Rect2(16, 270, 284, 12), _page, 8)
	var x := 16
	for step: int in [-100, -10, 10, 100]:
		_button("%+d" % step, Rect2(x, 284, 68, 40), add_coins.bind(step)).disabled = clampi(int(offer.coins) + step, 0, mine) == int(offer.coins)
		x += 71


func _draw_offer(offer: Dictionary, owner_id: String, y: int, mine: bool) -> void:
	var x := 310
	for id: String in offer.weapons:
		var w := SmithTrade.exact(_forge.weapons(owner_id), id)
		if w.is_empty():
			continue
		_slot({"icon": ForgePanel.weapon_icon(_forge.stats(w)), "text": weapon_details(w)}, Vector2(x, y),
			remove_weapon.bind(id) if mine else show_details.bind(weapon_details(w)))
		x += 45
	for item: String in offer.materials:
		var def := DataRegistry.get_def("materials", item)
		_slot({"icon": _alchemy.item_icon(item), "text": def.name, "amount": int(offer.materials[item])}, Vector2(x, y),
			add_material.bind(item, -1) if mine else show_details.bind(def.name))
		x += 45
	_text("%d moedas" % int(offer.coins), Rect2(500, y - 12, 124, 12), _page, 8)


func _slot(piece: Dictionary, pos: Vector2, action: Callable) -> void:
	var b := _button("", Rect2(pos, Vector2(44, 44)), func() -> void:
		details = piece.text
		action.call())
	_icon(piece.icon, Rect2(6, 4, 32, 32), b)
	if piece.has("amount"):
		_text("x%d" % int(piece.amount), Rect2(5, 31, 38, 10), b, 8)


func weapon_details(w: Dictionary) -> String:
	return "%s\n%s" % [w.name, ForgePanel.fused_text(w)] if w.get("fused", false) \
		else "%s\n%s" % [_forge.stats(w).name, ForgePanel.weapon_text(_forge.stats(w))]


func show_details(text: String) -> void:
	details = text
	refresh()


func turn(step: int) -> void:
	page += step
	refresh()


# --- Pedidos


func _change(edit: Callable) -> void:
	var d: Dictionary = _forge.deals.open_deal(_pid)
	if d.is_empty():
		return
	var offer: Dictionary = d.offers[_pid].duplicate(true)
	edit.call(offer)
	_ask("trade.offer", offer)


func add_weapon(id: String) -> void:
	_change(func(o: Dictionary) -> void: o.weapons.append(id))


func remove_weapon(id: String) -> void:
	_change(func(o: Dictionary) -> void: o.weapons.erase(id))


func add_material(item: String, amount: int) -> void:
	_change(func(o: Dictionary) -> void:
		o.materials[item] = int(o.materials.get(item, 0)) + amount
		if o.materials[item] < 1:
			o.materials.erase(item))


func add_coins(amount: int) -> void:
	var mine: int = ModuleRegistry.get_module("shops").coins(_pid)
	_change(func(o: Dictionary) -> void: o.coins = clampi(int(o.coins) + amount, 0, mine))


func confirm() -> void:
	_ask("trade.confirm", {"rev": _seen.rev})


func _ask(type: String, payload: Dictionary) -> void:
	GameSession.request(type, payload, func(r: Dictionary) -> void:
		if is_inside_tree():
			message = "" if r.ok else ERRORS.get(r.error, ForgePanel.ERRORS.get(r.error, "Não deu certo."))
			refresh())
