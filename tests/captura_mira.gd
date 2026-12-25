extends Node
## Fotos da mira das armas de tiro: ela segue a criatura e o tiro voa reto.
##   godot --path . --rendering-driver opengl3 res://tests/captura_mira.tscn -- --pasta=/caminho

var _folder := "user://mira"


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
	for id: String in ["besta", "revolver_antigo", "varinha_de_madeira"]:
		ModuleRegistry.get_module("forge").add_weapon(pid, id, "compra")
		GameSession._last_seq.erase(pid)
		print(id, " ", GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": id, "slot": 0}), pid).ok)
		combat.enemies.clear()
		combat.shots.clear()
		var at: Vector2 = world.actor(pid).position
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("golem", at + Vector2(-60, 0))]
		foe.merge({"hp": 5000, "max_hp": 5000, "held": 1000.0}, true)
		combat.player(pid).merge({"cooldown": 0.0, "alcoholism": 100.0, "tap_left": 0.15}, true)
		for step in 4:
			foe.pos = at + Vector2(-60, 0).rotated((step - 1) * -0.4)
			await get_tree().create_timer(0.12).timeout
			await _shot("%s_%d" % [id, step + 1])
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
