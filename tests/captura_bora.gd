extends Node
## Fotos das telas dos selos e do Bora Bora. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_bora.tscn -- --pasta=/caminho

var _folder := "user://capturas_bora"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"})
	opening.free()
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	await _shot("hud")
	await _seals(scene, pid)
	get_tree().quit()


func _seals(scene: Node, pid: String) -> void:
	var alchemy := ModuleRegistry.get_module("alchemy")
	for i in [2, 23, 45, 60, 77, 95]:
		alchemy.register(pid, "selo_%02d" % i)
		alchemy.add_item(pid, "selo_%02d" % i, 3)
	if is_instance_valid(scene.inventory):
		scene.inventory.close()  # o convite do Mestre de Lutas
	scene._open_page(InventoryPanel.new())
	await _shot("selos")
	scene.inventory.show_tab("album")
	await _shot("album")
	scene.inventory.label_id = "selo_45"
	scene.inventory.refresh()
	await _shot("album_detalhe")
	scene.inventory.close()


func _shot(title: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
