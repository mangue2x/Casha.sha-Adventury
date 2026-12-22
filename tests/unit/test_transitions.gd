extends TestCase
## Telas de carregamento e espera do cooperativo. As trocas inteiras, quadro a
## quadro, ficam em res://tests/transicoes.tscn.

const TIP_LINES := 2

var _seq := 0


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _enter_message(pid: String, payload: Dictionary) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make("world.enter", pid, _seq, payload), pid)


func _hero() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Tonho", "lineage": "crianca"}), pid)
	return pid


func test_every_theme_is_complete() -> void:
	for theme in DataRegistry.list_defs("loading"):
		check(ResourceLoader.exists(theme.art), "%s sem fundo" % theme.id)
		check(theme.particle in LoadingScreen.PARTICLE_ROWS, "%s com partícula desconhecida" % theme.id)
		check_eq(theme.drift.size(), 2)
		check(LoadingScreen.pick_tip(theme.id) != "", "%s sem dica" % theme.id)


func test_tips_fit_and_do_not_repeat() -> void:
	var screen: LoadingScreen = load("res://scenes/menus/LoadingScreen.tscn").instantiate()
	Transitions.add_child(screen)
	var label: Label = screen.get_node("Centro/Dica")
	label.text = "palavra ".repeat(16)
	check(label.get_line_count() > TIP_LINES, "a medida das linhas não funciona")
	for tip in DataRegistry.list_defs("tips"):
		label.text = tip.text
		check(label.get_line_count() <= TIP_LINES, "a dica %s não cabe" % tip.id)
		for theme: String in tip.get("in", []):
			check(DataRegistry.has_def("loading", theme), "a dica %s cita um destino que não existe" % tip.id)
	screen.free()
	for i in 40:
		var last := LoadingScreen.pick_tip("vila")
		check(LoadingScreen.pick_tip("vila", last) != last, "dica repetida")


func test_theme_and_title_of_each_area() -> void:
	check_eq(LoadingJobs.theme_for("ludegreens", "vila"), "vila")
	check_eq(LoadingJobs.theme_for("ludegreens", "arredores"), "arredores")
	check_eq(LoadingJobs.theme_for("ludegreens", "masmorra"), "masmorra")
	check_eq(LoadingJobs.title_for("ludegreens", "vila"), "Vila de Ludegreens")
	check_eq(LoadingJobs.title_for("ludegreens", "masmorra"), "Ruínas de Ludegreens")
	check_eq(LoadingJobs.title_for("ludegreens", "masmorra", DungeonMap.generate("ludegreens", 5)), "Ruínas de Ludegreens")
	var level := DungeonMap.generate_floor("ludegreens", "templo_gosma", 2, 5)
	check_eq(LoadingJobs.title_for("ludegreens", "masmorra", level), "Templo da Gosma, andar 2")
	check(LoadingJobs.area_art("ludegreens", "masmorra", level).has("res://assets/masmorras/templo_gosma/piso.png"), "arte da expedição")
	check(LoadingJobs.area_art("ludegreens", "vila").has("res://assets/vila/ferraria.png"), "arte da vila")


func test_group_waits_for_everyone() -> void:
	var a := _hero()
	var b := _hero()
	_world().enter_village(a, "ardor", 99)
	_world().add_actor(b)
	_world().travel_to("arredores")
	check(_world().waiting(), "o mundo não esperou ninguém")
	check_eq(_enter_message(a, {"area": "vila", "seed": 99}).get("error"), "old_area")
	var here := {"area": "arredores", "seed": _world().map_seed}
	check(_enter_message(a, here).ok, "o primeiro não entrou")
	check(_world().waiting(), "não esperou o segundo jogador")
	check(_enter_message(b, here).ok, "o segundo não entrou")
	check(not _world().waiting(), "todos chegaram e o mundo segue parado")
	_world().leave()


func test_late_friend_leaves_and_returns() -> void:
	var a := _hero()
	var b := _hero()
	_world().enter_village(a, "ardor", 99)
	_world().add_actor(b)
	_world().travel_to("arredores")
	var here := {"area": "arredores", "seed": _world().map_seed}
	_enter_message(a, here)
	_world().wait_friends(_world().FRIEND_WAIT - 1.0)
	check(_world().waiting(), "desistiu cedo demais")
	_world().wait_friends(2.0)
	check(not _world().waiting(), "esperou para sempre")
	check(not _world()._actors.has(b), "quem não carregou ficou parado no mundo")
	check(_enter_message(b, here).ok, "o segundo não entrou")
	check(_world()._actors.has(b), "o amigo não voltou")
	_world().leave()


func test_nobody_starts_inside_a_wall() -> void:
	var a := _hero()
	_world().enter_village(a, "ardor", 99)
	for bad: Vector2 in [Vector2(-500, -500), Vector2(NAN, 0), Vector2.INF]:
		_world()._actors[a].position = bad
		_world().check_spawns()
		check(_world()._fits(_world()._actors[a].position), "%s continuou inválida" % bad)
	_world().leave()
