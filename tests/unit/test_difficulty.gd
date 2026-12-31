extends TestCase
## Módulos 04, 06 e 09: dificuldade das masmorras, rank e recordes.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(pid := "") -> String:
	if pid == "":
		pid = Ids.new_id(Ids.PREFIX_PLAYER)
	if _seq == 0:
		GameSession.forget_player(GameSession.local_player_id)  # outros testes já numeraram pedidos dele
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	return pid


## O dono do aparelho na entrada das ruínas, e um amigo se pedirem.
func _arrive(friend := "") -> String:
	var pid := _hero(GameSession.local_player_id)
	_mod("world").enter_village(pid, "ardor", 5)
	if friend != "":
		_mod("world").add_actor(friend)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	for id: String in _mod("world").player_ids():
		_put(id, _mod("world").map.exits.masmorra)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func _put(pid: String, cell: Vector2i) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(cell)


func _enter(mode: String, expedition := "ruinas_fumaca") -> String:
	var pid := _arrive()
	check(_send(pid, "world.expedition", {"id": expedition, "difficulty": mode}).ok, "não entrou")
	_mod("combat").tick(0.0)
	return pid


func _near(got: float, want: float, slack: float, msg := "") -> void:
	check(absf(got - want) <= slack, "%s: esperado perto de %s, obtido %s" % [msg, want, got])


func _spawn(type: String) -> Dictionary:
	var combat := _mod("combat")
	return combat.enemies[combat.spawn_enemy(type, VillageMap.center_of(_mod("world").map.spawn))]


func test_modes_follow_the_request() -> void:
	var asked := {"cerveja": [1.0, 1.0, 1.0, 0.85, 1.15, 5.0, 1.0, 1.0, 1.0, 1.3], "chicletinho": [1.3, 1.1, 1.05, 1.15, 1.0, 15.0, 1.4, 1.4, 1.3, 1.7],
		"destilado": [1.8, 1.3, 1.15, 1.4, 0.85, 30.0, 2.0, 2.0, 1.75, 2.3]}
	for id: String in DungeonDifficulty.ORDER:
		var m := DungeonDifficulty.of(id)
		check_eq([m.enemy_hp, m.enemy_damage, m.enemy_speed, m.enemy_count, m.windup, m.elite_pct, m.xp, m.coins, m.materials, m.boss_hp], asked[id], id)
		check(m.id == id and m.title != "" and m.text != "" and m.grade != "", id)
		for look: String in ["normal", "selecionada"]:
			check(ResourceLoader.exists(DifficultySelection.ART % [id, look]), "%s sem carta" % id)
	check_eq(DungeonDifficulty.of("agua").id, "")


func test_every_dungeon_asks_for_a_difficulty() -> void:
	for def in DataRegistry.list_defs("expeditions"):
		if def.get("arena", false):
			continue  # o pentagrama abre a arena, sem passar pela entrada
		var pid := _arrive()
		if def.has("region"):
			_mod("world").travel_region(def.region)
			_put(pid, _mod("world").map.places[IslandMap.gate_of(def.region, def.id)])
		check_eq(_send(pid, "world.expedition", {"id": def.id}).get("error"), "no_difficulty", def.id)
		check_eq(_send(pid, "world.expedition", {"id": def.id, "difficulty": "agua"}).get("error"), "no_difficulty", def.id)
		if not def.has("region"):  # nas ilhas a masmorra não é uma saída do mapa
			check_eq(_send(pid, "world.travel", {"to": "masmorra"}).get("error"), "no_difficulty")
		check_eq(_mod("world").map.area, "vila" if def.has("region") else "arredores", "gerou antes da escolha")
		check(_send(pid, "world.expedition", {"id": def.id, "difficulty": "destilado"}).ok, def.id)
		check_eq(_mod("world").difficulty.current.id, "destilado")
		check_eq(_mod("world").net_area().difficulty, "destilado")
		_mod("world").travel_to("vila")
		check_eq(_mod("world").difficulty.current.id, "", "a dificuldade saiu da masmorra")
		_leave()


## Vida, dano, velocidade e aviso mudam na criatura, sem tocar na definição.
func test_enemies_change_with_the_mode() -> void:
	var base := {}
	for type: String in ["carvoaldo", "espadachim_da_bruma", "renato"]:
		base[type] = DataRegistry.get_def("enemies", type).duplicate(true)
	for id: String in DungeonDifficulty.ORDER:
		_enter(id)
		var m := DungeonDifficulty.of(id)
		for type: String in base:
			var e := _spawn(type)
			var d: Dictionary = base[type]
			_near(e.max_hp, float(d.hp) * (m.boss_hp if type == "renato" else m.enemy_hp), 0.51, "%s vida %s" % [id, type])
			_near(e.def.damage, float(d.damage) * m.enemy_damage, 0.001)
			_near(e.def.speed, float(d.speed) * m.enemy_speed, 0.001)
		_leave()
	for type: String in base:
		check_eq(DataRegistry.get_def("enemies", type), base[type], "a definição mudou")


## Nenhum golpe avisa por menos que o mínimo, em nenhuma dificuldade.
func test_warnings_never_get_too_short() -> void:
	for id: String in DungeonDifficulty.ORDER:
		var m := DungeonDifficulty.of(id)
		for def in DataRegistry.list_defs("enemies"):
			var tuned := m.tune(def)
			check(tuned.windup >= minf(DungeonDifficulty.MIN_WINDUP, def.windup), "%s %s" % [id, def.id])
			for move: Dictionary in tuned.get("moves", []):
				check(float(move.get("windup", 1.0)) >= DungeonDifficulty.MIN_WINDUP and float(move.get("delay", 1.0)) >= DungeonDifficulty.MIN_WINDUP,
					"%s %s %s" % [id, def.id, move.id])


func test_rooms_and_attackers_grow_with_the_mode() -> void:
	var combat := _mod("combat")
	var totals: Array = []
	for id: String in DungeonDifficulty.ORDER:
		_enter(id)
		combat.rng.seed = 4
		var total := 0
		for i in 200:
			total += combat.room_amount(4)
		totals.append(total / 800.0)
		_near(totals[-1], DungeonDifficulty.of(id).enemy_count, 0.05, id)
		check_eq(combat.brain.coordinator.limit(), DungeonDifficulty.ORDER.find(id) + 2)
		_leave()
	check(totals[0] < totals[1] and totals[1] < totals[2], "quantidade")


## O grupo pesa à parte da dificuldade e tem teto.
func test_party_size_is_separate_and_capped() -> void:
	var pid := _enter("destilado")
	var combat := _mod("combat")
	var alone: int = _spawn("renato").max_hp
	combat._players["plr_amigo"] = combat.player(pid)
	_near(_spawn("renato").max_hp, alone * 1.65, 1.0)
	for i in 9:
		combat._players["plr_%d" % i] = combat.player(pid)
	_near(_spawn("renato").max_hp, alone * 3.3, 1.0, "sem teto")
	for i in 40:
		check(combat.room_amount(4) <= DungeonScaling.limit("active_enemies", 5), "sala cheia demais")
	combat._players = {pid: combat.player(pid)}
	_leave()


func test_rewards_follow_the_mode() -> void:
	var gained := {}
	var pid := _enter("cerveja")  # o mesmo herói: cada um aprende num ritmo
	var combat := _mod("combat")
	var p: Dictionary = _mod("character").sheet(pid).progression
	p.level = 30
	for id: String in DungeonDifficulty.ORDER:
		_mod("world").difficulty.choose(id)
		p.xp = 0
		combat.companion_hit(pid, _spawn("carvoaldo").id, 1.0e6, "")
		gained[id] = float(p.xp)
		combat.rng.seed = 3
		var many := 0
		for i in 400:
			many += combat.perks.materials(1)
		_near(many / 400.0, DungeonDifficulty.of(id).materials, 0.08, id)
	_near(gained.chicletinho / gained.cerveja, 1.4, 0.06, "XP no Chicletinho")
	_near(gained.destilado / gained.cerveja, 2.0, 0.06, "XP no Destilado")
	_leave()


func test_group_must_confirm() -> void:
	var friend := _hero()
	var pid := _arrive(friend)
	var world := _mod("world")
	var ask := {"id": "templo_gosma", "difficulty": "chicletinho"}
	check_eq(_send(friend, "world.expedition", ask).get("error"), "host_only")
	check(_send(pid, "world.expedition", ask).ok, "não propôs")
	check_eq(world.map.area, "arredores", "partiu sem o amigo")
	check_eq(_send(pid, "world.expedition", ask).get("error"), "busy")
	var id: int = world.difficulty.proposal.id
	check_eq(_send(friend, "world.ready", {"id": id + 1, "yes": true}).get("error"), "no_proposal")
	check_eq(_send(friend, "world.ready", {"id": id, "yes": 1}).get("error"), "bad_answer")
	check(_send(friend, "world.ready", {"id": id, "yes": false}).ok, "não recusou")
	check_eq([world.difficulty.proposal.state, world.difficulty.proposal.by], ["recusada", friend])
	# De novo, e o tempo acaba.
	_send(pid, "world.expedition", ask)
	for i in 310:
		world.tick(0.1)
	check_eq(world.difficulty.proposal.state, "recusada", "esperou para sempre")
	# Agora todos confirmam.
	_send(pid, "world.expedition", ask)
	_send(friend, "world.ready", {"id": world.difficulty.proposal.id, "yes": true})
	world.tick(0.0)
	check_eq([world.map.area, world.map.expedition, world.difficulty.current.id], ["masmorra", "templo_gosma", "chicletinho"])
	check_eq(world.difficulty.proposal.state, "partiu")
	# O amigo recebe a mesma dificuldade antes de gerar o andar.
	var area: Dictionary = bytes_to_var(var_to_bytes(world.net_area()))
	world.apply_area({})
	world.apply_area(area)
	check_eq(world.difficulty.current.id, "chicletinho")
	_leave()


func test_leaving_cancels_the_proposal() -> void:
	var friend := _hero()
	var pid := _arrive(friend)
	_send(pid, "world.expedition", {"id": "templo_gosma", "difficulty": "chicletinho"})
	_mod("world").travel_to("vila")
	_mod("world").tick(0.0)
	check_eq(_mod("world").difficulty.proposal.state, "recusada")
	_leave()


func test_rank_measures_the_play() -> void:
	check_eq(DungeonRun.rank_of(DungeonRun.score(0.0, 0, 600.0, 3)), "S")
	check_eq(DungeonRun.rank_of(DungeonRun.score(0.6, 0, 600.0, 3)), "A")
	check_eq(DungeonRun.rank_of(DungeonRun.score(1.0, 0, 1000.0, 3)), "B")
	check_eq(DungeonRun.rank_of(DungeonRun.score(1.2, 1, 900.0, 3)), "C")
	check_eq(DungeonRun.rank_of(DungeonRun.score(9.0, 5, 9000.0, 3)), "D")


## O chefe vencido fecha a conta uma vez: rank, material, moedas e recorde.
func test_boss_gives_rank_record_and_prize() -> void:
	var ranks: Array = []
	var listen := func(_pid: String, id: String, rank: String) -> void: ranks.append([id, rank])
	EventBus.expedition_ranked.connect(listen)
	var pid := _enter("destilado")
	var combat := _mod("combat")
	_mod("world")._open_floor("ruinas_fumaca", 3)
	combat.tick(0.0)
	var room: Dictionary = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	_put(pid, room.rect.get_center())
	combat.tick(0.0)
	combat.player(pid).grace = 0.0
	combat.run.fell(pid)
	var fact := {}
	for turn in 4:
		for eid: String in room.enemies.duplicate():
			if combat.enemies[eid].state != combat.State.DEFEATED:
				combat.companion_hit(pid, eid, 1.0e6, "")
		combat.tick(0.0)
		for f: Dictionary in combat.events:
			if f.type == "result":
				fact = f
	EventBus.expedition_ranked.disconnect(listen)
	check_eq(ranks, [["ruinas_fumaca", "A"]])
	check_eq([fact.get("rank"), fact.get("difficulty"), fact.get("falls"), fact.get("record")], ["A", "destilado", 1, true])
	check(int(fact.get("coins", 0)) >= 120, "sem moedas")
	var manager: DifficultyManager = _mod("world").difficulty
	check_eq([manager.record(pid, "ruinas_fumaca", "destilado").times, manager.record(pid, "ruinas_fumaca", "destilado").rank], [1, "A"])
	check(manager.record(pid, "ruinas_fumaca", "chicletinho").is_empty(), "recorde em outra dificuldade")
	var bag := 0
	for m in DataRegistry.list_defs("materials"):
		if m.get("boss", "") == "renato" and "A" in m.ranks:
			bag = _mod("alchemy").amount(pid, m.id) if _mod("alchemy").has_method("amount") else 1
	check(bag >= 1, "sem o material do chefe")
	var panel := ResultPanel.create(fact)
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	panel.free()
	_leave()


## Só melhora: um rank pior ou mais lento conta a vitória e mantém a marca. O
## arquivo salvo, com números quebrados, continua legível.
func test_records_survive_the_save() -> void:
	var pid := _arrive()
	var manager: DifficultyManager = _mod("world").difficulty
	check(manager.save_record(pid, "templo_gosma", "chicletinho", "B", 500.0), "primeiro")
	check(not manager.save_record(pid, "templo_gosma", "chicletinho", "C", 100.0), "piorou")
	check(manager.save_record(pid, "templo_gosma", "chicletinho", "B", 400.0), "mais rápido")
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.journal = JSON.parse_string(JSON.stringify(sheet.journal))
	check(manager.save_record(pid, "templo_gosma", "chicletinho", "S", 900.0), "rank melhor")
	check_eq(manager.record(pid, "templo_gosma", "chicletinho"), {"times": 4, "rank": "S", "time": 900.0})
	sheet.journal["records"] = "estragado"
	check(manager.record(pid, "templo_gosma", "chicletinho").is_empty(), "sobrou recorde")
	check(manager.save_record(pid, "templo_gosma", "chicletinho", "D", 1.0), "não se recuperou")
	check(not manager.save_record(pid, "templo_gosma", "", "S", 1.0), "gravou sem dificuldade")
	_leave()


## Tocar numa carta não começa nada; só o botão de confirmar.
func test_the_screen_only_confirms_once() -> void:
	var pid := _arrive()
	_mod("world").difficulty.save_record(pid, "templo_gosma", "chicletinho", "A", 321.0)
	var panel := DifficultySelection.open("templo_gosma")
	var got: Array = []
	panel.confirmed.connect(func(mode: String) -> void: got.append(mode))
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	for id: String in DungeonDifficulty.ORDER:
		(panel._cards[id] as Button).pressed.emit()
		panel._toggle()
		panel._process(0.1)
		check_eq(panel.selected, id)
	check(got.is_empty() and _mod("world").map.area == "arredores", "começou sem confirmar")
	panel.select("chicletinho")
	panel.confirm()
	panel.confirm()
	check_eq(got, ["chicletinho"])
	panel.free()
	_leave()
