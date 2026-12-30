extends Node
## Fotos da vila com os moradores de perto.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_elenco.tscn -- --pasta=/caminho

var _folder := "user://elenco"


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
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	opening.free()
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	world.map = world._generate("ardor", "vila", 5)
	world.add_actor(pid)
	world.tick(0.01)
	scene._drawn_map = world.map
	scene._build_stage()
	for id: String in ["mestre_sanfona", "ferreiro", "padre_amaro", "tia_branca"]:
		if not world.map.npcs.has(id):
			continue
		world.actor(pid).position = VillageMap.center_of(world.map.npcs[id]) + Vector2(20, 22)
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(scene.inventory):
			scene.inventory.close()  # o convite do Mestre de Lutas
			await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, id])
	# Os quatro personagens que moram em Igarasselva.
	world.map = world._generate("igarasselva", "vila", 5)
	world.add_actor(pid)
	world.tick(0.01)
	scene._drawn_map = world.map
	scene._build_stage()
	for id: String in ["taroba", "peludinho", "mariapolus", "ratao"]:
		world.actor(pid).position = VillageMap.center_of(world.map.npcs[id]) + Vector2(20, 22)
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, id])
	# Os minichefes, um ao lado do outro, de pé e depois caídos.
	var combat := ModuleRegistry.get_module("combat")
	world.start_expedition("ruinas_fumaca", 5, "chicletinho")
	combat.tick(0.0)
	await get_tree().create_timer(2.5).timeout
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	combat.player(pid).grace = 1.0e6
	combat.enemies.clear()
	var x := -120.0
	for type: String in ["golem", "seu_neblino", "dona_trancuda", "gorilson", "seu_bugio", "quebra_lajes", "carvoaldo"]:
		var e: Dictionary = combat.arrive(room, type, world.actor(pid).position + Vector2(x, 34), 3)
		e.state = combat.State.STUNNED
		e.timer = 9.0
		x += 30.0
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder + "/minichefes.png")
	for eid: String in combat.enemies.keys():
		combat.companion_hit(pid, eid, 1.0e6, "")
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder + "/minichefes_mortos.png")
	get_tree().quit()
