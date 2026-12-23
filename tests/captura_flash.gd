extends Node
## Quadros do Flash Negro, da carga ao impacto, para montar um GIF.
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/captura_flash.tscn -- --pasta=/caminho

const FRAMES := 105

var _folder := "user://flash"


func _ready() -> void:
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
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	world.travel_to("arredores")
	await get_tree().create_timer(3.0).timeout
	ModuleRegistry.get_module("forge").add_weapon(pid, "espada", "compra")
	GameSession._last_seq.erase(pid)
	GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": "espada", "slot": 0}), pid)
	combat.enemies.clear()
	world.actor(pid).facing = "right"
	var foe: Dictionary = combat.enemies[combat.spawn_enemy("golem", world.actor(pid).position + Vector2(20, 0))]
	foe.merge({"hp": 5000, "max_hp": 5000}, true)
	combat.player(pid).merge({"cooldown": 0.0, "alcoholism": 10.0, "max_hp": 999, "hp": 999.0}, true)
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await get_tree().create_timer(0.5).timeout
	foe.pos = world.actor(pid).position + Vector2(20, 0)
	print("herói na tela em ", get_viewport().get_canvas_transform() * world.actor(pid).position)
	Input.action_press("charge")
	for i in FRAMES:
		if Input.is_action_pressed("charge") and combat.player(pid).charge >= 1.18:
			print("solta no quadro ", i)
			Input.action_release("charge")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [_folder, i])
		await get_tree().process_frame
	print("flash ", foe.flash, " alcoolismo ", combat.player(pid).alcoholism, "/", combat.player(pid).max_alcoholism)
	get_tree().quit()
