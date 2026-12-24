extends TestCase
## Módulo 06 — golpes que os chefes só usam com dois ou mais jogadores de pé.

const DT := 0.05
const HOMES := {"renato": "ruinas_fumaca", "rita": "masmorra_fios", "malucaca": "templo_gosma", "mago": "masmorra_mago"}

var _seq := 0
var _pids: Array = []
var _boss := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _enter(type: String, party := 2, mode := "chicletinho") -> void:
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
	_mod("world").start_expedition(HOMES[type], 5, mode)
	_mod("world")._open_floor(HOMES[type], 3)
	_combat().rng.seed = 7
	_combat().tick(0.0)
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	var room: Dictionary = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	var mid := VillageMap.center_of(room.rect.get_center())
	for i in party:
		_mod("world").actor(_pids[i]).position = mid + Vector2(-60 + 120 * i, 30)
	_boss = _combat().enemies[_combat().spawn_enemy(type, mid)]
	room.enemies = [_boss.id]
	_combat()._set_state(_boss, _combat().State.CHASE)


func _step(times := 1) -> void:
	for i in times:
		for pid: String in _pids:
			if not _combat().player(pid).down:
				_combat().player(pid).hp = 1.0e6
		_boss.cooldown = maxf(_boss.cooldown, 5.0)  # só o golpe do teste
		_combat().tick(DT)


func _use(id: String) -> void:
	_boss.attack = id
	_combat().bosses.perform(_boss, _combat().director.target(_boss))


func _hazards(kind: String) -> Array:
	return _combat().brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind.begins_with(kind))


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


## Sozinho, ou com o outro caído, o chefe fica com os golpes de sempre.
func test_only_with_two_standing() -> void:
	for type: String in HOMES:
		var extra: Array = DataRegistry.get_def("boss_moves", type).dupla.map(func(s: Dictionary) -> String: return s.id)
		for party: int in [1, 2]:
			_enter(type, party)
			var ids: Array = _combat().bosses.skills(_boss).map(func(s: Dictionary) -> String: return s.id)
			check_eq(ids.any(func(id: String) -> bool: return id in extra), party == 2, "%s com %d" % [type, party])
			if party == 2:
				_combat().player(_pids[1]).down = true
				ids = _combat().bosses.skills(_boss).map(func(s: Dictionary) -> String: return s.id)
				check(not ids.any(func(id: String) -> bool: return id in extra), type + " com um caído")
			_leave()


func test_each_player_gets_a_shadow() -> void:
	_enter("renato")
	_use("silhuetas")
	var copies: Array = _combat().enemies.values().filter(func(e: Dictionary) -> bool: return e.fades > 0.0)
	check_eq(copies.size(), 2)
	_step(4)
	var chased := {}
	for c: Dictionary in copies:
		chased[c.picked] = true
	check_eq(chased.size(), 2, "as duas atrás do mesmo")
	_leave()


## A marca segue, para antes de cair, e a Rita fica aberta enquanto isso.
func test_mark_follows_then_stops() -> void:
	_enter("rita")
	_use("marca")
	var mark: Dictionary = _hazards("marca")[0]
	check(_combat().bosses.taken_mult(_boss) > 1.0, "não abriu")
	var actor: Dictionary = _mod("world").actor(mark.follow)
	actor.position += Vector2(0, 16)
	_step()
	check(mark.pos.distance_to(actor.position) < 1.0, "não seguiu")
	while mark.delay > mark.stop:
		_step()
	var fixed: Vector2 = mark.pos
	actor.position += Vector2(0, -40)
	_step(2)
	check_eq(mark.pos, fixed, "seguiu até o fim")
	check(mark.stop >= 0.5, "sem tempo de sair")
	_step(40)
	check(_boss.open_left <= 0.0 and _boss.mood == "", "ficou aberta para sempre")
	_leave()


func test_a_monkey_for_each() -> void:
	_enter("malucaca")
	_use("cacada")
	var small: Array = _combat().enemies.values().filter(func(e: Dictionary) -> bool: return e.def.get("mini", false))
	check_eq(small.size(), 2)
	check(small[0].picked != small[1].picked, "os dois atrás do mesmo")
	check(small.all(func(e: Dictionary) -> bool: return e.def.xp == 0), "macaquinho dando prêmio")
	_leave()


## O escudo do Mago: aparece uma vez, cai na ordem certa com um só de pé, e o
## tempo sempre o derruba.
func test_runes_in_order_or_in_time() -> void:
	for solve: bool in [true, false]:
		_enter("mago")
		_boss.hp = int(_boss.max_hp * 0.45)
		_step()
		check_eq(_hazards("runa_").size(), 3)
		check(_combat().bosses.taken_mult(_boss) < 0.5, "sem escudo")
		_combat().player(_pids[1]).down = true
		var spots: Array = _boss.ward.spots.duplicate()
		if solve:
			_mod("world").actor(_pids[0]).position = spots[2]
			_step(12)
			check_eq(_boss.ward.next, 0, "aceitou fora de ordem")
			for spot: Vector2 in spots:
				for i in 10:
					_mod("world").actor(_pids[0]).position = spot
					_step()
			check(_boss.ward.is_empty() and _boss.open_left > 0.0, "não caiu na ordem")
		else:
			_mod("world").actor(_pids[0]).position = _boss.pos + Vector2(0, 30)
			_boss.ward.left = 0.2
			_step(6)
			check(_boss.ward.is_empty(), "o tempo não derrubou")
		check_eq(_hazards("runa_").size(), 0, "runa sobrando")
		_step(2)
		check(_boss.ward.is_empty(), "levantou outra vez")
		_leave()


## O estado que vai para o amigo leva a marca e as runas.
func test_moves_cross_the_network() -> void:
	_enter("mago")
	_boss.hp = int(_boss.max_hp * 0.45)
	_step()
	var kinds: Array = _combat().net_state().hazards.map(func(h: Array) -> String: return h[0])
	check("runa_1_on" in kinds and "runa_2" in kinds, str(kinds))
	_leave()
