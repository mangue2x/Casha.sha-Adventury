extends Node
## Fotos das salas da masmorra, uma por formato, com a câmera de verdade.
##   godot --path . --rendering-driver opengl3 res://tests/captura_salas.tscn -- --pasta=/caminho

var _folder := "user://salas"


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
	var done := {}
	for try: Array in [["ruinas_fumaca", 5], ["templo_gosma", 8]]:
		world.start_expedition(try[0], try[1])
		combat.tick(0.0)
		await get_tree().create_timer(2.5).timeout
		for room in world.map.rooms:
			if room.found and room.kind in DungeonMap.FIGHTS and not done.has(room.shape):
				done[room.shape] = true
				world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-3, 2))
				await get_tree().create_timer(1.3).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, room.shape])
				combat.player(pid).hp = 6.0
				for eid: String in room.enemies.duplicate():
					combat.companion_hit(pid, eid, 1.0e6, "")
				await get_tree().create_timer(0.4).timeout
	# O maior mapa vem do último andar.
	world._open_floor("ruinas_fumaca", 3)
	await get_tree().create_timer(2.5).timeout
	for room in world.map.rooms:
		if room.last:
			world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(2, 12))
	await get_tree().create_timer(2.0).timeout
	get_viewport().get_texture().get_image().save_png(_folder + "/chefe.png")
	get_tree().quit()
