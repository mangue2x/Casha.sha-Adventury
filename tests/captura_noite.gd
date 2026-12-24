extends Node
## Fotos dos salões do Bora Bora de dia, à noite, de madrugada e na chuva. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_noite.tscn -- --pasta=/caminho

const LOOKS := [["dia", 13.0, "sol"], ["noite", 20.5, "nublado"], ["madrugada", 1.5, "sol"], ["chuva", 13.0, "chuva"], ["madrugada_chuva", 2.0, "tempestade"]]

var _folder := "user://capturas_noite"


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
	for stop: Array in [["piratobas", "vila", "salao_bora"], ["igarasselva", "arredores", "salao_mata"]]:
		world.map = world._generate(stop[0], stop[1], 5)
		world.add_actor(pid)
		world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
		world.tick(0.01)
		scene._drawn_map = world.map
		scene._build_stage()
		for look: Array in LOOKS:
			_set_sky(stop[0], look[1], look[2])
			if is_instance_valid(scene.inventory):
				scene.inventory.close()
			scene.enter_place(BarSite.PLACE)
			await _wait(0.4)
			var room: RoomPanel = scene.inventory
			room.go(stop[2], [200, 126])
			await _wait(2.5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_folder.path_join("%s_%s.png" % [stop[2], look[0]]))
			room.leave()
			await _wait(0.4)
	print("FOTOS em ", _folder)
	get_tree().quit()


## Leva o relógio até um dia em que faz este clima nesta hora.
func _set_sky(region: String, hour: float, weather: String) -> void:
	var sky := ModuleRegistry.get_module("sky")
	var world_seed := int(ModuleRegistry.get_module("save").campaign.seed)
	for day in range(1, 400):
		var minutes := day * 1440.0 + hour * 60.0
		if sky.weather_at(world_seed, region, int(minutes / float(sky.rules().block))) == weather:
			sky._book()["minutes"] = minutes
			return


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
