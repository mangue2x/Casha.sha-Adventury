extends TestCase
## Módulo 06 — objetivos das salas: sorteio, solução com um jogador só, prêmio
## uma vez, e o que vai para o amigo.

const DT := 0.05

var _seq := 0
var _pid := ""
var _room := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _goals() -> RoomGoals:
	return _combat().goals


## Entra numa expedição e fecha a porta de uma sala com este objetivo.
func _open(goal: String, seed := 5, mode := "chicletinho") -> void:
	_pid = Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", _pid, _seq, {"name": "Zefa", "lineage": "crianca"}), _pid)
	_mod("world").enter_village(_pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", seed, mode)
	_combat().rng.seed = seed
	_combat().tick(0.0)
	_room = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	_room.goal = goal
	# Por uma porta, como no jogo, e não no meio da sala.
	for cell: Vector2i in _mod("world").map.reachable_from(_mod("world").map.spawn):
		if _room.rect.grow(-1).has_point(cell):
			_put(VillageMap.center_of(cell))
			break
	_step()
	check(_room.closed, goal + ": a porta não fechou")


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _put(at: Vector2) -> void:
	_mod("world").actor(_pid).position = at


func _step(times := 1) -> void:
	for i in times:
		_combat().player(_pid).hp = 1.0e6
		_combat().tick(DT)
		_combat().player(_pid).hp = 1.0e6


func _wipe() -> void:
	for eid: String in _room.enemies:
		if _combat().enemies[eid].state != _combat().State.DEFEATED:
			_combat()._set_state(_combat().enemies[eid], _combat().State.DEFEATED, 99.0)


func _coins() -> int:
	return int(_mod("character").sheet(_pid).progression.coins)


## Joga a sala até o fim, sozinho. Retorna quantos segundos levou.
func _solve(goal: String) -> float:
	var time := 0.0
	while not _room.cleared and time < 90.0:
		var marks: Array = _goals().view.get("marks", [])
		match goal:
			"cacada":
				_combat()._set_state(_combat().enemies[_goals().now.prey], _combat().State.DEFEATED, 99.0)
			"memoria":
				if _goals().now.show < 0:
					_put(VillageMap.center_of(_room.rect.position + Vector2i.ONE))  # sai da placa antes de pisar na outra
					_step()
					_put(marks[_goals().now.order[_goals().view.count]].pos)
			"cristal", "invasao", "instavel":
				_wipe()
			_:
				for m: Dictionary in marks:
					if not m.on:
						_put(m.pos)
						break
				_wipe()
		_step()
		time += DT
	return time


## Mil andares: a parte de salas com objetivo é a pedida, nenhum se repete no
## andar, e nunca há três lutas comuns em seguida.
func test_goals_on_a_thousand_floors() -> void:
	var fights := 0
	var with_goal := 0
	var seen := {}
	for s in 1000:
		var number := s % 3 + 1
		var m := DungeonMap.generate_floor("ardor", "ruinas_fumaca", number, s)
		var here := {}
		for room in m.rooms:
			if room.kind != "combate":
				check_eq(room.goal, "", "objetivo em sala de " + room.kind)
				continue
			fights += 1
			var plain: Array = room.links.filter(func(j: int) -> bool: return m.rooms[j].kind == "combate" and m.rooms[j].goal == "")
			if room.goal == "":
				check(plain.size() < 2, "semente %d: três lutas iguais em seguida" % s)
				continue
			with_goal += 1
			seen[room.goal] = true
			check(not here.has(room.goal), "semente %d repete %s" % [s, room.goal])
			here[room.goal] = true
			check(int(DataRegistry.get_def("room_goals", room.goal).floor) <= number, room.goal + " cedo demais")
	var part := 100.0 * with_goal / fights
	check(part >= 42.0 and part <= 58.0, "%.1f%% das lutas têm objetivo" % part)
	check_eq(seen.size(), DataRegistry.list_ids("room_goals").size(), "objetivo que nunca aparece")


func test_same_seed_same_goals() -> void:
	var a := DungeonMap.generate_floor("ardor", "ruinas_fumaca", 2, 77)
	var b := DungeonMap.generate_floor("ardor", "ruinas_fumaca", 2, 77)
	check_eq(a.rooms.map(func(r: Dictionary) -> String: return r.goal), b.rooms.map(func(r: Dictionary) -> String: return r.goal))


func test_every_goal_can_be_solved_alone() -> void:
	for goal: String in DataRegistry.list_ids("room_goals"):
		for seed: int in [3, 8]:
			_open(goal, seed)
			var before := _coins()
			check_eq(_goals().view.get("id", ""), goal)
			var time := _solve(goal)
			check(_room.cleared, "%s: não abriu em %d s" % [goal, time])
			check(_coins() > before, goal + ": sem prêmio")
			check(_goals().view.is_empty(), goal + ": objetivo ficou depois da sala")
			check_eq(_combat().brain.combat.hazards.size(), 0, goal + ": perigo ficou depois da sala")
			var paid := _coins()
			_step(20)
			check_eq(_coins(), paid, goal + ": prêmio repetido")
			_leave()


## Matar tudo não basta quando o objetivo é outro.
func test_wiping_is_not_enough() -> void:
	for goal: String in ["resgate", "cristal", "mecanismos", "memoria", "escuridao", "fuga"]:
		_open(goal)
		_put(VillageMap.center_of(_room.rect.position + Vector2i.ONE))
		for i in 30:
			_wipe()
			_step()
			if _goals().view.is_empty():
				break
		check(not _room.cleared, goal + " abriu sem o objetivo")
		_leave()


func test_marks_are_reachable_and_apart() -> void:
	for goal: String in ["mecanismos", "memoria", "escuridao", "fuga"]:
		for seed in range(1, 9):
			_open(goal, seed)
			var map: DungeonMap = _mod("world").map
			var marks: Array = _goals().view.marks
			var want := int(DataRegistry.get_def("room_goals", goal).params.get("marks", 1))
			check_eq(marks.size(), want, "%s: marcas na semente %d" % [goal, seed])
			for m: Dictionary in marks:
				check(_room.rect.has_point(VillageMap.cell_of(m.pos)) and map.is_free(VillageMap.cell_of(m.pos)), goal + ": marca fora do chão")
				check(marks.all(func(o: Dictionary) -> bool: return o == m or o.pos.distance_to(m.pos) > RoomGoals.PLATE * 2.0), goal + ": marcas coladas")
			_leave()


## O cristal quebrado não prende ninguém: a sala abre sem prêmio.
func test_broken_crystal_opens_without_reward() -> void:
	_open("cristal")
	var before := _coins()
	_goals().now.hp = 0.0
	_step()
	check(_goals().now.lost, "não quebrou")
	_wipe()
	_step(3)
	check(_room.cleared, "a sala não abriu")
	check_eq(_coins(), before, "pagou pelo cristal quebrado")
	_leave()


## Quem cerca o cristal chega até ele e o fere quando o jogador está longe.
func test_siege_reaches_the_crystal() -> void:
	_open("cristal")
	_put(VillageMap.center_of(_room.rect.position + Vector2i.ONE))
	_step(300)
	check(_goals().now.is_empty() or _goals().now.hp < 100.0, "ninguém chegou ao cristal")
	_leave()


func test_wrong_plate_starts_over() -> void:
	_open("memoria")
	while _goals().now.show >= 0:
		_step()
	var order: Array = _goals().now.order
	var wrong: int = range(4).filter(func(i: int) -> bool: return i != order[0])[0]
	_put(_goals().view.marks[wrong].pos)
	_step()
	check_eq(_goals().view.count, 0)
	check(_goals().now.show >= 0, "não mostrou de novo")
	check(not _room.cleared, "abriu com a placa errada")
	_leave()


## Sem dificuldade, a masmorra continua como era.
func test_no_goal_without_difficulty() -> void:
	_open("resgate", 5, "")
	check(_goals().view.is_empty(), "objetivo sem dificuldade")
	_wipe()
	_step()
	check(_room.cleared, "não abriu")
	_leave()


func test_friend_sees_the_same_goal() -> void:
	_open("mecanismos")
	_put(_goals().view.marks[1].pos)
	_step(10)
	var copy := RoomGoals.new(_combat())
	copy.apply(bytes_to_var(var_to_bytes(_goals().snapshot())))
	check_eq(copy.view, _goals().view)
	check(copy.view.marks[1].part > 0.0, "progresso não foi")
	copy.apply([])
	check(copy.view.is_empty(), "objetivo ficou na tela do amigo")
	_leave()


func test_every_goal_has_its_art() -> void:
	for goal: String in DataRegistry.list_ids("room_goals"):
		check(ResourceLoader.exists(RoomGoalBar.SYMBOL % goal), goal + " sem símbolo")
	for art: String in ["alavanca", "cristal", "tocha", "portal", "grade"]:
		check(ResourceLoader.exists(RoomGoalView.ART % art), art + " sem desenho")
