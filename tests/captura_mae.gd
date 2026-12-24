extends Node
## Fotos do domínio da Criança dentro do jogo.
##   godot --path . --rendering-driver opengl3 res://tests/captura_mae.tscn -- --pasta=/caminho

var _folder := "user://mae"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "crianca"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 10
	ModuleRegistry.get_module("quests")._quests_of(pid)["vou_contar"] = {"step": 1, "done": true}
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-3, 2))
	await get_tree().create_timer(2.5).timeout
	for e: Dictionary in combat.domain.targets(room.rect):
		e.max_hp = 400
		e.hp = 400
	combat.domain.players[pid].charge = 100.0
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: print("DOMÍNIO ", r))
	for step: Array in [["entrada", 0.8], ["queda", 0.9], ["pulo", 1.2], ["roda", 2.2], ["dez", 6.0], ["alto", 0.0], ["trinta", 20.0]]:
		if step[0] == "alto":
			world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(3, 2))
			await _wait(1.5)
		await _wait(float(step[1]))
		await _shot(step[0])
	for e: Dictionary in combat.domain.targets(room.rect):
		combat.strike(e, pid, {"raw": 9999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	await _wait(0.3)
	await _shot("fim")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		ModuleRegistry.get_module("combat").player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
