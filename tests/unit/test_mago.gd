extends TestCase
## Igarasselva: trilha da mata, masmorra própria e o chefe Mago.

const ISLAND := "igarasselva"
const DT := 0.05


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(region := ISLAND) -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	if region != "ardor":
		_mod("world").travel_region(region)
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _put(pid: String, cell: Vector2i) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(cell)


func _map() -> VillageMap:
	return _mod("world").map


## Leva o jogador até a sala do Mago, com a luta começada. Retorna o chefe.
func _fight(pid: String) -> Dictionary:
	_mod("world").start_expedition("masmorra_mago", 5)
	_mod("world")._open_floor("masmorra_mago", 3)
	_mod("combat").tick(0.0)
	var room: Dictionary = (_map() as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	_put(pid, room.rect.get_center() + Vector2i(3, 0))
	_mod("combat").tick(0.0)
	var boss: Dictionary = _mod("combat").enemies[room.enemies[0]]
	check_eq(boss.type, "mago")
	return boss


func _monkeys() -> Array:
	return _mod("combat").enemies.values().filter(func(e: Dictionary) -> bool:
		return e.type == "macaco_binario" and e.state != _mod("combat").State.DEFEATED)


## Arma o golpe já com a direção travada e roda até ele acabar.
func _cast(boss: Dictionary, attack: String, dir: Vector2, time := 0.6) -> void:
	boss.attack = attack
	boss.dir = dir
	boss.state = _mod("combat").State.PREPARE
	boss.timer = 0.01
	var left := time
	while left > 0.0:
		_mod("combat").tick(DT)
		left -= DT


func test_trail_is_open_for_every_seed() -> void:
	var trail := IslandMap.trail_of(ISLAND)
	for s in 40:
		var m := IslandMap.generate_trail(ISLAND, s)
		var where := "trilha seed %d" % s
		var seen := m.reachable_from(m.spawn)
		for id: String in m.exits:
			check(seen.has(m.exits[id]), "%s: %s inalcançável" % [where, id])
		check_eq(m.enemy_cells.size(), int(trail.enemy_count), where)
		check_eq(m.resources.size(), int(trail.resource_count), where)
		for cell: Vector2i in m.enemy_cells + m.resources.keys():
			check(seen.has(cell), where + ": algo fora de alcance")
		for cell: Vector2i in m.enemy_cells:
			check(m.level_at(cell) >= int(trail.levels[0]) and m.level_at(cell) <= int(trail.levels[1]), where + ": nível")
		for item: String in trail.resources:
			check(item in m.resources.values(), "%s: sem %s" % [where, item])
		var chest := DataRegistry.get_def("spots", "bau_da_trilha")
		var reach := float(DataRegistry.get_def("balance", "scenery").range)
		check(seen.keys().any(func(c: Vector2i) -> bool:
			return VillageMap.center_of(c).distance_to(Vector2(chest.base[0], chest.base[1])) < reach - 2.0), where + ": baú")
		check_eq(IslandMap.generate_trail(ISLAND, s).enemy_cells, m.enemy_cells, where + ": a seed não repetiu")
	for item: String in trail.resources:
		check(DataRegistry.has_def("ingredients", item), item)


func test_village_trail_and_dungeon_are_linked() -> void:
	var pid := _enter()
	_put(pid, _map().places.trilha_igarasselva)
	check(GameSession.submit_intent("world.travel", {"to": "arredores"}).ok, "a trilha não abriu")
	_mod("combat").tick(0.0)
	check(_map() is IslandMap and _map().area == "arredores" and _map().region_id == ISLAND, "não é a trilha")
	var types: Array = _mod("combat").enemies.values().map(func(e: Dictionary) -> String: return e.type)
	check(not types.is_empty() and types.all(func(t: String) -> bool: return t in IslandMap.trail_of(ISLAND).enemies), str(types))
	check_eq(_mod("scenery").spots().map(func(s: Dictionary) -> String: return s.id), ["bau_da_trilha", "folha_trilha"])
	check(not _map().exits.has("masmorra"), "a trilha ainda leva à masmorra")
	_put(pid, _map().exits.vila)
	check(GameSession.submit_intent("world.travel", {"to": "vila"}).ok, "não voltou à vila")
	_put(pid, _map().places.portal_01)
	check_eq(GameSession.submit_intent("world.expedition", {"id": "ruinas_fumaca"}).get("error"), "unknown_expedition")
	check_eq(_mod("world").expeditions_here().map(func(d: Dictionary) -> String: return d.id), ["salao_olorff", "masmorra_mago", "festa_entrosa", "corte_jokenpo"])
	check(GameSession.submit_intent("world.expedition", {"id": "masmorra_mago", "difficulty": "cerveja"}).ok, "a masmorra não abriu")
	check_eq((_map() as DungeonMap).expedition, "masmorra_mago")
	_put(pid, _map().exits.arredores)
	check(GameSession.submit_intent("world.travel", {"to": "arredores"}).ok, "não saiu")
	check(_map() is IslandMap and _map().area == "vila" and _map().region_id == ISLAND, "saiu em outro lugar")
	check_eq(_mod("world").near_place(pid), "portal_01", "voltou longe do portal")
	_leave()


## Cada porta mostra só as masmorras dela, e toda expedição da ilha tem uma porta.
func test_each_gate_opens_its_own_dungeons() -> void:
	var pid := _enter()
	var world := _mod("world")
	var gates := {"porta_salao": ["salao_olorff", "festa_entrosa"], "portal_01": ["masmorra_mago"], "porta_jokenpo": ["corte_jokenpo"]}
	check(world.expeditions_at(pid).is_empty(), "abriu longe de uma porta")
	for def: Dictionary in world.expeditions_here():
		check(IslandMap.gate_of(ISLAND, def.id) in gates, "sem porta: " + def.id)
	for gate: String in gates:
		_put(pid, _map().places[gate])
		check_eq(world.expeditions_at(pid).map(func(d: Dictionary) -> String: return d.id), gates[gate], gate)
	check_eq(GameSession.submit_intent("world.expedition", {"id": "masmorra_mago", "difficulty": "cerveja"}).get("error"), "too_far")
	var marks := MapMarkers.fixed(pid).filter(func(m: Dictionary) -> bool: return m.kind == "masmorra")
	check_eq(marks.size(), 3, "portas no mapa")
	_leave()


func test_home_ruins_do_not_offer_the_new_dungeon() -> void:
	var pid := _enter("ardor")
	_mod("world").travel_to("arredores")
	_put(pid, _map().exits.masmorra)
	check_eq(GameSession.submit_intent("world.expedition", {"id": "masmorra_mago", "difficulty": "cerveja"}).get("error"), "unknown_expedition")
	check_eq(_mod("world").expeditions_here().size(), 4)
	_leave()


func test_beam_hurts_only_who_stays_in_the_lane() -> void:
	var pid := _enter()
	var boss := _fight(pid)
	var me: Dictionary = _mod("world").actor(pid)
	var p: Dictionary = _mod("combat").player(pid)
	p.shield = 0.0
	me.position = boss.pos + Vector2(40, 0)
	var before: float = p.hp
	_cast(boss, "zero_um", Vector2.RIGHT, 0.3)
	var after: float = p.hp
	check(after < before, "o feixe não feriu")
	_mod("combat").tick(DT)
	check_eq(p.hp, after, "feriu duas vezes")
	# Fora do corredor, nada acontece, mesmo perto do chefe.
	me.position = boss.pos + Vector2(40, 30)
	_cast(boss, "zero_um", Vector2.RIGHT, 0.4)
	check_eq(p.hp, after, "feriu fora do corredor")
	# O feixe para na parede.
	for line: Array in _mod("combat").beam_lines(boss):
		check(_map().is_free(VillageMap.cell_of(line[1])), "atravessou a parede")
	boss.raged = true
	check_eq(_mod("combat").beam_lines(boss).size(), int(boss.def.beam.rage_beams))
	_leave()


func test_warning_locks_the_direction() -> void:
	var pid := _enter()
	var boss := _fight(pid)
	var combat := _mod("combat")
	var me: Dictionary = _mod("world").actor(pid)
	me.position = boss.pos + Vector2(48, 0)
	boss.state = combat.State.CHASE
	boss.cooldown = 0.0
	combat.tick(DT)
	check_eq([boss.state, boss.attack], [combat.State.PREPARE, "zero_um"])
	var dir: Vector2 = boss.dir
	me.position = boss.pos + Vector2(0, 40)
	combat.tick(DT)
	check_eq(boss.dir, dir, "a linha seguiu o jogador")
	_leave()


func test_pulse_calls_two_monkeys_at_a_time() -> void:
	var pid := _enter()
	var boss := _fight(pid)
	var combat := _mod("combat")
	combat.player(pid).hp = 1.0e6
	check_eq(combat._boss_choice(boss, 90.0), "zero_um")
	check_eq(combat._boss_choice(boss, 10.0), "pancada")
	for turn in int(boss.def.pulse.max):
		boss.casts = int(boss.def.pulse.every)
		check_eq(combat._boss_choice(boss, 90.0), "pulso")
		_cast(boss, "pulso", Vector2.RIGHT, 0.1)
		check_eq(_monkeys().size(), int(boss.def.summon_count))
		boss.casts = int(boss.def.pulse.every)
		check(combat._boss_choice(boss, 90.0) != "pulso", "chamou mais com os primeiros de pé")
		for e: Dictionary in _monkeys():
			combat.companion_hit(pid, e.id, 1.0e6, "")
	boss.casts = 99
	check(combat._boss_choice(boss, 90.0) != "pulso", "passou do limite")
	_leave()


func test_half_life_asks_for_help_through_the_portals() -> void:
	var pid := _enter()
	var boss := _fight(pid)
	var combat := _mod("combat")
	boss.hp = int(boss.max_hp / 2.0)
	combat._enrage(boss)
	check(_monkeys().is_empty(), "os macacos vieram sem portal")
	check_eq(combat._boss_choice(boss, 90.0), "pulso")
	_leave()


func test_beating_the_mago_ends_the_quest() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	quests._quests_of(pid)["passagem"] = {"step": 0, "done": true}
	check_eq(quests._quest_action(pid, "tiao", "aceitar"), "")
	var quest := DataRegistry.get_def("quests", "zero_ou_um")
	check_eq(quests.current_step(pid, "zero_ou_um").id, "mago_vencer")
	var entry: Dictionary = quests.tracked(pid).filter(func(e: Dictionary) -> bool: return e.quest == "zero_ou_um")[0]
	check_eq([MapMarkers.quest_stop(entry), MapMarkers.quest_place(entry)], [ISLAND, "masmorra_mago"])
	check_eq(MapMarkers._quest_cells(entry, quest, pid), [_map().places.portal_01])
	var boss := _fight(pid)
	for turn in 4:
		for e: Dictionary in _mod("combat").enemies.values():
			if e.state != _mod("combat").State.DEFEATED:
				_mod("combat").companion_hit(pid, e.id, 1.0e6, "")
		_mod("combat").tick(0.0)
	check_eq(boss.state, _mod("combat").State.DEFEATED)
	check_eq(quests.expeditions_done(pid, "masmorra_mago"), 1)
	check_eq(quests.current_step(pid, "zero_ou_um").id, "mago_contar")
	check(_map().exits.has("retorno"), "sem portal de volta")
	_put(pid, _map().exits.retorno)
	check(GameSession.submit_intent("world.travel", {"to": "retorno"}).ok, "não voltou")
	check(_map().area == "vila" and _map().region_id == ISLAND, "o portal levou a outra vila")
	_leave()


func test_friend_rebuilds_the_same_trail() -> void:
	_enter()
	_mod("world").travel_to("arredores")
	var area: Dictionary = _mod("world").net_area()
	var cells: Array = _map().resources.keys()
	_mod("world").leave()
	_mod("world").apply_area(area)
	check(_map() is IslandMap and _map().area == "arredores", "outro mapa")
	check_eq(_map().resources.keys(), cells)
	_mod("world").apply_area({})
	_leave()


func test_art_is_complete() -> void:
	var def := DataRegistry.get_def("enemies", "mago")
	for piece: String in ["aviso", "zero_um", "pulso", "portal", "arena"]:
		check(ResourceLoader.exists(ExpeditionArt.FOLDER % [def.fx, piece]), piece)
	for id: String in IslandMap.trail_of(ISLAND).enemies + DataRegistry.get_def("expeditions", "masmorra_mago").enemies + ["seu_bugio", "mago"]:
		check(DataRegistry.has_def("enemies", id), id)
		check(ResourceLoader.exists("res://assets/creatures/%s.png" % id), "sem arte: " + id)
	for rank: String in ["D", "C", "B", "A", "S"]:
		check_eq(DataRegistry.list_defs("materials").filter(func(m: Dictionary) -> bool:
			return m.get("boss", "") == "mago" and rank in m.ranks).size(), 1, "material do rank " + rank)
