extends TestCase
## Módulo 06 — a cara de cada masmorra: formações, ambiente próprio e truques.

const DT := 0.05

var _seq := 0
var _pid := ""
var _room := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _enter(expedition: String, mode := "chicletinho", floor_number := 2) -> void:
	_pid = Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", _pid, _seq, {"name": "Zefa", "lineage": "crianca"}), _pid)
	_mod("world").enter_village(_pid, "ardor", 5)
	_mod("world").start_expedition(expedition, 5, mode)
	if floor_number > 1:
		_mod("world")._open_floor(expedition, floor_number)
	_combat().rng.seed = 4
	_combat().tick(0.0)
	_room = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	_room.goal = ""


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


func _step(times := 1) -> void:
	for i in times:
		_combat().player(_pid).hp = 1.0e6
		_combat().tick(DT)


func _alive() -> Array:
	return _room.enemies.map(func(eid: String) -> Dictionary: return _combat().enemies[eid]).filter(
		func(e: Dictionary) -> bool: return e.state != _combat().State.DEFEATED)


func _kill(e: Dictionary) -> void:
	_combat()._apply_enemy_hit(e, _pid, {"category": "punhos", "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0}, 9999)


## Uma sala fechada, sem ondas, com uma criatura só à direita do jogador e o
## caminho entre os dois livre.
func _duel(type: String, away: float) -> Dictionary:
	_room.closed = true
	_combat().challenge.reset()
	var map: VillageMap = _mod("world").map
	var from := VillageMap.center_of(_room.rect.get_center())
	for y in range(_room.rect.position.y + 2, _room.rect.end.y - 3):
		for x in range(_room.rect.position.x + 1, _room.rect.end.x - 8):
			var clear := true
			for dx in 7:
				for dy in 3:
					clear = clear and map.is_free(Vector2i(x + dx, y + dy - 1))
			if clear:
				from = VillageMap.center_of(Vector2i(x, y))
	_mod("world").actor(_pid).position = from
	var e: Dictionary = _combat().arrive(_room, type, from + Vector2(away, 0), 3)
	e.state = _combat().State.CHASE
	return e


## Toda masmorra tem formações para os andares cheios, só com gente dali.
func test_formations_fit_the_floor() -> void:
	for id: String in ["ruinas_fumaca", "masmorra_fios", "templo_gosma", "masmorra_mago"]:
		_enter(id)
		var types: Array = _combat()._room_types(DataRegistry.get_def("expeditions", id), 2)
		var f: Dictionary = _combat().quirks.formation(types)
		check(not f.is_empty(), "%s sem formação" % id)
		var wave := DungeonQuirks.fill(f.types, 9, 1)
		check_eq(wave.size(), 9)
		check(wave.all(func(t: String) -> bool: return t in types), "criatura de fora")
		check(wave.filter(func(t: String) -> bool: return WaveManager.role_of(t) == "apoio").size() <= 1, "curandeiros demais")
		_leave()


func test_smoke_vanishes_and_returns() -> void:
	_enter("ruinas_fumaca")
	var e := _duel("fumacito", 60)
	e.max_hp = 1000
	e.hp = 500
	_step()
	check_eq(e.mood, "some")
	for i in 24:
		_step()
		check(e.mood != "some" or e.state not in [_combat().State.PREPARE, _combat().State.ATTACK], "atacou sumido")
	_step(6)
	check(e.mood != "some", "não voltou")
	check(e.quirk_rest > 0.0, "sumiria de novo na hora")
	_leave()


## O laço avisa, puxa quem ficou na linha e erra quem saiu dela.
func test_rope_pulls_and_can_be_dodged() -> void:
	for moves: bool in [false, true]:
		_enter("masmorra_fios")
		var e := _duel("cabeludo", 80)
		_step()
		check_eq(e.mood, "laco")
		check(e.mood_left >= DungeonDifficulty.MIN_WINDUP, "sem aviso")
		if moves:
			_mod("world").actor(_pid).position += Vector2(0, 16)
		var before: Vector2 = _mod("world").actor(_pid).position
		_step(20)
		var moved: float = before.distance_to(_mod("world").actor(_pid).position)
		check((moved > 15.0) != moves, "moveu %.0f, saiu da linha: %s" % [moved, moves])
		_leave()


## O bicho de gosma vira dois menores, que não se dividem nem dão prêmio.
func test_slime_splits_once() -> void:
	_enter("templo_gosma")
	var e := _duel("seboso", 60)
	_kill(e)
	var small := _alive()
	check_eq(small.size(), 2)
	for s: Dictionary in small:
		check(s.max_hp < e.max_hp * 0.5 and s.def.xp == 0 and s.share == 0.0, "menor errado")
		_kill(s)
	check_eq(_alive().size(), 0)
	check(int(DataRegistry.get_def("enemies", "seboso").xp) > 0, "mudou o arquivo de criaturas")
	_leave()


func test_wizard_creatures_change_places() -> void:
	_enter("masmorra_mago")
	var e := _duel("zerildo", 60)
	e.max_hp = 1000
	e.hp = 500
	var from: Vector2 = e.pos
	_step()
	check(from.distance_to(e.pos) > 20.0, "não saiu do lugar")
	check(_mod("world").map.is_free(VillageMap.cell_of(e.pos)), "foi parar na parede")
	_leave()


## Sem dificuldade escolhida, nada disso existe.
func test_quiet_without_difficulty() -> void:
	_enter("templo_gosma", "")
	check(_combat().quirks.group().is_empty(), "ligado sem dificuldade")
	_leave()


func test_data_is_valid() -> void:
	check_eq(DungeonQuirks.problems().size(), 0, ", ".join(DungeonQuirks.problems()))
