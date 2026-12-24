extends Node
## Fotos da vila inteira e das entradas, para conferir tamanhos e colisões. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_colisoes.tscn -- --pasta=/caminho [--solido] [--regiao=igarasselva] [--em=30,8;5,10]
## --area=arredores ou masmorra troca a área; --expedicao=id abre um andar dela.
## --solido pinta de vermelho o que bloqueia. --em fotografa de perto o jogador em cada célula.

var _folder := "user://capturas_colisoes"
var _region := "ardor"
var _solid := false
var _area := "vila"
var _expedition := ""
var _cells: Array[Vector2i] = []


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--regiao="):
			_region = arg.trim_prefix("--regiao=")
		elif arg.begins_with("--area="):
			_area = arg.trim_prefix("--area=")
		elif arg.begins_with("--expedicao="):
			_expedition = arg.trim_prefix("--expedicao=")
		elif arg == "--solido":
			_solid = true
		elif arg.begins_with("--em="):
			for pair in arg.trim_prefix("--em=").split(";"):
				_cells.append(Vector2i(int(pair.get_slice(",", 0)), int(pair.get_slice(",", 1))))
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	ModuleRegistry.get_module("character").sheet(pid).progression["combat_class"] = "lutador"
	var world := ModuleRegistry.get_module("world")
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	world.map = world._generate(_region, _area, 5) if _expedition == "" else DungeonMap.generate_floor(_region, _expedition, 1, 5)
	world.add_actor(pid)
	scene._drawn_map = world.map
	scene._build_stage()
	if is_instance_valid(scene.inventory):
		scene.inventory.close()
	if _solid:
		_paint(world.map, scene._stage)
	for cell in _cells:
		world.actor(pid).position = VillageMap.center_of(cell)
		await _shot("perto_%d_%d" % [cell.x, cell.y])
	scene._hud.hide()
	scene.set_process(false)
	var whole := Vector2(world.map.size * VillageMap.TILE)
	scene._camera.limit_left = -10000
	scene._camera.limit_top = -10000
	scene._camera.limit_right = 10000
	scene._camera.limit_bottom = 10000
	scene._camera.position_smoothing_enabled = false
	scene._camera.global_position = whole / 2.0
	scene._camera.zoom = Vector2.ONE * minf(640.0 / whole.x, 360.0 / whole.y)
	await _shot("inteira")
	get_tree().quit()


func _paint(map: VillageMap, stage: Node2D) -> void:
	var layer := Node2D.new()
	layer.z_index = 50
	layer.draw.connect(func() -> void:
		for cell: Vector2i in map.blocked:
			layer.draw_rect(Rect2(cell * VillageMap.TILE, Vector2(16, 16)), Color(1, 0, 0, 0.35))
		for cell: Vector2i in map.places.values() + map.exits.values():
			layer.draw_rect(Rect2(cell * VillageMap.TILE, Vector2(16, 16)), Color(0, 1, 0, 0.6)))
	stage.add_child(layer)


func _shot(title: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
