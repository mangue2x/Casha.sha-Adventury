extends TestCase
## Módulo 06: punhos permanentes, domínio dos punhos e classes de combate.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _progression(pid: String) -> Dictionary:
	return _mod("character").sheet(pid).progression


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem novo na vila, ao lado do Mestre de Lutas.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"}).ok, "ritual")
	_mod("world").enter_village(pid, "ardor", 5)
	_near_master(pid)
	_combat().tick(0.0)
	return pid


func _near_master(pid: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.mestre_lutas + Vector2i.DOWN)


## Leva para os arredores, sem criaturas, sem atributos e com o ataque parado.
func _go_out(pid: String) -> void:
	for a: String in _progression(pid).attributes:
		_progression(pid).attributes[a] = 0
	_mod("character").sheet(pid).identity.weapon_specialty = ""
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()


func _foe(pid: String, offset: Vector2) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy("golem", _mod("world").actor(pid).position + offset)]
	e.hp = 1000
	return e


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _give(pid: String, weapon: String) -> void:
	_progression(pid).level = 20
	_mod("forge").add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)


func test_master_is_reachable_in_every_village() -> void:
	for region: String in ["ardor", "sylvan"]:
		var m := VillageMap.generate(region, 7)
		var seen := m.reachable_from(VillageMap.SPAWN_CELL)
		check(seen.has(VillageMap.NPC_CELLS.mestre_lutas + Vector2i.DOWN), "sem caminho até o Mestre em " + region)


func test_fists_never_leave_the_player() -> void:
	var pid := _enter()
	var fists: Dictionary = _mod("forge").find(pid, "punhos")
	check_eq(_mod("forge").fusion.base_error(fists), "permanent")
	check_eq(_send(pid, "forge.buy", {"id": "punhos"}).get("error"), "too_far")
	_mod("forge").weapons(pid).erase(fists)
	check_eq(_combat().weapon(pid).id, "punhos", "sumiram")
	_give(pid, "espada")
	check_eq(_combat().weapon(pid).id, "espada")
	check(_send(pid, "combat.swap").ok, "não trocou")
	check_eq(_combat().weapon(pid).id, "punhos", "os punhos continuam no outro espaço")
	check(_send(pid, "combat.equip", {"weapon": "punhos", "slot": 0}).ok, "não tirou a espada")
	check(not _mod("forge").is_equipped(pid, _mod("forge").find(pid, "espada").instance_id), "a espada ficou presa")
	_leave()


func test_punches_are_free_and_can_win() -> void:
	var pid := _enter()
	_go_out(pid)
	var p: Dictionary = _combat().player(pid)
	p.alcoholism = 0.0
	var e := _foe(pid, Vector2(-14, 0))
	e.hp = 1
	_combat()._attack(pid, e)
	check_eq([e.state, p.alcoholism >= 0.0], [_combat().State.DEFEATED, true])
	check_eq(_combat().fists.points(pid), 1, "a vitória não contou para o domínio")
	check_eq(int(_progression(pid).mastery.get("punhos", 0)), 1)
	_leave()


func test_domain_levels_change_the_punches() -> void:
	var pid := _enter()
	_go_out(pid)
	var levels: Array = []
	for amount: int in [0, 39, 40, 120, 260, 500, 9000]:
		_combat().fists.store(pid).points = amount
		levels.append(_combat().fists.level(pid))
	check_eq(levels, [1, 1, 2, 3, 4, 5, 5])
	var w: Dictionary = _combat().weapon(pid)
	check_eq([w.combo, w.stun_chance, w.damage, w.range, w.finisher], [4.0, 12.0, 2.0, 28.0, 8.0])
	check(not DataRegistry.get_def("weapons", "punhos").has("combo"), "mudou o catálogo")
	# O oitavo soco seguido acerta também quem está atrás.
	var p: Dictionary = _combat().player(pid)
	var front := _foe(pid, Vector2(-14, 0))
	var behind := _foe(pid, Vector2(30, 0))
	for i in 7:
		p.since_attack = 0.3
		_combat()._attack(pid, front)
	check_eq(int(behind.hp), 1000)
	p.since_attack = 0.3
	_combat()._attack(pid, front)
	check(behind.hp < 1000, "a onda não saiu")
	_leave()


func test_lessons_cost_coins_and_run_out() -> void:
	var pid := _enter()
	check_eq(_send(pid, "combat.train_fists").get("error"), "not_enough_coins")
	_mod("character").add_coins(pid, 1000)
	for i in 4:
		check(_send(pid, "combat.train_fists").ok, "aula %d" % i)
	check_eq([_combat().fists.points(pid), _mod("shops").coins(pid)], [32, 920])
	check_eq(_send(pid, "combat.train_fists").get("error"), "no_lessons")
	_combat().fists.gain(pid, 8)
	check_eq(_combat().fists.lessons_left(pid), 4, "nível novo, aulas novas")
	_mod("world").actor(pid).position = VillageMap.center_of(VillageMap.SPAWN_CELL)
	check_eq(_send(pid, "combat.train_fists").get("error"), "too_far")
	_near_master(pid)
	_combat().fists.store(pid).points = 500
	check_eq(_send(pid, "combat.train_fists").get("error"), "max_level")
	_leave()


func test_expedition_with_fists_teaches() -> void:
	var pid := _enter()
	EventBus.expedition_completed.emit(pid, "ruinas_antigas")
	check_eq(_combat().fists.points(pid), 5)
	_give(pid, "espada")
	EventBus.expedition_completed.emit(pid, "ruinas_antigas")
	check_eq(_combat().fists.points(pid), 5, "contou com a espada na mão")
	_leave()


func test_class_choice_rules() -> void:
	var pid := _enter()
	check(not _combat().classes.asked(pid), "já veio com classe")
	_mod("world").actor(pid).position = VillageMap.center_of(VillageMap.SPAWN_CELL)
	check_eq(_send(pid, "combat.set_class", {"id": "ninja"}).get("error"), "unknown_class")
	check(_send(pid, "combat.set_class", {"id": "lutador"}).ok, "a primeira vale em toda a vila")
	check_eq(_send(pid, "combat.set_class", {"id": "mago"}).get("error"), "too_far")
	_near_master(pid)
	check_eq(_send(pid, "combat.set_class", {"id": "lutador"}).get("error"), "same_class")
	_progression(pid).mastery["punhos"] = 40
	check(_send(pid, "combat.set_class", {"id": "mago"}).ok, "não trocou")
	check_eq([_combat().classes.current(pid), int(_progression(pid).mastery.punhos)], ["mago", 40], "perdeu maestria")
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	check_eq(_send(pid, "combat.set_class", {"id": "lutador"}).get("error"), "not_in_city")
	_leave()


func test_class_bonus_needs_a_domain_weapon() -> void:
	var pid := _enter()
	_give(pid, "espada")
	_go_out(pid)
	var plain: float = _combat().raw_damage(pid, _combat().weapon(pid))
	var reach: float = _combat().weapon(pid).range
	_progression(pid)["combat_class"] = "espadachim"
	check(is_equal_approx(_combat().raw_damage(pid, _combat().weapon(pid)), plain * 1.1), "domínio")
	check(is_equal_approx(_combat().weapon(pid).range, reach * 1.15), "alcance")
	_progression(pid)["combat_class"] = "mago"
	check(is_equal_approx(_combat().raw_damage(pid, _combat().weapon(pid)), plain), "bônus fora do domínio")
	var defense: float = _combat()._stats(pid).defense
	_give(pid, "panela")
	_progression(pid)["combat_class"] = "guardiao"
	check(is_equal_approx(_combat()._stats(pid).defense, defense + 10.0), "defesa")
	_leave()


func test_every_class_has_weapons() -> void:
	check_eq(DataRegistry.list_defs("combat_classes").size(), 9)
	for c in DataRegistry.list_defs("combat_classes"):
		check(DataRegistry.list_defs("weapons").any(func(w: Dictionary) -> bool: return CombatClasses.in_domain(c, w)), c.id + " sem arma")


func test_master_panel_shows_every_tab() -> void:
	var pid: String = GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("world").enter_village(pid, "ardor", 5)
	_near_master(pid)
	var root: Node = (Engine.get_main_loop() as SceneTree).root.get_child(-1)
	var first := MasterPanel.open(true)
	root.add_child(first)
	check_eq(first.tabs.size(), 1)
	first.close()
	check(_combat().classes.asked(pid) and _combat().classes.current(pid) == "", "decidir depois")
	var panel := MasterPanel.open()
	root.add_child(panel)
	for id: String in panel.tabs:
		panel.show_tab(id)
		check(panel.tabs[id].call().size() > 0, "aba vazia: " + id)
		panel.turn(1)
	panel.show_tab("Classe")
	panel.choose("arqueiro")
	check_eq(_combat().classes.current(pid), "arqueiro")
	panel.close()
	_leave()
