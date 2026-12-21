extends Node
## Tira fotos das telas para conferir o visual. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura.tscn -- --pasta=/caminho

var _folder := "user://capturas"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(scene)
	scene.create_campaign()
	await _shot("ritual")
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "mariapolus"}, func(_r: Dictionary) -> void: pass)
	scene.show_origin()
	await _shot("origem")
	scene.enter_lobby()
	scene.player_pos = scene.STATIONS[0].pos + Vector2(0, 24)
	scene.interact()
	await _shot("ficha")
	scene.free()
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	await _shot("vila")
	get_tree().quit()


func _shot(title: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
