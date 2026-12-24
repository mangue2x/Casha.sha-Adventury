class_name ArmorPanel
extends PagePanel
## Módulo 09 — armaduras do jogador: o boneco com as peças vestidas, os cinco
## espaços e as peças de cada um. Na ferraria, a mesma tela serve de prova: mostra
## um conjunto no boneco sem mexer na ficha. Só envia intenções.

const COLUMNS := 7
const PER_PAGE := 14
const TEXTS := {"defense": "Bloqueio %+d%%", "shield": "Escudo %+d", "hand_pct": "Dano dos seus golpes %+d%%",
	"push_pct": "Empurrão recebido %+d%%", "speed_pct": "Movimento %+d%%", "debuff_pct": "Duração de lentidão %+d%%"}
const ERRORS := {"not_owned": "Essa peça não está mais com você."}

var slot := "capacete"
var chosen := ""  # instance_id
var trial := ""   # conjunto em prova

var _facing := 0
var _list_page := 0
var _doll := AtlasTexture.new()
var _doll_look := 0
var _clock := 0.0


## Prova de um conjunto inteiro, sem mudar nada na ficha.
static func trying(set_id: String) -> ArmorPanel:
	var p := ArmorPanel.new()
	p.trial = set_id
	return p


static func bonus_text(gain: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: String in TEXTS:
		if int(gain.get(key, 0)) != 0:
			parts.append(TEXTS[key] % int(gain[key]))
	return "\n".join(parts)


## Integridade e o que mais importa numa peça do jogador.
static func state_text(sheet: Dictionary, piece: Dictionary) -> String:
	var parts := PackedStringArray(["Integridade %d/%d" % [int(piece.integrity), int(piece.max_integrity)]])
	if int(piece.integrity) <= 0:
		parts.append("Quebrada: sem defesa até o conserto")
	elif Armor.is_low(piece):
		parts.append("Quase quebrando")
	if str(piece.get("quality", "")) != "":
		parts.append("Rank %s" % piece.quality)
	if piece.instance_id in sheet.equipment.armor.values():
		parts.append("Vestida")
	if piece.get("favorite", false):
		parts.append("Favorita")
	return "   ".join(parts)


func _sheet() -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(_pid)


func refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var at := focused.position if focused != null and focused.get_parent() == _page else Vector2(512, 8)
	super()
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page)
	_draw_doll()
	if trial != "":
		_draw_trial()
	else:
		_draw_worn()
	# Quem joga com teclado ou controle continua no mesmo botão.
	for b in _page.get_children():
		if b is Button and b.position == at:
			b.grab_focus()


func _draw_worn() -> void:
	_text("Armaduras", Rect2(16, 14, 200, 20), _page, 16, GOLD)
	MenuKit.button("Onde encontrar", Rect2(376, 8, 124, 32), open_guide, _page)
	var sheet := _sheet()
	var worn := Armor.worn(sheet)
	var y := 48
	for id: String in Armor.SLOTS:
		var b := _pick("", Rect2(16, y, 108, 40), select_slot.bind(id), id == slot)
		if worn.has(id):
			_icon(Armor.icon(worn[id].def_id), Rect2(6, 8, 24, 24), b)
		_text(Armor.SLOTS[id], Rect2(36, 8, 70, 10), b, 8, GOLD if id == slot else MenuKit.CREAM)
		var state := "vazio" if not worn.has(id) else "quebrado" if int(worn[id].integrity) <= 0 else "gasto" if Armor.is_low(worn[id]) else "vestido"
		_text(state, Rect2(36, 22, 70, 10), b, 8, MenuKit.SOFT)
		y += 44
	var hidden: bool = sheet.equipment.get("hide_helmet", false)
	_pick("Mostrar elmo" if hidden else "Esconder elmo", Rect2(132, 214, 128, 30), hide_helmet.bind(not hidden))
	var plain: bool = sheet.equipment.get("hide_armor", false)
	_pick("Mostrar traje" if plain else "Esconder traje", Rect2(132, 246, 128, 30), hide_armor.bind(not plain))
	_text("Traje completo" if worn.size() == Armor.SLOTS.size() else "Traje", Rect2(16, 276, 200, 10), _page, 8, GOLD)
	var total := bonus_text(Armor.bonus(sheet))
	_text(total.replace("\n", "   ") if total != "" else "Nenhuma peça vestida.", Rect2(16, 290, 250, 50), _page, 8)
	_draw_pieces(sheet, worn)


func _draw_pieces(sheet: Dictionary, worn: Dictionary) -> void:
	var pieces := Armor.owned(sheet).filter(func(p: Dictionary) -> bool: return Armor.slot_of(p) == slot)
	_text(Armor.SLOTS[slot], Rect2(280, 52, 200, 20), _page, 16, GOLD)
	if pieces.is_empty():
		_text("Você ainda não tem peças para este espaço.\n\nO Couro do Viajante está à venda na ferraria da vila, por %d moedas cada peça."
			% int(DataRegistry.get_def("armors", "couro").price), Rect2(280, 84, 344, 60), _page, 8)
		return
	var piece := Armor.find(sheet, chosen)
	if piece.is_empty() or Armor.slot_of(piece) != slot:
		piece = worn.get(slot, pieces[0])
		chosen = piece.instance_id
		_list_page = int(pieces.find(piece) / float(PER_PAGE))
	var pages := ceili(pieces.size() / float(PER_PAGE))
	_list_page = clampi(_list_page, 0, pages - 1)
	if pages > 1:
		_pick("Mais %d/%d" % [_list_page + 1, pages], Rect2(512, 46, 112, 28), turn_page.bind((_list_page + 1) % pages))
	var i := 0
	for p: Dictionary in pieces.slice(_list_page * PER_PAGE, (_list_page + 1) * PER_PAGE):
		var b := _pick("", Rect2(280 + i % COLUMNS * 49, 80 + int(i / float(COLUMNS)) * 46, 46, 42), select.bind(p.instance_id), p.instance_id == chosen)
		_icon(Armor.icon(p.def_id), Rect2(11, 9, 24, 24), b)
		if worn.get(slot, {}).get("instance_id", "") == p.instance_id:
			_text("E", Rect2(5, 4, 10, 10), b, 8, GOLD)
		i += 1
	var d := Armor.def(piece.def_id)
	var on: bool = worn.get(slot, {}).get("instance_id", "") == chosen
	_text(DataRegistry.get_def("armors", d.set).name, Rect2(280, 178, 344, 20), _page, 16, GOLD)
	_text("%s%s\n%s\n%s" % [InventoryPanel.RARITIES[d.rarity], "   Reforço +%d" % int(piece.refine) if int(piece.refine) > 0 else "",
		state_text(sheet, piece), bonus_text(Armor.piece_bonus(piece))], Rect2(280, 200, 344, 50), _page, 8)
	if not on:
		_text(_compare(piece, worn.get(slot, {})), Rect2(280, 256, 344, 44), _page, 8, MenuKit.SOFT)
	_pick("Tirar" if on else "Vestir", Rect2(280, 304, 168, 40), remove if on else wear)
	var liked: bool = piece.get("favorite", false)
	_pick("Desmarcar" if liked else "Favoritar", Rect2(456, 304, 168, 40), favorite.bind(not liked))
	_text(message, Rect2(280, 346, 344, 12), _page, 8, GOLD)


## O que muda ao trocar. O sinal diz se sobe ou desce, sem depender da cor.
func _compare(piece: Dictionary, now: Dictionary) -> String:
	if now.is_empty():
		return "Espaço vazio: tudo isso é ganho."
	var after := Armor.piece_bonus(piece)
	var before := Armor.piece_bonus(now)
	var change := {}
	for key: String in TEXTS:
		change[key] = int(after.get(key, 0)) - int(before.get(key, 0))
	var text := bonus_text(change)
	return "Comparada com %s:\n%s" % [DataRegistry.get_def("armors", Armor.def(now.def_id).set).name, text if text != "" else "Tudo igual."]


func _draw_trial() -> void:
	var kit := DataRegistry.get_def("armors", trial)
	_text("Provar traje", Rect2(16, 14, 300, 20), _page, 16, GOLD)
	_text(kit.name, Rect2(280, 52, 344, 20), _page, 16, GOLD)
	var y := 84
	for id: String in Armor.SLOTS:
		var piece := "%s_%s" % [trial, id]
		_icon(Armor.icon(piece), Rect2(280, y, 24, 24))
		_text("%s\n%s" % [Armor.SLOTS[id], bonus_text(Armor.piece_bonus({"def_id": piece})).replace("\n", "   ")],
			Rect2(314, y, 310, 24), _page, 8)
		y += 36
	_text("Só uma prova: nada muda na sua ficha.", Rect2(280, 276, 344, 12), _page, 8, MenuKit.SOFT)


# --- Boneco


func _draw_doll() -> void:
	var sheet := _sheet()
	var look := {}
	if trial != "":
		for id: String in Armor.SLOTS:
			look[id] = trial
	else:
		look = Armor.look(sheet)
	if _doll.atlas == null or hash(look) != _doll_look:
		_doll_look = hash(look)
		_doll.atlas = CharacterComposer.base_sheet(sheet.identity, look)
	_step()
	_icon(_doll, Rect2(132, 52, 128, 128))
	_pick("Girar", Rect2(132, 182, 128, 30), spin)


func _step() -> void:
	_doll.region = Rect2((2 + int(_clock * 6.0) % 4) * 16, _facing * 16, 16, 16)


func _process(delta: float) -> void:
	_clock += delta
	_step()


func spin() -> void:
	_facing = [2, 3, 1, 0][_facing]  # frente, direita, costas, esquerda
	_step()


# --- Escolhas


## Como _button, mas com foco: serve também para teclado e controle.
func _pick(text: String, rect: Rect2, action: Callable, selected := false) -> Button:
	return MenuKit.button(text, rect, action, _page, null, selected)


func select_slot(id: String) -> void:
	slot = id
	chosen = ""
	message = ""
	_list_page = 0
	refresh()


func select(instance_id: String) -> void:
	chosen = instance_id
	message = ""
	refresh()


func turn_page(to: int) -> void:
	_list_page = to
	refresh()


func wear() -> void:
	_ask("armor.equip", {"armor": chosen}, "Vestida!")


func remove() -> void:
	_ask("armor.remove", {"slot": slot}, "Guardada.")


## O Diário na página das armaduras: origem, progresso e peças por escolher.
func open_guide() -> void:
	var guide := QuestsPanel.new()
	guide.tab = "Armaduras"
	_page.hide()
	guide.closed.connect(func() -> void:
		_page.show()
		refresh())
	add_child(guide)


## Favorita não pode ser desmontada por engano.
func favorite(on: bool) -> void:
	_ask("armor.favorite", {"armor": chosen, "on": on}, "Marcada como favorita." if on else "Não é mais favorita.")


func hide_helmet(on: bool) -> void:
	_ask("armor.hide_helmet", {"on": on}, "")


func hide_armor(on: bool) -> void:
	_ask("armor.hide", {"on": on}, "")


func _ask(intent: String, payload: Dictionary, done: String) -> void:
	GameSession.request(intent, payload, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if is_queued_for_deletion():
			return
		message = done if r.ok else ERRORS.get(r.error, "Não deu certo.")
		refresh())
