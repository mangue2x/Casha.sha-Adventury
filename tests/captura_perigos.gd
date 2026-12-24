extends Node
## Fotos dos avisos de perigo e dos perfis dos inimigos.
##   godot --path . --rendering-driver opengl3 res://tests/captura_perigos.tscn -- --pasta=/caminho

var _folder := "user://perigos"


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
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	for room in world.map.rooms:
		room.cleared = true
		if room.last:
			world.actor(pid).position = VillageMap.center_of(room.rect.get_center()) + Vector2(0, 20)
	await get_tree().create_timer(2.5).timeout
	combat.enemies.clear()
	var here: Vector2 = world.actor(pid).position
	# Uma forma de cada: cone, faixa, mira, círculo, leque e o vulto.
	var row := [["slime", Vector2(-24, 0), ""], ["lobo", Vector2(-80, -40), ""], ["morcego", Vector2(60, -45), ""],
		["discipulo_zero", Vector2(70, 20), "apagar"], ["renato", Vector2(0, -70), "tiros"]]
	for item: Array in row:
		var e: Dictionary = combat.enemies[combat.spawn_enemy(item[0], here + item[1])]
		e.dir = e.pos.direction_to(here)
		if item[2] == "apagar":
			combat.brain.combat.prepare(e, EnemyBase.move(e, "apagar"))
		else:
			e.attack = item[2]
			combat._set_state(e, combat.State.PREPARE, 0.9)
		e.timer = 0.9
		e.span = 0.9
	await get_tree().create_timer(0.35).timeout
	await _shot("avisos_meio")
	await get_tree().create_timer(0.3).timeout
	await _shot("avisos_fim")
	combat.enemies.clear()
	combat.shots.clear()
	var moods := ["furia", "roubo", "fuga", "ordem", "area", "busca", "caixa"]
	for i in moods.size():
		var e: Dictionary = combat.enemies[combat.spawn_enemy("cabeludo", here + Vector2(-108 + i * 36, -50))]
		combat._set_state(e, combat.State.STUNNED, 99.0)
		e.def = e.def.duplicate()
		e.def.erase("profile")
		e.mood = moods[i]
	await get_tree().create_timer(0.3).timeout
	for i in 3:
		await _shot("perfis_%d" % i)
		await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
