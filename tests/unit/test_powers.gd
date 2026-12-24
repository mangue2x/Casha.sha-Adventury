extends TestCase
## Módulo 06: os sete Poderes de Raça.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _new_hero(lineage: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.progression.level = 20
	for a: String in sheet.progression.attributes:
		sheet.progression.attributes[a] = 0
	return pid


## Personagem nos arredores, sem criaturas e sem atacar sozinho.
func _enter(lineage: String) -> String:
	var pid := _new_hero(lineage)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").rng.seed = 3
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()
	_mod("combat").player(pid).cooldown = 1.0e6
	return pid


func _join(lineage: String, near: String) -> String:
	var pid := _new_hero(lineage)
	_mod("world").add_actor(pid)
	_mod("world").actor(pid).position = _pos(near)
	_mod("combat").tick(0.0)
	_mod("combat").player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_mod("world").tick(0.05)
		_mod("alchemy").tick(0.05)
		_mod("combat").tick(0.05)


func _p(pid: String) -> Dictionary:
	return _mod("combat").player(pid)


func _pos(pid: String) -> Vector2:
	return _mod("world").actor(pid).position


func _hit(pid: String, damage: float) -> void:
	_p(pid).grace = 0.0
	_mod("combat")._hurt_player(pid, 1, damage, "")


func test_cry_passes_the_crit_cap_then_recharges() -> void:
	var pid := _enter("crianca")
	_mod("character").sheet(pid).progression.attributes.des = 80
	var eid: String = _mod("combat").spawn_enemy("slime", _pos(pid) + Vector2(-20, 0))
	check(_send(pid, "combat.power").ok, "não usou")
	check(_mod("combat").enemies[eid].pos.x < _pos(pid).x - 40.0, "não empurrou")
	check_eq(_mod("combat")._stats(pid).crit_pct, 90.0)
	_mod("combat").enemies.clear()
	check_eq(_send(pid, "combat.power").get("error"), "active")
	_run(4.8)
	check_eq(_p(pid).power, "choro", "acabou cedo")
	_run(0.3)
	check_eq(_p(pid).power, "")
	check_eq(_mod("combat")._stats(pid).crit_pct, 50.0)
	check_eq(_send(pid, "combat.power").get("error"), "cooldown")
	_run(30.1)
	check(_send(pid, "combat.power").ok, "não recarregou")
	_leave()


func test_robot_has_its_own_life() -> void:
	var pid := _enter("mendigo")
	var full: float = _p(pid).max_hp
	_p(pid).hp = 3.0
	_send(pid, "combat.power")
	check_eq([_p(pid).hp, float(_p(pid).max_hp)], [full * 4.0, full * 4.0])
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 2.5), "dano do robô")
	_run(10.1)
	check_eq([_p(pid).hp, float(_p(pid).max_hp)], [3.0, full], "vida de antes")
	_run(30.1)
	_send(pid, "combat.power")
	_hit(pid, 1000.0)
	check(not _p(pid).down, "caiu com o robô")
	check_eq([_p(pid).hp, _p(pid).power], [2.0, ""], "volta com 1 coração")
	_hit(pid, 1000.0)
	check(_p(pid).down, "sem robô, cai")
	_leave()


func test_robot_body_grows_and_goes_back() -> void:
	var pid := _enter("mendigo")
	var world := _mod("world")
	var combat := _mod("combat")
	var small: Vector2 = world.actor(pid).body
	var head := _pos(pid) + Vector2(0, -30)
	_send(pid, "combat.power")
	_run(0.1)
	check_eq(world.actor(pid).body, small, "cresceu antes da montagem")
	check(not combat.touches(pid, head, 0.0), "golpe no alto acertou o Mendigo")
	_run(0.6)
	check_eq(world.actor(pid).body, Vector2(12, 5), "corpo do robô")
	check(combat.touches(pid, head, 0.0), "golpe no alto não acertou o robô")
	check(not combat.touches(pid, _pos(pid) + Vector2(-30, 0), 0.0), "acertou longe do robô")
	# Entre duas paredes o robô não cabe: o corpo fica pequeno e ele ainda anda.
	var cell := VillageMap.cell_of(_pos(pid))
	var added: Array[Vector2i] = []
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		if not world.map.blocked.has(cell + side):
			world.map.blocked[cell + side] = true
			added.append(cell + side)
	world.actor(pid).position = VillageMap.center_of(cell)
	_run(0.1)
	check_eq(world.actor(pid).body, small, "cresceu sem espaço")
	for side in added:
		world.map.blocked.erase(side)
	_run(0.1)
	check_eq(world.actor(pid).body, Vector2(12, 5), "não cresceu ao caber")
	_run(10.0)
	check_eq(world.actor(pid).body, small, "não voltou ao tamanho de antes")
	_leave()


func test_overtime_doubles_shots_then_tires() -> void:
	var pid := _enter("clt")
	ModuleRegistry.get_module("forge").add_weapon(pid, "besta", "compra")
	check(_send(pid, "combat.equip", {"weapon": "besta", "slot": 0}).ok, "besta")
	_mod("combat").spawn_enemy("slime", _pos(pid) + Vector2(-60, 0))
	_send(pid, "combat.power")
	_p(pid).cooldown = 1.0e6
	var target: Dictionary = _mod("combat").enemies.values()[0]
	_mod("combat")._attack(pid, target)
	check_eq(_mod("combat").shots.size(), 1, "dobrou antes de a ligação acabar")
	_mod("combat").shots.clear()
	_p(pid).cooldown = 1.0e6
	_run(1.7)
	check(_p(pid).power_left > 4.5, "a ligação gastou o tempo do poder")
	var before: float = _p(pid).alcoholism
	_mod("combat")._attack(pid, target)
	check_eq(_mod("combat").shots.size(), 2, "disparo em dobro")
	check_eq(before - _p(pid).alcoholism, float(_mod("combat").weapon(pid).cost), "gastou em dobro")
	_mod("combat").enemies.clear()
	_p(pid).cooldown = 1.0e6
	_run(5.1)
	check_eq(_p(pid).after, "hora_extra")
	check_eq(_mod("combat").speed_pct(pid), -20.0)
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 0.85), "fadiga no dano")
	_run(29.0)
	check_eq(_mod("combat").speed_pct(pid), -20.0, "fadiga acabou cedo")
	_run(1.2)
	check_eq(_mod("combat").speed_pct(pid), 0.0, "fadiga não acabou")
	_leave()


func test_hexu_is_immune_and_leaves_a_hangover() -> void:
	var pid := _enter("taroba")
	_send(pid, "combat.power")
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 2.8), "150% com 20% de vantagem")
	_mod("character").sheet(pid).progression.attributes.esp = 10
	check(is_equal_approx(_mod("character").stats(pid).power_mult, 1.4), "2% por Espírito")
	_mod("character").sheet(pid).progression.attributes.esp = 0
	_hit(pid, 1000.0)
	check_eq(_p(pid).hp, float(_p(pid).max_hp), "levou dano")
	_run(1.3)
	check_eq(_mod("world").actor(pid).body, Vector2(12, 5), "corpo do Hexu")
	_run(8.8)
	check_eq(_mod("world").actor(pid).body, Vector2(5, 3), "corpo de antes")
	check_eq(_mod("combat")._powers.mod(_p(pid), "defense_pct"), -30.0)
	check_eq(_mod("combat").speed_pct(pid), -20.0)
	_run(6.1)
	check_eq(_mod("combat").speed_pct(pid), 0.0, "ressaca não acabou")
	check(_p(pid).power_rest > 20.0, "a recarga corre junto")
	_leave()


func test_stampede_adds_speed_and_pushes() -> void:
	var pid := _enter("peludinho")
	var eid: String = _mod("combat").spawn_enemy("slime", _pos(pid) + Vector2(-12, 0))
	_send(pid, "combat.power")
	_run(0.2)
	var a: Dictionary = _mod("world").actor(pid)
	check(is_equal_approx(a.speed_factor * a.boost, 1.65), "movimento %f" % (a.speed_factor * a.boost))
	check(_mod("combat").enemies[eid].pos.distance_to(_pos(pid)) > 20.0, "não empurrou")
	_leave()


func test_stampede_shapes() -> void:
	var expected := {"lobisomem": [2.05, 2.0, 0.67], "gorila": [1.85, 1.8, 0.62], "sapo": [1.35, 0.7, 1.43]}
	for shape: String in expected:
		var pid := _enter("peludinho")
		_mod("combat").enemies.clear()
		_send(pid, "combat.power")
		check(_p(pid).shape in expected, "não sorteou")
		_p(pid).shape = shape
		_run(0.9)
		var a: Dictionary = _mod("world").actor(pid)
		check(is_equal_approx(a.speed_factor * a.boost, expected[shape][0]), "movimento %s %f" % [shape, a.speed_factor * a.boost])
		check(is_equal_approx(_mod("combat").damage_mult(pid, false), expected[shape][1]), "dano " + shape)
		check(is_equal_approx(1.0 + _mod("combat")._powers.mod(_p(pid), "taken_pct") / 100.0, expected[shape][2]), "dano recebido " + shape)
		_run(9.2)
		check(is_equal_approx(_mod("combat").damage_mult(pid, false), 1.0), "não voltou ao normal")
		check_eq(_mod("world").actor(pid).body, Vector2(5, 3), "corpo de antes")
		_leave()


## Cada forma bate do seu jeito, com qualquer arma, e com o dano por segundo dela.
func test_stampede_attacks() -> void:
	var reach := {"lobisomem": 30.0, "gorila": 30.0, "sapo": 52.0}
	for shape: String in reach:
		var pid := _enter("peludinho")
		var combat := _mod("combat")
		combat.enemies.clear()
		var plain: Dictionary = combat._striking_weapon(pid)
		_send(pid, "combat.power")
		_p(pid).shape = shape
		check(not combat._striking_weapon(pid).has("beast"), "a corrida ainda usa a arma")
		_run(0.9)
		var w: Dictionary = combat._striking_weapon(pid)
		check_eq(w.beast, shape, "golpes da forma")
		check_eq(w.kind, "corpo", shape)
		check(is_equal_approx(w.part / w.interval, 1.0 / plain.interval), "dano por segundo " + shape)
		var gun: Dictionary = RacePowers.beast(_p(pid), DataRegistry.get_def("weapons", "escopeta"))
		check(is_equal_approx(gun.part / gun.interval, 5.0 / 1.1), "os cinco tiros da escopeta contam")
		check(is_equal_approx(gun.cost / gun.interval, 4.0 / 1.1), "o Alcoolismo por segundo não muda")
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("golem", _pos(pid) + Vector2(reach[shape], 0))]
		foe.merge({"hp": 500, "max_hp": 500}, true)
		combat._attack(pid, foe)
		check(foe.hp < 500, "não acertou de " + shape)
		var told: Array = combat.events.filter(func(f: Dictionary) -> bool: return f.type == "move")
		check_eq(told.size(), 1, "sem o fato do golpe")
		_run(9.5)
		check(not combat._striking_weapon(pid).has("beast"), "não devolveu a arma")
		_leave()


func test_stampede_odds() -> void:
	var forms: Dictionary = RacePowers.def("estouro").forms
	var count := {"lobisomem": 0, "gorila": 0, "sapo": 0}
	for i in 100:
		count[RacePowers.roll_shape(forms, i + 0.5)] += 1
	check_eq(count, {"lobisomem": 30, "gorila": 50, "sapo": 20})


func test_summon_heals_raises_and_saves_once() -> void:
	var pid := _enter("mariapolus")
	var friend := _join("clt", pid)
	_p(friend).down = true
	_p(friend).hp = 0.0
	_mod("world").set_frozen(friend, true)
	_send(pid, "combat.power")
	_run(0.1)
	check(not _p(friend).down, "não levantou o aliado")
	_p(friend).hp = 1.0
	_p(pid).hp = 1.0
	_run(2.0)
	check(is_equal_approx(_p(friend).hp, 3.5), "cura de 1 coração com 25%% a mais: %f" % _p(friend).hp)
	check(is_equal_approx(_p(pid).hp, 3.75), "cura própria e bênção: %f" % _p(pid).hp)
	_hit(pid, 1000.0)
	check(not _p(pid).down, "caiu dentro das runas")
	check_eq(_p(pid).hp, 4.0, "2 corações")
	_hit(pid, 1000.0)
	check(_p(pid).down, "só uma vez por expedição")
	check(_p(pid).power_rest > 59.0, "recarga de 60 s")
	_mod("world").remove_actor(friend)
	_leave()


func test_light_hand_copies_an_ally() -> void:
	var pid := _enter("ratao")
	_send(pid, "combat.power")
	check(_p(pid).power not in ["", "mao_leve"], "sozinho, sorteia um poder")
	check(_p(pid).copied, "marca de copiado")
	for i in 200:
		check(_mod("combat")._powers._last_of_allies(pid)[1] != "mao_leve", "sorteou o próprio poder")
	_leave()
	pid = _enter("ratao")
	var friend := _join("clt", pid)
	_send(friend, "combat.power")
	check_eq(_send(pid, "combat.power").changes.power, "hora_extra")
	check_eq(_p(pid).copied_from, friend, "de quem copiou")
	_run(1.7)  # a ligação
	check(is_equal_approx(_mod("combat")._powers.mod(_p(pid), "twin"), 0.7), "70% da força")
	_run(5.1)
	check_eq(_p(pid).after, "hora_extra", "leva o cansaço junto")
	check(_p(pid).power_rest > 29.0 and _p(pid).power_rest <= 30.0, "recarga do Ratão")
	_mod("world").remove_actor(friend)
	_leave()


func test_powers_need_a_standing_hero_in_the_world() -> void:
	check_eq(_send(_new_hero("clt"), "combat.power").get("error"), "not_in_world")
	var pid := _enter("clt")
	_hit(pid, 1000.0)
	check_eq(_send(pid, "combat.power").get("error"), "down")
	_leave()


func test_brega_funk_has_sound() -> void:
	var wav := BregaFunk.compose()
	check(wav.get_length() > 3.0, "curto demais")
	var loud := 0
	for i in wav.data.size():
		loud += int(absi(wav.data.decode_s8(i)) > 20)
	check(loud > wav.data.size() / 10.0, "quase mudo: %d" % loud)
