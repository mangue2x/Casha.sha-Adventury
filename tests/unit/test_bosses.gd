extends TestCase
## Módulo 06 — chefes que mudam com a dificuldade.

const BIG := ["renato", "rita", "malucaca", "mago"]

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _room() -> Dictionary:
	return _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]


## Um herói de frente para um chefe, sozinhos na sala final do andar.
func _enter(mode: String, type: String, seed := 21) -> Dictionary:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zefa", "lineage": "crianca"}), pid)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", 5, mode)
	_combat().rng.seed = seed
	_combat().tick(0.0)
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	var mid := VillageMap.center_of(_room().rect.get_center())
	_mod("world").actor(pid).position = mid + Vector2(50, 0)
	var boss: Dictionary = _combat().enemies[_combat().spawn_enemy(type, mid)]
	_room().enemies = [boss.id]
	_combat()._set_state(boss, _combat().State.CHASE)
	return {"pid": pid, "boss": boss, "mid": mid}


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _step(f: Dictionary, dt := 0.05) -> void:
	_combat().player(f.pid).hp = 1.0e6
	_combat().tick(dt)
	_combat().player(f.pid).hp = 1.0e6


## Solta um golpe na hora, sem esperar o sorteio.
func _use(f: Dictionary, id: String) -> void:
	f.boss.attack = id
	f.boss.cooldown = 99.0
	_combat()._set_state(f.boss, _combat().State.ATTACK, 0.05)
	_combat().bosses.perform(f.boss, _combat()._foe_of(f.boss))


func _hazards(kind: String) -> Array:
	return _combat().brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind == kind)


func test_plans_are_valid_and_grow() -> void:
	check_eq(Array(BossDifficultyController.problems()), [])
	for type: String in BIG:
		var plan := DataRegistry.get_def("boss_moves", type)
		check(plan.cerveja.size() < plan.chicletinho.size() and plan.chicletinho.size() < plan.destilado.size(), type)
		check(plan.has("final"), type + " sem fase final")
	check_eq(DataRegistry.get_def("boss_moves", "renato").cerveja.map(func(s: Dictionary) -> String: return s.id), ["nuvens", "baforada"])


## Cada golpe extra aparece mesmo numa luta longa, nunca antes do aviso mínimo.
func test_every_move_shows_up_in_a_fight() -> void:
	for type: String in BIG:
		for mode: String in DungeonDifficulty.ORDER:
			var f := _enter(mode, type)
			f.boss.raged = true
			f.boss.last_phase = true
			var seen := {}
			var most := 0
			for i in 3600:
				f.boss.hp = f.boss.max_hp
				_mod("world").actor(f.pid).position = f.mid + Vector2(50, 0)
				_combat().player(f.pid).grace = 9.0  # a luta não pode acabar antes da hora
				_step(f)
				if f.boss.state == _combat().State.PREPARE:
					if not seen.has(f.boss.attack):
						check(f.boss.span >= DungeonDifficulty.MIN_WINDUP - 0.001, "%s %s sem aviso" % [type, f.boss.attack])
					seen[f.boss.attack] = true
				for h: Dictionary in _combat().brain.combat.hazards:
					check(h.kind == "onda" or h.warn >= DungeonDifficulty.MIN_WINDUP - 0.001, "%s: perigo %s sem aviso" % [type, h.kind])
				most = maxi(most, _combat().brain.combat.hazards.size())
			for s: Dictionary in _combat().bosses.skills(f.boss):
				check(seen.has(s.id), "%s no %s nunca usou %s" % [type, mode, s.id])
			check(most <= 60, "%s: %d perigos ao mesmo tempo" % [type, most])
			check(_combat().enemies.size() < 24, "%s: criaturas demais" % type)
			_leave()


## A campanha sem dificuldade continua com o chefe de sempre.
func test_no_difficulty_keeps_the_old_boss() -> void:
	var f := _enter("", "renato")
	for i in 600:
		f.boss.hp = f.boss.max_hp
		_step(f)
		check(f.boss.attack in ["", "pancada", "tiros"], str(f.boss.attack))
	check_eq(_combat().brain.combat.hazards.size(), 0)
	_leave()


func test_smoke_stays_and_hurts_slowly() -> void:
	var f := _enter("cerveja", "renato")
	_use(f, "nuvens")
	check_eq(_hazards("nuvem").size(), 2)
	var hits := 0
	var early := 0
	f.boss.held = 99.0
	for i in 115:
		var h: Array = _hazards("nuvem")
		if not h.is_empty():
			_mod("world").actor(f.pid).position = h[0].pos
		var warned: bool = not h.is_empty() and h[0].delay > 0.06
		_step(f)
		var now: int = _combat().events.filter(func(x: Dictionary) -> bool: return x.type in ["hurt", "block", "dodge", "player_hit"]).size()
		hits += now
		early += now if warned else 0
	check_eq(early, 0, "machucou antes do aviso")
	check(hits >= 2 and hits <= 10, "acertos: %d" % hits)
	check_eq(_hazards("nuvem").size(), 0, "a fumaça não sumiu")
	_leave()


## As cópias não valem prêmio, não chamam cópias e somem junto com o chefe.
func test_clones_vanish_with_the_boss() -> void:
	var f := _enter("destilado", "renato")
	_use(f, "clones")
	check_eq(_combat().bosses.copies(f.boss), 3)
	check_eq(_room().enemies.size(), 4)
	var copy: Dictionary = _combat().enemies[_room().enemies[1]]
	check(copy.max_hp * 10 < f.boss.max_hp, "cópia forte demais")
	check_eq(_combat().bosses.choose(copy, _combat()._foe_of(copy)), "")
	_combat().companion_hit(f.pid, copy.id, 1.0e6, "")
	check_eq([copy.state, f.boss.state != _combat().State.DEFEATED], [_combat().State.DEFEATED, true])
	_combat().companion_hit(f.pid, f.boss.id, 1.0e6, "")
	_step(f)
	check_eq(_combat().bosses.copies(f.boss), 0, "cópias sobraram")
	_leave()


## Rita alterna os estilos e, com meia vida, muda de forma.
func test_rita_changes_style_and_shape() -> void:
	var f := _enter("destilado", "rita")
	_step(f)
	check_eq(f.boss.stance, "cabelo")
	for i in 210:
		f.boss.hp = f.boss.max_hp
		_combat().player(f.pid).grace = 1.0  # a luta não pode acabar antes da hora
		_step(f)
	check_eq(f.boss.stance, "forca")
	check(ResourceLoader.exists("res://assets/creatures/%s.png" % f.boss.def.rage_sprite), "sem a segunda forma")
	f.boss.hp = int(f.boss.max_hp * 0.25)
	_step(f)
	check(f.boss.last_phase, "sem fase final")
	_leave()
	f = _enter("chicletinho", "rita")
	f.boss.hp = int(f.boss.max_hp * 0.25)
	_step(f)
	check(not f.boss.last_phase and f.boss.stance == "", "fase final fora do Destilado")
	_leave()


func test_goo_slows_without_hurting() -> void:
	var f := _enter("cerveja", "malucaca")
	_use(f, "gosma")
	f.boss.held = 99.0
	var spot: Vector2 = _hazards("poca")[0].pos
	_mod("world").actor(f.pid).position = spot
	for i in 24:
		_step(f)
	check(_combat().player(f.pid).snare > 0.0, "não deixou lento")
	check(_combat().brain.combat.hazards.all(func(h: Dictionary) -> bool: return h.damage <= 0.0), "a gosma machuca")
	_leave()


## A Rainha não enche a sala: respeita o limite de ajudantes.
func test_monkeys_have_a_limit() -> void:
	var f := _enter("destilado", "malucaca")
	for i in 4:
		_use(f, "macacos")
	check_eq(_combat().bosses.helpers(f.boss), 4)
	_leave()


## Os golpes chegam inteiros ao aparelho do amigo.
func test_friend_gets_the_hazards() -> void:
	var f := _enter("chicletinho", "malucaca")
	_use(f, "bananas")
	_use(f, "gosma")
	var before: int = _combat().brain.combat.hazards.size()
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	_combat().net_apply(state)
	check_eq(_combat().brain.combat.hazards.size(), before)
	for h: Dictionary in _combat().brain.combat.hazards:
		check(h.warn > 0.0 and h.span > 0.0 and h.radius > 0.0, str(h))
	_leave()


## Cruz do Mago: tantos feixes quanto a dificuldade pede, e o meio-termo entre
## dois feixes é lugar seguro.
func test_mago_crosses_the_beams() -> void:
	for pair: Array in [["chicletinho", 4], ["destilado", 6]]:
		var f := _enter(pair[0], "mago")
		_step(f, 0.0)
		f.boss.dir = Vector2.RIGHT
		f.boss.attack = "cruz"
		check_eq(_combat().beam_lines(f.boss).size(), pair[1], pair[0])
		for case: Array in [[0.0, true], [PI / pair[1], false]]:
			_mod("world").actor(f.pid).position = f.boss.pos + Vector2.from_angle(case[0]) * 44.0
			_use(f, "cruz")
			_step(f)
			check_eq(f.pid in f.boss.struck, case[1], "%s em %s" % [pair[0], case[0]])
		_leave()


## Cerveja chama dois macacos, Chicletinho quatro, e no Destilado dois são elite.
func test_mago_portals_grow_with_the_mode() -> void:
	for row: Array in [["cerveja", 2, 0], ["chicletinho", 4, 0], ["destilado", 4, 2]]:
		var f := _enter(row[0], "mago")
		f.boss.attack = "pulso"
		_combat()._boss_attack(f.boss)
		var mobs: Array = _combat().enemies.values().filter(func(e: Dictionary) -> bool: return e.type == "macaco_binario")
		check_eq(mobs.size(), row[1], row[0])
		var crowned := mobs.filter(func(e: Dictionary) -> bool: return not e.elite.is_empty()).size()
		check(crowned >= row[2], "%s: %d elites" % [row[0], crowned])
		check(mobs.all(func(e: Dictionary) -> bool: return e.id in _room().enemies), "a sala abriria sem eles")
		_leave()


## ERRO 404: o chão falha em xadrez, metade por vez, e sempre sobra onde pisar.
func test_mago_glitch_leaves_a_way_out() -> void:
	var f := _enter("destilado", "mago")
	f.boss.hp = int(f.boss.max_hp * 0.25)
	_step(f)
	check(f.boss.last_phase, "não entrou na fase final")
	_combat().brain.combat.hazards.clear()
	_use(f, "falha")
	var tiles := _hazards("glitch")
	check(tiles.size() >= 6 and tiles.size() <= 40, "%d casas" % tiles.size())
	var waves := {}
	for h: Dictionary in tiles:
		waves[snappedf(h.delay, 0.01)] = waves.get(snappedf(h.delay, 0.01), 0) + 1
	check_eq(waves.size(), 2, "duas vezes")
	var turns := waves.keys()
	turns.sort()
	check(turns[0] >= DungeonDifficulty.MIN_WINDUP and turns[1] - turns[0] >= 0.8, "sem tempo de trocar de casa")
	_leave()
