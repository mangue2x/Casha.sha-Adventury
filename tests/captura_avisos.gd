extends Node
## Fotos dos avisos por cima do jogo: arma no chão, troca, ganhos e aviso comprido.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_avisos.tscn -- --pasta=/caminho [--toque] [--canhoto]

var _folder := "user://avisos"
var _scene: Node


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg == "--toque":
			Shortcuts.touch = true
		elif arg == "--canhoto":
			Settings._values["left_handed"] = true
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Julio", "lineage": "crianca"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var forge := ModuleRegistry.get_module("forge")
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.merge({"level": 9, "xp": 323}, true)
	forge.add_weapon(pid, "manoplas_de_bronze", "achada")
	forge.add_weapon(pid, "espada", "achada")
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "tesouro")[0]
	var cell: Vector2i = room.rect.get_center() + Vector2i(0, 2)
	world.actor(pid).position = VillageMap.center_of(cell)
	for id: String in ["sangue_divino", "coracao_divino", "explosao_cadeia"]:
		if DataRegistry.has_def("perks", id):
			combat.blessings.picks.append([id, "comum"])
	await _wait(6.0)
	await _shot("sem_aviso")
	world.map.features[cell] = {"kind": "arma", "weapon": "faixas_de_treinamento", "taken": [], "used": false}
	await _wait(0.5)
	await _shot("arma")
	GameSession.request("combat.use", {}, _scene._on_used)
	await _wait(0.4)
	await _shot("troca")
	world.map.features.erase(cell)
	await _wait(3.0)
	for text: String in ["+2 Folha Lunar", "+1 Mel", "+1 Mel", "Baú raro! Pegue o que quiser!"]:
		_scene.toast(text)
	await _wait(0.4)
	await _shot("ganhos")
	await _wait(2.5)
	_scene.toast("Segure a Carga e solte quando o anel ficar preto.")
	await _wait(0.4)
	await _shot("comprido")
	# A pergunta ao fechar o jogo, por cima do aviso.
	ExitGuard._show(ExitRules.question(ExitRules.QUIT, _scene.exit_facts()), func() -> void: pass)
	await _wait(0.4)
	await _shot("fechar")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		ModuleRegistry.get_module("combat").player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
