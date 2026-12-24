extends Node
## Fotos do salão do Bora Bora. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_salao.tscn -- --pasta=/caminho

var _folder := "user://capturas_salao"
var _patrons: GameModule


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	_patrons = ModuleRegistry.get_module("patrons")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	opening.free()
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	world.map = world._generate("ardor", "vila", 5)
	world.add_actor(pid)
	world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
	world.tick(0.01)
	scene._drawn_map = world.map
	scene._build_stage()
	if is_instance_valid(scene.inventory):
		scene.inventory.close()  # o convite do Mestre de Lutas
	scene.enter_place(BarSite.PLACE)
	await _shot("balcao")
	var room: RoomPanel = scene.inventory
	_patrons.rng.seed = 7
	await _wait(0.2)
	room.go(_patrons.ROOM, [36, 124])
	await _wait(1.0)
	await _shot("salao")
	_patrons._greeted[pid] = _patrons.who.keys()
	_patrons._begin(DataRegistry.get_def("patron_chats", "o_unico").lines)
	for i in 4:
		while _patrons.line.is_empty():
			await get_tree().process_frame
		await _shot("conversa_%d" % i)
		_patrons._line_left = 0.0
		await _wait(0.05)
		_patrons._line_left = 0.0
	_patrons.stand_up("betinho")
	await _wait(3.0)
	await _shot("passeio")
	room.me = Vector2(140, 122)
	await _wait(0.3)
	room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "seu_ednaldo")[0])
	await _wait(0.3)
	await _shot("ednaldo")
	room.child._choose(0)
	await _wait(0.3)
	await _shot("ednaldo_2")
	room.child.close()
	room.me = Vector2(118, 112)
	await _wait(0.3)
	room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "gilvan")[0])
	await _wait(0.3)
	await _shot("gilvan")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
