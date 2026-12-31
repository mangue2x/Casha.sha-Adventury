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


## As ruínas de três andares. A arena de uma sala só é testada em test_inferno.gd.
func _expeditions() -> Array:
	return DataRegistry.list_defs("expeditions").filter(func(d: Dictionary) -> bool: return not d.get("classic", false) and not d.get("arena", false))


## Entra na sala, vence tudo e escolhe a bênção que aparecer. Retorna os tipos.
func _win(pid: String, room: Dictionary) -> Array:
	room.goal = ""  # aqui se testa a expedição; os objetivos estão em test_room_goals.gd
	_put(pid, room.rect.get_center())
	_mod("combat").tick(0.0)
	check(room.closed, "sala %s não fechou" % room.kind)
	var types: Array = room.enemies.map(func(eid: String) -> String: return _mod("combat").enemies[eid].type)
	for turn in 400:  # todas as ondas, com a pausa entre elas
		if room.cleared:
			break
		_mod("combat").player(pid).hp = 1000.0  # ele não se mexe: um golpe entre as ondas o derrubaria
		for eid: String in room.enemies.duplicate():
			if _mod("combat").enemies[eid].state != _mod("combat").State.DEFEATED:
				_mod("combat").companion_hit(pid, eid, 1.0e6, "")
				if not _mod("combat").enemies[eid].type in types:
					types.append(_mod("combat").enemies[eid].type)
		_mod("combat").tick(0.0 if turn < 3 else 0.1)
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
					if room.kind == "secreta":
						continue
					check(seen.has(room.rect.get_center()), where + ": sala isolada")
					check(Rect2i(Vector2i.ONE, m.size - Vector2i(2, 2)).encloses(room.rect), where + ": sala fora do mapa")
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
						check_eq(room.kind, "subchefe" if def.has("subbosses") and number < 3 else plan.last, where)
						if number == 3:
							check_eq(m.rooms[room.links[0]].kind, "descanso", where + ": chefe sem sala de preparação")
				check_eq(fights, 4, where + ": lutas")
				check_eq(m.rooms.filter(func(r: Dictionary) -> bool: return r.last).size(), 1, where)
				check_eq(m.rooms[0].kind, "entrada", where)
				_check_secret(m, where)
				m = DungeonMap.generate_floor("ardor", def.id, number, s)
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
			_put(pid, _mod("world").map.places[IslandMap.gate_of(def.region, def.id)])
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
				check(type in def.enemies + def.get("humanoids", []) + def.get("heralds", []) + [def.get("omen", "")] + def.get("subbosses", []), "%s não é desta masmorra" % type)
			if number == 1:
				check(def.get("omen", "") not in met, "a fraqueza do chefe já no primeiro andar")
				check(def.enemies[2] not in met and def.get("humanoids", ["", "", "-"])[2] not in met, "variedade completa já no primeiro andar")
			var last := _last()
			check_eq(_map().exits.size(), 1, "saída aberta antes da hora")
			var types := _win(pid, last)
			picks = combat.blessings.picks.size()
			if number == 3:
				check_eq(types, [def.boss])
				break
			if number == 2:
				check_eq(types, [def.get("subbosses", ["", def.subboss])[1]])
			check_eq(picks, floori(number / 2.0) + number - 1, "perks ao fim do andar %d" % number)  # a conta dos andares e uma por sala de elite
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
	room.goal = ""  # um objetivo sorteado mudaria a luta desta sala
	_put(pid, room.rect.position + Vector2i(1, 1))
	scene._process(0.016)
	check(scene._gates[room.doors[0]].visible, "porta fechada não aparece")
	_win(pid, room)
	scene._process(0.016)
	scene._process(0.016)
	check_eq(scene._portals.size(), 2, "a escada não apareceu")
	_put(pid, _map().exits.descer)
	scene.interact()
	check(scene.dialogue != null and _map().floor_number == 1, "a escada não perguntou o caminho")
	scene._travel("descer", "calma")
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
		for enemy: String in def.enemies + def.get("heralds", []) + [def.boss] + ([def.subboss] if def.subboss != "" else []):
			check(DataRegistry.has_def("enemies", enemy), "%s: criatura %s" % [def.id, enemy])
			var summon: String = DataRegistry.get_def("enemies", enemy).get("summon", "")
			check(summon == "" or DataRegistry.has_def("enemies", summon), "%s chama %s" % [enemy, summon])
		if def.get("classic", false):
			continue
		check_eq(int(def.floors), 1 if def.get("arena", false) else DungeonMap.FLOORS.size(), def.id)
		for piece: String in ["piso", "parede_topo", "parede_topo_2", "parede_frente", "parede_frente_2", "porta_fechada", "luz", "objetos"]:
			check(ResourceLoader.exists(ExpeditionArt.FOLDER % [def.art, piece]), "%s sem %s" % [def.id, piece])


## Uma sala secreta por andar: isolada e fora do chão até a parede cair, e sem
## abrir buraco em sala nenhuma depois disso.
func _check_secret(m: DungeonMap, where: String) -> void:
	var hidden := m.rooms.filter(func(r: Dictionary) -> bool: return not r.found)
	check_eq(hidden.size(), 1, where + ": salas secretas")
	var room: Dictionary = hidden[0]
	check(Rect2i(Vector2i.ONE, m.size - Vector2i(2, 2)).encloses(room.rect), where + ": secreta fora do mapa")
	check(not m.rooms[room.links[0]].last, where + ": secreta ao lado da última sala")
	check(room.cells.keys().all(func(c: Vector2i) -> bool: return m.blocked.has(c) and not m.plaza.has(c)), where + ": secreta à mostra")
	var cracks := m.features.keys().filter(func(c: Vector2i) -> bool: return m.features[c].kind == "rachadura")
	check_eq(cracks.size(), 1, where + ": paredes rachadas")
	check(m.features[cracks[0]].wall in room.cells and m.rooms[m.features[cracks[0]].room] == room, where + ": rachadura no lugar errado")
	m.reveal_room(room)
	check(m.reachable_from(m.spawn).has(room.rect.get_center()), where + ": secreta sem passagem")
	for other in m.rooms:
		check(other == room or not other.rect.grow(1).intersects(room.rect), where + ": secreta colada")
		if other.kind in DungeonMap.FIGHTS and m.rooms.find(other) != room.links[0]:
			m.close_room(other)
			for cell: Vector2i in m.reachable_from(other.rect.get_center()):
				check(other.rect.has_point(cell), where + ": a secreta furou uma sala")
			for cell: Vector2i in other.doors:
				m.blocked.erase(cell)


## Colher vem antes de sair: nenhum recurso pode nascer encostado numa saída.
func test_resources_leave_the_exits_free() -> void:
	var pid := _arrive()
	for s in 40:
		_floor("templo_gosma", 1 + s % 3, s)
		for exit: String in _map().exits:
			_put(pid, _map().exits[exit])
			check(_mod("world").near_feature(pid).get("kind", "") != "recurso", "recurso na saída %s, semente %d" % [exit, s])
	_leave()


## A fonte e o altar são altos: um recurso encostado aparecia em cima do desenho.
func test_resources_do_not_cover_the_furniture() -> void:
	_arrive()
	for s in 25:
		_floor("ruinas_fumaca", 1, s)
		for cell: Vector2i in _cells("recurso"):
			for at: Vector2i in _map().features:
				if _map().features[at].kind in ["fonte", "bau", "altar"]:
					var step := cell - at
					check(absi(step.x) > 1 or step.y > 1 or step.y < -2, "recurso em cima de %s, semente %d" % [_map().features[at].kind, s])
	_leave()


func _cells(kind: String) -> Array:
	return _map().features.keys().filter(func(c: Vector2i) -> bool: return _map().features[c].kind == kind)


func _floor(id: String, number: int, from_seed: int) -> void:
	_mod("world").start_expedition(id, from_seed)
	if number > 1:
		_mod("world")._open_floor(id, number)
	_mod("combat").tick(0.0)


func test_cracked_wall_opens_the_secret_room() -> void:
	for s in 12:
		var pid := _arrive()
		_floor("templo_gosma", 1 + s % 3, s)
		var cell: Vector2i = _cells("rachadura")[0]
		var secret: Dictionary = _map().rooms[_map().features[cell].room]
		var beside: Dictionary = _map().rooms[secret.links[0]]
		_put(pid, cell)
		if beside.kind in DungeonMap.FIGHTS:
			check_eq(_send(pid, "combat.use").get("error"), "fight", "parede aberta antes da luta")
			_win(pid, beside)
			_put(pid, cell)
		_mod("combat").blessings.reset()  # a bênção sorteada na vitória pode ser a que mostra as salas
		var before := MapDiscovery.progress(_map(), 0).y
		check_eq(MapDiscovery.room_state(_map(), -1 ^ (1 << _map().features[cell].room), _map().features[cell].room), MapDiscovery.HIDDEN)
		var chests := _cells("bau").size()
		var r := _send(pid, "combat.use")
		check(r.ok and r.changes.kind == "rachadura", "seed %d: %s" % [s, r])
		check(secret.found and _map().reachable_from(cell).has(secret.rect.get_center()), "não abriu")
		check_eq(_cells("bau").size(), chests + 1, "sala secreta sem baú")
		check_eq(MapDiscovery.progress(_map(), 0).y, before + 1)
		_put(pid, secret.rect.get_center())
		check(_send(pid, "combat.use").ok, "baú secreto")
		_leave()


## O amigo refaz o andar pela semente e abre a sala que o anfitrião abriu.
func test_friend_sees_the_open_secret_room() -> void:
	_arrive()
	_floor("masmorra_fios", 2, 5)
	var world := _mod("world")
	var area: Dictionary = world.net_area()
	var secret: Dictionary = _map().rooms[-1]
	_map().reveal_room(secret)
	var opened: Dictionary = world.net_area()
	var plaza: Dictionary = _map().plaza.duplicate()
	world.map = null
	world.apply_area(area)
	check(not _map().rooms[-1].found and _map().plaza != plaza, "sala aberta cedo no amigo")
	world.apply_area(opened)
	check(_map().rooms[-1].found, "sala fechada no amigo")
	check_eq(_map().plaza, plaza)
	_leave()


func test_locked_chest_takes_coins() -> void:
	var pid := _arrive()
	for number: int in [1, 2, 3]:
		_floor("ruinas_fumaca", number, 3)
		check_eq(_cells("bau_trancado").size(), 1, "baús trancados no andar %d" % number)
	var cell: Vector2i = _cells("bau_trancado")[0]
	var purse: Dictionary = _mod("character").sheet(pid).progression
	var price := int(DungeonFinds.rules().lock_coins)
	_put(pid, cell)
	purse["coins"] = price - 1
	check_eq(_send(pid, "combat.use").get("error"), "not_enough_coins")
	check(not _map().features[cell].used, "abriu sem pagar")
	purse["coins"] = price + 5
	var r := _send(pid, "combat.use")
	check(r.ok and r.changes.rarity != "comum", "baú trancado: %s" % r)
	check_eq(int(purse.coins), 5)
	check(_cells("arma").size() == 1 and _cells("item").size() == 5, "prêmio do baú")
	_leave()


func test_master_key_opens_one_chest_per_floor() -> void:
	var pid := _arrive()
	_floor("ruinas_fumaca", 1, 3)
	var finds: DungeonFinds = _mod("combat").finds
	_mod("combat").blessings.picks.append(["chave_mestra", "pendente"])
	check_eq(finds.lock_price(), 0)
	_mod("character").sheet(pid).progression["coins"] = 0
	_put(pid, _cells("bau_trancado")[0])
	check(_send(pid, "combat.use").ok, "a chave não abriu")
	check_eq(finds.lock_price(), int(DungeonFinds.rules().lock_coins), "segunda abertura de graça")
	_mod("world")._open_floor("ruinas_fumaca", 2)
	_mod("combat").tick(0.0)
	check_eq(finds.lock_price(), 0, "a chave não voltou no outro andar")
	_leave()


func test_eagle_eye_shows_the_secret_room() -> void:
	_arrive()
	_floor("ruinas_fumaca", 3, 8)
	var i := _map().rooms.size() - 1
	check_eq(MapDiscovery.room_state(_map(), 0, i), MapDiscovery.HIDDEN)
	_mod("combat").blessings.picks.append(["olho_aguia", "pendente"])
	check_eq(MapDiscovery.room_state(_map(), 0, i), MapDiscovery.KNOWN)
	_leave()


## Cada jogador colhe a sua parte, uma vez só.
func test_resources_are_for_each_player() -> void:
	var pid := _arrive()
	var friend := _hero()
	_mod("world").add_actor(friend)
	_floor("templo_gosma", 1, 4)
	var spots := _cells("recurso")
	check_eq(spots.size(), int(DungeonFinds.rules().resources), "recursos no andar")
	var alchemy := _mod("alchemy")
	for id: String in [pid, friend]:
		alchemy.potions(id)
		var f: Dictionary = _map().features[spots[0]]
		var had: int = alchemy.count(id, f.item)
		_put(id, spots[0])
		var r := _send(id, "combat.use")
		check(r.ok and r.changes.kind == "recurso", "não colheu: %s" % r)
		check_eq(alchemy.count(id, f.item), had + int(r.changes.amount))
		check(not _mod("world").is_available(f, id), "colheu duas vezes")
	_leave()


func test_boss_speaks_twice() -> void:
	var speech := BossSpeech.new()
	var lines := DataRegistry.get_def("boss_lines", "renato")
	var boss := {"id": "e1", "type": "renato", "hp": 100.0, "max_hp": 100.0}
	speech.refresh(boss, 0.1)
	check(speech.visible, "o chefe apareceu calado")
	check_eq([speech.text, speech._name.text], [lines.open, DataRegistry.get_def("enemies", "renato").name])
	speech.refresh({}, 0.1)
	check(not speech.visible, "fala por cima de outra tela")
	speech.refresh(boss, 60.0)
	check(not speech.visible, "a fala não acabou")
	boss.hp = 30.0
	speech.refresh(boss, 0.1)
	check(speech.visible and speech.text == lines.low, "sem a fala do fim")
	speech.refresh(boss, 60.0)
	speech.refresh(boss, 0.1)
	check(not speech.visible, "repetiu a fala")
	speech.reset()
	boss.hp = 100.0
	speech.refresh(boss, 0.1)
	check(speech.visible, "calado no mapa novo")
	speech.free()


## Uma faixa pequena: a tela da luta tem 640x360.
func test_boss_speech_stays_small() -> void:
	var speech := BossSpeech.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(speech)  # fora da árvore a letra é medida com o tema padrão
	for lines: Dictionary in DataRegistry.list_defs("boss_lines"):
		for stage: String in ["open", "low"]:
			speech.say(lines.id, stage)
			speech.get_line_count()  # refaz a quebra; antes disso vale a altura da fala anterior
			speech.update_minimum_size()
			speech.get_combined_minimum_size()
			speech.size = speech._box  # como refresh() faz em cada quadro
			check(speech.size.x <= BossSpeech.WIDTH and speech.size.y <= 40.0, "%s: caixa de %s" % [lines.id, speech.size])
			check(speech.get_line_count() * speech.get_line_height() <= speech.size.y - BossSpeech.style.get_minimum_size().y + 1.0,
				"%s: a fala %s não cabe" % [lines.id, stage])
			check(speech._name.size.x + 2.0 * BossSpeech.HORN.get_width() <= speech.size.x + 0.5, "%s: nome em cima do chifre" % lines.id)
	speech.free()


func test_boss_bar_follows_the_boss() -> void:
	var pid := _arrive()
	_floor("ruinas_fumaca", 3, 7)
	var combat := _mod("combat")
	check(BossBar.pick(combat, Vector2.ZERO).is_empty(), "barra sem chefe")
	_put(pid, _last().rect.get_center())
	combat.tick(0.0)
	var boss := BossBar.pick(combat, Vector2.ZERO)
	check_eq(boss.get("type"), "renato")
	boss.fades = 5.0
	check(BossBar.pick(combat, Vector2.ZERO).is_empty(), "cópia na barra")
	boss.fades = 0.0
	combat.companion_hit(pid, boss.id, 1.0e6, "")
	combat.tick(0.0)
	check(BossBar.pick(combat, Vector2.ZERO).is_empty(), "barra depois da vitória")
	_leave()


func test_boss_bar_changes_color_with_the_life() -> void:
	for step: Array in [[1.0, BossBar.YELLOW], [0.67, BossBar.YELLOW], [0.66, BossBar.ORANGE], [0.34, BossBar.ORANGE], [0.33, BossBar.RED], [0.0, BossBar.RED]]:
		check_eq(BossBar.tone(step[0]), step[1], "cor com %d%% da vida" % roundi(step[0] * 100))


func test_boss_bar_names_every_boss() -> void:
	var bar := BossBar.new()
	bar.place(Vector2(8, 6), 358.0)  # a tela mais estreita, 640x360
	for def in DataRegistry.list_defs("enemies").filter(func(d: Dictionary) -> bool: return d.behavior == "chefe"):
		bar.refresh({"id": def.id, "def": def, "hp": 50.0, "max_hp": 100.0}, 0.1)
		check(bar.visible, def.id)
		check(bar.text_width() <= bar.size.x, "nome fora da barra: %s, %d" % [def.id, bar.text_width()])
	bar.free()


## Quem entrou na sala do amigo recebe o chefe pela rede e vê a mesma barra.
func test_boss_bar_shows_for_the_guest() -> void:
	var combat := _mod("combat")
	combat.enemies.clear()
	combat.net_apply_enemies([["ent_chefe", "renato", Vector2.ZERO, 30.0, 100.0, combat.State.CHASE, 0.0, Vector2.DOWN, 0.0, "", false, 0.0, 0.0, 1, {}, 0.0, "", Vector2.ZERO, 0.0, "", ""]])
	var boss := BossBar.pick(combat, Vector2.ZERO)
	check_eq(boss.get("type"), "renato")
	check_eq(BossBar.tone(boss.hp / boss.max_hp), BossBar.RED)
	combat.enemies.clear()


## A barra toma o lugar do nome do jogador e não encosta em nada que se toca ou se lê.
func test_boss_bar_keeps_the_rest_of_the_screen_free() -> void:
	var character := _mod("character")
	var save := _mod("save")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	save.campaign = {"seed": 12, "participants": []}
	character.sheet(pid).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	_floor("ruinas_fumaca", 3, 7)
	scene._process(0.016)
	check(scene._info.visible and not scene._boss_bar.visible, "barra sem chefe")
	_put(pid, _last().rect.get_center())
	_mod("combat").tick(0.0)
	scene._process(0.016)
	check(scene._boss_bar.visible and not scene._info.visible, "sem barra na luta")
	var view: Vector2 = scene.get_viewport_rect().size
	var bar := Rect2(scene._boss_bar.position, scene._boss_bar.size)
	check(bar.size.x > view.x * 0.25 and bar.size.x < view.x * 0.42, "tamanho da barra: %s" % bar)
	check(bar.end.x < scene._drinks_pad.position.x + scene._drinks.position.x, "barra nas bebidas")
	check(bar.end.y <= scene._hearts.position.y - HeartsBar.PIXEL, "barra nos corações")
	scene.free()
	_leave()
