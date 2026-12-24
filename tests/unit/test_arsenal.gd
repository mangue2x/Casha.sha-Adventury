extends TestCase
## Módulo 06: custo em Alcoolismo e efeitos próprios das armas do arsenal.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem nos arredores com a arma na mão, sem criaturas nem atributos.
func _enter(weapon: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.progression.level = 30
	for a: String in sheet.progression.attributes:
		sheet.progression.attributes[a] = 0
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("forge").add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _foe(pid: String, offset: Vector2, kind := "golem") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(kind, _mod("world").actor(pid).position + offset)]
	e.hp = 1000
	return e


## Anda só os tiros e as invocações: as criaturas ficam paradas.
func _fly(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		_combat().tricks.tick(0.05)
		_combat()._tick_shots(0.05)


func test_every_weapon_has_its_four_stats() -> void:
	for w in DataRegistry.list_defs("weapons"):
		check(float(w.cost) >= 0.0 and float(w.cost) <= 10.0, "%s gasta %s" % [w.id, w.cost])
		check(float(w.crit_pct) > 0.0 and float(w.crit_pct) <= 100.0, "%s sem crítico" % w.id)
		check(float(w.interval) > 0.0 and float(w.damage) > 0.0, "%s sem velocidade ou dano" % w.id)
		var text := ForgePanel.weapon_text(w)
		for stat: String in ["Dano ", "Velocidade ", "Crítico %d%%" % int(w.crit_pct), "Alcoolismo gasto %d" % int(w.cost)]:
			check(stat in text, "a ficha de %s não mostra %s" % [w.id, stat])


func test_attacks_spend_alcoholism_that_does_not_come_back_alone() -> void:
	var pid := _enter("pistola_pesada")
	var p: Dictionary = _combat().player(pid)
	_combat()._attack(pid, {})
	check_eq(p.alcoholism, p.max_alcoholism - 3.0)
	check(not p.has("energy"), "sobrou a energia separada")
	for i in 20:
		_combat().tick(0.05)
	check_eq(p.alcoholism, p.max_alcoholism - 3.0)
	_leave()


func test_one_attack_charges_once() -> void:
	for entry: Array in [["escopeta_de_energia", 6, 4.0], ["disparador_de_rajada", 3, 3.0], ["pistola_dupla", 2, 2.0]]:
		var pid := _enter(entry[0])
		_combat()._attack(pid, {})
		check_eq([_combat().shots.size(), _combat().player(pid).max_alcoholism - _combat().player(pid).alcoholism], [entry[1], entry[2]], entry[0])
		_leave()


func test_boomerang_hits_going_and_coming_back() -> void:
	var pid := _enter("bumerangue_de_madeira")
	var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(-70, 0))]
	_combat()._attack(pid, foes[0])
	_fly(0.6)
	var once: Array = foes.map(func(e: Dictionary) -> int: return int(e.hp))
	check(once.all(func(hp: int) -> bool: return hp < 1000), "não atravessou: " + str(once))
	_fly(3.0)
	check(foes[0].hp < once[0] and foes[1].hp < once[1], "não acertou na volta")
	check(_combat().shots.is_empty(), "não voltou para a mão")
	_leave()


func test_bouncing_and_chained_shots_find_others() -> void:
	for id: String in ["disco_arremessavel", "coco_voador", "disco_eletrico"]:
		var pid := _enter(id)
		_mod("world").map.blocked.clear()  # campo aberto: antes, uma árvore segurava o empurrão do último alvo
		var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(-64, 24)), _foe(pid, Vector2(-64, -24))]
		_combat()._attack(pid, foes[0])
		_fly(3.0)
		check_eq(foes.filter(func(e: Dictionary) -> bool: return e.hp < 1000).size(), 3, id)
		check(_combat().shots.is_empty(), id + " não parou")
		_leave()


func test_homing_shots_turn() -> void:
	var pid := _enter("joaninha_mecanica")
	var e := _foe(pid, Vector2(-60, 40))
	_mod("world").actor(pid).facing = "left"
	_combat()._attack(pid, {})
	_fly(1.5)
	check(e.hp < 1000, "não perseguiu")
	_leave()


func test_slow_hold_and_pull() -> void:
	var pid := _enter("travesseiro_encantado")
	var e := _foe(pid, Vector2(-14, 0))
	_combat()._attack(pid, e)
	check_eq(e.slow, 2.5)
	_leave()
	pid = _enter("carretel_encantado")
	e = _foe(pid, Vector2(-40, 0))
	_combat()._attack(pid, e)
	_fly(0.6)
	check(e.held > 0.0 and _combat()._speed(e) == 0.0, "não prendeu")
	_leave()
	pid = _enter("bussola_gravitacional")
	e = _foe(pid, Vector2(-40, 0))
	var other := _foe(pid, Vector2(-40, 44), "slime")
	_combat()._attack(pid, e)
	_fly(0.8)
	check(other.pos.distance_to(e.pos) < 30.0, "não puxou: %s" % other.pos.distance_to(e.pos))
	_leave()


func test_waves_reach_everyone_around() -> void:
	var pid := _enter("zabumba_de_guerra")
	var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(0, 30)), _foe(pid, Vector2(-30, 30))]
	_combat()._attack(pid, foes[0])
	check(foes.all(func(e: Dictionary) -> bool: return e.hp < 1000), "a onda não pegou todos")
	check(_combat().events.any(func(f: Dictionary) -> bool: return f.get("radius", 0.0) == 58.0), "sem anel na tela")
	_leave()


func test_summons_fight_alone_and_end() -> void:
	for id: String in ["torreta_de_bolso", "totem_da_floresta", "ovo_de_dragao_encantado", "marionete_arcana"]:
		var pid := _enter(id)
		var e := _foe(pid, Vector2(-50, 0))
		_combat()._attack(pid, e)
		check_eq([_combat().tricks.allies.size(), _combat().shots.size()], [1, 0], id)
		_fly(2.0)
		check(e.hp < 1000, id + " não atacou")
		_combat().player(pid).alcoholism = 100.0
		_combat()._attack(pid, e)
		check_eq(_combat().tricks.allies.size(), 1, id + " juntou duas")
		_fly(15.0)
		check(_combat().tricks.allies.is_empty(), id + " não acabou")
		_leave()


func test_shields_guard_and_reflect() -> void:
	var pid := _enter("tampa_de_panela")
	var guarded: float = _combat()._stats(pid).defense
	_send(pid, "combat.swap")
	check_eq(guarded - _combat()._stats(pid).defense, 10.0)
	_leave()
	pid = _enter("raquete_encantada")
	var e := _foe(pid, Vector2(-60, 0))
	var p: Dictionary = _combat().player(pid)
	var full: float = p.hp + p.shield
	_combat().shots.append({"pos": e.pos + Vector2(20, 0), "vel": Vector2(150, 0), "left": 170.0, "flown": 0.0, "owner": "",
		"weapon": {}, "damage": 4.0, "element": "fogo", "level": 1})
	_fly(1.5)
	check_eq(p.hp + p.shield, full, "o tiro acertou")
	check(e.hp < 1000, "não devolveu")
	_leave()


func test_quest_weapons_come_with_the_quest() -> void:
	var pid := _enter("adaga")
	var recipe := DataRegistry.get_def("recipes", "receita_pexera_de_seu_toin")
	check(not _mod("forge").knows(pid, recipe), "já sabia")
	_mod("character").sheet(pid).journal["quests"] = {recipe.quest: {"step": 3, "done": true}}
	check(_mod("forge").knows(pid, recipe), "quem já fez a missão também recebe")
	check(not _mod("forge").knows(pid, DataRegistry.get_def("recipes", "receita_adaga_do_beco")), "região fechada")
	_leave()


func test_chest_weapons_vary_in_rarity_and_kind() -> void:
	var pid := _enter("adaga")
	_mod("character").sheet(pid).progression.level = 12
	var rarities := {}
	var kinds := {}
	for i in 400:
		var w := DataRegistry.get_def("weapons", _combat().roll_weapon())
		rarities[w.rarity] = rarities.get(w.rarity, 0) + 1
		kinds[w.category] = true
		check(int(w.min_level) <= 12, "nível alto demais: " + w.id)
		check(w.id in WeaponStock.from("vila_inicial", "bau"), "não devia cair: " + w.id)
	check(kinds.size() >= 4, "poucos tipos: %d" % kinds.size())
	_mod("character").sheet(pid).progression.level = 1
	for i in 100:
		check(int(DataRegistry.get_def("weapons", _combat().roll_weapon()).min_level) <= 1, "nível 1")
	_leave()


## Personagem novo, só com os punhos, nos arredores.
func _begin(class_id := "", level := 1) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("character").sheet(pid).progression.level = level
	if class_id != "":
		_mod("character").sheet(pid).progression["combat_class"] = class_id
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	return pid


func test_first_weapon_goes_to_the_hand_only_once() -> void:
	var pid := _begin()
	check_eq(_combat().held(pid).def_id, "punhos")
	var first: Dictionary = _mod("forge").add_weapon(pid, "bastao_de_madeira", "achada")
	check_eq(_combat().held(pid).instance_id, first.instance_id, "não foi para a mão")
	check(_send(pid, "combat.swap").ok, "não trocou")
	check_eq(_combat().held(pid).def_id, "punhos", "os punhos saíram do outro espaço")
	check(_send(pid, "combat.equip", {"weapon": "punhos", "slot": 0}).ok, "não voltou aos punhos")
	_mod("forge").add_weapon(pid, "espada", "achada")
	check_eq(_combat().held(pid).def_id, "punhos", "desfez a escolha da pessoa")
	_leave()


func test_first_weapon_waits_for_the_level() -> void:
	var pid := _begin()
	_mod("forge").add_weapon(pid, "cetro_dos_primordiais", "fabrica")
	check_eq(_combat().held(pid).def_id, "punhos", "arma acima do nível")
	_mod("character").sheet(pid).progression.level = 26
	check_eq(_combat().held(pid).def_id, "cetro_dos_primordiais", "não subiu com o nível")
	_leave()


func test_fighters_keep_the_fists_in_hand() -> void:
	var pid := _begin("lutador")
	var w: Dictionary = _mod("forge").add_weapon(pid, "espada", "achada")
	check_eq(_combat().held(pid).def_id, "punhos")
	check(_mod("forge").is_equipped(pid, w.instance_id), "não ficou no outro espaço")
	_leave()


## Campanhas da v0.92.0 ficaram com armas esquecidas na bolsa: a da classe vai para a mão.
func test_forgotten_weapons_reach_the_hand() -> void:
	var pid := _begin("espadachim", 7)
	var sheet: Dictionary = _mod("character").sheet(pid)
	for id: String in ["rifle_enferrujado", "espada_curta"]:
		sheet.inventory.weapons.append({"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": id, "origin": "achada"})
	check_eq(_combat().held(pid).def_id, "espada_curta")
	_leave()


func test_chest_weapons_can_be_limited_by_region() -> void:
	var pid := _enter("adaga")
	_mod("character").sheet(pid).progression.level = 30
	_mod("world").travel_region("igarasselva")
	for i in 30:
		check(_combat().roll_weapon() in WeaponStock.from("igarasselva", "bau"), "arma de outra região")
	_leave()


func test_picked_weapon_goes_to_the_hand_only_when_chosen() -> void:
	var pid := _begin()
	var world: GameModule = _mod("world")
	world.map.features[VillageMap.cell_of(world.actor(pid).position)] = {"kind": "arma", "weapon": "espada", "used": false, "taken": []}
	_combat().tick(0.0)
	check_eq(_combat().held(pid).def_id, "punhos", "pegou sozinho")
	check(_send(pid, "combat.use").ok, "não pegou")
	check_eq(_combat().held(pid).def_id, "espada")
	_leave()


## Com os punhos na mão e as duas armas ocupadas, a do chão entra no lugar deles, e a
## que estava solta na bolsa fica no chão.
func test_floor_weapon_takes_the_place_of_the_fists() -> void:
	for own_class: String in ["", "lutador"]:
		var pid := _begin(own_class)
		var world: GameModule = _mod("world")
		var forge: GameModule = _mod("forge")
		forge.add_weapon(pid, "espada", "achada")
		forge.add_weapon(pid, "bastao_de_madeira", "achada")
		_send(pid, "combat.equip", {"weapon": "espada", "slot": 1})
		_send(pid, "combat.equip", {"weapon": "punhos", "slot": 0})
		if int(_combat().loadout(pid).active) == 1:
			_send(pid, "combat.swap")
		check_eq(_combat().held(pid).def_id, "punhos")
		world.map.features[VillageMap.cell_of(world.actor(pid).position)] = {"kind": "arma", "weapon": "adaga", "used": false, "taken": []}
		var r := _send(pid, "combat.use")
		check(r.ok, "recusou a troca: %s" % r)
		check_eq(_combat().held(pid).def_id, "adaga", "os punhos não saíram")
		check(forge.is_equipped(pid, forge.find(pid, "espada").instance_id), "tirou a do outro espaço")
		check(forge.find(pid, "bastao_de_madeira").is_empty(), "ficou com três armas")
		check(world.map.features.values().any(func(f: Dictionary) -> bool: return f.has("instance") and f.weapon == "bastao_de_madeira"), "a arma solta se perdeu")
		_leave()


## Escolher a outra arma na troca rápida tira os punhos do espaço deles.
## Um segundo par de punhos ocupa o lugar de uma arma, e não sobra nenhuma solta.
func test_second_pair_of_fists_does_not_break_the_swap() -> void:
	var pid := _enter("espada")
	_mod("forge").add_weapon(pid, "punhos", "compra")
	_send(pid, "combat.equip", {"weapon": "punhos", "slot": 0})
	var before: int = _mod("forge").weapons(pid).size()
	var w: Dictionary = _mod("forge").add_weapon(pid, "adaga", "compra")
	check_eq(_mod("forge").weapons(pid).size(), before)
	check(w in _mod("forge").weapons(pid), "a arma nova sumiu")
	check(not _mod("forge").find(pid, "punhos").is_empty(), "perdeu os punhos")
	_leave()


func test_quick_swap_replaces_the_fists() -> void:
	var pid := _begin()
	var forge: GameModule = _mod("forge")
	forge.add_weapon(pid, "espada", "achada")
	forge.add_weapon(pid, "bastao_de_madeira", "achada")
	_send(pid, "combat.equip", {"weapon": "espada", "slot": 0})
	_send(pid, "combat.equip", {"weapon": "punhos", "slot": 1})
	if int(_combat().loadout(pid).active) == 1:
		_send(pid, "combat.swap")
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	var box := WeaponSwap.new()
	Engine.get_main_loop().root.get_child(-1).add_child(box)
	box.pick(forge.find(pid, "bastao_de_madeira").instance_id)
	var names: Array = _combat().loadout(pid).weapons.map(func(id: String) -> String: return forge.find(pid, id).def_id)
	check_eq([_combat().held(pid).def_id, "espada" in names, "punhos" in names], ["bastao_de_madeira", true, false])
	GameSession.local_player_id = before
	_leave()


## Com uma arma só, dá para guardar os punhos, e eles voltam quando a pessoa quiser.
func test_fists_can_be_put_away() -> void:
	var pid := _begin()
	var forge: GameModule = _mod("forge")
	check_eq(_send(pid, "combat.put_away").get("error"), "nothing_else")
	var sword: Dictionary = forge.add_weapon(pid, "espada", "achada")
	check(_send(pid, "combat.put_away").ok, "não guardou")
	check_eq(_combat().loadout(pid).weapons, [sword.instance_id, sword.instance_id])
	_send(pid, "combat.swap")
	check_eq(_combat().held(pid).def_id, "espada", "caiu nos punhos")
	check_eq(WeaponSwap.choices(pid).size(), 2, "os punhos precisam poder voltar")
	var staff: Dictionary = forge.add_weapon(pid, "bastao_de_madeira", "achada")
	check(forge.is_equipped(pid, staff.instance_id) and forge.is_equipped(pid, sword.instance_id), "a segunda não ocupou o espaço livre")
	check(_send(pid, "combat.equip", {"weapon": "punhos", "slot": 0}).ok, "os punhos não voltaram")
	_leave()


func test_weapons_panel_equips_during_the_adventure() -> void:
	var pid := _begin()
	_mod("forge").add_weapon(pid, "espada", "achada")
	var other: Dictionary = _mod("forge").add_weapon(pid, "bastao_de_madeira", "achada")
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	var panel := WeaponsPanel.new()
	Engine.get_main_loop().root.get_child(-1).add_child(panel)
	check_eq(panel.compare_text(_combat().held(pid)), "", "comparou a arma da mão com ela mesma")
	check("Dano" in panel.compare_text(other), panel.compare_text(other))
	for i in WeaponsPanel.ORDERS.size():
		panel.turn_order()
		check_eq(panel._sorted().size(), _mod("forge").weapons(pid).size(), "a ordem perdeu uma arma")
	panel.select(other.instance_id)
	panel.equip(1)
	check_eq(_combat().loadout(pid).weapons[1], other.instance_id)
	panel.free()
	GameSession.local_player_id = before
	_leave()


## Aventura nova: só os punhos, em qualquer classe de origem.
func test_new_hero_starts_with_fists_only() -> void:
	for lineage: String in DataRegistry.list_ids("lineages"):
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
		_mod("world").enter_village(pid, "ardor", 5)
		_combat().tick(0.0)
		check_eq(_mod("forge").weapons(pid).map(func(w: Dictionary) -> String: return w.def_id), ["punhos"], lineage)
		check_eq(_combat().held(pid).def_id, "punhos", lineage)
		check_eq(WeaponSwap.choices(pid).size(), 1, lineage)
		_leave()


## No meio da luta, o menu rápido mostra só as duas armas; os punhos, só se ocuparem um espaço.
func test_quick_swap_during_the_fight() -> void:
	var pid := _enter("espada")
	var forge := _mod("forge")
	forge.add_weapon(pid, "adaga", "bau")
	_mod("character").sheet(pid).progression.level = 1
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	_foe(pid, Vector2(40, 0))
	check_eq(WeaponSwap.choices(pid).map(func(w: Dictionary) -> String: return w.def_id), ["espada", "adaga"])
	for id: String in ["adaga", "espada", "adaga"]:
		var panel := WeaponSwap.new()
		Engine.get_main_loop().root.get_child(-1).add_child(panel)
		panel.pick(forge.find(pid, id).instance_id)
		panel.free()
		check_eq(_combat().held(pid).def_id, id)
	GameSession.submit_intent("combat.equip", {"weapon": "punhos", "slot": 0})
	check_eq(WeaponSwap.choices(pid).size(), 3, "com os punhos na mão, as duas armas seguem à vista")
	_mod("character").sheet(pid).progression.level = 0
	check_eq(WeaponSwap.choices(pid).filter(func(w: Dictionary) -> bool: return int(forge.stats(w).min_level) > 0).size(), 0, "mostrou arma de nível maior")
	GameSession.local_player_id = before
	_leave()


func test_allies_travel_to_the_friend() -> void:
	var pid := _enter("torreta_de_bolso")
	_combat()._attack(pid, {})
	var state: Dictionary = _combat().net_state()
	_combat().tricks.reset()
	_combat().tricks.net_apply(state.allies)
	check_eq([_combat().tricks.allies.size(), _combat().tricks.allies[0].weapon.id], [1, "torreta_de_bolso"])
	_combat().tricks.reset()
	_leave()
