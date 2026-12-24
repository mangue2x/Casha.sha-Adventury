extends Node
## Fotos do Mestre de Habilidades e das técnicas dos caminhos, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_caminhos.tscn -- --pasta=/caminho

var _folder := "user://caminhos"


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
	var progression: Dictionary = ModuleRegistry.get_module("character").sheet(pid).progression
	combat.classes.choose(pid, "lutador")
	progression.level = 25
	Evolution.sync(progression)
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var scene: Node = get_child(-1)
	scene._asked_class = true
	await get_tree().create_timer(2.0).timeout
	scene._touch.show()
	var door := VillageMap.center_of(VillageMap.NPC_CELLS[ClassPaths.MASTER] + Vector2i.DOWN)
	world.actor(pid).position = door
	await get_tree().create_timer(1.0).timeout
	await _shot("vila")
	scene.interact()
	await _shot("painel")
	for node: String in ["t1", "t2", "tec"]:
		GameSession.request("combat.learn_path", {"path": "boxeador", "node": node}, func(r: Dictionary) -> void: print(node, " ", r))
	scene.inventory._pick("tec")
	await _shot("painel_tecnica")
	for id: String in ["mago", "arqueiro"]:
		scene.inventory.show_class(id)
		await _shot("painel_" + id)
	scene.inventory.close()
	for d in DataRegistry.list_defs("class_paths"):
		GameSession.request("combat.try_path", {"path": d.id}, func(r: Dictionary) -> void: print(d.id, " ", r))
		await get_tree().create_timer(2.0).timeout
		scene._touch.show()
		world.actor(pid).position = combat.enemies[combat.training._foe].pos + Vector2(-26, 4)
		await get_tree().create_timer(0.2).timeout
		GameSession.submit_intent("combat.technique", {})
		await get_tree().create_timer(0.12).timeout
		await _shot("tecnica_" + d.id)
		await get_tree().create_timer(0.9).timeout
		for i in int(d.final.every):
			combat.paths.trigger(pid, d.final.on, combat.enemies[combat.training._foe].pos)
		var view: CombatView = scene.find_children("*", "CombatView", true, false)[0]
		for fact: Dictionary in combat.events.filter(func(f: Dictionary) -> bool: return f.type == "path"):
			view._show_fact(fact)
		await get_tree().create_timer(0.12).timeout
		await _shot("final_" + d.id)
		GameSession.request("combat.train_leave", {}, func(_r: Dictionary) -> void: pass)
		await get_tree().create_timer(1.5).timeout
		world.actor(pid).position = door
		await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
