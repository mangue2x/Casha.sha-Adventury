class_name RoomServices
extends RefCounted
## Módulo 09 — o que cada peça de um cômodo abre (item "servico" em
## data/rooms.json). Só escolhe a tela: quem confere porta, preço e espaço é o
## host. O serviço pode levar um detalhe depois de dois pontos: "forja:Fundir".

const SHOP_ERRORS := {"not_enough_items": "Faltam itens.", "full": "Sua bolsa não cabe mais disso.", "too_far": "Chegue mais perto do balcão.",
	"locked": "Esse você ainda não conquistou.", "old_order": "Essa encomenda já saiu."}
const RARITY := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário"}


## Tela do serviço, ou null quando a peça só responde com uma fala.
static func open(service: String, room: RoomPanel) -> PagePanel:
	var kind := service.get_slice(":", 0)
	var detail := service.get_slice(":", 1) if ":" in service else ""
	var pid := GameSession.local_player_id
	var place: String = room.street_place()
	match kind:
		"cozinhar":
			return counter("O fogo está no ponto.", {"Cozinhar": cook_rows})
		"vender_peixe":
			return counter(DataRegistry.get_def("places", place).text, {"Vender": sell_rows.bind(place)})
		"especies":
			var bag := InventoryPanel.new()
			bag.tab = "peixes"
			return bag
		"encomendas":
			return counter("Quem encomenda paga mais que o balcão.", {"Encomendas": order_rows})
		"plantas":
			return counter("Leve uma muda na bolsa para fazer a ficha dela.", {"Plantas": plant_rows})
		"estoque":
			return counter("O registro do que está no baú.", {"No baú": stock_rows})
		"mapa":
			return counter("O mapa cresce conforme você anda.", {"Pistas": note_rows, "Regiões": region_rows, "Chefes": boss_rows})
		"linhas":
			return counter("As passagens saem no guichê.", {"Linhas": line_rows})
		"trilhas":
			return counter("As rotas da mata, até onde você já foi.", {"Rotas": trail_rows})
		"jurema":
			return counter("A Jurema atende na porta. Aqui ficam as anotações dela.", {"Cuidados": care_rows})
		"motorista":
			room.say("Seu Silvestre deixou escrito: %s" % ModuleRegistry.get_module("transport").greeting(pid))
		"trofeu":
			return counter("Só entra o que você conquistou.", {"Troféus": trophy_rows})
		"luneta":
			GameSession.request("homes.note", {"id": "lago_da_vila"})
			return TelescopePanel.new()
		"costura", "espelho":
			return WardrobePanel.new()
		"mercado":
			return StorePanel.market(place, detail)
		"bau":
			return StorePanel.chest()
		"forja":
			var forge := ForgePanel.new()
			forge.tab = detail
			return forge
		"armas":
			return ForgePanel.market(place, "tiao")
		"alquimia":
			var potions := InventoryPanel.new()
			potions.tab = detail
			return potions
		"pets":
			var pets := PetsPanel.new()
			if detail in PetsPanel.TABS:
				pets.tab = detail
			elif ModuleRegistry.get_module("pets").owned(pid).has(detail):
				pets.first = detail
			else:
				pets.tab = "Álbum"
			return pets
		"arcade":
			return ArcadeBoard.create(detail)
		"terminal":
			var panel := TerminalPanel.new()
			panel.chosen.connect(room.travel)
			return panel
		"vara":
			room.say("Sua vara está no suporte, com a linha seca. O píer é logo ali fora." if ModuleRegistry.get_module("fishing").has_rod(pid)
				else "Tem uma vaga no suporte. O Pescador, no píer, sabe quem merece uma vara.")
		"carinho":
			_cuddle(room)
	return null


static func _cuddle(room: RoomPanel) -> void:
	GameSession.request("pets.cuddle", {}, func(r: Dictionary) -> void:
		if not room.is_inside_tree():
			return
		if r.ok:
			room.cheer_pet()
			room.say(("%s gostou! Afinidade maior." if r.changes.fresh else "%s adorou o carinho.") % r.changes.name)
		else:
			room.say("Bolas, penas e um osso de pano. Traga um pet para brincar."))


# --- Balcões


static func counter(title: String, tabs: Dictionary) -> CounterPanel:
	var panel := CounterPanel.create(title, tabs.duplicate())
	for name: String in tabs:  # cada lista recebe o balcão, para mandar os pedidos
		panel.tabs[name] = tabs[name].bind(panel)
	return panel


static func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


static func _homes() -> GameModule:
	return ModuleRegistry.get_module("homes")


## O que o jogador tem e este lugar compra.
static func sell_rows(panel: CounterPanel, place: String) -> Array:
	var rows: Array = []
	for kind: String in DataRegistry.get_def("places", place).get("buys", []):
		for d in DataRegistry.list_defs(kind):
			var amount: int = _alchemy().count(GameSession.local_player_id, d.id)
			if amount > 0:
				rows.append({"icon": _alchemy().item_icon(d.id), "title": "%s x%d" % [d.name, amount],
					"text": "%d moedas cada. %s" % [int(d.price), d.text], "button": "Vender 1",
					"action": func() -> void: panel.order("shops.sell", {"item": d.id}, func(r: Dictionary) -> String:
						return "Vendido por %d moedas." % r.coins, SHOP_ERRORS)})
	return rows


static func cook_rows(panel: CounterPanel) -> Array:
	return DataRegistry.list_defs("foods").map(func(f: Dictionary) -> Dictionary:
		return {"icon": _alchemy().item_icon(f.id), "title": f.name, "enabled": _alchemy().can_pay(GameSession.local_player_id, f.cost),
			"text": "%s\nGasta %s" % [InventoryPanel.food_text(f), cost_text(f.cost)], "button": "Cozinhar",
			"action": func() -> void: panel.order("shops.cook", {"food": f.id}, func(_r: Dictionary) -> String:
				return "%s pronta! Está na bolsa, em Comidas." % f.name, SHOP_ERRORS)})


## "Tilápia 1/3, Folha Lunar 2/2": o que o jogador tem do que é pedido.
static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for item: String in cost:
		parts.append("%s %d/%d" % [_alchemy().item_def(item).name, _alchemy().count(GameSession.local_player_id, item), int(cost[item])])
	return ", ".join(parts)


static func order_rows(panel: CounterPanel) -> Array:
	var pid := GameSession.local_player_id
	var o: Dictionary = _homes().order_of(pid)
	var done := int(_homes().book(pid).get("orders", 0))
	return [{"icon": _alchemy().item_icon(o.wants.keys()[0]), "title": o.name, "text": "%s\nPede %s. Paga %d moedas." % [o.text, cost_text(o.wants), int(o.coins)],
		"button": "Entregar", "enabled": _alchemy().can_pay(pid, o.wants),
		"action": func() -> void: panel.order("homes.order", {"n": done}, func(r: Dictionary) -> String:
			return "Entregue! +%d moedas." % r.coins, SHOP_ERRORS)},
		{"title": "Encomendas entregues: %d" % done, "text": "Quando esta sair, a próxima aparece no quadro."}]


static func plant_rows(panel: CounterPanel) -> Array:
	var pid := GameSession.local_player_id
	return DataRegistry.list_defs("ingredients").map(func(d: Dictionary) -> Dictionary:
		var have: int = _alchemy().count(pid, d.id)
		if _homes().studied(pid, d.id):
			var tips := PackedStringArray()
			for key: String in InventoryPanel.MOD_TEXT:
				if d.mods.has(key):
					tips.append(InventoryPanel.MOD_TEXT[key] % d.mods[key])
			return {"icon": _alchemy().item_icon(d.id), "title": d.name,
				"text": "Essência de %s. %s\n%s" % [str(DataRegistry.get_def("elements", d.element).name).to_lower(), d.text, ", ".join(tips)]}
		return {"icon": _alchemy().item_icon(d.id), "title": "Planta sem ficha", "button": "Identificar", "enabled": have > 0,
			"text": "Você tem uma na bolsa. Identificar não gasta." if have > 0 else "Falta uma muda para comparar.",
			"action": func() -> void: panel.order("homes.study", {"id": d.id}, func(_r: Dictionary) -> String:
				return "Ficha feita: %s." % d.name, SHOP_ERRORS)})


static func stock_rows(_panel: CounterPanel) -> Array:
	var pid := GameSession.local_player_id
	var rows: Array = []
	for kind: String in ["ingredients", "fish", "foods", "materials"]:
		var kinds := 0
		var total := 0
		for d in DataRegistry.list_defs(kind):
			var amount: int = _homes().stored(pid, d.id)
			kinds += 1 if amount > 0 else 0
			total += amount
		rows.append({"title": StorePanel.FILTERS[kind], "text": "%d no total, de %d tipo%s." % [total, kinds, "" if kinds == 1 else "s"]})
	var weapons: int = ModuleRegistry.get_module("forge").trade.chest(pid).size()
	rows.append({"title": "Armas", "text": "%d de %d guardadas." % [weapons, int(DataRegistry.get_def("balance", "ferraria").max_stored)]})
	return rows


static func note_rows(_panel: CounterPanel) -> Array:
	return DataRegistry.list_defs("notes").map(func(n: Dictionary) -> Dictionary:
		return {"title": n.name, "text": n.text} if _homes().knows(GameSession.local_player_id, n.id) \
			else {"title": "Canto em branco", "text": "Falta anotar alguma coisa aqui."})


static func region_rows(_panel: CounterPanel) -> Array:
	var transport := ModuleRegistry.get_module("transport")
	var pid := GameSession.local_player_id
	var rows: Array = []
	for stop in DataRegistry.list_defs("routes"):
		if transport.visited(pid, stop.id):
			var region: String = stop.region if stop.region != "" else str(ModuleRegistry.get_module("character").sheet(pid).identity.region)
			rows.append({"title": stop.name, "text": "%s\nExploração: %d%%" % [stop.text, ModuleRegistry.get_module("world").explored_pct(region)]})
	return rows


static func boss_rows(_panel: CounterPanel) -> Array:
	var quests := ModuleRegistry.get_module("quests")
	return DataRegistry.list_defs("expeditions").map(func(e: Dictionary) -> Dictionary:
		var times: int = quests.expeditions_done(GameSession.local_player_id, e.id)
		return {"title": e.name, "text": "Vencida %d vez%s." % [times, "" if times == 1 else "es"]} if times > 0 \
			else {"title": "Ruína sem nome", "text": "O papel espera você voltar de lá."})


static func line_rows(_panel: CounterPanel) -> Array:
	var transport := ModuleRegistry.get_module("transport")
	var stops := DataRegistry.list_defs("routes")
	stops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	return stops.map(func(s: Dictionary) -> Dictionary:
		var state: String = transport.status_of(GameSession.local_player_id, s.id)
		return {"title": s.name if state != "obras" else "Estrada em obras", "text": "%s. %s" % [TerminalPanel.STATES[state][0], s.text if state in ["aqui", "aberta"] else ""]})


static func trail_rows(_panel: CounterPanel) -> Array:
	var world := ModuleRegistry.get_module("world")
	var quests := ModuleRegistry.get_module("quests")
	return DataRegistry.get_def("routes", world.map.region_id).areas.map(func(a: Dictionary) -> Dictionary:
		var state := "Você está aqui." if a.id == world.map.area else ""
		if a.has("expedition"):
			var times: int = quests.expeditions_done(GameSession.local_player_id, a.expedition)
			state = "Vencida %d vez%s." % [times, "" if times == 1 else "es"] if times > 0 else "Ainda não vencida."
		return {"title": a.name, "text": "%s\n%s" % [a.text, state]})


## O que falta para cada bicho que a cuidadora daqui apresenta.
static func care_rows(_panel: CounterPanel) -> Array:
	var quests := ModuleRegistry.get_module("quests")
	var pid := GameSession.local_player_id
	return DataRegistry.list_defs("quests").filter(func(q: Dictionary) -> bool: return q.get("giver", "") == "jurema").map(func(q: Dictionary) -> Dictionary:
		var text := "Converse com a Jurema, do lado de fora."
		if quests.is_done(pid, q.id):
			text = q.memory
		elif not quests.current_step(pid, q.id).is_empty():
			text = quests.step_text(pid, q)
		return {"title": q.name, "text": text})


static func trophy_rows(panel: CounterPanel) -> Array:
	var pid := GameSession.local_player_id
	var shown: String = _homes().shown_trophy(pid).get("id", "")
	return _homes().trophies(pid).map(func(t: Dictionary) -> Dictionary:
		var on: bool = t.id == shown
		return {"icon": cup(t.cup), "title": t.name, "text": t.text, "button": "Guardar" if on else "Expor",
			"action": func() -> void: panel.order("homes.trophy", {"id": "" if on else t.id}, func(_r: Dictionary) -> String:
				return "Guardado." if on else "Ficou bonito no pedestal.", SHOP_ERRORS)})


static func cup(medal: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = load("res://assets/arcade/trofeus.png")
	t.region = Rect2(medal * 12, 0, 12, 14)
	return t
