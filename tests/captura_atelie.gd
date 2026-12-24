extends Node
## Fotos do Ateliê: ritual, tela Casual, perfis, ficha, provador e o personagem na vila. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_atelie.tscn -- --pasta=/caminho

var _folder := "user://capturas_atelie"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var pedro: Dictionary = CasualShelf.samples()[0].camadas
	var nicolas: Dictionary = CasualShelf.samples()[1].camadas
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	opening._name = "Tonho"
	opening._casual = pedro
	opening.show_look()
	await _shot("ritual")
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	opening.enter_lobby()
	opening.player_pos = opening.STATIONS[0].pos + Vector2(0, 24)
	opening.interact()
	await _shot("ficha")
	opening.show_casual()
	var panel: AtelierPanel = opening.popup.get_child(-1)
	await _shot("casual")
	panel.put(nicolas)
	panel.show_category("Cabelo")
	panel.choose("look_273")
	panel._scroll.scroll_vertical = 200
	panel.turn()
	panel.walk()
	await _shot("cabelo")
	panel.show_category("Barba")
	await _shot("barba")
	panel.close()
	await _shot("aviso")
	(panel.get_child(-1) as ConfirmBox).cancel()
	panel.open_shelf()
	await _shot("perfis")
	(panel.get_child(-1) as PagePanel).close()
	panel.open_friends()
	(panel.get_child(-1) as AtelierFriends).dress("ze", nicolas)
	(panel.get_child(-1) as AtelierFriends).dress("rafael", pedro)
	await _shot("amigos")
	(panel.get_child(-1) as PagePanel).close()
	panel.put(pedro)
	panel.confirm()
	await _shot("ficha_vestida")
	opening.close_popup()
	await _shot("salao")
	opening.free()
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	world.map = world._generate("ardor", "vila", 5)
	world.add_actor(pid)
	world.tick(0.01)
	scene._drawn_map = world.map
	scene._build_stage()
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(scene.inventory):
		scene.inventory.close()  # o convite do Mestre de Lutas
	await _shot("vila")
	var wardrobe := WardrobePanel.new()
	scene._open_page(wardrobe)
	await _shot("provador")
	# Arma na mão, golpe e queda com a roupa casual, nas quatro direções.
	var stage := Node2D.new()
	stage.scale = Vector2(4, 4)
	stage.z_index = 4000
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color("4c6b4a")
	back.size = Vector2(1000, 600)
	layer.add_child(back)
	layer.add_child(stage)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var view := PlayerView.create(pid, Node2D.new())
	var x := 14
	for name: String in ["idle", "walk", "atacar", "dano", "queda", "pocao"]:
		for row in 4:
			var body := Sprite2D.new()
			body.texture = view.sprite_frames.get_frame_texture("%s_%s" % [name, CharacterSpriteBuilder.DIRECTIONS[row]], 0)
			body.position = Vector2(x, 14 + row * 20)
			stage.add_child(body)
		x += 22
	await _shot("quadros")
	view.get_parent().free()
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(name + ".png"))
	print("FOTO ", name)
