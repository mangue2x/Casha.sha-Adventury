extends TestCase
## Módulos 04, 06, 08 e 09: expedições de três andares.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	return pid


## Um jogador na entrada das ruínas.
func _arrive() -> String:
	var pid := _hero()
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	_put(pid, _mod("world").map.exits.masmorra)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _put(pid: String, cell: Vector2i) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(cell)


func _map() -> DungeonMap:
	return _mod("world").map


func _expeditions() -> Array:
	return DataRegistry.list_defs("expeditions").filter(func(d: Dictionary) -> bool: return not d.get("classic", false))


## Entra na sala, vence tudo e escolhe a bênção que aparecer. Retorna os tipos.
func _win(pid: String, room: Dictionary) -> Array:
	_put(pid, room.rect.get_center())
	_mod("combat").tick(0.0)
	check(room.closed, "sala %s não fechou" % room.kind)
	var types: Array = room.enemies.map(func(eid: String) -> String: return _mod("combat").enemies[eid].type)
	for turn in 3:
		for eid: String in room.enemies.duplicate():
			if _mod("combat").enemies[eid].state != _mod("combat").State.DEFEATED:
				_mod("combat").companion_hit(pid, eid, 1.0e6, "")
		_mod("combat").tick(0.0)
	check(room.cleared, "sala %s não abriu" % room.kind)
	_mod("combat").tick(0.0)
	if not _mod("combat").blessings.offer.is_empty():
		_send(pid, "combat.choose", {"option": 0})
		_mod("combat").tick(0.0)
	return types


func _last() -> Dictionary:
	return _map().rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]


func test_floors_are_valid() -> void:
	for def: Dictionary in _expeditions():
		for number: int in [1, 2, 3]:
			for s in 60:
				var where := "%s andar %d seed %d" % [def.id, number, s]
				var m := DungeonMap.generate_floor("ardor", def.id, number, s)
				var plan: Dictionary = DungeonMap.FLOORS[number - 1]
				var seen := m.reachable_from(m.spawn)
				var fights := 0
				for i in m.rooms.size():
					var room := m.rooms[i]
					check(seen.has(room.rect.get_center()), where + ": sala isolada")
					check(Rect2i(Vector2i.ONE, VillageMap.SIZE - Vector2i(2, 2)).encloses(room.rect), where + ": sala fora do mapa")
					for other in m.rooms:
						check(other == room or not other.rect.grow(1).intersects(room.rect), where + ": salas coladas")
					if room.kind in DungeonMap.FIGHTS:
						fights += 1
						# Fechada, a sala não tem buraco.
						m.close_room(room)
						for cell: Vector2i in m.reachable_from(room.rect.get_center()):
							check(room.rect.has_point(cell), where + ": sala com buraco")
						for cell: Vector2i in room.doors:
							m.blocked.erase(cell)
					if room.last:
						check(i > 0 and room.depth >= DungeonMap.MIN_BOSS_DEPTH, where + ": fim perto da entrada")
						check_eq(room.kind, plan.last, where)
						if number == 3:
							check_eq(m.rooms[room.links[0]].kind, "descanso", where + ": chefe sem sala de preparação")
				check_eq(fights, 4, where + ": lutas")
				check_eq(m.rooms.filter(func(r: Dictionary) -> bool: return r.last).size(), 1, where)
				check_eq(m.rooms[0].kind, "entrada", where)
				for cell: Vector2i in m.features.keys() + m.exits.values():
					check(m.is_free(cell), where + ": objeto na parede")
				check_eq(DungeonMap.generate_floor("piratobas", def.id, number, s).plaza, m.plaza, where + ": a seed não repetiu o andar")
	var layouts := {}
	for s in 20:
		layouts[hash(DungeonMap.generate_floor("ardor", "ruinas_fumaca", 1, s).plaza)] = true
	check(layouts.size() > 15, "andares repetidos demais")


func test_same_seed_repeats_the_whole_expedition() -> void:
	var pid := _arrive()
	var runs: Array = []
	for i in 2:
		var floors: Array = []
		_mod("world").start_expedition("templo_gosma", 77)
		for number in 3:
			floors.append(_map().plaza)
			if number < 2:
				_mod("world")._open_floor("templo_gosma", number + 2)
		runs.append(floors)
	check_eq(runs[0], runs[1])
	check(runs[0][0] != runs[0][1], "andares iguais")
	check(not _mod("world").actor(pid).is_empty(), "jogador sumiu")
	_leave()


func test_entrance_rules() -> void:
	var pid := _arrive()
	check_eq(_send(pid, "world.expedition", {"id": "nada"}).get("error"), "unknown_expedition")
	_put(pid, _mod("world").map.exits.vila)
	check_eq(_send(pid, "world.expedition", {"id": "ruinas_fumaca"}).get("error"), "too_far")
	_put(pid, _mod("world").map.exits.masmorra)
	check(_send(pid, "world.expedition", {"id": "ruinas_antigas", "difficulty": "chicletinho"}).ok, "não abriu as ruínas antigas")
	check_eq(_map().expedition, "", "a campanha perdeu a masmorra dela")
	check_eq(_mod("world").near_exit(pid), "")
	_leave()


## As expedições de três andares do começo ao fim, com as criaturas de cada uma.
func test_whole_expeditions() -> void:
	for def: Dictionary in _expeditions():
		var pid := _arrive()
		var combat := _mod("combat")
		if def.has("region"):
			_mod("world").travel_region(def.region)
			_mod("world").travel_to("arredores")
			_put(pid, _mod("world").map.exits.masmorra)
			combat.tick(0.0)
		check(_send(pid, "world.expedition", {"id": def.id, "difficulty": "chicletinho"}).ok, def.id)
		combat.tick(0.0)
		var picks := 0
		for number: int in [1, 2, 3]:
			check_eq(_map().floor_number, number, def.id)
			check_eq(combat.blessings.picks.size(), picks, "perks perdidas na escada")
			var met := {}
			for room in _map().rooms:
				if room.kind in DungeonMap.FIGHTS and not room.last:
					for type: String in _win(pid, room):
						met[type] = true
			for type: String in met:
				check(type in def.enemies + def.get("humanoids", []), "%s não é desta masmorra" % type)
			if number == 1:
				check(def.enemies[2] not in met and def.get("humanoids", ["", "", "-"])[2] not in met, "variedade completa já no primeiro andar")
			var last := _last()
			check_eq(_map().exits.size(), 1, "saída aberta antes da hora")
			var types := _win(pid, last)
			picks = combat.blessings.picks.size()
			if number == 3:
				check_eq(types, [def.boss])
				break
			if number == 2:
				check_eq(types, [def.subboss])
			check_eq(picks, floori(number / 2.0), "perks ao fim do andar %d" % number)
			var p: Dictionary = combat.player(pid)
			p.hp = 1.0
			p.power_rest = 20.0
			_put(pid, _map().exits.descer)
			check(_send(pid, "world.travel", {"to": "descer"}).ok, "a escada não funciona")
			combat.tick(0.0)
			check_eq(combat.player(pid).hp, 1.0, "a escada curou")
			check(combat.player(pid).power_rest > 19.0, "a escada zerou a recarga")
			check(combat.enemies.is_empty(), "criaturas do andar de cima")
		check_eq(_mod("quests").expeditions_done(pid, def.id), 1, "conclusão")
		_put(pid, _map().exits.retorno)
		check(_send(pid, "world.travel", {"to": "retorno"}).ok, "portal de volta")
		combat.tick(0.0)
		check_eq(_mod("world").map.area, "vila")
		check(combat.blessings.picks.is_empty(), "perk saiu da expedição")
		_leave()


## O fim do segundo andar dá a perk mesmo para quem pulou salas.
func test_second_floor_always_gives_a_perk() -> void:
	for skipped in 2:
		var pid := _arrive()
		_mod("world").start_expedition("ruinas_fumaca", 9)
		_mod("combat").tick(0.0)
		_win(pid, _last())
		check_eq(_mod("combat").blessings.picks.size(), 0, "um andar só")
		_mod("world")._open_floor("ruinas_fumaca", 2)
		_mod("combat").tick(0.0)
		if skipped == 1:
			_win(pid, _map().rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0])
		check_eq(_mod("combat").blessings.picks.size(), 0)
		_win(pid, _last())
		check_eq(_mod("combat").blessings.picks.size(), 1)
		_leave()


func test_nobody_descends_leaving_a_fallen_ally() -> void:
	var pid := _arrive()
	var friend := _hero()
	_mod("world").add_actor(friend)
	_mod("world").start_expedition("masmorra_fios", 3)
	_mod("combat").tick(0.0)
	_win(pid, _last())
	_mod("combat")._hurt_player(friend, 1, 1.0e6, "")
	_put(pid, _map().exits.descer)
	check_eq(_send(pid, "world.travel", {"to": "descer"}).get("error"), "ally_down")
	_mod("combat").downed.rise(friend)
	check(_send(pid, "world.travel", {"to": "descer"}).ok, "não desceu")
	check_eq(_mod("world").player_ids().size(), 2)
	_leave()


## O cliente refaz o mesmo andar com o que o host manda.
func test_client_rebuilds_the_floor() -> void:
	_arrive()
	_mod("world").start_expedition("masmorra_fios", 41)
	_mod("world")._open_floor("masmorra_fios", 2)
	var plaza: Dictionary = _map().plaza
	var area: Dictionary = bytes_to_var(var_to_bytes(_mod("world").net_area()))
	_mod("world").apply_area({})
	check(_mod("world").apply_area(area), "não trocou de mapa")
	check_eq([_map().expedition, _map().floor_number], ["masmorra_fios", 2])
	check_eq(_map().plaza, plaza)
	_leave()


func test_scene_shows_the_expedition() -> void:
	var character := _mod("character")
	var save := _mod("save")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	character.sheet(pid).journal["expeditions"] = {"templo_gosma": 2}
	save.campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	_mod("world").travel_to("arredores")
	scene._process(0.016)
	_put(pid, _mod("world").map.exits.masmorra)
	scene.interact()
	for id: String in DataRegistry.list_ids("expeditions"):
		scene.dialogue.select(id)
	scene.dialogue.closed.emit()
	check(scene.dialogue == null, "Voltar não fechou")
	scene.interact()
	scene.dialogue.chosen.emit("templo_gosma")
	scene.dialogue.confirm()
	scene._process(0.016)
	check("Templo da Gosma: andar 1" in scene._info.text, scene._info.text)
	_put(pid, _map().exits.arredores)
	scene.interact()
	scene._process(0.016)
	check(_mod("world").map is DungeonMap and scene.dialogue != null, "abandonou sem confirmar")
	scene._close_dialogue()
	var room := _last()
	_put(pid, room.rect.position + Vector2i(1, 1))
	scene._process(0.016)
	check(scene._gates[room.doors[0]].visible, "porta fechada não aparece")
	_win(pid, room)
	scene._process(0.016)
	scene._process(0.016)
	check_eq(scene._portals.size(), 2, "a escada não apareceu")
	_put(pid, _map().exits.descer)
	scene.interact()
	scene._process(0.016)
	check_eq(_map().floor_number, 2)
	_put(pid, _map().exits.arredores)
	scene.interact()
	scene._travel("arredores")
	scene._process(0.016)
	check_eq(_mod("world").map.area, "arredores", "não abandonou")
	scene.free()
	character.unload_all()


func test_data_is_consistent() -> void:
	for def in DataRegistry.list_defs("expeditions"):
		for enemy: String in def.enemies + [def.boss] + ([def.subboss] if def.subboss != "" else []):
			check(DataRegistry.has_def("enemies", enemy), "%s: criatura %s" % [def.id, enemy])
			var summon: String = DataRegistry.get_def("enemies", enemy).get("summon", "")
			check(summon == "" or DataRegistry.has_def("enemies", summon), "%s chama %s" % [enemy, summon])
		if def.get("classic", false):
			continue
		check_eq(int(def.floors), DungeonMap.FLOORS.size(), def.id)
		for piece: String in ["piso", "parede_topo", "parede_topo_2", "parede_frente", "parede_frente_2", "porta_fechada", "luz", "objetos"]:
			check(ResourceLoader.exists(ExpeditionArt.FOLDER % [def.art, piece]), "%s sem %s" % [def.id, piece])
