extends TestCase
## Módulo 11: armaduras — vestir, somar, comprar, salvar e desenhar.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _sheet(pid: String) -> Dictionary:
	return _mod("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(coins := 0, place := "ferraria") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("character").add_coins(pid, coins)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[place])
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _wear(pid: String, piece_id: String) -> Dictionary:
	var piece: Dictionary = _mod("armor").add_piece(pid, piece_id, "teste")
	check(_send(pid, "armor.equip", {"armor": piece.instance_id}).ok, "não vestiu " + piece_id)
	return piece


func test_catalog() -> void:
	check_eq(DataRegistry.list_ids("armors").size(), 10)
	for kit in DataRegistry.list_defs("armors"):
		check_eq(kit.pieces.size(), 5, kit.id)
	check_eq(Armor.def("couro_luvas").slot, "luvas")
	check(Armor.def("couro_chinelo").is_empty() and Armor.def("nada_luvas").is_empty() and Armor.def("").is_empty(), "peça inventada")


func test_old_sheet_gets_empty_slots() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var old := Schema.new_player_save("cmp_0000000000000001", pid)
	old.inventory.erase("armor")
	old.inventory["weapons"] = [{"instance_id": "itm_a", "def_id": "espada", "origin": "compra"}]
	old.equipment = {"weapons": ["itm_a", "itm_a"], "active": 1}
	_mod("character").load_sheet(old)
	check_eq(old.equipment.armor, {"capacete": "", "peitoral": "", "luvas": "", "calca": "", "sapatos": ""})
	check_eq(old.inventory.armor, [])
	check_eq(old.equipment.weapons, ["itm_a", "itm_a"], "armas mudaram")
	check_eq(old.equipment.active, 1)


func test_save_round_trip_and_broken_links() -> void:
	var pid := _enter()
	var piece := _wear(pid, "couro_peitoral")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(_sheet(pid)))
	copy.equipment.armor.capacete = piece.instance_id  # espaço errado
	copy.equipment.armor.luvas = "itm_sumiu"
	Armor.prepare(copy)
	check_eq(copy.equipment.armor.peitoral, piece.instance_id)
	check_eq(copy.equipment.armor.capacete, "")
	check_eq(copy.equipment.armor.luvas, "")
	check_eq(copy.inventory.armor.size(), 1, "peça apagada")
	check_eq(Armor.bonus(copy).defense, 2.0)
	_leave()


func test_bonus_adds_up_and_comes_off() -> void:
	var pid := _enter()
	var before: Dictionary = _mod("character").stats(pid)
	for slot: String in Armor.SLOTS:
		_wear(pid, "couro_" + slot)
	var after: Dictionary = _mod("character").stats(pid)
	check_eq(after.defense, before.defense + 4.0)
	check_eq(after.max_shield, before.max_shield + 2)
	check(is_equal_approx(after.speed, before.speed + 0.03), "movimento")
	check(is_equal_approx(_mod("world").actor(pid).speed_factor, after.speed), "o mundo não soube")
	for slot: String in Armor.SLOTS:
		check(_send(pid, "armor.remove", {"slot": slot}).ok, slot)
	check_eq(_mod("character").stats(pid), before)
	check_eq(Armor.owned(_sheet(pid)).size(), 5, "tirar não apaga")
	_leave()


func test_refine_and_broken_piece() -> void:
	var pid := _enter()
	var piece := _wear(pid, "zero_peitoral")
	piece.refine = 3
	check_eq(Armor.bonus(_sheet(pid)).defense, 6.0)
	piece.integrity = 0
	check_eq(Armor.bonus(_sheet(pid)).defense, 0.0)
	check_eq(Armor.look(_sheet(pid)), {"peitoral": "zero"}, "quebrada mantém a aparência")
	_leave()


func test_swapping_never_refills_the_shield() -> void:
	var pid := _enter()
	var p: Dictionary = _mod("combat").player(pid)
	var full: float = p.shield
	var piece := _wear(pid, "couro_peitoral")
	check_eq(p.max_shield, int(full) + 2)
	check_eq(p.shield, full, "encheu ao vestir")
	p.shield = p.max_shield
	for i in 5:
		_send(pid, "armor.remove", {"slot": "peitoral"})
		check_eq(p.shield, full)
		_send(pid, "armor.equip", {"armor": piece.instance_id})
		check_eq(p.shield, full, "encheu na troca")
	_leave()


func test_gloves_trousers_and_helmet() -> void:
	var pid := _enter()
	var combat := _mod("combat")
	var world := _mod("world")
	var w: Dictionary = combat.weapon(pid)
	var bare: float = combat.raw_damage(pid, w)
	_wear(pid, "couro_luvas")
	check(combat.raw_damage(pid, w) > bare, "luvas sem efeito")
	check(combat.raw_damage(pid, w) <= bare * 1.0201, "luvas demais")
	var start: Vector2 = world.actor(pid).position
	world.shove(pid, Vector2(0, 10))
	var far := start.distance_to(world.actor(pid).position)
	world.actor(pid).position = start
	_wear(pid, "couro_calca")
	world.shove(pid, Vector2(0, 10))
	check(is_equal_approx(start.distance_to(world.actor(pid).position), far * 0.95), "calça sem efeito")
	_wear(pid, "couro_capacete")
	combat.player(pid).snare = 1.0
	combat._tick_player(pid, 0.98)
	check(is_zero_approx(combat.player(pid).snare), "capacete sem efeito")
	_leave()


func test_equip_refuses_bad_requests() -> void:
	var pid := _enter()
	var other := _enter()
	var theirs: Dictionary = _mod("armor").add_piece(other, "couro_luvas", "teste")
	check_eq(_send(pid, "armor.equip", {"armor": theirs.instance_id}).error, "not_owned")
	check_eq(_send(pid, "armor.equip", {"armor": 7}).error, "not_owned")
	check_eq(_send(pid, "armor.equip").error, "not_owned")
	check_eq(_send(pid, "armor.remove", {"slot": "rabo"}).error, "bad_slot")
	check_eq(_send(pid, "armor.hide_helmet", {"on": "sim"}).error, "bad_payload")
	check_eq(_send(pid, "armor.hide", {}).error, "bad_payload")
	_leave()


func test_shop() -> void:
	var pid := _enter(70)
	check_eq(_send(pid, "armor.buy", {"id": "ferro_luvas"}).error, "not_for_sale")
	check_eq(_send(pid, "armor.buy", {"id": "couro_rabo"}).error, "not_for_sale")
	check(_send(pid, "armor.buy", {"id": "couro_luvas"}).ok, "compra")
	check(_send(pid, "armor.buy", {"id": "couro_calca"}).ok, "compra")
	check_eq(_send(pid, "armor.buy", {"id": "couro_sapatos"}).error, "not_enough_coins")
	check_eq(_mod("shops").coins(pid), 10)
	check_eq(Armor.worn(_sheet(pid)), {}, "vestiu sozinha")
	_mod("character").add_coins(pid, 100)
	while _mod("armor").has_room(pid):
		_mod("armor").add_piece(pid, "couro_luvas", "teste")
	check_eq(_send(pid, "armor.buy", {"id": "couro_luvas"}).error, "armor_full")
	check_eq(_mod("shops").coins(pid), 110, "cobrou sem entregar")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.laboratorio)
	check_eq(_send(pid, "armor.buy", {"id": "couro_luvas"}).error, "too_far")
	_leave()


## A armadura muda o desenho de todos, em todas as folhas, e o capacete pode ser escondido.
func test_armor_is_drawn_on_everyone() -> void:
	var look := {}
	for slot: String in Armor.SLOTS:
		look[slot] = "ferro"
	for l in DataRegistry.list_defs("lineages"):
		var who := {"race": l.body, "lineage": l.id, "appearance": l.appearance}
		check(DataRegistry.has_def("armor_fit", l.id) == (CharacterComposer.own_sheet(who) != null), "encaixe de " + l.id)
		for make: Callable in [CharacterComposer.base_sheet, CharacterComposer.action_sheet]:
			var bare: Image = make.call(who).get_image()
			var clad: Image = make.call(who, look).get_image()
			check_eq(clad.get_size(), bare.get_size(), l.id)
			for row in 4:
				for col in int(bare.get_width() / 16.0):
					var cell := Rect2i(col * 16, row * 16, 16, 16)
					check(bare.get_region(cell).get_data() != clad.get_region(cell).get_data(), "%s sem armadura em %d,%d" % [l.id, col, row])


## Por cima da roupa do Ateliê também, sem mexer na folha guardada nem deixar cabelo fora do capacete.
func test_armor_over_casual_clothes() -> void:
	var l: Dictionary = DataRegistry.list_defs("lineages")[0]
	var casual := Casual.FIRST.duplicate()
	var who := {"race": l.body, "lineage": l.id, "appearance": l.appearance, "casual": casual}
	for piece: String in ["look_247", "look_172"]:
		check_eq(Casual.Compor.pecas()[piece].name, "Nenhum")
	for make: Callable in [CharacterComposer.base_sheet, CharacterComposer.action_sheet]:
		var bare: PackedByteArray = make.call(who).get_image().get_data()
		var clad: PackedByteArray = make.call(who, {"capacete": "ferro", "peitoral": "ferro"}).get_image().get_data()
		check(bare != clad, "a armadura não apareceu na roupa casual")
		check_eq(make.call(who).get_image().get_data(), bare, "a armadura ficou na folha guardada")
		var bald := {"race": l.body, "lineage": l.id, "appearance": l.appearance, "casual": casual.merged(Casual.NO_HAIR, true)}
		check_eq(make.call(bald, {"capacete": "ferro", "peitoral": "ferro"}).get_image().get_data(), clad, "cabelo por baixo do capacete")


func test_view_is_rebuilt_when_the_armor_changes() -> void:
	var pid := _enter()
	var root := Node2D.new()
	Engine.get_main_loop().root.get_child(-1).add_child(root)
	var view := PlayerView.create(pid, root)
	check(not view.is_outdated(), "refez à toa")
	_wear(pid, "couro_capacete")
	check(view.is_outdated(), "não viu a armadura")
	_send(pid, "armor.hide_helmet", {"on": true})
	check(not view.is_outdated(), "capacete escondido ainda aparece")
	check_eq(Armor.bonus(_sheet(pid)).defense, 1.0, "esconder tirou a defesa")
	_send(pid, "armor.hide", {"on": true})
	_wear(pid, "couro_calca")
	check_eq(Armor.look(_sheet(pid)), {}, "traje escondido ainda aparece")
	check(Armor.bonus(_sheet(pid)).defense > 1.0, "esconder tirou a defesa")
	root.free()
	_leave()


func test_panels() -> void:
	var pid := _enter(100)
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	var root: Node = Engine.get_main_loop().root.get_child(-1)
	var panel := ArmorPanel.new()
	root.add_child(panel)  # sem peça nenhuma
	for slot: String in Armor.SLOTS:
		panel.select_slot(slot)
	for i in 16:
		_mod("armor").add_piece(pid, "couro_luvas" if i % 2 == 0 else "zero_luvas", "teste")
	panel.select_slot("luvas")
	panel.turn_page(1)
	panel.select(Armor.owned(_sheet(pid))[15].instance_id)
	panel.wear()
	check_eq(Armor.worn(_sheet(pid)).luvas.def_id, "zero_luvas")
	panel.select(Armor.owned(_sheet(pid))[0].instance_id)
	panel.spin()
	panel.select(_sheet(pid).equipment.armor.luvas)
	panel.remove()
	check_eq(Armor.worn(_sheet(pid)), {})
	panel.free()
	var sheet_before := _sheet(pid).duplicate(true)
	var trial := ArmorPanel.trying("mata")
	root.add_child(trial)
	trial.free()
	check_eq(_sheet(pid), sheet_before, "a prova mexeu na ficha")
	var shop := ForgePanel.new()
	root.add_child(shop)
	shop.select("couro_calca")
	shop.free()
	_seq = GameSession._local_seq
	GameSession.local_player_id = before
	_leave()
