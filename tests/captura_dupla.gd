extends Node
## Fotos dos golpes que os chefes só usam em dupla.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_dupla.tscn -- --pasta=/caminho

var _folder := "user://dupla"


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
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", friend))
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", friend, 1, {"name": "Zefa", "lineage": "crianca"}), friend)
	world.start_expedition("ruinas_fumaca", 5, "chicletinho")
	await get_tree().create_timer(2.0).timeout
	world.add_actor(friend)
	for plan: Array in [["ruinas_fumaca", "renato", "silhuetas"], ["masmorra_fios", "rita", "marca"], ["templo_gosma", "malucaca", "cacada"], ["masmorra_mago", "mago", "runas"]]:
		world.start_expedition(plan[0], 5, "chicletinho")
		world._open_floor(plan[0], 3)
		await get_tree().create_timer(1.0).timeout
		world._loading.clear()  # o amigo daqui não tem aparelho para avisar que carregou
		await get_tree().create_timer(1.5).timeout
		var last: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
		var middle := VillageMap.center_of(last.rect.get_center())
		world.actor(pid).position = middle + Vector2(-46, 34)
		world.actor(friend).position = middle + Vector2(46, 34)
		for p: Dictionary in combat._players.values():
			p.grace = 1.0e6
		combat.tick(0.0)
		await get_tree().create_timer(0.4).timeout
		var boss: Dictionary = BossBar.pick(combat, world.actor(pid).position)
		get_child(-1)._boss_speech._left = 0.0
		boss.state = combat.State.CHASE
		boss.cooldown = 99.0
		if plan[2] == "runas":
			boss.hp = int(boss.max_hp * 0.45)
		else:
			boss.attack = plan[2]
			combat.bosses.perform(boss, combat.director.target(boss))
		await get_tree().create_timer(0.9).timeout
		await _shot(plan[1])
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
