extends TestCase
## Módulo 06 — armadilhas, ambiente, sobrevivência e subchefe extra nas salas.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _enter(mode: String, seed := 5) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zefa", "lineage": "crianca"}), pid)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", seed, mode)
	_combat().rng.seed = seed
	for room in _mod("world").map.rooms:
		room.goal = ""  # os objetivos têm testes próprios, em test_room_goals.gd
	_combat().tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _fights() -> Array:
	return _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")


## Põe o herói no meio da sala e fecha as portas.
func _open(pid: String, room: Dictionary) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(room.rect.get_center())
	_step(pid)


func _step(pid: String, dt := 0.05) -> void:
	_combat().player(pid).hp = 1.0e6
	_combat().tick(dt)
	_combat().player(pid).hp = 1.0e6


func _hazards(kind: String) -> Array:
	return _combat().brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind == kind)


## Derruba todos e dispensa as ondas que faltam: elas estão em test_waves.gd.
func _wipe(room: Dictionary) -> void:
	_combat().waves.stop()
	for eid: String in room.enemies:
		_combat()._set_state(_combat().enemies[eid], _combat().State.DEFEATED, 99.0)


## As quantidades seguem a tabela, e a campanha sem dificuldade não tem nada.
func test_traps_follow_the_difficulty() -> void:
	for mode: String in ["", "cerveja", "chicletinho", "destilado"]:
		var most := 0
		var special := {"survive": 0, "modifier": 0, "guest": 0, "arena": 0}
		for seed in range(1, 13):
			var pid := _enter(mode, seed)
			for room: Dictionary in _fights():
				_combat().challenge._used.clear()
				_open(pid, room)
				var spikes := _hazards("espinhos")
				most = maxi(most, spikes.size())
				if mode != "":
					check(spikes.size() <= DataRegistry.get_def("room_rules", mode).spikes[1], "espinhos demais")
					for h: Dictionary in spikes:
						check(room.rect.has_point(VillageMap.cell_of(h.pos)), "espinho fora da sala")
						check(room.doors.all(func(d: Vector2i) -> bool: return VillageMap.center_of(d).distance_to(h.pos) > 40.0), "espinho na porta")
					special.survive += int(_combat().challenge.now.survive > 0.0)
					special.modifier += int(_combat().challenge.now.modifier in ["lodo", "tremor"])  # a névoa é daqui
					special.arena += int(_combat().challenge.now.modifier == "nevoa")
					special.guest += int(_combat().challenge._used.has("guest"))
				if mode != "":
					_combat().challenge.now.survive = 0.0
				_wipe(room)
				_step(pid)
				check(room.cleared, "sala não abriu")
				check_eq(_combat().brain.combat.hazards.size(), 0, "armadilha ficou depois da sala")
			_leave()
		check((most > 0) == (mode != ""), "%s: %d espinhos" % [mode, most])
		for key: String in special:
			check((special[key] > 0) == (mode == "destilado" or (key == "arena" and mode != "")), "%s em %s: %d" % [key, mode, special[key]])


## O espinho avisa, sobe, acerta uma vez e recolhe.
func test_spikes_cycle() -> void:
	var pid := _enter("cerveja")
	_open(pid, _fights()[0])
	_combat().enemies.clear()
	_fights()[0].enemies.clear()
	_combat().challenge.now["survive"] = 99.0  # segura a sala aberta só para o teste
	_combat().challenge.now.wave_left = 99.0
	_combat().brain.combat.hazards.clear()
	var at: Vector2 = _mod("world").actor(pid).position
	var h: Dictionary = _combat().challenge._drop("espinhos", at, 15.0, 1.0, 0.7, 2.0)
	var struck := 0
	for i in 38:
		var was: bool = h.struck.has(pid)
		_combat().enemies.clear()
		_fights()[0].enemies.clear()
		_combat().challenge.now.wave_left = 99.0
		_step(pid)
		if h.struck.has(pid) and not was:
			struck += 1
			check(h.delay <= 0.0, "acertou recolhido")
	check_eq(struck, 1)
	check(h.delay > 0.0 and h.struck.is_empty(), "não recolheu")
	_leave()


## A sala só abre no fim do tempo, chama reforços com limite e some com quem sobrou.
func test_survival_room() -> void:
	var pid := _enter("destilado")
	var room: Dictionary = _fights()[0]
	_open(pid, room)
	_combat().challenge.now.survive = RoomChallenge.SURVIVE_S
	_combat().challenge.now.modifier = ""
	_wipe(room)
	_step(pid)
	check(not room.cleared, "abriu antes da hora")
	var most := 0
	for i in 780:
		if i % 200 == 0:
			_wipe(room)
		_step(pid)
		var alive: int = room.enemies.filter(func(eid: String) -> bool:
			return _combat().enemies[eid].state != _combat().State.DEFEATED and _combat().enemies[eid].fades <= 0.0).size()
		most = maxi(most, alive)
	check(not room.cleared, "abriu antes da hora")
	check(most >= 2 and most <= _combat().room_amount(RoomChallenge.WAVE_ALIVE) + 1, "vivos: %d" % most)
	for i in 40:
		_step(pid)
	check(room.cleared, "não abriu no fim")
	_leave()


## Todo perigo da sala tem aviso.
func test_modifiers_warn() -> void:
	for id: String in RoomChallenge.MODIFIERS:
		var pid := _enter("destilado")
		_open(pid, _fights()[0])
		_combat().challenge.now.modifier = id
		_combat().challenge.now.survive = 99.0
		var seen := 0
		for i in 160:
			_step(pid)
			for h: Dictionary in _hazards(RoomChallenge.MODIFIERS[id].kind):
				seen += 1
				check(h.warn >= DungeonDifficulty.MIN_WINDUP, id + " sem aviso")
		check(seen > 0, id + " não apareceu")
		check(_combat().brain.combat.hazards.size() < 30, "perigos demais")
		_leave()
