extends TestCase
## Módulo 09: o que a tela mostra com até quatro amigos na sala.

var _ids: Array = []


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


## Cinco fichas prontas; a primeira é a deste aparelho. A sala é só a lista.
func _gather() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	_ids = [GameSession.local_player_id]
	for i in 4:
		_ids.append(Ids.new_id(Ids.PREFIX_PLAYER))
	for i in 5:
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _ids[i]))
		var intent := Intent.make("character.perform_ritual", _ids[i], GameSession._last_seq.get(_ids[i], 0) + 1, {"name": ["Dora", "Zefa", "Tonho", "Bia", "Caco"][i]})
		check(GameSession.receive_remote_intent(intent, _ids[i]).ok, "ritual")
	_mod("network")._room = _ids.duplicate()


func _scatter() -> void:
	_mod("network")._room.clear()
	_mod("character").unload_all()


func test_profile_visits_every_friend_and_comes_back() -> void:
	_gather()
	check_eq(ProfilePanel.partners(), _ids.slice(1))
	var panel := ProfilePanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	var seen: Array = []
	for i in 5:
		seen.append(panel._pid)
		panel.turn_card()
	check_eq(seen, _ids)
	check_eq(panel._pid, _ids[0], "não voltou ao próprio")
	panel.turn_card()
	panel.turn_card()
	_mod("network")._room = [_ids[0], _ids[3]]  # quem estava na tela saiu da sala
	panel.turn_card()
	check_eq(panel._pid, _ids[0])
	panel.free()
	_scatter()


func test_lobby_gives_each_friend_a_place() -> void:
	_gather()
	var hall: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(hall)
	hall.enter_lobby()
	check_eq(hall.guests.map(func(g: Dictionary) -> String: return g.pid), _ids.slice(1))
	check_eq(hall.guests.map(func(g: Dictionary) -> int: return g.spot), [0, 1, 2, 3])
	_mod("network")._room.erase(_ids[2])
	hall._meet_guests(true)
	check_eq(hall.guests.map(func(g: Dictionary) -> int: return g.spot), [0, 2, 3], "quem ficou mudou de lugar")
	_mod("network")._room.append(_ids[2])
	hall._meet_guests(true)
	check_eq(hall.guests[-1].spot, 1, "quem voltou não achou o lugar livre")
	hall.free()
	_scatter()


func test_names_never_cover_each_other() -> void:
	_gather()
	var ground := Node2D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(ground)
	var views: Array = []
	for i in range(1, 5):
		views.append(PlayerView.create(_ids[i], ground))
		views[-1].position = Vector2(i * 6, 0)
	PlayerView.space_names(views)
	var heights: Array = views.map(func(v: PlayerView) -> float: return v._tag.position.y)
	heights.sort()
	check_eq(heights, [-58.0, -48.0, -38.0, -28.0])
	for i in 4:
		views[i].position.x = i * 200
	PlayerView.space_names(views)
	check(views.all(func(v: PlayerView) -> bool: return v._tag.position.y == -28.0), "longe, o nome volta ao lugar")
	ground.free()
	_scatter()


func test_big_groups_arrive_side_by_side() -> void:
	_gather()
	var world := _mod("world")
	world.enter_village(_ids[0], "ardor", 5)
	for pid: String in _ids.slice(1):
		world.add_actor(pid)
	world.travel_to("masmorra")
	var spots := {}
	for pid: String in world.player_ids():
		var at: Vector2 = world.actor(pid).position
		check(world.map.is_free(VillageMap.cell_of(at)), "chegou dentro da parede")
		spots[at] = true
	check(spots.size() >= 3, "todos no mesmo ponto: %s" % [spots.keys()])
	world.leave()
	_mod("combat").tick(0.0)
	_scatter()


func test_player_keeps_the_visual_side_when_walking_vertically_and_stopping() -> void:
	_gather()
	var pid: String = _ids[0]
	var world := _mod("world")
	world.enter_village(pid, "ardor", 5)
	_mod("combat").tick(0.0)
	var ground := Node2D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(ground)
	var view := PlayerView.create(pid, ground)
	var actor: Dictionary = world.actor(pid)
	view.refresh(10.0)
	var steps := [
		[Vector2.LEFT, "left", "walk_left"],
		[Vector2.UP, "up", "walk_left"],
		[Vector2.ZERO, "up", "idle_left"],
		[Vector2.DOWN, "down", "walk_left"],
		[Vector2.RIGHT, "right", "walk_right"],
		[Vector2.UP, "up", "walk_right"],
		[Vector2.ZERO, "up", "idle_right"],
	]
	for step in steps:
		actor.dir = step[0]
		actor.facing = step[1]
		actor.position += step[0] * 2.0
		view.refresh(10.1)
		check_eq(view.animation, StringName(step[2]))
	ground.free()
	world.leave()
	_mod("combat").tick(0.0)
	_scatter()
