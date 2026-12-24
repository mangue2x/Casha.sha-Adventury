extends Node
## Fotos dos objetivos das salas, um por um, com a tela de verdade.
##   godot --path . --rendering-driver opengl3 res://tests/captura_objetivos.tscn -- --pasta=/caminho

var _folder := "user://objetivos"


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
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	for goal: String in DataRegistry.list_ids("room_goals"):
		world.start_expedition("ruinas_fumaca", 5, "chicletinho")
		await get_tree().create_timer(2.2).timeout
		var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
		room.goal = goal
		world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-2, 2))
		await get_tree().create_timer(0.8).timeout
		combat.player(pid).hp = combat.player(pid).max_hp
		var marks: Array = combat.goals.view.get("marks", [])
		if goal in ["resgate", "mecanismos", "escuridao"]:
			world.actor(pid).position = marks[0].pos + Vector2(18, 0)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, goal])
	get_tree().quit()
