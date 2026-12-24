extends Node
## Fotos do salão do Bora Bora em cada região. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_regioes.tscn -- --pasta=/caminho

var _folder := "user://capturas_regioes"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	opening.free()
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	var patrons := ModuleRegistry.get_module("patrons")
	for stop: Array in [["ardor", "vila"], ["ludegreens", "vila"], ["piratobas", "vila"], ["igarasselva", "arredores"]]:
		world.map = world._generate(stop[0], stop[1], 5)
		world.add_actor(pid)
		world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
		world.tick(0.01)
		scene._drawn_map = world.map
		scene._build_stage()
		if is_instance_valid(scene.inventory):
			scene.inventory.close()
		scene.enter_place(BarSite.PLACE)
		await _wait(0.4)
		var room: RoomPanel = scene.inventory
		room.go("salao_mata" if stop[0] == "igarasselva" else patrons.ROOM, [152, 92] if stop[0] == "igarasselva" else [36, 124])
		await _wait(3.0)
		await _shot(stop[0])
		if stop[0] == "igarasselva":
			room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "wellington")[0])
			await _wait(0.5)
			await _shot("wellington")
			room.child.close()
		room.leave()
		await _wait(0.4)
	print("FOTOS em ", _folder)
	get_tree().quit()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join("regiao_%s.png" % title))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
