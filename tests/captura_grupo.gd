extends Node
## Fotos com cinco jogadores: salão, perfil, vila, arredores e masmorra. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_grupo.tscn -- --pasta=/caminho
## Os amigos são fichas deste mesmo processo, sem rede.

const NAMES := ["Zefa", "Tonho da Lua", "Bia", "Caco"]

var _folder := "user://grupo"
var _ids: Array = []


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var network := ModuleRegistry.get_module("network")
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Dora", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	GameSession.submit_intent("combat.set_class", {"id": ""})
	network.port = randi_range(20000, 45000)
	network.host()
	for i in NAMES.size():
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1,
			{"name": NAMES[i], "lineage": DataRegistry.list_ids("lineages")[i]}), pid)
		_ids.append(pid)
	network.state = network.State.OFF  # a sala não manda nada; só a lista importa
	network._room = [GameSession.local_player_id] + _ids
	menu.enter_lobby()
	await _wait(0.6)
	await _shot("salao")
	var profile := ProfilePanel.new()
	menu.ui.add_child(profile)
	profile.turn_card()
	await _wait(0.3)
	await _shot("perfil")
	menu.free()
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	GameSession.submit_intent("combat.set_class", {"id": ""})
	await _wait(1.5)
	for pid: String in _ids:
		world.add_actor(pid)
	await _wait(1.0)
	await _shot("vila")
	world.start_expedition("ruinas_fumaca", 5, "chicletinho")
	world._loading.clear()
	await _wait(1.5)
	world._loading.clear()
	await _wait(1.0)
	await _shot("masmorra")
	combat._hurt_player(_ids[1], 1, 1.0e6, "")
	for p: Dictionary in combat._players.values():
		p.grace = 1.0e6
	combat.player(_ids[2]).hp *= 0.4
	await _wait(1.0)
	await _shot("caido")
	combat.player(GameSession.local_player_id).grace = 0.0
	combat._hurt_player(GameSession.local_player_id, 1, 1.0e6, "")
	combat.player(GameSession.local_player_id).out = true
	await _wait(1.0)
	await _shot("espectador")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
