extends Node
## Fotos das ondas: entrada da sala, luta, pausa com os avisos no chão e sala limpa.
##   godot --path . --rendering-driver opengl3 res://tests/captura_ondas.tscn -- --pasta=/caminho [--dupla]

var _folder := "user://ondas"
var _pair := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		_pair = _pair or arg == "--dupla"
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
	if _pair:
		var friend := Ids.new_id(Ids.PREFIX_PLAYER)
		ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", friend))
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", friend, 1, {"name": "Zefa", "lineage": "crianca"}), friend)
		world.add_actor(friend)
	for id: String in ["ruinas_fumaca", "masmorra_fios", "templo_gosma", "masmorra_mago"]:
		world.start_expedition(id, 5, "chicletinho")
		combat.tick(0.0)
		await get_tree().create_timer(2.5).timeout
		var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
		room.goal = "" if id != "templo_gosma" else "resgate"
		room.shape = "grande_aberta"
		world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-3, 2))
		await _wait(combat, 1.2)
		_shot(id + "_1_entrada")
		await _wait(combat, 2.4)
		_shot(id + "_2_luta")
		for turn in 8:  # quem espera na fila também precisa cair
			for eid: String in room.enemies.duplicate():
				if combat.enemies[eid].state != combat.State.DEFEATED:
					combat.companion_hit(pid, eid, 1.0e6, "")
			await _wait(combat, 0.1)
			if combat.waves.view.get("timer", 0.0) > 0.0:
				break
		await _wait(combat, 1.2)
		_shot(id + "_3_pausa")
	get_tree().quit()


func _wait(combat: GameModule, seconds: float) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		for p: Dictionary in combat._players.values():
			p.hp = p.max_hp
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _shot(title: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
