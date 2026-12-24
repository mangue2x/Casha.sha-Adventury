extends Node
## Fotos do campo de treino, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_treino.tscn -- --pasta=/caminho

var _folder := "user://treino"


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
	combat.classes.choose(pid, "")
	ModuleRegistry.get_module("character").sheet(pid).journal.get_or_add("expeditions", {})["ruinas_fumaca"] = 1
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var scene: Node = get_child(-1)
	scene._asked_class = true
	await get_tree().create_timer(2.0).timeout
	scene._touch.show()
	for prop: Dictionary in world.map.props:
		if prop.art == "boneco_treino":
			world.actor(pid).position = Vector2(prop.cell.x * VillageMap.TILE + 8, (prop.cell.y + prop.size.y) * VillageMap.TILE + 4)
	await get_tree().create_timer(1.0).timeout
	await _shot("vila")
	scene.interact()
	for tab: String in ["Bonecos", "Inimigos", "Chefes"]:
		scene.inventory.show_tab(tab)
		await _shot("lista_" + tab.to_lower())
	scene.inventory.close()
	for id: String in ["boneco_comum", "boneco_blindado", "boneco_movel", "espadachim_da_bruma", "besteira_de_fuligem", "renato"]:
		GameSession.request("combat.train", {"target": id}, func(r: Dictionary) -> void: print(id, " ", r))
		await get_tree().create_timer(3.0 if id == "boneco_comum" else 0.4).timeout
		scene._touch.show()
		for i in 60:
			if combat.enemies.has(combat.training._foe):
				world.actor(pid).position = combat.enemies[combat.training._foe].pos + Vector2(-14, 8)
			GameSession.submit_intent("combat.attack", {"hold": true})
			await get_tree().process_frame
		await _shot(id)
	scene._open_page(TrainingPanel.open())
	await _shot("sessao")
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
