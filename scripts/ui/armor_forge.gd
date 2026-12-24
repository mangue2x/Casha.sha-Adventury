class_name ArmorForge
extends ForgePanel
## Módulo 09 — o lado das armaduras no balcão da ferraria: a mesma vitrine da
## ForgePanel, com um filtro de conjunto. Nenhuma regra fica aqui.

const CRAFT_ERRORS := {"already_forging": "Termine primeiro a forja que já começou.", "no_mold": "Falta o molde deste conjunto.",
	"rarity_locked": "Seu ofício ainda não trabalha com esta raridade.", "armor_full": "Não cabem mais armaduras com você."}

var filter := ""  # conjunto, ou "" para todos

var _armor: GameModule = ModuleRegistry.get_module("armor")


func _init() -> void:
	rows = 4
	tab = "Fabricar"
	tabs = {"Fabricar": _craft_pieces, "Reforçar": _boost_pieces, "Reparar": _repair_pieces, "Desmontar": _scrap_pieces,
		"Aparência": _look_pieces}


func refresh() -> void:
	super()
	var name: String = "Todos os conjuntos" if filter == "" else str(DataRegistry.get_def("armors", filter).name)
	_button("Antes", Rect2(16, 226, 60, 30), turn_filter.bind(-1))
	_text(name, Rect2(80, 236, 144, 12), _page, 8, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button("Mais", Rect2(228, 226, 60, 30), turn_filter.bind(1))


func _draw_side_door() -> void:
	pass  # já é o lado das armaduras: Fechar volta às armas


func turn_filter(step: int) -> void:
	var sets: Array = [""] + _kits().map(func(k: Dictionary) -> String: return k.id)
	filter = sets[posmod(sets.find(filter) + step, sets.size())]
	page = 0
	selected = ""
	asking = false
	refresh()


func _kits() -> Array:
	var kits := DataRegistry.list_defs("armors")
	kits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.order) < int(b.order))
	return kits


func _sheet() -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(_pid)


func _coins() -> int:
	return ModuleRegistry.get_module("shops").coins(_pid)


## Peças do jogador que passam no filtro.
func _mine() -> Array:
	return Armor.owned(_sheet()).filter(func(p: Dictionary) -> bool: return filter in ["", Armor.def(p.def_id).get("set", "?")])


func _try(set_id: String) -> Dictionary:
	return {"button": "Provar", "ready": true, "open": func() -> void: add_child(ArmorPanel.trying(set_id))}


# --- Abas


func _craft_pieces() -> Array:
	var job := ArmorSmith.pending(_sheet())
	if not job.is_empty():
		return [{"id": "forja", "icon": Armor.icon(job.armor), "title": Armor.def(job.armor).name, "ready": true, "button": "Continuar a forja",
			"text": "Esta peça já foi paga e espera por você. Nada se perde se você sair antes do fim.", "open": play}]
	var out: Array = []
	var coins := _coins()
	for kit: Dictionary in _kits():
		if filter not in ["", kit.id]:
			continue
		for slot: String in Armor.SLOTS:
			var d := Armor.def("%s_%s" % [kit.id, slot])
			var price := int(d.coins)
			var materials := ArmorSmith.cost(d.id)
			var error: String = _armor.smith.craft_error(_pid, d.id)
			var ready: bool = error == "" and coins >= price and _alchemy.can_pay(_pid, materials)
			var had := Armor.owned(_sheet()).filter(func(p: Dictionary) -> bool: return p.def_id == d.id).size()
			var lines := PackedStringArray([InventoryPanel.RARITIES[d.rarity], ArmorPanel.bonus_text(Armor.piece_bonus({"def_id": d.id})), "",
				_cost_text(materials, price, coins)])
			if coins >= price:
				lines.append("Depois sobram %d moedas." % (coins - price))
			if error != "":
				lines.append("\n" + str(CRAFT_ERRORS.get(error, "")))
				if error == "no_mold":
					lines.append("Onde encontrar: %s. %s. Em breve." % [kit.origin, kit.unlock])
			if had > 0:
				lines.append("\nVocê já tem %s." % ("esta peça" if had == 1 else "%d destas" % had))
			lines.append("\nA forja dá de %d a %d de integridade. Assistida: %d, na hora." % [100 + ArmorSmith.quality_pct("D"),
				100 + ArmorSmith.quality_pct("S"), 100 + ArmorSmith.quality_pct(Armor.rules().assisted_rank)])
			out.append({"id": d.id, "icon": Armor.icon(d.id), "title": d.name, "dim": not ready, "ready": ready,
				"text": "\n".join(lines), "button": "Forjar", "intent": "armor.craft", "payload": {"id": d.id},
				"done": func(_c: Dictionary) -> String:
					play.call_deferred()
					return "",
				"second": {"button": "Assistida", "payload": {"id": d.id, "assisted": true}, "done": func(c: Dictionary) -> String:
					return "Pronta! Vista na Ficha.%s" % (" Seu ofício subiu para o nível %d!" % _forge.smith_level(_pid) if int(c.levels) > 0 else "")},
				"third": _try(kit.id)})
	return out


func _boost_pieces() -> Array:
	var price := ArmorSmith.boost_cost()
	var top := int(Armor.rules().max_refine)
	var materials := {ArmorSmith.SCRAP: int(price.scrap)}
	return _mine().map(func(p: Dictionary) -> Dictionary:
		var at := int(p.refine)
		var done := at >= top
		return _piece(p, "Reforço máximo." if done else "Reforço %d de %d: mais 1%% de bloqueio. Sempre dá certo.\n%s" % [at + 1, top, _cost_text(materials, int(price.coins), _coins())],
			{"button": "No máximo" if done else "Reforçar por %d" % int(price.coins), "ready": not done and _coins() >= int(price.coins) and _alchemy.can_pay(_pid, materials),
			"intent": "armor.boost", "payload": {"armor": p.instance_id, "refine": at},
			"done": func(c: Dictionary) -> String: return "%s agora é +%d!" % [Armor.SLOTS[Armor.slot_of(c.piece)], int(c.piece.refine)]}))


## As mais gastas primeiro.
func _repair_pieces() -> Array:
	var coins := _coins()
	var all := ArmorSmith.repair_all_cost(_sheet())
	var list := _mine()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.integrity) / float(a.max_integrity) < float(b.integrity) / float(b.max_integrity))
	return list.map(func(p: Dictionary) -> Dictionary:
		var price := ArmorSmith.repair_cost(p)
		var piece := _piece(p, "Está inteira." if price == 0 else "Conserto: %d moedas%s" % [price, _short(coins, price)],
			{"button": "Consertar por %d" % price if price > 0 else "Inteira", "ready": price > 0 and coins >= price, "intent": "armor.repair",
			"done": func(_c: Dictionary) -> String: return "Nova em folha!"})
		if all > 0:
			piece["second"] = {"button": "Tudo por %d" % all, "ready": coins >= all, "payload": {"all": true}}
		return piece)


func _scrap_pieces() -> Array:
	return _mine().map(func(p: Dictionary) -> Dictionary:
		var error := ArmorSmith.release_error(_sheet(), p)
		var note: String = ERRORS[error] if error != "" else "Devolve %d de Sucata. A peça se perde%s. A aparência continua sua." % [
			ArmorSmith.scrap_back(p), ", com o reforço +%d" % int(p.refine) if int(p.refine) > 0 else ""]
		return _piece(p, note, {"button": "Desmontar", "ready": error == "", "intent": "armor.scrap",
			"done": func(c: Dictionary) -> String: return "Você recebeu %d de Sucata." % int(c.scrap)}))


## Aparências descobertas. Só mudam o desenho da peça vestida no mesmo espaço.
func _look_pieces() -> Array:
	var sheet := _sheet()
	var out: Array = []
	for id: String in sheet.inventory.armor_looks:
		var d := Armor.def(id)
		if filter not in ["", d.set]:
			continue
		var on: bool = sheet.equipment.armor_look[d.slot] == d.set
		out.append({"id": id, "icon": Armor.icon(id), "title": d.name, "dim": not Armor.worn(sheet).has(d.slot),
			"text": "%s\n\nMuda só o desenho: a defesa continua a da peça vestida.%s" % ["Em uso neste espaço." if on else "Aparência descoberta.",
				"" if Armor.worn(sheet).has(d.slot) else "\n\nAparece quando você vestir uma peça neste espaço."],
			"button": "Voltar à da peça" if on else "Usar aparência", "ready": true, "intent": "armor.restyle",
			"payload": {"slot": d.slot, "set": "" if on else d.set},
			"done": func(_c: Dictionary) -> String: return "Ficou a sua cara!", "second": _try(d.set)})
	return out


## Uma peça do jogador na vitrine, com o que a aba acrescenta.
func _piece(p: Dictionary, note: String, extra: Dictionary) -> Dictionary:
	var d := Armor.def(p.def_id)
	return {"id": p.instance_id, "icon": Armor.icon(p.def_id), "title": d.name + (" +%d" % int(p.refine) if int(p.refine) > 0 else ""),
		"dim": not extra.ready, "text": "%s\n\n%s\n%s" % [note, ArmorPanel.state_text(_sheet(), p), ArmorPanel.bonus_text(Armor.piece_bonus(p))],
		"payload": {"armor": p.instance_id}}.merged(extra, true)


## Abre o minigame da peça pendente por cima do balcão.
func play() -> void:
	if not is_inside_tree() or ArmorSmith.pending(_sheet()).is_empty():
		return
	var game := ArmorGamePanel.new()
	_page.hide()
	game.closed.connect(func() -> void:
		_page.show()
		show_tab("Fabricar"))
	add_child(game)
