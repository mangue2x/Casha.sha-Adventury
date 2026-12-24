extends TestCase
## Módulo 11: armaduras na ferraria — fabricar, reforçar, gastar, reparar,
## desmontar, favoritar e trocar a aparência.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _sheet(pid: String) -> Dictionary:
	return _mod("character").sheet(pid)


func _coins(pid: String) -> int:
	return _mod("shops").coins(pid)


func _scrap(pid: String) -> int:
	return _mod("alchemy").count(pid, "sucata")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(coins := 0, scrap := 0) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("character").add_coins(pid, coins)
	_mod("alchemy").add_item(pid, "sucata", scrap)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _give(pid: String, piece_id: String, wear := false) -> Dictionary:
	var piece: Dictionary = _mod("armor").add_piece(pid, piece_id, "teste")
	if wear:
		check(_send(pid, "armor.equip", {"armor": piece.instance_id}).ok, "não vestiu")
	return piece


## As 50 receitas: cada uma cobra exatamente o que está no catálogo e entrega a peça certa.
func test_every_recipe() -> void:
	for kit in DataRegistry.list_defs("armors"):
		for slot: String in Armor.SLOTS:
			var id := "%s_%s" % [kit.id, slot]
			var d := Armor.def(id)
			var pid := _enter(int(d.coins), int(d.scrap))
			_mod("alchemy").add_item(pid, d.material, int(d.amount))
			_sheet(pid).inventory.armor_molds.append(kit.id)
			_mod("forge").smith(pid).rarities = ["comum", "rara", "epica", "lendaria"]
			var r := _send(pid, "armor.craft", {"id": id, "assisted": true})
			check(r.ok, "%s: %s" % [id, r.get("error", "")])
			check_eq([_coins(pid), _scrap(pid), _mod("alchemy").count(pid, d.material)], [0, 0, 0], id)
			var piece: Dictionary = Armor.owned(_sheet(pid))[0]
			check_eq([piece.def_id, piece.quality, piece.integrity, piece.max_integrity], [id, "C", 105, 105])
			check_eq(Armor.worn(_sheet(pid)), {}, "vestiu sozinha")
			_leave()


func test_craft_refuses_and_charges_nothing() -> void:
	var pid := _enter(5000, 90)
	for m: String in ["retalho_curtido", "ferro_antigo", "quitina_mare"]:
		_mod("alchemy").add_item(pid, m, 9)
	check_eq(_send(pid, "armor.craft", {"id": "couro_rabo"}).error, "unknown_armor")
	check_eq(_send(pid, "armor.craft", {"id": "ferro_luvas"}).error, "no_mold")
	_sheet(pid).inventory.armor_molds.append("aratu")
	check_eq(_send(pid, "armor.craft", {"id": "aratu_luvas"}).error, "rarity_locked")
	_mod("forge").smith(pid).rarities.append("epica")
	check(ModuleRegistry.get_module("armor").smith.reaches(pid, "raro"), "faixa superior também serve")
	while _mod("armor").has_room(pid):
		_give(pid, "couro_luvas")
	check_eq(_send(pid, "armor.craft", {"id": "couro_luvas"}).error, "armor_full")
	_sheet(pid).inventory.armor.clear()
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.laboratorio)
	check_eq(_send(pid, "armor.craft", {"id": "couro_luvas"}).error, "too_far")
	check_eq([_coins(pid), _scrap(pid)], [5000, 90], "cobrou sem entregar")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_mod("alchemy").pay(pid, {"retalho_curtido": 9})
	check_eq(_send(pid, "armor.craft", {"id": "couro_luvas"}).error, "not_enough_items")
	check_eq([_coins(pid), _scrap(pid)], [5000, 90], "cobrou pela metade")
	_leave()


## A forja paga sobrevive a fechar o jogo e só entrega uma peça.
func test_minigame_job_is_kept_and_delivers_once() -> void:
	var pid := _enter(200, 10)
	_mod("alchemy").add_item(pid, "retalho_curtido", 5)
	var xp := int(_mod("forge").smith(pid).xp)
	var job: Dictionary = _send(pid, "armor.craft", {"id": "couro_peitoral"}).changes.forging
	check_eq(_send(pid, "armor.craft", {"id": "couro_peitoral"}).error, "already_forging")
	check_eq(_send(pid, "armor.finish", {"job": job.id, "trace": []}).error, "too_soon")
	_mod("armor").smith._started.clear()  # abriu o jogo de novo
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_sheet(pid)))
	_mod("character").load_sheet(saved)
	check_eq(ArmorSmith.pending(_sheet(pid)).id, job.id)
	check_eq(_send(pid, "armor.finish", {"job": "outra", "trace": []}).error, "not_forging")
	check_eq(_send(pid, "armor.finish", {"job": job.id, "trace": "x"}).error, "bad_trace")
	var r := _send(pid, "armor.finish", {"job": job.id, "trace": []})
	check(r.ok, "não terminou")
	check_eq(r.changes.piece.quality, "D", "sem martelar")
	check_eq(r.changes.piece.max_integrity, 95)
	check_eq(_send(pid, "armor.finish", {"job": job.id, "trace": []}).error, "not_forging")
	check_eq(Armor.owned(_sheet(pid)).size(), 1)
	check_eq(int(_mod("forge").smith(pid).xp), xp + 10, "experiência uma vez só")
	check_eq(_coins(pid), 135)
	_leave()


func test_boost_stops_at_three() -> void:
	var pid := _enter(1000, 20)
	var piece := _give(pid, "couro_luvas", true)
	for i in 3:
		check(_send(pid, "armor.boost", {"armor": piece.instance_id, "refine": i}).ok, str(i))
		if i == 0:
			check_eq(_send(pid, "armor.boost", {"armor": piece.instance_id, "refine": 0}).error, "old_offer")
	check_eq(_send(pid, "armor.boost", {"armor": piece.instance_id, "refine": 3}).error, "max_boost")
	check_eq([_coins(pid), _scrap(pid)], [850, 14])
	check_eq(Armor.bonus(_sheet(pid)).defense, 3.0)
	_leave()


## Um ponto por golpe, em rodízio, e só quando o golpe tira vida.
func test_wear_rotates_and_breaks() -> void:
	var pid := _enter(1000)
	var chest := _give(pid, "couro_peitoral", true)
	var boots := _give(pid, "couro_sapatos", true)
	var combat := _mod("combat")
	var p: Dictionary = combat.player(pid)
	var hit := func(shield: float) -> void:
		p.hp = float(p.max_hp)
		p.shield = shield
		p.grace = 0.0
		var before := float(p.hp) + shield
		for i in 60:  # o bloqueio pode segurar um golpe
			combat._hurt_player(pid, 1, 2.0, "")
			p.grace = 0.0
			if p.hp + p.shield < before:
				return
	hit.call(6.0)
	check_eq([chest.integrity, boots.integrity], [100, 100], "o escudo segurou")
	for i in 4:
		hit.call(0.0)
	check_eq([int(chest.integrity), int(boots.integrity)], [98, 98], "rodízio")
	chest.integrity = 1
	hit.call(0.0)
	check_eq(int(chest.integrity), 0)
	check_eq(Armor.bonus(_sheet(pid)).defense, 0.0)
	check_eq(Armor.look(_sheet(pid)).peitoral, "couro", "a aparência fica")
	check_eq(p.max_shield, int(_mod("character").stats(pid).max_shield), "o combate não soube")
	hit.call(0.0)
	check_eq(int(boots.integrity), 97, "peça quebrada não entra no rodízio")
	boots.integrity = 21
	check(_mod("armor").smith.wear(pid) != "", "sem aviso em 20%")
	check_eq(_mod("armor").smith.wear(pid), "", "aviso repetido")
	_leave()


func test_repair_price() -> void:
	var pid := _enter(20)
	var chest := _give(pid, "couro_peitoral", true)
	var boots := _give(pid, "couro_sapatos")
	check_eq(_send(pid, "armor.repair", {"armor": chest.instance_id}).error, "whole")
	chest.integrity = 0
	boots.integrity = 50
	check_eq([ArmorSmith.repair_cost(chest), ArmorSmith.repair_cost(boots)], [13, 4])
	check(_send(pid, "armor.repair", {"armor": chest.instance_id}).ok, "conserto")
	check_eq([_coins(pid), chest.integrity], [7, 100])
	check_eq(Armor.bonus(_sheet(pid)).defense, 2.0, "a defesa volta")
	chest.integrity = 0
	check_eq(_send(pid, "armor.repair", {"all": true}).error, "not_enough_coins")
	check_eq([_coins(pid), int(boots.integrity)], [7, 50], "consertou pela metade")
	_mod("character").add_coins(pid, 10)
	check(_send(pid, "armor.repair", {"all": true}).ok, "conserto de tudo")
	check_eq([_coins(pid), chest.integrity, boots.integrity], [0, 100, 100])
	_leave()


func test_scrapping_protects_worn_and_favorite() -> void:
	var pid := _enter()
	var piece := _give(pid, "ferro_peitoral", true)
	piece.refine = 2
	check_eq(_send(pid, "armor.scrap", {"armor": piece.instance_id}).error, "worn")
	_send(pid, "armor.remove", {"slot": "peitoral"})
	check(_send(pid, "armor.favorite", {"armor": piece.instance_id, "on": true}).ok, "favorita")
	check_eq(_send(pid, "armor.scrap", {"armor": piece.instance_id}).error, "favorite")
	_send(pid, "armor.favorite", {"armor": piece.instance_id, "on": false})
	check(_send(pid, "armor.scrap", {"armor": piece.instance_id}).ok, "desmontar")
	check_eq([_scrap(pid), _coins(pid), Armor.owned(_sheet(pid)).size()], [2, 0, 0])
	check_eq(_send(pid, "armor.scrap", {"armor": piece.instance_id}).error, "not_owned")
	check_eq(_send(pid, "armor.scrap", {"armor": _give(pid, "couro_luvas").instance_id}).error, "worthless")
	var last := _give(pid, "couro_calca")
	_mod("alchemy").add_item(pid, "sucata", 999)
	check_eq(_send(pid, "armor.scrap", {"armor": last.instance_id}).error, "full")
	_leave()


## A aparência descoberta fica mesmo sem a peça e não muda a defesa.
func test_appearance() -> void:
	var pid := _enter()
	var old := _give(pid, "ferro_peitoral")
	_give(pid, "couro_peitoral", true)
	Armor.owned(_sheet(pid)).erase(old)
	check_eq(_send(pid, "armor.restyle", {"slot": "peitoral", "set": "zero"}).error, "bad_look")
	check_eq(_send(pid, "armor.restyle", {"slot": "rabo", "set": ""}).error, "bad_slot")
	var before := Armor.bonus(_sheet(pid))
	check(_send(pid, "armor.restyle", {"slot": "peitoral", "set": "ferro"}).ok, "aparência")
	check_eq(Armor.look(_sheet(pid)), {"peitoral": "ferro"})
	check_eq(Armor.bonus(_sheet(pid)), before)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(_sheet(pid)))
	copy.equipment.armor_look.luvas = "zero"  # nunca teve
	Armor.prepare(copy)
	check_eq([copy.equipment.armor_look.peitoral, copy.equipment.armor_look.luvas], ["ferro", ""])
	_send(pid, "armor.restyle", {"slot": "peitoral", "set": ""})
	check_eq(Armor.look(_sheet(pid)), {"peitoral": "couro"})
	_leave()


## Em dupla, o ferreiro mais experiente assina e empresta o molde; quem pede paga.
func test_friend_with_the_mold_makes_it() -> void:
	var pid := _enter(40, 2)
	_mod("alchemy").add_item(pid, "ferro_antigo", 1)
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", friend))
	_send(friend, "character.perform_ritual", {"name": "Bento", "lineage": "clt"})
	_mod("world").add_actor(friend)
	_mod("combat").tick(0.0)
	_mod("forge").smith(friend).level = 4
	_sheet(friend).inventory.armor_molds.append("ferro")
	var r := _send(pid, "armor.craft", {"id": "ferro_capacete", "assisted": true})
	check(r.ok, str(r.get("error", "")))
	check_eq([r.changes.piece.maker, r.changes.piece.owner], ["Bento", pid])
	check_eq([int(_mod("forge").smith(friend).xp), int(_mod("forge").smith(pid).xp)], [10, 5])
	check_eq(Armor.owned(_sheet(friend)).size(), 0)
	_leave()


## Sucata: uma no primeiro baú do andar, e só nele.
func test_scrap_from_the_first_chest() -> void:
	_enter()
	_mod("world").start_expedition("masmorra_mago", 5)
	_mod("combat").tick(0.0)
	var finds: RefCounted = _mod("combat").finds
	check_eq(finds.first_scrap(), [{"kind": "item", "item": "sucata", "amount": 1}])
	_mod("world").map.features[Vector2i(-9, -9)] = {"kind": "bau", "used": true}
	check_eq(finds.first_scrap(), [])
	_leave()


func test_panels_draw_every_tab() -> void:
	var pid := _enter(5000, 20)
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	var root: Node = Engine.get_main_loop().root.get_child(-1)
	var shop := ForgePanel.new()
	root.add_child(shop)
	shop.open_armor()
	var panel: ArmorForge = shop.get_child(-1)
	for id: String in panel.tabs:
		panel.show_tab(id)  # sem peça nenhuma
	for piece: String in ["couro_peitoral", "zero_luvas", "ferro_capacete"]:
		_give(pid, piece)
	Armor.owned(_sheet(pid))[0].integrity = 0
	for id: String in panel.tabs:
		panel.show_tab(id)
		check(panel._page.get_child_count() > 12, id + " vazia")
	panel.show_tab("Reparar")
	var piece: Dictionary = panel._repair_pieces()[0]
	panel.press(piece)
	panel.press(piece)
	check_eq(int(Armor.owned(_sheet(pid))[0].integrity), 100)
	panel.show_tab("Fabricar")
	panel.turn_filter(1)
	check_eq(panel._craft_pieces().size(), 5)
	_mod("alchemy").add_item(pid, "retalho_curtido", 5)
	var craft: Dictionary = panel._craft_pieces()[0]
	panel.press(craft)
	panel.press(craft)
	check(not ArmorSmith.pending(_sheet(pid)).is_empty(), "não começou a forja")
	panel.play()
	var game: ArmorGamePanel = panel.get_child(-1)
	_mod("armor").smith._started.clear()
	game.send()
	check_eq(game.result.get("piece", {}).get("def_id", ""), "couro_capacete")
	game.free()
	shop.free()
	_seq = GameSession._local_seq
	GameSession.local_player_id = before
	_leave()
