extends Node
## Fotos dos domínios dos chefes dentro do jogo: a entrada e cada poder.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_dominio_chefe.tscn -- --chefe=renato --pasta=/caminho [--poder=foice] [--filme]

var _folder := "user://dominio_chefe"
var _boss := "renato"
var _power := ""
var _film := false
var _count := 0
@onready var _world := ModuleRegistry.get_module("world")
@onready var _combat := ModuleRegistry.get_module("combat")


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--chefe="):
			_boss = arg.trim_prefix("--chefe=")
		elif arg.begins_with("--poder="):
			_power = arg.trim_prefix("--poder=")
		elif arg == "--filme":
			_film = true
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var place: String = {"renato": "ruinas_fumaca", "mago": "masmorra_mago"}[_boss]
	_world.start_expedition(place, 5)
	_world._open_floor(place, 3)
	await _run(2.0, 0.0)
	var room: Dictionary = _world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	_world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(3, 3))
	await _run(3.5, 0.0)
	var boss: Dictionary = _combat.enemies[_combat.domain.boss_id]
	boss.hp = int(boss.max_hp * 0.25)
	await _run(2.1, 0.35, "0-entrada")
	var realm: RefCounted = _combat.domain.boss.realm
	realm._step = 99
	var done := []
	for step: Array in realm.rules.plan:
		if step[1] in done or (_power != "" and step[1] != _power):
			continue
		done.append(step[1])
		realm.acts.clear()
		realm.drop_props()
		_combat.domain.left = 50.0
		realm.time = 10.0
		if step[1] == "tragada":
			realm.begin("bitucas")
			await _run(5.0, 0.0)
		_world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(3, 3))
		realm.begin(step[1])
		await _run(5.5 if step[1] != "provador" else 7.5, 0.6, "%d-%s" % [done.size(), step[1]])
	print("DOMINIO OK ", _count)
	get_tree().quit()


func _run(seconds: float, every: float, title := "") -> void:
	var clock := 0.0
	var due := 0.0
	while clock < seconds:
		_combat.player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame
		clock += get_process_delta_time()
		if every > 0.0 and (_film or clock >= due):
			due += every
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if _film:
				img.save_jpg("%s/%s_%03d.jpg" % [_folder, title, _count], 0.9)
			else:
				img.save_png("%s/%s_%02d.png" % [_folder, title, _count])
			_count += 1
