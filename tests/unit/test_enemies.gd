extends TestCase
## Módulo 06: inimigos humanoides — máquina de estados, golpes, defesa e grupo.

const STEP := 1.0 / 60.0

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Um herói sozinho no meio da sala do chefe, que é grande e vazia de paredes.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", 5)
	_combat().rng.seed = 11
	_combat().tick(0.0)
	_map().apply_crates({})  # os inimigos nascem em pontos fixos em volta do jogador
	for room in _map().rooms:
		room.cleared = true
	_mod("world").actor(pid).position = VillageMap.center_of(_map().rooms[-1].rect.get_center())
	for room in _map().rooms:
		if room.last:
			_mod("world").actor(pid).position = VillageMap.center_of(room.rect.get_center())
	_combat().enemies.clear()
	return pid


func _map() -> DungeonMap:
	return _mod("world").map


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _pos(pid: String) -> Vector2:
	return _mod("world").actor(pid).position


func _spawn(type: String, at: Vector2) -> Dictionary:
	return _combat().enemies[_combat().spawn_enemy(type, at)]


func _people() -> Array:
	return DataRegistry.list_defs("enemies").filter(func(d: Dictionary) -> bool: return d.behavior == EnemyBase.BEHAVIOR)


## Um tick por quadro, com o jogador sempre inteiro.
func _step(pid: String) -> void:
	_combat().player(pid).hp = 1000.0
	_combat().player(pid).snare = 0.0
	_combat().tick(STEP)


## Põe o inimigo já executando um golpe, virado para o jogador.
func _swing(e: Dictionary, move: String, pid: String) -> void:
	e.dir = e.pos.direction_to(_pos(pid))
	e.target = pid
	e.attack = move
	_combat().brain.combat.strike(e)


func test_definitions() -> void:
	check_eq(_people().size(), 20, "cinco por masmorra")
	for def: Dictionary in _people():
		check_eq(EnemyBase.problems(def), PackedStringArray(), def.id)
		var frames: SpriteFrames = load(EnemyAnimationController.SHEETS % def.sprite)
		for clip: Array in [["repouso", 8], ["andar", 8], ["correr", 10], ["preparar", 6], ["ataque", 12], ["especial", 12],
				["recuperar", 6], ["dano", 5], ["atordoado", 6], ["esquiva", 8], ["derrota", 12], ["surgir", 8]]:
			for face: String in EnemyAnimationController.FACES:
				var name := "%s_%s" % [clip[0], face]
				check(frames.has_animation(name) and frames.get_frame_count(name) == clip[1], "%s: %s" % [def.id, name])
		check(ResourceLoader.exists("res://assets/enemies/weapons/%s.png" % def.id), def.id + " sem arma avulsa")
	for def in DataRegistry.list_defs("expeditions"):
		if def.has("humanoids"):
			check_eq(def.humanoids.size(), 5, def.id)
			for id: String in def.humanoids:
				check_eq(DataRegistry.get_def("enemies", id).get("behavior", ""), EnemyBase.BEHAVIOR, id)


## Minichefes e humanoides têm o corpo dos outros; os golpes deles não encolheram.
func test_strong_ones_have_the_common_size() -> void:
	for def in DataRegistry.list_defs("enemies"):
		var small: bool = def.sprite in Hd.PEOPLE
		if def.behavior != EnemyBase.BEHAVIOR and not small:
			continue
		check_eq(float(def.get("radius", _combat().ENEMY_RADIUS)), _combat().ENEMY_RADIUS, def.id)
		if small:
			check_eq(Hd.creature("res://assets/creatures/%s.png" % def.sprite).get_height(), 16, def.id)
		else:
			check_eq(Hd.frames(EnemyAnimationController.SHEETS % def.sprite).get_frame_texture("repouso_baixo", 0).get_size(), Vector2(24, 24), def.id)
	var pid := _enter()
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy("golem", _pos(pid), 1)]
	check(_combat().strike_radius(e) > _combat()._radius(e), "o golpe encolheu junto")


## Aviso, execução e recuperação, nessa ordem, em todos os inimigos.
func test_every_attack_has_three_steps() -> void:
	var S: Dictionary = _combat().State
	for def: Dictionary in _people():
		var pid := _enter()
		var e := _spawn(def.id, _pos(pid) + Vector2(-30, 0))
		e.max_hp = 100000
		e.hp = 100000
		var before: int = e.state
		var warned := 0.0
		var attacks := 0
		for i in 60 * 14:
			_step(pid)
			if e.state == S.PREPARE:
				warned += STEP
			if e.state == before:
				continue
			if e.state == S.ATTACK and before != S.ATTACK:
				check_eq(before, S.PREPARE, def.id + ": atacou sem aviso")
				check(warned >= EnemyCombat.MIN_WARNING - 0.05, "%s: aviso de %.2f s" % [def.id, warned])
				attacks += 1
			if before == S.ATTACK:
				check_eq(e.state, S.RECOVERY, def.id + ": não se recuperou")
			if before == S.RECOVERY:
				check(e.state not in [S.PREPARE, S.ATTACK], def.id + ": cortou a recuperação")
			if e.state != S.PREPARE:
				warned = 0.0
			before = e.state
		check(attacks >= 2, "%s atacou %d vezes" % [def.id, attacks])
		_leave()


## O dano sai só nos quadros 6 a 8, e uma vez por golpe.
func test_hitbox_follows_the_frames() -> void:
	for id: String in ["carrasco_do_breu", "lanceira_do_cacho", "trancista_rubra"]:
		var pid := _enter()
		var e := _spawn(id, _pos(pid) + Vector2(-20, 0))
		_swing(e, e.def.moves[0].id, pid)
		var hits := 0
		var S: Dictionary = _combat().State
		while e.state == S.ATTACK:
			_combat().player(pid).grace = 0.0
			var frame := int((1.0 - e.timer / e.span + STEP / e.span) * 12.0) + 1
			_step(pid)
			for fact: Dictionary in _combat().events:
				if fact.type in ["hurt", "block", "dodge"]:
					hits += 1
					check(frame >= 5 and frame <= 9, "%s acertou no quadro %d" % [id, frame])
		check_eq(hits, 1, id + ": acertos em um golpe")
		_leave()


func test_side_step_escapes() -> void:
	var pid := _enter()
	var e := _spawn("lanceira_do_cacho", _pos(pid) + Vector2(-24, 0))
	_swing(e, "estocada", pid)
	_mod("world").actor(pid).position += Vector2(0, 34)
	while e.state == _combat().State.ATTACK:
		_step(pid)
	check(e.struck.is_empty(), "a estocada acertou quem saiu da linha")
	_leave()


func test_big_ticks_do_not_skip_the_hit() -> void:
	var pid := _enter()
	var e := _spawn("punho_de_granada", _pos(pid) + Vector2(-16, 0))
	_swing(e, "jab", pid)
	var hit := false
	for i in 6:
		_combat().tick(0.1)
		hit = hit or e.struck.has(pid)
	check(hit, "com o jogo lento o golpe não acertou")
	_leave()


func test_guard_holds_the_front_and_breaks() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var guard: EnemyCombat = _combat().brain.combat
	var e := _spawn("guarda_da_coroa", _pos(pid) + Vector2(-24, 0))
	var hit := {"raw": 4.0, "stun": 1.0, "push": Vector2.RIGHT}
	e.state = S.POSITIONING
	e.dir = Vector2.RIGHT
	check_eq(guard.guard_mult(e, pid, hit), 0.55, "armadura pela frente")
	e.dir = Vector2.LEFT
	check_eq(guard.guard_mult(e, pid, hit), EnemyCombat.BACK_MULT, "pelas costas dói mais")
	e.dir = Vector2.RIGHT
	e.state = S.BLOCK
	e.guard = 6.0
	check_eq(guard.guard_mult(e, pid, hit), 0.2, "bloqueio")
	check_eq(hit.stun, 0.0, "o bloqueio segura o atordoamento")
	guard.guard_mult(e, pid, hit)
	check_eq(e.state, S.STUNNED, "a defesa quebra")
	_leave()


func test_only_a_few_attack_at_once_and_they_surround() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var foes: Array = []
	for i in 6:
		foes.append(_spawn(["espadachim_da_bruma", "trancista_rubra", "duelista_de_cetim"][i % 3], _pos(pid) + Vector2(-60, (i - 2.5) * 8.0)))
	var most := 0
	for i in 60 * 8:
		_step(pid)
		most = maxi(most, foes.filter(func(e: Dictionary) -> bool: return e.state in [S.PREPARE, S.ATTACK]).size())
	check(most >= 1 and most <= _combat().brain.coordinator.limit(), "%d atacando juntos" % most)
	var sides := {}
	for e: Dictionary in foes:
		sides[wrapi(floori(_pos(pid).direction_to(e.pos).angle() / (PI / 2.0)), 0, 4)] = true
	check(sides.size() >= 3, "ficaram todos do mesmo lado: %s" % [sides.keys()])
	for a: Dictionary in foes:
		for b: Dictionary in foes:
			check(a.id == b.id or a.pos.distance_to(b.pos) > 8.0, "um em cima do outro")
	_leave()


func test_archer_keeps_distance() -> void:
	var pid := _enter()
	var e := _spawn("besteira_de_fuligem", _pos(pid) + Vector2(-24, 0))
	for i in 60 * 5:
		_step(pid)
	check(e.pos.distance_to(_pos(pid)) > 45.0, "ficou a %d px" % e.pos.distance_to(_pos(pid)))
	_leave()


func test_shaman_heals_and_roots() -> void:
	var pid := _enter()
	var shaman := _spawn("xama_do_sebo", _pos(pid) + Vector2(-60, 0))
	var ally := _spawn("guarda_da_coroa", _pos(pid) + Vector2(-60, 24))
	ally.hp = 5
	var healed := false
	var rooted := false
	for i in 60 * 14:
		_step(pid)
		healed = healed or ally.hp > 5
		rooted = rooted or _combat().brain.combat.hazards.any(func(h: Dictionary) -> bool: return h.kind == "raiz")
	check(healed, "não curou")
	check(rooted, "não chamou raízes")
	var speed: float = _combat().speed_pct(pid)
	_combat().player(pid).snare = 1.0
	check_eq(_combat().speed_pct(pid), speed + _combat().SNARE_PCT, "raiz não prende")
	_combat().enemies.erase(shaman.id)
	_leave()


func test_wave_reaches_and_can_be_dodged() -> void:
	for dodging: bool in [false, true]:
		var pid := _enter()
		var e := _spawn("quebra_lajes", _pos(pid) + Vector2(-50, 0))
		_swing(e, "tremor", pid)
		var hurt := false
		for i in 90:
			var crest := 0.0
			for h: Dictionary in _combat().brain.combat.hazards:
				crest = EnemyCombat.wave_radius(h)
			if dodging and crest > 12.0:
				_mod("world").actor(pid).dodge_left = 0.2
			_step(pid)
			hurt = hurt or _combat().events.any(func(f: Dictionary) -> bool: return f.type in ["hurt", "block"])
		check_eq(hurt, not dodging, "onda com esquiva %s" % dodging)
		_leave()


## A resposta só vem depois do tempo de reação.
func test_reaction_takes_time() -> void:
	var pid := _enter()
	var S: Dictionary = _combat().State
	var e := _spawn("guarda_da_juba", _pos(pid) + Vector2(-34, 0))
	e.def = e.def.duplicate(true)
	e.def.ai.block_pct = 100
	e.state = S.POSITIONING
	e.target = pid
	e.alarm = -0.001
	e.cooldown = 99.0
	_combat().player(pid).attack_left = 0.3
	var waited := 0.0
	while e.state != S.BLOCK and waited < 2.0:
		_step(pid)
		waited += STEP
	check(waited >= float(e.def.ai.reaction) - 0.02 and waited < 1.0, "levantou o escudo em %.2f s" % waited)
	_leave()


func test_rooms_are_not_all_ranged() -> void:
	var pid := _enter()
	var types: Array = _combat()._room_types(DataRegistry.get_def("expeditions", "templo_gosma"), 3)
	check_eq(types.size(), 8)
	for turn in 40:
		var room: Dictionary = {"rect": _map().rooms[0].rect, "enemies": []}
		_combat()._fill_room(room, 6, 1, types)
		var roles: Array = room.enemies.map(func(eid: String) -> String: return _combat().enemies[eid].def.get("role", ""))
		check(roles.count("apoio") <= 1 and roles.count("apoio") + roles.count("distancia") <= 2, "sala desequilibrada: %s" % [roles])
		_combat().enemies.clear()
	_leave()


func test_state_goes_over_the_network() -> void:
	var pid := _enter()
	var e := _spawn("quebra_lajes", _pos(pid) + Vector2(-30, 0))
	_swing(e, "tremor", pid)
	for i in 30:
		_step(pid)
	var data: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	check_eq(data.hazards.size(), 1, "a onda não vai para o amigo")
	_combat().net_apply(data)
	var copy: Dictionary = _combat().enemies[e.id]
	check_eq([copy.span, copy.attack], [e.span, "tremor"])
	check_eq(_combat().brain.combat.hazards[0].kind, "onda")
	_combat().net_advance(0.05)
	_combat().net_clear()
	_leave()
