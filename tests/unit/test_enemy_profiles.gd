extends TestCase
## Módulo 06: perfis dos inimigos, vez de atacar e avisos.

const STEP := 1.0 / 30.0

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _world() -> GameModule:
	return _mod("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Um herói no meio da sala do chefe, sem caixas e com as salas já vencidas.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_world().enter_village(pid, "ardor", 5)
	_world().start_expedition("ruinas_fumaca", 5)
	_combat().rng.seed = 11
	_combat().tick(0.0)
	_world().map.apply_crates({})
	for room in _world().map.rooms:
		room.cleared = true
		if room.last:
			_world().actor(pid).position = VillageMap.center_of(room.rect.get_center())
	_combat().enemies.clear()
	return pid


func _leave() -> void:
	_world().leave()
	_combat().tick(0.0)


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _spawn(type: String, at: Vector2, state := -1) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, at)]
	_combat()._set_state(e, _combat().State.CHASE if state < 0 else state)
	return e


func _step(pid: String, times := 1) -> void:
	for i in times:
		_combat().player(pid).merge({"hp": 1000.0, "snare": 0.0}, true)
		_combat().tick(STEP)


func test_every_profile_is_used_and_known() -> void:
	check_eq(EnemyProfiles.problems(), PackedStringArray())
	var used := {}
	for def in DataRegistry.list_defs("enemies"):
		used[def.get("profile", "")] = true
		if def.behavior == "chefe":
			check(not def.has("profile"), "%s é chefe e tem perfil" % def.id)
	check_eq(DataRegistry.list_ids("enemy_profiles").size(), 10)
	for id: String in DataRegistry.list_ids("enemy_profiles"):
		check(used.has(id), "ninguém é " + id)


## Golpe de um coração ou mais avisa por pelo menos 0,6 s; nenhum, por menos de 0,4.
func test_strong_hits_warn_for_longer() -> void:
	for def in DataRegistry.list_defs("enemies"):
		var blows: Array = def.get("moves", [def])
		for m: Dictionary in blows:
			var time := float(m.get("windup", def.windup))
			check(time >= DungeonDifficulty.MIN_WINDUP, "%s avisa por %.2f" % [def.id, time])
			if float(def.damage) * float(m.get("mult", 1.0)) >= 2.0 and m.get("kind", "") not in ["cura", "teleporte"]:
				check(time >= 0.6, "%s é forte e avisa por %.2f" % [def.id, time])


func test_common_creatures_take_turns() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var foes: Array = []
	for i in 7:
		foes.append(_spawn(["slime", "golem"][i % 2], _pos(pid) + Vector2.from_angle(i) * 46.0))
	var most := 0
	for i in 240:
		_step(pid)
		most = maxi(most, foes.filter(func(e: Dictionary) -> bool: return e.state in [S.PREPARE, S.ATTACK]).size())
	check(most >= 1 and most <= _combat().brain.coordinator.limit(), "%d atacando juntos" % most)
	_leave()


func test_limit_follows_the_difficulty() -> void:
	check_eq(DungeonDifficulty.ORDER.map(func(id: String) -> int: return DungeonDifficulty.of(id).attackers), [2, 3, 4])


func test_bite_misses_who_leaves_the_cone() -> void:
	for behind: bool in [false, true]:
		var pid := _enter()
		var e := _spawn("slime", _pos(pid) + Vector2(-14, 0))
		for i in 60:
			_step(pid)
			if e.state == _combat().State.PREPARE and e.timer < e.span * 0.4:
				break
		check_eq(e.state, _combat().State.PREPARE)
		if behind:
			e.pos = _pos(pid) + Vector2(14, 0)
		var hurt := 0
		for i in 20:
			_combat().tick(STEP)
			hurt += _combat().events.filter(func(f: Dictionary) -> bool: return f.type in ["hurt", "block", "dodge"]).size()
		check_eq(hurt > 0, not behind, "atrás: %s" % behind)
		_leave()


func test_coward_runs_and_comes_back() -> void:
	var pid := _enter()
	var e := _spawn("fumacito", _pos(pid) + Vector2(-40, 0))
	e.hp = 1
	_step(pid, 3)
	check_eq(e.mood, "fuga")
	var far := 0.0
	for i in 40:
		_step(pid)
		far = maxf(far, e.pos.distance_to(_pos(pid)))
	check(far > 50.0, "não fugiu: %d px" % far)
	_step(pid, 120)
	check_eq(e.mood, "", "fugiu para sempre")
	_leave()


func test_thief_takes_coins_and_gives_them_back() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).progression.coins = 40
	var e := _spawn("corvo_nebuloso", _pos(pid) + Vector2(-20, 0))
	_combat()._bite(e, pid, "")
	check_eq(_mod("shops").coins(pid), 32, "levou o quinto das moedas")
	check_eq(_mod("character").sheet(pid).progression.coins, 40, "a ficha não perde nada, nem se o jogo fechar")
	check(not _mod("character").spend_coins(pid, 35), "gastou o que está com o ladrão")
	check_eq(e.mood, "roubo")
	_combat()._defeat_enemy(e, pid, "")
	check(_mod("shops").coins(pid) >= 40, "não devolveu")
	# Trocar de mapa também devolve.
	e = _spawn("corvo_nebuloso", _pos(pid) + Vector2(-20, 0))
	_combat().player(pid).grace = 0.0
	_combat()._bite(e, pid, "")
	_world().travel_to("arredores")
	_combat().tick(0.0)
	check(_mod("shops").coins(pid) >= 40, "o ladrão ficou com as moedas")
	_leave()


func test_dodged_hit_steals_nothing() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).progression.coins = 40
	var e := _spawn("corvo_nebuloso", _pos(pid) + Vector2(-20, 0))
	_send(pid, "world.dodge")
	_combat()._bite(e, pid, "")
	check_eq(_mod("shops").coins(pid), 40)
	_leave()


func test_leader_rallies_without_breaking_the_limit() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var leader := _spawn("trancista_rubra", _pos(pid) + Vector2(-60, 0), S.POSITIONING)
	leader.merge({"target": pid, "cooldown": 5.0}, true)
	var friends: Array = []
	for i in 5:
		var e := _spawn("slime", _pos(pid) + Vector2(-70, (i - 2) * 24.0))
		e.cooldown = 9.0
		friends.append(e)
	_step(pid, 2)
	check_eq(leader.mood, "ordem")
	_step(pid, 28)
	check_eq(friends.filter(func(e: Dictionary) -> bool: return e.cooldown < 5.0).size(), 2, "liberou os aliados errados")
	var most := 0
	for i in 90:
		_step(pid)
		most = maxi(most, _combat().brain.coordinator.attackers(pid))
	check(most <= _combat().brain.coordinator.limit(), "%d juntos" % most)
	_leave()


func test_fury_makes_it_faster() -> void:
	var pid := _enter()
	var e := _spawn("umbelino", _pos(pid) + Vector2(-80, 0))
	var calm: float = _combat()._speed(e)
	e.hp = int(e.max_hp / 2.0)
	_step(pid, 2)
	check_eq(e.mood, "furia")
	check(_combat()._speed(e) > calm, "não acelerou")
	_leave()


func test_controller_warns_before_the_area() -> void:
	var pid := _enter()
	var e := _spawn("cabeludo", _pos(pid) + Vector2(-70, 0))
	e.cooldown = 9.0
	_step(pid, 25)
	var pools: Array = _combat().brain.combat.hazards
	check_eq(pools.size(), 1)
	check(not pools.is_empty() and pools[0].delay > 0.5, "nasceu sem aviso")
	_leave()


func test_ambusher_uses_cover() -> void:
	var pid := _enter()
	var here := VillageMap.cell_of(_pos(pid))
	_world().map.blocked[here + Vector2i(-2, 0)] = true
	_world().map.blocked[here + Vector2i(-2, 1)] = true
	var e := _spawn("marionete_rita", _pos(pid) + Vector2(-90, 0))
	var goal: Vector2 = _combat().profiles._cover(e, {"pos": _pos(pid)})
	check(goal != Vector2.INF, "não achou esconderijo")
	check(not _world().map.has_sight(_pos(pid), goal), "o esconderijo está à vista")
	_step(pid)
	check_eq(e.mood, "emboscada")
	_step(pid, 200)
	check_eq(_world().map.is_free(VillageMap.cell_of(e.pos)), true, "entrou na caixa")
	_leave()


func test_mimic_waits_and_never_blocks_the_room() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var e := _spawn("tapaldo", _pos(pid) + Vector2(-70, 0), S.IDLE)
	var friend := _spawn("slime", _pos(pid) + Vector2(70, 0))
	var room: Dictionary = _world().map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	room.enemies = [e.id, friend.id]
	e.mood = "caixa"
	friend.held = 100.0
	_step(pid, 60)
	check_eq([e.mood, e.pos.distance_to(_pos(pid)) > 60.0], ["caixa", true], "o mímico se mexeu")
	check(_combat()._pick_target(pid).get("id", "") != e.id, "o alvo automático entregou o mímico")
	_combat()._set_state(friend, S.DEFEATED)
	_step(pid)
	check_eq(e.mood, "", "sozinho, tinha que se entregar")
	check(e.cooldown > 0.5, "acordou atacando")
	_leave()


func test_hunter_goes_to_the_last_place() -> void:
	var pid := _enter()
	_world().travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	var e := _spawn("lobo", _pos(pid) + Vector2(-60, 0))
	e.merge({"home": e.pos, "seen_at": e.pos + Vector2(-20, 0), "lost": 2.0, "target": pid}, true)
	var foe := {"id": pid, "pos": _pos(pid), "distance": 60.0}
	check(_combat().profiles.tick(e, foe, false, STEP), "não procurou")
	check_eq(e.mood, "busca")
	_combat().profiles.tick(e, foe, true, STEP)
	check_eq(e.mood, "", "achou e continuou procurando")
	_leave()


func test_no_shot_is_born_inside_the_player() -> void:
	var pid := _enter()
	check_eq(_combat().shot_hold(_pos(pid) + Vector2(60, 0)), 0.0)
	var e := _spawn("morcego", _pos(pid) + Vector2(-6, 0))
	e.dir = Vector2.RIGHT
	_combat()._enemy_shot(e, e.dir)
	var full: float = _combat().player(pid).hp + _combat().player(pid).shield
	_combat()._tick_shots(0.1)
	check_eq(_combat().player(pid).hp + _combat().player(pid).shield, full, "acertou sem dar tempo")
	check_eq(_combat().shots.size(), 1)
	_leave()


func test_room_gives_a_breath_at_the_door() -> void:
	var pid := _enter()
	var room: Dictionary = _world().map.rooms.filter(func(r: Dictionary) -> bool: return r.kind in DungeonMap.FIGHTS)[0]
	room.cleared = false
	_world().actor(pid).position = VillageMap.center_of(room.rect.get_center())
	_combat().tick(0.01)
	check(not room.enemies.is_empty(), "sala vazia")
	for eid: String in room.enemies:
		check(_combat().enemies[eid].cooldown > 0.9, "ataca assim que a porta fecha")
	_leave()


func test_mood_and_ghost_go_over_the_network() -> void:
	var pid := _enter()
	var e := _spawn("discipulo_zero", _pos(pid) + Vector2(-50, 0))
	_combat().brain.combat.prepare(e, EnemyBase.move(e, "apagar"))
	e.mood = "fuga"
	check(e.spot != Vector2.ZERO, "sem lugar marcado")
	var spot: Vector2 = e.spot
	_combat().net_apply(bytes_to_var(var_to_bytes(_combat().net_state())))
	check_eq([_combat().enemies[e.id].mood, _combat().enemies[e.id].spot], ["fuga", spot])
	_combat().net_clear()
	_leave()
