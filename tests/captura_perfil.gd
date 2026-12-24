extends Node
## Fotos do perfil do aventureiro: carteira, feitos, viagens, menu e a imagem exportada.
##   godot --path . --rendering-driver opengl3 res://tests/captura_perfil.tscn -- --pasta=/caminho

var _folder := "user://perfil"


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
	var pid := GameSession.local_player_id
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	sheet.progression["combat_class"] = "espadachim"
	sheet.progression.level = 27
	var forge := ModuleRegistry.get_module("forge")
	var arms: Array = ["espada", "arco"].map(func(id: String) -> String: return forge.add_weapon(pid, id, "compra").instance_id)
	ModuleRegistry.get_module("combat").loadout(pid).weapons = arms
	sheet.equipment.weapons = arms
	ModuleRegistry.get_module("pets").adopt(pid, "caramelo")
	var trips: Array = []
	for i in 12:
		trips.append({"id": ["masmorra_mago", "ruinas_fumaca", "templo_gosma"][i % 3], "mode": ["destilado", "cerveja"][i % 2], "floor": 1 + i % 3,
			"floors": 3, "time": 700 + i * 41, "party": 1 + i % 2, "at": 1798000000 - i * 90000, "done": i % 4 != 1, "rank": "SABCD"[i % 5], "coins": 210 + i})
	sheet["chronicle"] = {"trips": trips, "arms": {"espada": 412, "arco": 96}, "feats": {"play_s": 93720, "trips": 41, "trips_done": 33, "s_ranks": 6,
		"coop_wins": 12, "deaths": 19, "revived": 14, "crafted": 9, "foes": 2874, "bosses": 38, "max_hit": 64, "max_combo": 47, "perfects": 131,
		"blocked": 905, "healed": 611, "coins": 18450}}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().create_timer(2.5).timeout
	scene.open_menu()
	await _shot("menu")
	scene.menu.open("perfil")
	var panel: ProfilePanel = scene.menu.page
	for tab: String in ProfilePanel.TABS:
		panel.show_tab(tab)
		await _shot(tab.to_lower().replace("í", "i"))
	panel.show_tab("Carteira")
	var image: Image = await panel.picture()
	ImageSaver.store(image.save_png_to_buffer(), "%s/exportada.png" % _folder)
	ImageSaver.show_full(panel, image)
	await _shot("tela_cheia")
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().create_timer(0.4).timeout
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
