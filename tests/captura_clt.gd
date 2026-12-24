extends Node
## Fotos do domínio do CLT dentro do jogo.
##   godot --path . --rendering-driver opengl3 res://tests/captura_clt.tscn -- --pasta=/caminho

var _folder := "user://clt"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "clt"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	ModuleRegistry.get_module("quests")._quests_of(pid)["fechar_turno"] = {"step": 2, "done": true}
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-3, 2))
	await get_tree().create_timer(2.5).timeout
	var foes: Array = combat.domain.targets(room.rect)
	for i in foes.size():  # um fica com vida cheia, para comparar
		foes[i].max_hp = 1000
		foes[i].hp = 1000 if i == 0 else 100
		foes[i].pos = VillageMap.center_of(room.rect.get_center() + Vector2i(-6 + i * 3, -1))
		combat._set_state(foes[i], combat.State.STUNNED, 99.0)
	combat.domain.players[pid].charge = 100.0
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: print("DOMÍNIO ", r))
	await _wait(0.7)
	await _shot("gravata")
	await _until(func() -> bool: return combat.domain.intro < 0.7)
	await _shot("carpete")
	await _until(func() -> bool: return combat.domain.intro <= 0.0)
	GameSession.request("combat.power", {}, func(_r: Dictionary) -> void: pass)
	await _wait(3.0)
	await _shot("hora_extra")
	await _until(func() -> bool: return combat.domain.left < 50.6)
	await _shot("apito")
	await _until(func() -> bool: return combat.domain.left < 50.1)
	await _shot("descendo")
	await _until(func() -> bool: return combat.domain.left < 49.7)
	await _shot("demitido")
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(floori(room.rect.size.x / 2.0), 3))
	await _wait(1.0)
	await _shot("parede")
	combat.domain.left = 0.1
	await _wait(0.8)
	await _shot("fim")
	get_tree().quit()


func _until(done: Callable) -> void:
	while not done.call():
		await _wait(0.01)


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		ModuleRegistry.get_module("combat").player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
