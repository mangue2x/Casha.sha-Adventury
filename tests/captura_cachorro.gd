extends Node
## Quadros do Cachorro Ouvido parado, andando e em cada forma, para montar um GIF.
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/captura_cachorro.tscn -- --pasta=/caminho

var _folder := "user://cachorro"
var _count := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "peludinho"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	world.travel_to("arredores")
	await get_tree().create_timer(3.0).timeout
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	combat.enemies.clear()
	print("herói na tela em ", get_viewport().get_canvas_transform() * world.actor(pid).position)
	await _shoot("normal", 40)
	for shape: String in ["lobisomem", "gorila", "sapo"]:
		combat.enemies.clear()
		combat.player(pid).merge({"power": "", "power_rest": 0.0, "max_hp": 999, "hp": 999.0, "alcoholism": 100.0, "cooldown": 99.0}, true)
		await _shoot(shape, 8)
		GameSession._last_seq.erase(pid)
		GameSession.receive_remote_intent(Intent.make("combat.power", pid, 1, {}), pid)
		combat.player(pid).shape = shape
		world.actor(pid).facing = "right"
		await _shoot(shape, 32)
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("golem", world.actor(pid).position + Vector2(26 if shape != "sapo" else 44, 0))]
		foe.merge({"hp": 5000, "max_hp": 5000, "held": 1000.0, "blind": 1000.0}, true)
		var place: Vector2 = foe.pos
		for blow in 6:
			foe.pos = place
			combat.player(pid).cooldown = 0.0
			combat._attack(pid, foe)
			combat.moves._told.append_array(combat.events)
			combat.player(pid).cooldown = 99.0
			await _shoot(shape, 16)
	get_tree().quit()


func _shoot(name: String, frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d_%s.png" % [_folder, _count, name])
		_count += 1
		await get_tree().process_frame
