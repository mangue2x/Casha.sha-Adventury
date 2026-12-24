extends Node
## Fotos das telas dos selos e do Bora Bora. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_bora.tscn -- --pasta=/caminho

var _folder := "user://capturas_bora"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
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
	if "--so-jose" not in OS.get_cmdline_user_args():
		await _seals(scene, pid)
		await _bar(scene, pid)
	await _delivery(scene, pid)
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


func _bar(scene: Node, pid: String) -> void:
	var world := ModuleRegistry.get_module("world")
	ModuleRegistry.get_module("character").sheet(pid).progression["coins"] = 90
	for stop: Array in [["ardor", "vila"], ["ardor", "arredores"], ["igarasselva", "vila"], ["igarasselva", "arredores"]]:
		world.map = world._generate(stop[0], stop[1], 5)
		world.add_actor(pid)
		world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
		world.tick(0.01)
		scene._drawn_map = world.map
		scene._build_stage()
		await _shot("bar_%s_%s" % stop)
	scene.enter_place(BarSite.PLACE)
	await _shot("salao")
	for seller: String in ["ronaldo", "cleitinho"]:
		scene.inventory.me = ModuleRegistry.get_module("bora").counter_of(seller)
		await get_tree().create_timer(0.2).timeout
		await _shot("salao_" + seller)
		scene.inventory._open(BoraPanel.create(seller))
		await _shot("saudacao_" + seller)
		scene.inventory.child.browse()
		await _shot("loja_" + seller)
		scene.inventory.child.compare()
		await _shot("comparar_" + seller)
		scene.inventory.child.close()
	scene.inventory.close()


func _delivery(scene: Node, pid: String) -> void:
	var world := ModuleRegistry.get_module("world")
	world.start_expedition("ruinas_fumaca", 7, "chicletinho")
	for room in (world.map as DungeonMap).rooms:
		if room.kind == "combate" and not room.cleared:
			(world.map as DungeonMap).open_room(room)
			break
	ModuleRegistry.get_module("combat").tick(0.0)
	ModuleRegistry.get_module("combat").enemies.clear()
	ModuleRegistry.get_module("bora").tick(0.0)
	for i in 60:  # a tela de carregamento do andar
		await get_tree().process_frame
	world.actor(pid).position = VillageMap.center_of(ModuleRegistry.get_module("bora").stop_of(world.map)) + Vector2(-26, 6)
	world.tick(0.01)
	if scene.inventory != null:  # a escolha de classe abre sozinha
		scene.inventory.close()
	ModuleRegistry.get_module("character").sheet(pid).progression["coins"] = 90
	await get_tree().create_timer(0.55).timeout
	await _shot("jose")
	scene._open_page(BoraPanel.create("jose_delivery"))
	await _shot("saudacao_jose")
	scene.inventory.browse()
	await _shot("loja_jose")
	scene.inventory.close()


func _shot(title: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
