extends Node
## Fotos do combate: sequência, golpe carregado, esquiva perfeita, botões e preferências.
##   godot --path . --rendering-driver opengl3 res://tests/captura_golpes.tscn -- --pasta=/caminho

var _folder := "user://golpes"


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
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	world.travel_to("arredores")
	await get_tree().create_timer(1.0).timeout
	for id: String in ["espada", "martelo", "lanca", "adaga", "cajado", "panela"]:
		if DataRegistry.get_def("weapons", id).is_empty():
			print("sem arma ", id)
			continue
		ModuleRegistry.get_module("forge").add_weapon(pid, id, "compra")
		GameSession._last_seq.erase(pid)
		print(id, " ", GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": id, "slot": 0}), pid))
		combat.enemies.clear()
		world.actor(pid).facing = "left"
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("golem", world.actor(pid).position + Vector2(-18, 0))]
		foe.merge({"hp": 5000, "max_hp": 5000, "held": 1000.0}, true)
		for step in 3:
			combat.player(pid).merge({"cooldown": 0.0, "alcoholism": 100.0}, true)
			combat._attack(pid, foe)
			await get_tree().create_timer(0.08).timeout
			await _shot("%s_%d" % [id, step + 1])
			await get_tree().create_timer(0.2).timeout
	GameSession._last_seq.erase(pid)
	GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": "martelo", "slot": 0}), pid)
	combat.player(pid).cooldown = 0.0
	Input.action_press("charge")
	await get_tree().create_timer(0.7).timeout
	await _shot("carga_1")
	await get_tree().create_timer(0.8).timeout
	await _shot("carga_2")
	Input.action_release("charge")
	await get_tree().create_timer(0.08).timeout
	await _shot("carga_solta")
	await get_tree().create_timer(0.6).timeout
	GameSession.submit_intent("world.dodge")
	combat._hurt_player(pid, 1, 4.0, "")
	await get_tree().create_timer(0.06, true, false, true).timeout
	await _shot("esquiva_perfeita")
	await get_tree().create_timer(0.5, true, false, true).timeout
	await _shot("depois_da_esquiva")
	scene.free()
	menu = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	for tab: String in ["Combate", "Interface", "Controles"]:
		var page := SettingsPanel.new()
		page.tab = tab
		add_child(page)
		page.refresh()
		await get_tree().create_timer(0.4).timeout
		await _shot("config_" + tab)
		page.free()
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
