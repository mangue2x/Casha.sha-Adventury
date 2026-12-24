extends TestCase
## Módulos 04 e 06 — tamanho do grupo e ondas das salas: contas de 1 a 4
## jogadores, orçamento, limite de vivos, pausa, quem sai, quem volta e a rede.

const DT := 0.05

var _seq := 0
var _pid := ""
var _room := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _waves() -> WaveManager:
	return _combat().waves


func _hero() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zefa", "lineage": "crianca"}), pid)
	return pid


## Entra com este grupo e fecha uma sala do tipo pedido.
func _open(kind := "combate", party := 1, mode := "chicletinho", seed := 5, group := "") -> void:
	_pid = _hero()
	_mod("world").enter_village(_pid, "ardor", 5)
	for i in party - 1:
		_mod("world").add_actor(_hero())
	_mod("world").start_expedition("ruinas_fumaca", seed, mode)
	if kind in ["elite", "subchefe", "chefe"]:
		_mod("world")._open_floor("ruinas_fumaca", 3 if kind == "chefe" else 2)
	_combat().rng.seed = seed
	_combat().tick(0.0)
	_room = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == kind)[0]
	_room.goal = ""
	if group != "":
		_room.shape = DataRegistry.list_defs("room_shapes").filter(func(s: Dictionary) -> bool: return s.group == group)[0].id
	_mod("world").actor(_pid).position = VillageMap.center_of(_room.rect.get_center())
	_step()
	check(_room.closed, "a porta não fechou")


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


func _step(times := 1) -> void:
	for i in times:
		for pid: String in _combat()._players:
			if not _combat().player(pid).down:
				_combat().player(pid).hp = 1.0e6
		_combat().tick(DT)
		for pid: String in _combat()._players:
			if not _combat().player(pid).down:
				_combat().player(pid).hp = 1.0e6


func _alive() -> Array:
	return _room.enemies.filter(func(eid: String) -> bool: return _combat().enemies[eid].state != _combat().State.DEFEATED)


func _wipe() -> void:
	for eid: String in _alive():
		_combat()._set_state(_combat().enemies[eid], _combat().State.DEFEATED, 99.0)


## Joga a sala inteira. Retorna {met, most, waves, time}.
func _play() -> Dictionary:
	var out := {"most": 0, "waves": 1, "time": 0.0, "mixes": [{}]}
	var seen := {}
	while not _room.cleared and out.time < 120.0:
		var at: int = _waves().view.get("wave", out.waves)
		if at != out.waves:
			out.waves = at
			out.mixes.append({})
		for eid: String in _room.enemies:
			if not seen.has(eid):
				seen[eid] = true
				var type: String = _combat().enemies[eid].type
				out.mixes[-1][type] = int(out.mixes[-1].get(type, 0)) + 1
		out.most = maxi(out.most, _alive().size())
		_wipe()
		_step()
		out.time += DT
	out["met"] = seen.size()
	return out


func test_tables_follow_the_request() -> void:
	var asked := {"room_area": [100, 145, 175, 210, 240], "enemies": [100, 155, 195, 235, 270], "enemy_hp": [100, 115, 125, 135, 145],
		"enemy_damage": [100, 105, 110, 115, 120], "elite_hp": [100, 130, 155, 180, 205], "subboss_hp": [100, 145, 180, 215, 250],
		"boss_hp": [100, 165, 220, 275, 330], "boss_damage": [100, 105, 110, 115, 120], "reward": [100, 110, 115, 120, 125],
		"active_enemies": [7, 11, 14, 17, 18], "melee_attackers": [2, 3, 4, 5, 6], "ranged_attackers": [2, 3, 4, 5, 6],
		"healers": [1, 1, 2, 2, 2], "elites": [1, 1, 2, 2, 3]}
	for key: String in asked:
		for party in [1, 2, 3, 4, 5]:
			check_eq(DungeonScaling.limit(key, party), asked[key][party - 1], "%s com %d" % [key, party])
	check_eq(DungeonScaling.size_of(0), 1)
	check_eq(DungeonScaling.size_of(9), 5)
	# A sala comum fica em 8, 12, 16, 19 e 22 criaturas, com folga de uma.
	for party in [1, 2, 3, 4, 5]:
		var total := DungeonScaling.solo("comum") * DungeonScaling.mult("enemies", party)
		check(absf(total - [8, 12, 16, 19, 22][party - 1]) <= 1.0, "%d jogadores: %.1f criaturas" % [party, total])


func test_split_keeps_the_budget() -> void:
	for total in [1, 2, 3, 4]:
		for budget in range(total, 40):
			var sizes := WaveManager.split(budget, WaveManager.kinds(total))
			check_eq(sizes.size(), total)
			check_eq(sizes.reduce(func(a: int, b: int) -> int: return a + b, 0), budget, "orçamento %d em %d" % [budget, total])
			check(sizes.min() >= 1, "onda vazia: %s" % [sizes])


## Cada grupo encontra o total da conta, no número de ondas da tabela, sem passar
## do limite de vivos, e nenhuma onda repete a anterior.
func test_rooms_play_to_the_end() -> void:
	for party in [1, 2, 3, 4, 5]:
		for group: String in ["pequena", "comum", "grande"]:
			_open("combate", party, "destilado", 5 + party, group)
			if not _waves().now.get("waved", false):  # subchefe extra ou sobrevivência
				_leave()
				continue
			var where := "%s com %d" % [group, party]
			var budget: int = _waves().now.budget
			var span := DungeonScaling.waves(group, party)
			var want: float = DungeonScaling.solo(group) * 1.4 * DungeonScaling.mult("enemies", party)
			check(absf(budget - want) <= 0.51, "%s: orçamento %d, conta %.1f" % [where, budget, want])
			var out := _play()
			check(_room.cleared, where + ": a sala não abriu")
			check(out.met >= budget and out.met <= budget + 2, "%s: vieram %d de %d" % [where, out.met, budget])
			check(out.waves >= span.x and out.waves <= span.y, "%s: %d ondas" % [where, out.waves])
			check(out.most <= DungeonScaling.limit("active_enemies", party) + 2, "%s: %d vivos" % [where, out.most])
			for i in range(1, out.mixes.size()):
				check(out.mixes[i] != out.mixes[i - 1], where + ": onda repetida")
			check(_waves().now.is_empty() and _waves().view.is_empty(), where + ": sobrou onda")
			_leave()


func test_elite_comes_last_and_bosses_fight_alone() -> void:
	_open("elite", 1, "chicletinho")
	check(_waves().now.waved and _waves().now.total == 2, "sala de elite sem ondas")
	check(_room.enemies.all(func(eid: String) -> bool: return _combat().enemies[eid].rank == ""), "o elite veio cedo")
	_play()
	check_eq(_room.enemies.filter(func(eid: String) -> bool: return _combat().enemies[eid].rank == "elite").size(), 1)
	_leave()
	for kind: String in ["subchefe", "chefe"]:
		_open(kind, 2)
		check(not _waves().now.waved and _waves().view.is_empty(), kind + " com ondas")
		check_eq(_room.enemies.size(), 1, kind + " acompanhado")
		_leave()


## Entre as ondas há 2,5 s, com os lugares marcados, e a sala não abre.
func test_rest_between_waves() -> void:
	_open("combate", 2, "chicletinho", 5, "comum")
	_wipe()
	_step()
	check_eq(_waves().view.step, WaveManager.Step.INTERMISSION)
	check(_waves().view.spots.size() > 0, "sem aviso de onde nascem")
	check(not _room.cleared and _room.enemies.size() > 0 and _alive().is_empty(), "nasceu antes da hora")
	var time := 0.0
	while _alive().is_empty() and time < 5.0:
		_step()
		time += DT
	check(absf(time - 2.5) <= 0.11, "pausa de %.2f s" % time)
	for eid: String in _alive():
		var e: Dictionary = _combat().enemies[eid]
		check(e.state == _combat().State.SPAWN and e.cooldown >= 0.9, "atacaria ao nascer")
		check(_room.rect.has_point(VillageMap.cell_of(e.pos)), "nasceu fora da sala")
	_leave()


## Quem está sendo levantado segura a próxima onda, mas não para sempre.
func test_rest_waits_for_a_rescue() -> void:
	_open("combate", 2, "chicletinho", 5, "comum")
	_wipe()
	_step()
	_combat().player(_pid).helping = true
	var time := 0.0
	while _alive().is_empty() and time < 30.0:
		_combat().player(_pid).helping = true
		_combat().player(_pid).help_time = 0.0
		_waves().tick(DT)
		time += DT
	check(time > 11.0 and time < 13.5, "esperou %.1f s" % time)
	_leave()


## Quem cai da conexão alivia as próximas ondas, sem mudar quem já nasceu nem
## devolver ninguém; quem volta não ganha vida nova.
func test_leaving_and_coming_back() -> void:
	_open("combate", 2, "destilado", 7, "grande")
	if not _waves().now.get("waved", false):
		_combat().challenge.now.survive = 0.0
		_waves().start(1, ["fumacito", "carvoaldo", "espadachim_da_bruma"])
	var friend: String = _combat()._players.keys().filter(func(p: String) -> bool: return p != _pid)[0]
	var hp := {}
	for eid: String in _alive():
		hp[eid] = _combat().enemies[eid].max_hp
	var planned: int = _waves().now.sizes[-1]
	_combat().player(friend).hp = 1.0
	_combat().player(friend).shield = 0.0
	_mod("world").remove_actor(friend)
	_combat().tick(DT)
	check_eq(_waves().now.party, 1)
	check(not _room.cleared, "a sala abriu com a saída")
	for eid: String in hp:
		check_eq(_combat().enemies[eid].max_hp, hp[eid], "a vida mudou no meio da luta")
	_mod("world").add_actor(friend)
	_combat().tick(0.0)
	check(_combat().player(friend).hp <= 1.5, "voltou curado")
	check(_room.rect.has_point(VillageMap.cell_of(_mod("world").actor(friend).position)), "ficou do lado de fora")
	check_eq(_waves().now.party, 1, "voltar no meio aumentou a sala")
	var before: int = _room.enemies.size()
	var out := _play()
	check(_room.cleared, "travou depois da saída")
	check(out.met < before + planned * (_waves().now.get("total", 2)), "as próximas ondas não diminuíram")
	_leave()


func test_the_whole_group_falling_stops_the_waves() -> void:
	_open("combate", 1, "chicletinho", 5, "grande")
	_wipe()
	_step()
	_combat().player(_pid).down = true
	_waves().tick(DT)
	check_eq(_waves().now.step, WaveManager.Step.FAILED)
	for i in 100:
		_waves().tick(DT)
	check(_alive().is_empty(), "onda com todo mundo no chão")
	_combat().player(_pid).down = false
	_waves().tick(DT)
	check_eq(_waves().now.step, WaveManager.Step.INTERMISSION, "não retomou")
	_leave()


## Uma criatura empurrada para fora volta para a sala.
func test_lost_enemy_returns() -> void:
	_open("combate", 1, "chicletinho", 5, "comum")
	var e: Dictionary = _combat().enemies[_room.enemies[0]]
	e.mood = ""
	e.pos = VillageMap.center_of(_room.rect.position - Vector2i(6, 6))
	e.held = 99.0
	_step(110)
	check(_room.rect.has_point(VillageMap.cell_of(e.pos)), "ficou perdida em %s" % e.pos)
	_leave()


## Com mais gente, cada um ganha um pouco mais na sala inteira, e não por monstro.
func test_reward_follows_the_room() -> void:
	for rank: String in ["enemy", "elite", "boss"]:
		for party in [1, 2, 3, 4, 5]:
			var many := DungeonScaling.mult("enemies", party) if rank != "boss" else 1.0
			var got := DungeonScaling.share(rank, party, false) * many
			check(absf(got - [1.0, 1.1, 1.15, 1.2, 1.25][party - 1]) < 0.001, "%s com %d: %.2f" % [rank, party, got])
	_open("combate", 2, "chicletinho", 5, "comum")
	var friend: String = _combat()._players.keys().filter(func(p: String) -> bool: return p != _pid)[0]
	var before: int = _mod("character").sheet(friend).progression.xp
	_combat().companion_hit(_pid, _alive()[0], 1.0e6, "")
	check(int(_mod("character").sheet(friend).progression.xp) > before or int(_mod("character").sheet(friend).progression.level) > 1,
		"quem apoia ficou sem XP")
	_leave()


## Sem dificuldade nada muda: nem ondas, nem contas de grupo.
func test_no_difficulty_keeps_the_old_rooms() -> void:
	_open("combate", 2, "")
	check(not _waves().now.waved, "ondas sem dificuldade")
	check(_room.enemies.size() <= 4, "%d criaturas" % _room.enemies.size())
	_wipe()
	_step()
	check(_room.cleared, "não abriu")
	_leave()


func test_friend_sees_the_wave() -> void:
	_open("combate", 2, "chicletinho", 5, "comum")
	_wipe()
	_step()
	var sent: Dictionary = _waves().view.duplicate(true)
	var data: Array = bytes_to_var(var_to_bytes(_waves().snapshot()))
	_waves().apply([])
	check(_waves().view.is_empty(), "não limpou")
	_waves().apply(data)
	check_eq(_waves().view, sent)
	_waves().advance(0.5)
	check(_waves().view.timer < sent.timer, "a contagem parou")
	_leave()


func test_hud_texts() -> void:
	var view := {"step": WaveManager.Step.WAVE_ACTIVE, "wave": 2, "total": 3, "left": 6, "timer": 0.0}
	check_eq(WaveHud.texts(view, "Ruínas da Fumaça", "Andar 2/3"), ["RUÍNAS DA FUMAÇA", "Andar 2/3  Onda 2/3"])
	check_eq(WaveHud.texts(view, "", "Andar 2/3"), ["Onda 2/3", "6 inimigos restantes"])
	view.merge({"wave": 3, "left": 1}, true)
	check_eq(WaveHud.texts(view, "", "Andar 2/3"), ["ÚLTIMA ONDA", "1 inimigo restante"])
	view.merge({"step": WaveManager.Step.INTERMISSION, "wave": 2, "timer": 1.4}, true)
	check_eq(WaveHud.texts(view, "", "Andar 2/3"), ["ONDA 1/3 CONCLUÍDA", "Próxima onda em 2..."])


## As salas crescem com o grupo, continuam ligadas, com chão livre de sobra.
func test_rooms_grow_with_the_party() -> void:
	var area := {}
	for party in [1, 2, 3, 4, 5]:
		var total := 0.0
		for s in 40:
			var m := DungeonMap.generate_floor("ardor", "templo_gosma", s % 3 + 1, s, party)
			check(m.reachable_from(m.spawn).size() + m.crates.size() == m.plaza.size(), "semente %d com %d: chão sem caminho" % [s, party])
			for room in m.rooms:
				if room.kind not in DungeonMap.FIGHTS:
					continue
				var whole: int = room.rect.get_area()
				var free := 0
				for y in range(room.rect.position.y, room.rect.end.y):
					for x in range(room.rect.position.x, room.rect.end.x):
						free += int(m.is_free(Vector2i(x, y)))
				check(free >= whole * 0.65, "%s com %d: só %d%% livre" % [room.shape, party, 100 * free / whole])
		for shape in DataRegistry.list_defs("room_shapes"):
			total += DungeonScaling.extent(VillageMap.to_cell(shape.size), party).x * DungeonScaling.extent(VillageMap.to_cell(shape.size), party).y
		area[party] = total
		check(absf(total / area[1] - DungeonScaling.mult("room_area", party)) <= 0.05, "%d jogadores: área %.2f" % [party, total / area[1]])
	var a := DungeonMap.generate_floor("ardor", "templo_gosma", 2, 9, 2)
	check_eq(a.plaza, DungeonMap.generate_floor("ardor", "templo_gosma", 2, 9, 2).plaza, "a semente não repetiu o andar")


## O amigo refaz a sala do mesmo tamanho.
func test_friend_builds_the_same_floor() -> void:
	_open("combate", 2)
	var plaza: Dictionary = _mod("world").map.plaza
	check_eq(_mod("world").map.party, 2)
	var data: Dictionary = bytes_to_var(var_to_bytes(_mod("world").net_area()))
	_mod("world").apply_area({})
	_mod("world").apply_area(data)
	check_eq(_mod("world").map.plaza, plaza)
	_leave()


func test_minimap_follows_in_a_bigger_floor() -> void:
	var p := MapProjection.new(Vector2i(120, 60), Rect2(0, 0, 96, 64))
	check(p.follow(VillageMap.center_of(Vector2i(100, 30)), Vector2(96, 64)), "não andou")
	var at := p.from_world(VillageMap.center_of(Vector2i(100, 30)))
	check(Rect2(0, 0, 96, 64).has_point(at), "o herói saiu do minimapa: %s" % at)
	var small := MapProjection.new(Vector2i(90, 50), Rect2(0, 0, 96, 64))
	check(not small.follow(Vector2(800, 400), Vector2(96, 64)), "mapa que cabe não anda")
