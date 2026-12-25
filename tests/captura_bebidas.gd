extends Node
## Fotos das bebidas: atalhos vazios, Zé Latinha, achados, barril de casa e bolsa.
##   godot --path . --rendering-driver opengl3 res://tests/captura_bebidas.tscn -- --pasta=/caminho

var _folder := "user://bebidas"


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
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression["combat_class"] = ""
	var world := ModuleRegistry.get_module("world")
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().create_timer(2.5).timeout
	_put(VillageMap.center_of(world.map.npcs.ze_latinha) + Vector2(0, 18))
	await _shot("vazio", 1.0)
	scene.interact()
	await _shot("ze", 1.5)
	GameSession.request("quests.choose", {"option": 0})
	GameSession.request("quests.leave", {})
	scene._close_dialogue()
	await _shot("latinha", 0.6)
	scene.drink(0)
	await _shot("bebeu", 0.5)
	var seen := {}
	for cell: Vector2i in world.map.features.keys():
		var feature: Dictionary = world.map.features[cell]
		if feature.kind != DrinkFinds.KIND:
			continue
		feature.look = DrinkFinds.LOOKS.keys()[seen.size() % 3]
		seen[cell] = true
		if scene._features.has(cell):
			scene._features[cell].free()
			scene._features.erase(cell)
		_put(VillageMap.center_of(cell) + Vector2(0, 16))
		await _shot("achado_%s" % feature.look, 3.5)
		scene.interact()
		await _shot("aberto_%s" % feature.look, 0.5)
	_put(VillageMap.center_of(world.map.npcs.damiao) + Vector2(0, 18))
	await _shot("damiao", 3.5)
	ModuleRegistry.get_module("quests")._quests_of(pid)["caixa_de_cachaca"] = {"step": 0, "done": false}
	var base: Array = DataRegistry.get_def("spots", "caixa_cachaca").base
	_put(Vector2(base[0], base[1] + 12))
	await _shot("caixa", 1.0)
	scene._open_page(InventoryPanel.reopen())
	await _shot("bolsa", 0.5)
	for room: String in ["cozinha_zefinha", "armazem", "mercado"]:
		scene.inventory.close()
		await get_tree().process_frame
		scene._open_page(RoomPanel.create(room))
		await _shot(room, 0.8)
	get_tree().quit()


func _put(at: Vector2) -> void:
	ModuleRegistry.get_module("world").actor(GameSession.local_player_id).position = at


func _shot(name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
