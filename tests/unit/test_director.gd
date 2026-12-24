extends TestCase
## Módulo 06 — diretor de combate: quem ataca, quem é o alvo e o ritmo dos reforços.

const DT := 0.05

var _seq := 0
var _pids: Array = []


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _director() -> CombatDirector:
	return _combat().director


## Um grupo no meio da sala do chefe, com as salas já vencidas.
func _enter(party := 2, mode := "destilado", expedition := "ruinas_fumaca") -> void:
	_pids = []
	for i in party:
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		_seq += 1
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zefa", "lineage": "crianca"}), pid)
		if i == 0:
			_mod("world").enter_village(pid, "ardor", 5)
		else:
			_mod("world").add_actor(pid)
		_pids.append(pid)
	_mod("world").start_expedition(expedition, 5, mode)
	_mod("world")._open_floor(expedition, 3)
	_combat().rng.seed = 3
	_combat().tick(0.0)
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	for i in party:
		_put(_pids[i], Vector2(-60 + 120 * i, 0))


func _middle() -> Vector2:
	return VillageMap.center_of(_mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0].rect.get_center())


func _put(pid: String, away: Vector2) -> void:
	_mod("world").actor(pid).position = _middle() + away


func _spawn(type: String, away: Vector2) -> Dictionary:
	return _combat().enemies[_combat().spawn_enemy(type, _middle() + away)]


func _step(seconds: float, each := Callable()) -> void:
	for i in roundi(seconds / DT):
		for pid: String in _pids:
			if not _combat().player(pid).down:
				_combat().player(pid).hp = 1.0e6
		_combat().tick(DT)
		if each.is_valid():
			each.call()


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


## Dezesseis criaturas contra dois: o total e o de cada um têm teto, os dois são
## perseguidos, e todo tipo ainda ataca.
func test_attacks_are_shared() -> void:
	for party in [1, 2]:
		_enter(party)
		for i in 16:
			_spawn(["carvoaldo", "fumacito", "espadachim_da_bruma", "besteira_de_fuligem"][i % 4], Vector2(-110 + 14 * i, -60 if i % 2 == 0 else 60))
		var most := {false: 0, true: 0}
		var share := {}
		var seen := {"steps": 0, "shots": 0}
		_step(12.0, func() -> void:
			seen.steps += 1
			seen.shots = maxi(seen.shots, _director().shots_flying())
			for ranged: bool in [false, true]:
				var busy: Array = _combat().enemies.values().filter(func(e: Dictionary) -> bool: return EnemyBase.is_ranged(e) == ranged and _director().is_attacking(e))
				most[ranged] = maxi(most[ranged], busy.size())
			for e: Dictionary in _combat().enemies.values():
				share[e.picked] = int(share.get(e.picked, 0)) + 1)
		# No Destilado, dois a mais de perto do que na Cerveja.
		check(most[false] >= 1 and most[false] <= DungeonScaling.limit("melee_attackers", party) + 2, "%d de perto com %d" % [most[false], party])
		check(most[true] >= 1 and most[true] <= DungeonScaling.limit("ranged_attackers", party), "%d de longe com %d" % [most[true], party])
		check(seen.shots <= _director().shots_max() + 3, "%d tiros no ar" % seen.shots)
		if party == 2:
			for pid: String in _pids:
				check(float(share.get(pid, 0)) / (seen.steps * 16.0) >= 0.3, "alguém quase foi esquecido: %s" % share)
		_leave()


## O alvo não troca a todo instante, e um golpe recebido pesa.
func test_targets_hold_and_answer() -> void:
	_enter()
	var e := _spawn("carvoaldo", Vector2(-10, 0))
	var first: String = _director().target(e).id
	check_eq(first, _pids[0], "não foi no mais perto")
	_put(_pids[1], Vector2(-12, 14))
	check_eq(_director().target(e).id, first, "trocou antes do tempo")
	e.pick_left = 0.0
	e.hurt_by = _pids[1]
	e.hurt_left = 3.0
	check_eq(_director().target(e).id, _pids[1], "ignorou quem bateu")
	e.pick_left = 0.0
	_combat().player(_pids[1]).down = true
	check_eq(_director().target(e).id, _pids[0], "ficou em cima de quem caiu")
	_leave()


func test_boss_alternates() -> void:
	_enter(2, "chicletinho")
	var boss := _spawn("renato", Vector2.ZERO)
	var chosen := {}
	for i in 6:
		boss.pick_left = 0.0
		chosen[_director().target(boss).id] = true
	check_eq(chosen.size(), 2, "o chefe só olha para um")
	_leave()


## Todos com pouca vida: menos golpes juntos e pausa maior. A vida das criaturas não muda.
func test_relief_and_hurry() -> void:
	_enter()
	var e := _spawn("carvoaldo", Vector2(0, -60))
	var before: Array = [e.max_hp, e.def.damage]
	var usual := _director().attackers_total(false)
	for pid: String in _pids:
		_combat().player(pid).hp = _combat().player(pid).max_hp * 0.2
	_director().tick(1.0)
	check_eq(_director().mood, CombatDirector.Mood.RELIEF)
	check_eq(_director().attackers_total(false), usual - 1)
	check(_director().rest(2.5) > 2.5, "sem respiro")
	check_eq([e.max_hp, e.def.damage], before)
	for pid: String in _pids:
		_combat().player(pid).hp = float(_combat().player(pid).max_hp)
	_combat().waves.now = {"room": _mod("world").map.rooms[0], "party": 2, "waved": true, "arrived": 12, "time": 5.0, "step": 0}
	_director()._wait = 0.0
	_director().tick(0.0)
	check_eq(_director().mood, CombatDirector.Mood.HURRY)
	check(_director().rest(2.5) < 2.5 and _director().may_hurry(2) and not _director().may_hurry(5), "ritmo")
	_combat().waves.reset()
	_leave()


## Fora das expedições com dificuldade, tudo fica como era.
func test_quiet_outside() -> void:
	_enter(1, "")
	check(not _director().active(), "ligado sem dificuldade")
	check(_director().allows(_spawn("carvoaldo", Vector2(0, -60))), "barrou")
	_leave()
