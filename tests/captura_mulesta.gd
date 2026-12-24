extends Node
## Fotos da Vó Mulesta na praça: a conversa, o treino no boneco e o acerto.
##   godot --path . --rendering-driver opengl3 res://tests/captura_mulesta.tscn -- --pasta=/caminho

var _folder := "user://mulesta"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var pid: String = GameSession.local_player_id
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 20
	ModuleRegistry.get_module("character").sheet(pid).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	world.actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.vo_mulesta + Vector2i.DOWN)
	await _shot("aviso", 1.5)
	await get_tree().create_timer(3.5).timeout
	await _shot("praca", 0.0)
	scene.interact()
	await _shot("conversa", 4.0)
	GameSession.submit_intent("quests.choose", {"option": 0})
	scene._close_dialogue()
	world.actor(pid).position = VillageMap.center_of(Vector2i(26, 19))
	GameSession.submit_intent("combat.equip", {"weapon": "punhos", "slot": 0})
	GameSession.submit_intent("combat.charge", {"hold": true})
	while combat.player(pid).charge < 1.1:
		await get_tree().process_frame
	await _shot("anel", 0.0)
	GameSession.submit_intent("combat.charge", {"hold": false})
	await _shot("tapa", 0.1)
	get_tree().quit()


func _shot(title: String, wait: float) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
