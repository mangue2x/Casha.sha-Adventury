extends Node
## Fotos da barra de vida do chefe, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_chefe.tscn -- --pasta=/caminho

var _folder := "user://chefe"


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
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	get_child(-1)._touch.show()
	world.start_expedition("ruinas_fumaca", 5)
	world._open_floor("ruinas_fumaca", 3)
	await get_tree().create_timer(2.5).timeout
	var last: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	world.actor(pid).position = VillageMap.center_of(last.rect.get_center() + Vector2i(0, 2))
	combat.tick(0.0)
	combat.player(pid).grace = 1.0e6
	var boss: Dictionary = BossBar.pick(combat, world.actor(pid).position)
	await get_tree().create_timer(0.7).timeout
	await _shot("fala")
	get_child(-1)._boss_speech._left = 0.0
	for part: float in [1.0, 0.7, 0.5, 0.2]:
		boss.hp = boss.max_hp * part
		await get_tree().create_timer(0.25).timeout
		await _shot("vida_%d" % int(part * 100))
		await get_tree().create_timer(0.7).timeout
	boss.hp = boss.max_hp * 0.8
	for id: String in ["rita", "malucaca", "mago", "guardiao"]:  # o nome de cada um
		boss.def = DataRegistry.get_def("enemies", id)
		get_child(-1)._boss_bar._enemy = ""
		await get_tree().create_timer(0.1).timeout
		await _shot("nome_" + id)
	get_child(-1).toast("Um aviso qualquer no meio da luta.")
	await get_tree().create_timer(0.2).timeout
	await _shot("aviso")
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
