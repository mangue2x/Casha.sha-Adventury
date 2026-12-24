extends Node
## Fotos dos efeitos ruins, do gasto de Alcoolismo e da arma no chão. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_efeitos.tscn -- --pasta=/caminho

var _folder := "user://efeitos"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var forge := ModuleRegistry.get_module("forge")
	var pid := GameSession.local_player_id
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Dora", "lineage": "taroba"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	world.enter_village(pid, "ardor", 5)
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	GameSession.submit_intent("combat.set_class", {"id": ""})
	var guns := DataRegistry.list_defs("weapons").filter(func(w: Dictionary) -> bool: return float(w.cost) >= 2.0 and int(w.min_level) <= 1)
	forge.add_weapon(pid, guns[0].id, "compra")
	GameSession.submit_intent("combat.equip", {"weapon": forge.weapons(pid)[-1].instance_id, "slot": 0})
	world.start_expedition("ruinas_fumaca", 5, "cerveja")
	world._loading.clear()
	await _wait(1.5)
	combat.enemies.clear()
	for id: String in DataRegistry.list_ids("ailments"):
		combat.ailments.struck(pid, {"ailment": id, "pierce": 1.0})
		await _wait(0.4)
		await _shot(id)
		combat.player(pid).ails.clear()
	for id: String in DataRegistry.list_ids("ailments"):
		combat.ailments.struck(pid, {"ailment": id, "pierce": 1.0})
	await _wait(0.4)
	await _shot("todos")
	combat.player(pid).ails.clear()
	combat.player(pid).alcoholism = 0.0
	var cell := VillageMap.cell_of(world.actor(pid).position)
	world.map.features[cell] = {"kind": "arma", "weapon": guns[-1].id, "used": false}
	await _wait(0.4)
	await _shot("arma_no_chao")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(name + ".png"))
