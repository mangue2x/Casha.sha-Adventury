extends TestCase
## Módulo 04 — escolha do caminho na escada, com voto.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(party: int) -> Array:
	var pids: Array = []
	for i in party:
		var pid: String = GameSession.local_player_id if i == 0 else Ids.new_id(Ids.PREFIX_PLAYER)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
		if i == 0:
			_mod("world").enter_village(pid, "ardor", 5)
		else:
			_mod("world").add_actor(pid)
		pids.append(pid)
	_mod("world").start_expedition("ruinas_fumaca", 5, "chicletinho")
	_to_stairs(pids[0])
	return pids


func _to_stairs(pid: String) -> void:
	var map: VillageMap = _mod("world").map
	map.exits["descer"] = map.rooms[0].rect.get_center()
	_mod("world").actor(pid).position = VillageMap.center_of(map.exits["descer"])


func _send(pid: String, type: String, payload: Dictionary) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func _count(m: DungeonMap, kind: String) -> int:
	return m.rooms.filter(func(r: Dictionary) -> bool: return r.kind == kind).size()


## Cada caminho cumpre o que promete, em todo andar em que aparece.
func test_paths_change_the_rooms() -> void:
	check_eq(Array(PathChoice.problems()), [])
	for number: int in [2, 3]:
		for s in 40:
			var plain := DungeonMap.generate_floor("ardor", "ruinas_fumaca", number, s)
			for def in DataRegistry.list_defs("floor_paths"):
				var m := DungeonMap.generate_floor("ardor", "ruinas_fumaca", number, s, 1, def.id)
				for kind: String in ["tesouro", "descanso", "elite", "combate"]:
					check_eq(_count(m, kind) - _count(plain, kind), def.add.count(kind) - def.drop.count(kind), "%s, andar %d, semente %d: %s" % [def.id, number, s, kind])
				check_eq(m.reachable_from(m.rooms[0].rect.get_center()).size() + m.crates.size(), m.plaza.size(), "sala sem caminho")
				check_eq(DungeonMap.generate_floor("ardor", "ruinas_fumaca", number, s, 1, def.id).plaza, m.plaza, "a semente não repetiu o andar")


func test_alone_goes_down_at_once() -> void:
	var pid: String = _enter(1)[0]
	check_eq(_send(pid, "world.travel", {"to": "descer", "path": "atalho_falso"}).get("error"), "bad_path")
	check(_send(pid, "world.travel", {"to": "descer", "path": "braba"}).ok, "não desceu")
	var map: DungeonMap = _mod("world").map
	check_eq([map.floor_number, map.path], [2, "braba"])
	_leave()


func test_group_votes_and_host_breaks_the_tie() -> void:
	var pids := _enter(2)
	_to_stairs(pids[1])
	check_eq(_send(pids[0], "world.path", {"id": 1, "path": "calma"}).get("error"), "no_vote")
	check(_send(pids[1], "world.travel", {"to": "descer", "path": "moedas"}).ok, "não abriu a votação")
	check_eq(_mod("world").map.floor_number, 1, "desceu sem o outro")
	var id: int = _mod("world").paths.ballot.id
	check_eq(_send(pids[0], "world.path", {"id": id + 1, "path": "calma"}).get("error"), "no_vote")
	check(_send(pids[0], "world.path", {"id": id, "path": "calma"}).ok, "voto recusado")
	check_eq([_mod("world").map.floor_number, _mod("world").map.path], [2, "calma"])
	check_eq(_mod("world").net_area().path, "calma")
	_leave()


## Quem não responde não segura o grupo, quem sai não conta, e ninguém desce
## com alguém caído.
func test_vote_always_ends() -> void:
	var pids := _enter(2)
	_send(pids[0], "world.travel", {"to": "descer", "path": "braba"})
	_mod("world").paths.tick(PathChoice.VOTE_TIME + 0.1)
	check_eq(_mod("world").map.path, "braba", "o tempo não decidiu")
	_to_stairs(pids[0])
	_send(pids[0], "world.travel", {"to": "descer", "path": "calma"})
	_mod("world").actor(pids[1]).frozen = true
	_mod("world").paths.tick(0.1)
	check_eq([_mod("world").paths.ballot.state, _mod("world").map.floor_number], ["desfeita", 2])
	_mod("world").actor(pids[1]).frozen = false
	_to_stairs(pids[0])
	_send(pids[0], "world.travel", {"to": "descer", "path": "calma"})
	_mod("world").remove_actor(pids[1])
	_mod("world").paths.tick(0.1)
	check_eq(_mod("world").map.floor_number, 3, "esperou quem saiu")
	_leave()
