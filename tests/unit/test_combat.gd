extends TestCase
## Módulo 06: arredores, ataque, criaturas, experiência e derrota.

var _seq := 0


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


func _sheet(pid: String) -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Jogador nos arredores, segurando o ataque, sem as criaturas do mapa e com a
## arma pedida.
func _enter(weapon := "espada", level := 10) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_sheet(pid).progression.level = level  # 10 libera as armas da vila
	_world().enter_village(pid, "ardor", 99)
	_world().travel_to("arredores")
	_combat().rng.seed = 7
	_combat().tick(0.0)
	_combat().enemies.clear()
	_forge().add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	_combat().player(pid).attacking = true
	return pid


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		_world().tick(0.05)
		_combat().tick(0.05)


func _leave() -> void:
	_world().leave()
	_combat().tick(0.0)


func test_wild_map_is_deterministic_and_reachable() -> void:
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		for s in 40:
			var m := WildMap.generate(region, s)
			check_eq(m.enemy_cells, WildMap.generate(region, s).enemy_cells)
			check_eq(m.enemy_cells.size(), WildMap.ENEMIES, "%s seed %d" % [region, s])
			var seen := m.reachable_from(m.spawn)
			check(seen.has(m.exits.vila), "%s seed %d: saída inalcançável" % [region, s])
			var entry: Vector2i = m.exits.vila
			var approach := Rect2i(entry - Vector2i(3, 4), Vector2i(7, 9))
			var bar := Rect2i(m.bar.cell, Vector2i(m.bar.size) + Vector2i.DOWN)
			check(not approach.intersects(bar), "%s seed %d: fachada do bar sobre a saída" % [region, s])
			for cell in m.enemy_cells:
				check(seen.has(cell), "%s seed %d: criatura presa" % [region, s])


func test_village_gate_leads_out_and_back() -> void:
	for s in 60:
		var m := VillageMap.generate("ardor", s)
		check(m.reachable_from(m.spawn).has(VillageMap.GATE_CELL), "portão inalcançável, seed %d" % s)
	var pid := _enter()
	check_eq(_send(pid, "world.travel", {"to": "arredores"}).get("error"), "too_far")
	check_eq(_send(pid, "world.travel", {"to": "salao"}).get("error"), "too_far")
	_world().actor(pid).position = VillageMap.center_of(WildMap.ENTRY_CELL + Vector2i.LEFT)
	check(_send(pid, "world.travel", {"to": "vila"}).ok, "não voltou para a vila")
	check_eq(_world().map.area, "vila")
	_leave()


func test_every_weapon_defeats_an_enemy_and_gives_xp() -> void:
	for w in DataRegistry.list_ids("weapons"):
		var pid := _enter(w, 30)
		var reach := float(DataRegistry.get_def("weapons", w).range)
		var eid: String = _combat().spawn_enemy("slime", _pos(pid) + Vector2(-minf(reach, 60.0) * 0.8, 0))
		var e: Dictionary = _combat().enemies[eid]
		# O Ritual sorteia a força: com pouca, a Almofada da Vovó passa de 8 s.
		for i in 16:
			if e.state != _combat().State.DEFEATED:
				_run(1.0)
		check_eq(e.state, _combat().State.DEFEATED, w)
		var p: Dictionary = _sheet(pid).progression
		check(int(p.xp) >= 20 or int(p.level) > 10, w + " não deu experiência")
		check_eq(int(p.mastery.get(DataRegistry.get_def("weapons", w).category, 0)), 1, w)
		_leave()


func test_no_attack_through_trees_or_out_of_range() -> void:
	var pid := _enter("besta")
	var far: String = _combat().spawn_enemy("slime", _pos(pid) + Vector2(-160, 0))
	check(_combat()._pick_target(pid).is_empty(), "mirou fora do alcance")
	_combat().enemies.erase(far)
	var cell := VillageMap.cell_of(_pos(pid))
	_world().map.blocked[cell + Vector2i(-2, 0)] = true
	_combat().spawn_enemy("slime", VillageMap.center_of(cell + Vector2i(-4, 0)))
	check(_combat()._pick_target(pid).is_empty(), "mirou através da parede")
	_leave()


func test_target_priority() -> void:
	var pid := _enter()
	var near: String = _combat().spawn_enemy("slime", _pos(pid) + Vector2(-10, 0))
	var other: String = _combat().spawn_enemy("slime", _pos(pid) + Vector2(-20, 0))
	check_eq(_combat()._pick_target(pid).id, near)
	_combat().enemies[other].state = _combat().State.PREPARE
	_combat().enemies[other].target = pid
	check_eq(_combat()._pick_target(pid).id, other, "ameaça imediata vem antes")
	check(_send(pid, "combat.target", {"id": near}).ok, "não escolheu o alvo")
	check_eq(_combat()._pick_target(pid).id, near, "alvo escolhido vem antes de tudo")
	check_eq(_send(pid, "combat.target", {"id": "ent_x"}).get("error"), "unknown_target")
	_leave()


func test_every_enemy_can_hurt() -> void:
	for type in DataRegistry.list_ids("enemies"):
		if DataRegistry.get_def("enemies", type).behavior == Training.DUMMY:
			continue  # o boneco só apanha
		var pid := _enter()
		var eid: String = _combat().spawn_enemy(type, _pos(pid) + Vector2(-45, 0))
		_combat().enemies[eid].hp = 100000
		var lowest := 1.0e9
		var full: float = _combat().player(pid).max_hp + _combat().player(pid).max_shield
		for i in 500:  # a esquiva da sorte e os empurrões atrasam alguns
			_run(0.05)
			lowest = minf(lowest, _combat().player(pid).hp + _combat().player(pid).shield)
			if lowest < full:
				break
		check(lowest < full, type + " não causou dano")
		_leave()


func test_dodge_avoids_damage() -> void:
	var pid := _enter()
	var full: float = _combat().player(pid).hp
	_send(pid, "world.dodge")
	_combat()._hurt_player(pid, 1, 50.0, "")
	check_eq(_combat().player(pid).shield, float(_combat().player(pid).max_shield), "esquiva não poupou o escudo")
	check_eq(_combat().player(pid).hp, full, "esquiva não evitou o dano")
	_run(1.0)
	_combat()._hurt_player(pid, 1, 50.0, "")
	check(_combat().player(pid).hp < full, "dano não aplicado")
	_leave()


func test_shield_takes_damage_first_and_comes_back() -> void:
	var pid := _enter()
	var p: Dictionary = _combat().player(pid)
	var full: float = p.max_shield
	_sheet(pid).identity.bonus.resistance_pct = 0
	_combat()._hurt_player(pid, 1, full - 1.0, "")
	check_eq([p.shield, p.hp], [1.0, float(p.max_hp)], "o escudo vem antes da vida")
	p.grace = 0.0
	_combat()._hurt_player(pid, 1, 3.0, "")
	check_eq([p.shield, p.hp], [0.0, p.max_hp - 2.0], "o resto do golpe passa para a vida")
	_run(4.5)
	check_eq(p.shield, 0.0, "recarregou cedo demais")
	_run(1.6)
	check(p.shield > 1.0 and p.shield < 3.0, "recarga de 1 escudo por segundo: %s" % p.shield)
	_run(6.0)
	check_eq([p.shield, p.hp], [full, p.max_hp - 2.0], "a vida não volta sozinha")
	_leave()


func test_shots_spend_alcoholism() -> void:
	var pid := _enter("besta")
	var p: Dictionary = _combat().player(pid)
	var eid: String = _combat().spawn_enemy("golem", _pos(pid) + Vector2(-70, 0))
	_combat().enemies[eid].hp = 100000
	_combat().tick(0.05)
	check_eq([_combat().shots.size(), p.alcoholism], [1, p.max_alcoholism - 2.0], "o tiro custa 2")
	_combat().shots.clear()
	p.alcoholism = 1.0
	p.cooldown = 0.0
	_combat().enemies[eid].pos = _pos(pid) + Vector2(-20, 0)
	_combat().tick(0.05)
	check(_combat().shots.is_empty() and _combat().enemies[eid].hp < 100000, "sem Alcoolismo deveria dar coronhada")
	check_eq(p.alcoholism, 1.0)
	_combat().enemies[eid].hp = 1
	p.cooldown = 0.0
	_combat().tick(0.05)
	check_eq(p.alcoholism, 16.0, "a criatura vencida devolve Alcoolismo")
	_leave()


func test_defeat_returns_to_village_without_loss() -> void:
	var pid := _enter()
	check_eq(_send(pid, "combat.recover").get("error"), "not_down")
	_sheet(pid).progression.xp = 33
	_combat()._hurt_player(pid, 1, 100000.0, "")
	check(_combat().player(pid).down, "deveria ter caído")
	check_eq(_send(pid, "world.dodge").get("error"), "down")
	check(_send(pid, "combat.recover").ok, "não levantou")
	_combat().tick(0.0)
	check_eq(_world().map.area, "vila")
	check_eq(int(_sheet(pid).progression.xp), 33)
	check_eq(int(_combat().player(pid).hp), _combat().player(pid).max_hp)
	_leave()


func test_swap_and_equip() -> void:
	var pid := _enter("varinha")
	check_eq(_combat().weapon(pid).id, "varinha")
	var second: String = _combat().loadout(pid).weapons[1]
	check(_send(pid, "combat.swap").ok, "não trocou")
	check_eq(_combat().held(pid).instance_id, second)
	_send(pid, "combat.equip", {"weapon": "varinha", "slot": 1})
	check_eq(_combat().loadout(pid).weapons, [second, _forge().find(pid, "varinha").instance_id], "repetir a arma deveria inverter os espaços")
	check_eq(_send(pid, "combat.equip", {"weapon": "rifle", "slot": 0}).get("error"), "not_owned")
	_forge().add_weapon(pid, "lancador", "compra")
	_forge().add_weapon(pid, "besta", "compra")
	_sheet(pid).progression.level = 1
	check_eq(_send(pid, "combat.equip", {"weapon": "lancador", "slot": 0}).get("error"), "level_too_low")
	check_eq(_send(pid, "combat.equip", {"weapon": "bazuca", "slot": 0}).get("error"), "unknown_weapon")
	check_eq(_send(pid, "combat.equip", {"weapon": "besta", "slot": 5}).get("error"), "bad_slot")
	_leave()


func test_scene_goes_out_fights_and_recovers() -> void:
	_scene_with_weapons(0)


func test_scene_shows_the_second_third_of_weapons() -> void:
	_scene_with_weapons(1)


func test_scene_shows_the_last_third_of_weapons() -> void:
	_scene_with_weapons(2)


## O passeio inteiro com um terço das armas; os três juntos passam por todas.
func _scene_with_weapons(third: int) -> void:
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	character.sheet(pid).progression.level = 30
	save.campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	_world().actor(pid).position = VillageMap.center_of(VillageMap.GATE_CELL + Vector2i.RIGHT)
	scene.interact()
	scene._process(0.016)
	check_eq(_world().map.area, "arredores")
	check(_combat().enemies.size() == WildMap.ENEMIES, "arredores sem criaturas")
	var weapons := DataRegistry.list_ids("weapons")
	for n in range(third, weapons.size(), 3):
		var w: String = weapons[n]
		_forge().add_weapon(pid, w, "compra")
		GameSession.submit_intent("combat.equip", {"weapon": w, "slot": 0})
		_combat().enemies.clear()
		_combat().spawn_enemy("morcego", _world().actor(pid).position + Vector2(-20, 0))
		for i in 60:
			_combat().player(pid).grace = 1.0  # quem cai no mesmo instante do golpe solta a arma
			scene._process(0.05)
			if _combat().player(pid).since_attack == 0.0:
				check(scene._player.held.visible, "arma invisível no ataque")
				check_eq(scene._player.held.frame, int(_combat().weapon(pid).strike_frame), w)
	_combat().player(pid).grace = 0.0
	_combat()._hurt_player(pid, 1, 100000.0, "")
	scene._process(0.016)
	check(scene.defeat_panel != null, "sem tela de derrota")
	scene.recover()
	scene._process(0.016)
	check(scene.defeat_panel == null and _world().map.area == "vila", "não acordou na vila")
	scene.free()
	character.unload_all()
