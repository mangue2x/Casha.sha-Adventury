extends TestCase
## Módulo 04: os lugares por dentro e o que cada um guarda na ficha.

const STEP := 4.0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(lineage := "taroba") -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": lineage})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("scenery").tick(0.0)
	return pid


## Igarasselva, com as condições da estrada cumpridas.
func _forest() -> String:
	var pid := _enter()
	_mod("world").enter_village(pid, "igarasselva", 99)
	_mod("scenery").tick(0.0)
	return pid


func _door(pid: String, place: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])


func _ask(intent: String, payload := {}) -> Dictionary:
	return GameSession.submit_intent(intent, payload)


func _be(room: String) -> Dictionary:
	return _ask("scenery.room", {"room": room, "x": 152, "y": 120, "facing": "down", "lying": false, "game": ""})


## Todos os pontos do piso a que se chega andando a partir de `from`.
static func walkable(room: String, from: Vector2) -> Dictionary:
	var scenery := ModuleRegistry.get_module("scenery")
	var start: Vector2 = (scenery.clamp_to_floor(room, from) / STEP).round()
	var seen := {start: true}
	var queue: Array[Vector2] = [start]
	while not queue.is_empty():
		var at: Vector2 = queue.pop_front()
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var next := at + d
			if not seen.has(next) and scenery.clamp_to_floor(room, next * STEP).distance_to(next * STEP) < 0.1:
				seen[next] = true
				queue.append(next)
	return seen


func test_every_piece_can_be_reached() -> void:
	check(_mod("homes").self_test().is_empty(), str(_mod("homes").self_test()))
	for room in DataRegistry.list_defs("rooms"):
		var starts: Array = [room.start]
		for other in DataRegistry.list_defs("rooms"):
			for item: Dictionary in other.items:
				if item.get("to", "") == room.id:
					starts.append(item.arrive)
		for start: Array in starts:
			var from := Vector2(start[0], start[1])
			check(_mod("scenery").clamp_to_floor(room.id, from) == from, "chega dentro de um móvel: %s %s" % [room.id, start])
			var seen := walkable(room.id, from)
			check(seen.size() > 150, "pouco chão em %s: %d" % [room.id, seen.size()])
			for item: Dictionary in room.items:
				var spot: Vector2 = _mod("scenery").clamp_to_floor(room.id, Vector2(item.at[0], item.at[1]))
				check(seen.keys().any(func(c: Vector2) -> bool: return (c * STEP).distance_to(spot) <= RoomPanel.REACH / 2.0),
					"%s não alcança %s" % [room.id, item.get("label", item.get("game", ""))])


## Toda peça responde quando se chega perto dela, e não outra no lugar.
func _check_every_piece_answers(pid: String) -> void:
	for room in DataRegistry.list_defs("rooms"):
		var place: String = _mod("scenery").place_of(room.id)
		if not _mod("world").map.places.has(place):
			continue
		_door(pid, place)
		var panel := RoomPanel.create(room.id)
		ModuleRegistry.add_child(panel)
		var seen := walkable(room.id, panel.me)
		for piece: Dictionary in panel._pieces:
			if piece.item.kind == "movel":  # só ocupa lugar
				continue
			check(seen.keys().any(func(c: Vector2) -> bool:
				panel.me = c * STEP
				return panel.near_piece().get("item", {}) == piece.item), "%s: nunca é a mais perto: %s" % [room.id, piece.item])
		panel.free()


func test_every_piece_answers() -> void:
	_check_every_piece_answers(_enter())
	_check_every_piece_answers(_forest())


func _check_services_open_and_close(pid: String) -> void:
	for room in DataRegistry.list_defs("rooms"):
		var place: String = _mod("scenery").place_of(room.id)
		if not _mod("world").map.places.has(place):
			continue
		_door(pid, place)
		var panel := RoomPanel.create(room.id)
		ModuleRegistry.add_child(panel)
		for i in panel._pieces.size():
			if panel._pieces[i].item.kind != "servico":
				continue
			panel.use(panel._pieces[i])
			var label := "%s: %s" % [room.id, panel._pieces[i].item.service]
			check(panel.child != null or panel._told > 0.0, "não respondeu: " + label)
			if panel.child != null:
				for tab: String in panel.child.get("tabs") if panel.child.get("tabs") is Dictionary else {}:
					panel.child.show_tab(tab)
				panel.close()
			check(panel.child == null, "não fechou: " + label)
		panel.free()


func test_services_open_and_close() -> void:
	_check_services_open_and_close(_enter())
	_check_services_open_and_close(_forest())


func test_inner_doors_go_both_ways() -> void:
	var pid := _enter()
	var scenery := _mod("scenery")
	for pair: Array in [["casa_zefinha", "cozinha_zefinha"], ["arcade", "galeria_arcade"]]:
		scenery.clear()
		_door(pid, pair[0])
		check(not _be(pair[1]).ok, "pulou a porta interna de " + pair[0])
		check(_be(pair[0]).ok and _be(pair[1]).ok, "não passou para " + pair[1])
		scenery.tick(0.1)
		check_eq(scenery.inside[pid].room, pair[1])
		check_eq(scenery.guests("plr_outro", pair[0]), [], "aparece em dois cômodos")
		check_eq(_mod("homes").book(pid).room, pair[1])
		check(_be(pair[0]).ok, "não voltou para " + pair[0])
		_ask("scenery.room", {"room": ""})
		check(not _mod("homes").book(pid).has("room"), "ficou na sala depois de sair")
	_door(pid, "casa_zefinha")
	_be("casa_zefinha")
	check(not _be("galeria_arcade").ok, "entrou numa sala de outra casa")


## Quem salvou dentro volta para dentro; sala inválida deixa na rua.
func test_resume_room() -> void:
	var pid := _enter()
	var homes := _mod("homes")
	_door(pid, "casa_zefinha")
	_be("casa_zefinha")
	_be("cozinha_zefinha")
	_mod("scenery").clear()
	check_eq(homes.room_to_resume(pid), "cozinha_zefinha")
	check(_be("cozinha_zefinha").ok, "não voltou para a cozinha")
	_door(pid, "arcade")
	check_eq(homes.room_to_resume(pid), "", "abriu a sala longe da porta")
	homes._write(pid)["room"] = "sala_que_sumiu"
	check_eq(homes.room_to_resume(pid), "")
	_mod("character").sheet(pid).erase("home")
	check_eq(homes.room_to_resume(pid), "", "ficha antiga")
	check_eq(homes.trophies(pid), [])


func test_one_person_per_bed() -> void:
	var pid := _enter()
	var scenery := _mod("scenery")
	_door(pid, "casa_sul")
	var lie := {"room": "casa_sul", "x": 40, "y": 124, "facing": "down", "lying": true, "game": ""}
	scenery.inside["plr_outro"] = {"room": "casa_sul", "at": Vector2.ZERO, "facing": "down", "lying": true, "game": ""}
	_ask("scenery.room", lie)
	check(not scenery.inside[pid].lying, "dois na mesma cama")
	scenery.inside.erase("plr_outro")
	_ask("scenery.room", lie)
	check(scenery.inside[pid].lying, "a cama não liberou")
	scenery.clear()


func test_chest_moves_all_or_nothing() -> void:
	var pid := _enter()
	var homes := _mod("homes")
	var alchemy := _mod("alchemy")
	var full := int(DataRegistry.get_def("balance", "alquimia").max_stack)
	alchemy.add_item(pid, "piabinha", 50)
	check(not _ask("homes.store", {"item": "piabinha", "amount": 5, "keep": true}).ok, "guardou de longe")
	for place: String in ["armazem", "casa_sul"]:
		_door(pid, place)
		check(_ask("homes.store", {"item": "piabinha", "amount": 20, "keep": true}).ok, place)
	check_eq([alchemy.count(pid, "piabinha"), homes.stored(pid, "piabinha")], [10, 40])
	alchemy.add_item(pid, "piabinha", full)
	var r := _ask("homes.store", {"item": "piabinha", "amount": 1, "keep": false})
	check_eq(r.get("error", ""), "full")
	check_eq([alchemy.count(pid, "piabinha"), homes.stored(pid, "piabinha")], [full, 40], "perdeu item sem espaço")
	for bad: Variant in [0, -5, 1.5, NAN, "3", null, 41]:
		check(not _ask("homes.store", {"item": "piabinha", "amount": bad, "keep": false}).ok, "aceitou %s" % str(bad))
	check(not _ask("homes.store", {"item": "vara", "amount": 1, "keep": true}).ok, "guardou ferramenta")
	alchemy.spend(pid, "piabinha", full)
	check(_ask("homes.store", {"item": "piabinha", "amount": 40, "keep": false}).ok, "não retirou")
	check(not homes.book(pid).chest.has("piabinha"), "sobrou pilha vazia")


func test_market_buys_and_sells() -> void:
	var pid := _enter()
	var character := _mod("character")
	var alchemy := _mod("alchemy")
	alchemy.potions(pid)
	character.sheet(pid).progression.coins = 100
	var before: int = alchemy.count(pid, "raiz_carmim")
	check(not _ask("homes.buy", {"item": "raiz_carmim", "amount": 1}).ok, "comprou de longe")
	_door(pid, "mercado")
	check(_ask("homes.buy", {"item": "raiz_carmim", "amount": 3}).ok, "compra")
	check_eq([alchemy.count(pid, "raiz_carmim"), int(character.sheet(pid).progression.coins)], [before + 3, 64])
	check_eq(_ask("homes.buy", {"item": "raiz_carmim", "amount": 50}).error, "not_enough_coins")
	check_eq(int(character.sheet(pid).progression.coins), 64, "cobrou sem entregar")
	character.sheet(pid).progression.coins = 99999
	check_eq(_ask("homes.buy", {"item": "raiz_carmim", "amount": 99}).error, "full")
	check_eq(int(character.sheet(pid).progression.coins), 99999, "cobrou sem espaço")
	for item: String in ["codigo_fonte", "perola_abissal", "piabinha", "nada"]:
		check(not _ask("homes.buy", {"item": item, "amount": 1}).ok, "vendeu " + item)
	alchemy.add_item(pid, "tilapia", 4)
	check_eq(_ask("shops.sell", {"item": "tilapia", "amount": 4}).changes.coins, 12)


func test_seals_food_and_bag() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	var progress: Dictionary = _mod("character").sheet(pid).progression
	alchemy.potions(pid)
	progress.coins = 200
	_door(pid, "mercado")
	check(not _ask("homes.buy", {"item": "selo_26", "amount": 1}).ok, "o mercado vendeu selo")
	check(_ask("homes.buy", {"item": "cuscuz", "amount": 2}).ok, "cuscuz")
	_door(pid, "laboratorio")
	# Os cinco do alquimista: cura, escudo, velocidade, força e elemento na arma.
	for asked: Array in [["selo_26", "regen_pct"], ["selo_11", "shield_pct"], ["selo_59", "speed_pct"], ["selo_19", "damage_pct"], ["selo_71", "infuse"]]:
		var seal := Seals.def(asked[0])
		check(alchemy.recipe_info(pid, seal).mods.has(asked[1]), "%s não dá %s" % [seal.name, asked[1]])
		var before := int(progress.coins)
		check(_ask("homes.buy", {"item": asked[0], "amount": 1}).ok, seal.name)
		check_eq([before - int(progress.coins), alchemy.count(pid, asked[0])], [int(seal.price), 3], "preço e cargas")
		check(asked[0] in alchemy.album(pid), "fora do álbum")
	check_eq(_ask("homes.buy", {"item": "selo_62", "amount": 1}).error, "not_sold_here", "lendário no alquimista")
	alchemy.add_item(pid, "selo_11", 95)
	check_eq(_ask("homes.buy", {"item": "selo_11", "amount": 1}).error, "full", "vendeu carga que não cabe")
	_door(pid, "cabana_pesca")
	check_eq(_ask("shops.cook", {"food": "cuscuz"}).error, "unknown_food", "cozinhou de graça")
	_mod("combat").tick(0.0)
	check(_ask("alchemy.eat", {"food": "cuscuz"}).ok, "cuscuz")
	alchemy.clear_effects(pid)
	progress.coins = 100
	# Bolsa: uma ampliação por vez, com moedas.
	check_eq(_ask("alchemy.expand", {"level": 0}).error, "too_far")
	_door(pid, "mercado")
	check_eq(_ask("alchemy.expand", {"level": 0}).error, "not_enough_coins")
	progress.coins = 5000
	check(_ask("alchemy.expand", {"level": 0}).ok, "ampliação")
	check_eq(_ask("alchemy.expand", {"level": 0}).error, "old_offer", "dois toques compraram duas")
	check_eq([int(progress.coins), alchemy.stack_limit(pid, "piabinha"), alchemy.stack_limit(pid, "vara_de_pesca")], [4800, 150, 1])
	alchemy.add_item(pid, "piabinha", 999)
	check_eq(alchemy.count(pid, "piabinha"), 150)
	check(_ask("alchemy.expand", {"level": 1}).ok and _ask("alchemy.expand", {"level": 2}).ok, "ampliações")
	check_eq(_ask("alchemy.expand", {"level": 3}).error, "old_offer")
	check_eq(alchemy.stack_limit(pid, "piabinha"), 400)


func test_store_asks_before_spending() -> void:
	var pid := _enter()
	_mod("alchemy").potions(pid)
	_mod("character").sheet(pid).progression.coins = 100
	_door(pid, "mercado")
	var panel := StorePanel.market("mercado")
	ModuleRegistry.add_child(panel)
	panel.select("cuscuz")
	var row: Dictionary = panel.tabs[panel.tab].call().filter(func(s: Dictionary) -> bool: return s.id == "cuscuz")[0]
	panel.press(row)
	check(panel.asking and _mod("alchemy").count(pid, "cuscuz") == 0, "comprou no primeiro toque")
	panel.change(1)
	check(not panel.asking, "mudou a quantidade e continuou confirmando")
	panel.press(row)
	panel.press(row)
	check_eq([_mod("alchemy").count(pid, "cuscuz"), int(_mod("character").sheet(pid).progression.coins)], [2, 70])
	check_eq(panel.tabs.keys(), ["Comprar", "Vender", "Ofertas", "Serviços"])
	panel.free()


func test_orders_pay_once() -> void:
	var pid := _enter()
	_door(pid, "cabana_pesca")
	var o: Dictionary = _mod("homes").order_of(pid)
	check_eq(_ask("homes.order", {"n": 0}).error, "not_enough_items")
	for item: String in o.wants:
		_mod("alchemy").add_item(pid, item, int(o.wants[item]) * 2)
	check(_ask("homes.order", {"n": 0}).ok, "entrega")
	check_eq(_ask("homes.order", {"n": 0}).error, "old_order", "o segundo toque entregou de novo")
	check(_mod("homes").order_of(pid).id != o.id, "a encomenda não mudou")


func test_notes_plants_and_trophies() -> void:
	var pid := _enter()
	var homes := _mod("homes")
	_mod("alchemy").potions(pid)
	check(not _ask("homes.note", {"id": "ultimo_cuscuz"}).ok, "anotou de longe")
	_door(pid, "casa_zefinha")
	check(_ask("homes.note", {"id": "ultimo_cuscuz"}).changes.fresh, "primeira leitura")
	check(not _ask("homes.note", {"id": "ultimo_cuscuz"}).changes.fresh, "anotou duas vezes")
	_door(pid, "laboratorio")
	check(_ask("homes.study", {"id": "folha_lunar"}).ok and homes.studied(pid, "folha_lunar"), "planta")
	_mod("alchemy").spend(pid, "flor_dourada", _mod("alchemy").count(pid, "flor_dourada"))
	check(not _ask("homes.study", {"id": "flor_dourada"}).ok, "identificou sem ter a planta")
	_door(pid, "casa_sul")
	check_eq(_ask("homes.trophy", {"id": "expedicao:ruinas_fumaca"}).error, "locked")
	_mod("quests")._on_expedition_completed(pid, "ruinas_fumaca")
	check(_ask("homes.trophy", {"id": "expedicao:ruinas_fumaca"}).ok, "troféu ganho")
	check_eq(homes.shown_trophy(pid).cup, 3)
	check(_ask("homes.trophy", {"id": ""}).ok and homes.shown_trophy(pid).is_empty(), "não guardou")
	# Tudo sobrevive a gravar e ler.
	var copy: Dictionary = JSON.parse_string(JSON.stringify(_mod("character").sheet(pid)))
	_mod("character").load_sheet(copy)
	check(homes.knows(pid, "ultimo_cuscuz") and homes.studied(pid, "folha_lunar"), "perdeu ao gravar")


func test_wardrobe_only_changes_on_confirm() -> void:
	var pid := _enter()
	var character := _mod("character")
	_door(pid, "casa_leste")
	var before: Dictionary = character.sheet(pid).identity.duplicate(true)
	var panel := WardrobePanel.new()
	ModuleRegistry.add_child(panel)
	panel.turn_part("cloth", 1)
	check(panel.look().appearance.cloth != before.appearance.cloth, "a prova não aparece")
	check_eq(character.sheet(pid).identity, before, "provar já mudou a ficha")
	panel.undo()
	check_eq(panel.look(), before, "cancelar não restaurou")
	panel.turn_part("cloth", 1)
	var chosen: String = panel.trial.cloth
	panel.confirm()
	check_eq(character.sheet(pid).identity.appearance.cloth, chosen)
	panel.free()
	check(not _ask("character.set_look", {"look": {"hat": "elmo"}}).ok, "mudou o desenho de um personagem fixo")
	character.sheet(pid).identity["custom"] = true
	character.sheet(pid).identity.appearance.merge({"hat": "capuz", "outfit": "tunica", "accessory": "nenhum"}, true)
	character.sheet(pid).progression.coins = 299
	check_eq(_ask("character.set_look", {"look": {"hat": "elmo", "cloth": "azul"}}).error, "not_enough_coins")
	check_eq(character.sheet(pid).identity.appearance.hat, "capuz", "trocou sem pagar")
	character.sheet(pid).progression.coins = 400
	check(_ask("character.set_look", {"look": {"hat": "elmo", "cloth": "azul"}}).ok, "roupa do Personalizável")
	check(not _ask("character.set_look", {"look": {"hat": "nenhum", "cloth": "xadrez"}}).ok, "aceitou cor que não existe")
	check_eq(character.sheet(pid).identity.appearance.hat, "elmo", "mudou só metade")
	check_eq(int(character.sheet(pid).progression.coins), 100)
	# O que já usava e o que comprou continuam seus.
	check(_ask("character.set_look", {"look": {"hat": "capuz"}}).ok and _ask("character.set_look", {"look": {"hat": "elmo"}}).ok, "cobrou de novo")
	check(_ask("character.set_look", {"look": {"hat": "nenhum", "hair": "coque"}}).ok, "cobrou o que é de graça")
	check_eq(int(character.sheet(pid).progression.coins), 100)
	for bad: Variant in [{}, null, {"skin": "sylvan"}, {"nada": 1}]:
		check(not _ask("character.set_look", {"look": bad}).ok, str(bad))


func test_forest_rooms() -> void:
	var pid := _forest()
	_mod("alchemy").potions(pid)
	_mod("character").sheet(pid).progression.coins = 1000
	_door(pid, "feira_igarasselva")
	var goods: Array = _mod("homes").goods("feira_igarasselva").map(func(d: Dictionary) -> String: return d.id)
	goods.sort()
	check_eq(goods, ["baga_noturna", "cogumelo_ambar", "cristal_violeta", "folha_lunar", "raiz_carmim"], "a feira vende o que a mata não dá")
	check(_ask("homes.buy", {"item": "cristal_violeta", "amount": 1}).ok, "compra na feira")
	check(not _ask("homes.buy", {"item": "concha_azul", "amount": 1}).ok, "vendeu o que não é da mata")
	_door(pid, "arcade_igarasselva")
	check(not _be("sala_01").ok, "pulou o salão")
	check(_be("arcade_igarasselva").ok and _be("sala_01").ok, "sala 01")
	# O 01 acompanha a missão do Mago.
	var panel := RoomPanel.create("sala_01")
	ModuleRegistry.add_child(panel)
	check_eq(panel.mission_level("zero_ou_um"), 0)
	var quests: Dictionary = _mod("quests")._quests_of(pid)
	quests["zero_ou_um"] = {"step": 0, "count": 0, "done": false}
	check_eq(panel.mission_level("zero_ou_um"), 1)
	quests["zero_ou_um"].done = true
	check_eq(panel.mission_level("zero_ou_um"), 2)
	panel.free()


## Móvel no chão tem colisão e cabe na medida de quem anda, que é de 16x16.
func test_furniture_is_solid_and_fits_the_rooms() -> void:
	for room in DataRegistry.list_defs("rooms"):
		var top: float = _mod("scenery").zones(room.id).map(func(r: Rect2) -> float: return r.position.y).min()
		for item: Dictionary in room.items + room.get("decor", []):
			if not item.has("art") or item.get("on", "movel") != "movel" or item.get("kind", "") in ["saida", "porta", "placa_runica"]:
				continue
			var art: Texture2D = load(item.art)
			var grid: Array = item.get("grid", [1, 1])
			var extent := Vector2(art.get_width() / float(grid[0]), art.get_height() / float(grid[1]))
			var where := "%s em %s" % [str(item.art).get_file(), room.id]
			if float(item.at[1]) > top + 2.0 and not item.has("lift"):
				check(item.has("solid"), "dá para atravessar " + where)
			if str(item.art).begins_with("res://assets/interiores/") and item.get("kind", "") != "vitrine":
				check(extent.x <= 66.0 and extent.y <= 62.0 and extent.x * extent.y <= 2500.0, "grande demais: %s %s" % [where, extent])


func _push(panel: RoomPanel, from: Vector2, way: Vector2) -> Vector2:
	var at := from
	for i in 60:
		at = panel._step(at, way * 1.5)
	return at


## Contra a mesa e contra um morador ninguém passa; pelo lado, sim.
func test_nobody_walks_over_furniture_or_people() -> void:
	_enter()
	var kitchen := RoomPanel.create("cozinha_zefinha")
	ModuleRegistry.add_child(kitchen)
	var table: Dictionary = kitchen._pieces.filter(func(p: Dictionary) -> bool: return str(p.item.get("art", "")).contains("mesa_xadrez"))[0].item
	var below := Vector2(table.at[0], 130)
	check(_push(kitchen, below, Vector2.UP).y >= float(table.at[1]), "atravessou a mesa")
	# O toque do outro lado da mesa dá a volta.
	kitchen.me = below
	var goal := kitchen._inside(Vector2(table.at[0], float(table.at[1]) - 30.0))
	check(not kitchen._is_clear(kitchen.me, goal), "a mesa não está no caminho")
	var route := kitchen._find_route(goal)
	check(not route.is_empty() and route[-1].distance_to(goal) <= 6.0, "o toque não acha o caminho: %s" % [route])
	var before := kitchen.me
	for point in route:
		check(before == kitchen.me or kitchen._is_clear(before, point), "a rota corta um móvel em %s" % point)
		before = point
	kitchen.free()
	var arcade := RoomPanel.create("arcade")
	ModuleRegistry.add_child(arcade)
	var who: Vector2 = arcade._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == "pessoa")[0].sprite.position
	check(_push(arcade, who + Vector2(0, 18), Vector2.UP).y > who.y, "atravessou um morador")
	check(_push(arcade, who, Vector2.DOWN).y > who.y + RoomPanel.PERSON.y, "ficou preso no morador")
	arcade.free()
	_mod("world").leave()
	_mod("combat").tick(0.0)
