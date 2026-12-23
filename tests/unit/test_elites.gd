extends TestCase
## Módulo 06 — inimigos de elite e os seus modificadores.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Um herói no meio da sala do chefe, sem ninguém, com as salas já vencidas.
func _enter(mode := "destilado") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", 5, mode)
	_combat().rng.seed = 11
	_combat().tick(0.0)
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	_mod("world").actor(pid).position = _middle()
	return pid


func _middle() -> Vector2:
	return VillageMap.center_of(_mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0].rect.get_center())


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _elite(ids: Array, away := Vector2(60, 0), type := "carvoaldo") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, _middle() + away)]
	_combat().elites.crown(e, ids)
	return e


func _wait(pid: String, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_combat().player(pid).hp = 100.0
		_combat().tick(0.05)


func test_every_modifier_has_data_and_art() -> void:
	var ids := Array(DataRegistry.list_ids("elites"))
	check_eq(ids, ["frenetico", "blindado", "eletrico", "congelante", "duplicador", "regenerador", "sombrio", "guardiao"])
	for id: String in ids:
		check(ResourceLoader.exists(EliteArt.FOLDER % id), id + " sem aura")
		for other: String in DataRegistry.get_def("elites", id).clash:
			check(other in ids and not EliteModifier.compatible(other, id), "%s e %s" % [id, other])


func test_only_destilado_joins_two() -> void:
	for mode: String in DungeonDifficulty.ORDER:
		_enter(mode)
		var most := 0
		for i in 200:
			var ids: Array = _combat().elites.roll()
			most = maxi(most, ids.size())
			check(ids.size() == 1 or (ids[0] != ids[1] and EliteModifier.compatible(ids[0], ids[1])), str(ids))
		check_eq(most, 2 if mode == "destilado" else 1, mode)
		_leave()


## A frequência e o teto de elites seguem a dificuldade; sem ela, não há elites.
func test_rooms_get_elites_by_difficulty() -> void:
	var world := _mod("world")
	for mode: String in ["", "cerveja", "chicletinho", "destilado"]:
		_enter(mode)
		var info := DungeonDifficulty.of(mode)
		var crowned := 0
		var total := 0
		for i in 120:
			var room := {"enemies": [], "rect": world.map.rooms[-1].rect}
			_combat()._fill_room(room, 4, 1, ["carvoaldo"])
			var here: int = room.enemies.filter(func(eid: String) -> bool: return not _combat().enemies[eid].elite.is_empty()).size()
			check(here <= info.elite_max, "elites demais numa sala")
			crowned += here
			total += 4
			_combat().enemies.clear()
		var share := 100.0 * crowned / total
		if mode == "":
			check_eq(crowned, 0)
		else:
			check(share > info.elite_pct * 0.6 and share < info.elite_pct * 1.4, "%s: %.1f%%" % [mode, share])
		_leave()


func test_frenetic_and_armored() -> void:
	var pid := _enter()
	var plain: Dictionary = _combat().enemies[_combat().spawn_enemy("carvoaldo", _middle() + Vector2(0, 60))]
	var fast := _elite(["frenetico"])
	check(fast.def.speed > plain.def.speed and fast.def.cooldown < plain.def.cooldown, "não acelerou")
	check(fast.def.windup >= DungeonDifficulty.MIN_WINDUP, "aviso curto")
	check(fast.max_hp > plain.max_hp and fast.def.damage > plain.def.damage, "elite fraco")
	var hard := _elite(["blindado"])
	hard.max_hp = 1000
	hard.hp = 1000
	_combat().companion_hit(pid, hard.id, 100.0, "")
	check(absi(1000 - hard.hp - 60) <= 1, "couraça: %d" % (1000 - hard.hp))
	check(not DataRegistry.get_def("enemies", "carvoaldo").get("elite", false), "mudou a definição")
	_leave()


## O pulso avisa antes e machuca só quem continua dentro.
func test_electric_pulse_warns_first() -> void:
	var pid := _enter()
	var e := _elite(["eletrico"], Vector2(24, 0))
	e.def.damage = 0.0
	e.held = 99.0
	e.cooldown = 99.0
	e.pulse = 0.0
	_combat().tick(0.05)
	var pulses: Array = _combat().brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.element == "eletricidade")
	check_eq(pulses.size(), 1)
	check(pulses[0].delay >= 0.8, "sem aviso")
	var hits: Array = [0]
	for i in 24:
		_combat().player(pid).hp = 100.0
		_combat().tick(0.05)
		hits[0] += _combat().events.filter(func(f: Dictionary) -> bool: return f.type in ["hurt", "block", "dodge"]).size()
	check(hits[0] >= 1, "o pulso não pegou ninguém")
	_leave()


func test_freezing_slows_only_nearby() -> void:
	var pid := _enter()
	var e := _elite(["congelante"], Vector2(30, 0))
	e.held = 99.0
	_combat().tick(0.05)
	check(_combat().player(pid).snare > 0.0, "não deixou lento")
	e.pos = _middle() + Vector2(110, 0)
	_wait(pid, 0.4)
	check_eq(_combat().player(pid).snare, 0.0, "lento de longe")
	_leave()


## A cópia nasce uma vez, some sozinha e não vale prêmio.
func test_duplicator_makes_one_empty_copy() -> void:
	var pid := _enter()
	var e := _elite(["duplicador"])
	var before: int = _combat().enemies.size()
	for i in 3:
		_combat().companion_hit(pid, e.id, e.max_hp * 0.27, "")
	check_eq(_combat().enemies.size(), before + 1, "cópias")
	var copy: Dictionary = _combat().enemies.values()[-1]
	check(copy.fades > 0.0 and copy.elite.is_empty() and copy.hp < e.max_hp, "cópia forte")
	var xp := int(_mod("character").sheet(pid).progression.xp)
	_combat().companion_hit(pid, copy.id, 1.0e6, "")
	check_eq([copy.state, int(_mod("character").sheet(pid).progression.xp)], [_combat().State.DEFEATED, xp])
	var other := _elite(["duplicador"])
	_combat().companion_hit(pid, other.id, other.max_hp * 0.6, "")
	copy = _combat().enemies.values()[-1]
	_combat()._set_state(copy, _combat().State.STUNNED, 99.0)
	_wait(pid, 12.2)
	check_eq(copy.state, _combat().State.DEFEATED, "a cópia ficou")
	_leave()


func test_regenerator_needs_calm() -> void:
	var pid := _enter()
	var e := _elite(["regenerador"])
	e.max_hp = 1000
	e.hp = 1000
	e.held = 99.0
	_combat().companion_hit(pid, e.id, 300.0, "")
	var low: int = e.hp
	_wait(pid, 2.5)
	check_eq(e.hp, low, "curou apanhando")
	_wait(pid, 3.0)
	check(e.hp > low + 40 and e.hp < 1000, "não recuperou: %d" % e.hp)
	_leave()


func test_shadow_jumps_and_leaves_room() -> void:
	var pid := _enter()
	var e := _elite(["sombrio"], Vector2(50, 0))
	e.cooldown = 99.0
	e.pulse = 0.0
	_combat()._set_state(e, _combat().State.CHASE)
	var from: Vector2 = e.pos
	_combat().tick(0.05)
	check(e.pos.distance_to(from) > 20.0, "não saltou")
	check(e.pos.distance_to(_mod("world").actor(pid).position) >= 24.0, "em cima do jogador")
	check(_mod("world")._fits(e.pos), "dentro da parede")
	_leave()


func test_guardian_protects_the_others() -> void:
	var pid := _enter()
	var guard := _elite(["guardiao"])
	var ally: Dictionary = _combat().enemies[_combat().spawn_enemy("carvoaldo", guard.pos + Vector2(20, 0))]
	check_eq([_combat().elites.taken_mult(ally), _combat().elites.taken_mult(guard)], [0.6, 1.0])
	ally.pos = guard.pos + Vector2(200, 0)
	check_eq(_combat().elites.taken_mult(ally), 1.0)
	ally.pos = guard.pos
	_combat().companion_hit(pid, guard.id, 1.0e6, "")
	check_eq(_combat().elites.taken_mult(ally), 1.0, "protege depois de cair")
	_leave()


## O amigo recebe quem é elite, e a cópia da sala conta para a porta abrir.
func test_friend_sees_and_room_waits() -> void:
	var pid := _enter()
	var e := _elite(["duplicador", "eletrico"])
	var room: Dictionary = _mod("world").map.rooms[-1]
	room.enemies = [e.id]
	_combat().companion_hit(pid, e.id, e.max_hp * 0.6, "")
	check_eq(room.enemies.size(), 2)
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	_combat().enemies.clear()
	_combat().net_apply(state)
	check_eq(_combat().enemies[e.id].elite, ["duplicador", "eletrico"])
	check(_combat().enemies[room.enemies[1]].fades > 0.0, "cópia sem marca")
	_leave()
