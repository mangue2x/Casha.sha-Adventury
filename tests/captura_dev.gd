extends Node
## Fotos do painel de teste, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_dev.tscn -- --pasta=/caminho

var _folder := "user://dev"


func _ready() -> void:
	Roster.pretend([])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "look": {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul",
		"hat": "chapeu", "outfit": "manto", "cloth": "teal", "accessory": "capa", "gear": "palha"}}, func(r: Dictionary) -> void: print(r.ok))
	menu.free()
	var combat := ModuleRegistry.get_module("combat")
	combat.classes.choose(GameSession.local_player_id, "")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var scene: Node = get_child(-1)
	scene._asked_class = true
	await get_tree().create_timer(3.0).timeout
	for i in 5:  # o gesto do celular
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		tap.position = Vector2(60, 40) * get_viewport().get_screen_transform().get_scale()
		Input.parse_input_event(tap)
		await get_tree().process_frame
	await _shot("inicio")
	scene.inventory.command("start", {}, "", true)
	await get_tree().create_timer(4.0).timeout
	var overlay: Node = scene.get_node("PainelDev")
	overlay.toggle()
	scene.inventory.command("level", {"level": 30})
	scene.inventory.command("domain", {"id": "taroba"})
	scene.inventory.command("weapon", {"id": "espada"})
	for id: String in scene.inventory.TABS:
		scene.inventory.show_tab(id)
		await _shot(id)
	scene.inventory.close()
	await get_tree().create_timer(0.3).timeout
	var world := ModuleRegistry.get_module("world")
	overlay.place("espadachim_da_bruma", 12)
	overlay.mark(world.actor(GameSession.local_player_id).position + Vector2(40, -20))
	await _shot("marca")
	overlay.confirm()
	overlay.mark(VillageMap.center_of(world.map.rooms[0].rect.position - Vector2i(1, -4)))
	await _shot("marca_invalida")
	overlay.stop_placing()
	for i in 90:
		GameSession.submit_intent("combat.attack", {"hold": true})
		await get_tree().process_frame
	await _shot("luta")
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
