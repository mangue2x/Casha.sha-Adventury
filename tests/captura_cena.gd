extends Node
## Quadros da cena de entrada e de saída de um domínio dentro do jogo.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_cena.tscn -- --dominio=taroba --pasta=/caminho

var _folder := "user://cena"
var _kind := "taroba"
var _count := 0


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--dominio="):
			_kind = arg.trim_prefix("--dominio=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": _kind}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	for quest: Dictionary in DataRegistry.list_defs("quests"):
		if quest.get("domain", "") == _kind:
			ModuleRegistry.get_module("quests")._quests_of(pid)[quest.id] = {"step": quest.steps.size(), "done": true}
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	await _run(3.0, false)
	for e: Dictionary in combat.domain.targets(room.rect):
		e.max_hp = 4000
		e.hp = 4000
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	await _run(0.4, true)
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: print("DOMÍNIO ", r))
	await _run(4.0, true)
	combat.domain.left = 0.6
	await _run(3.2, true)
	print("CENA OK ", _count)
	get_tree().quit()


## No relógio do jogo: rode com --fixed-fps para os quadros saírem no passo certo.
func _run(seconds: float, shoot: bool) -> void:
	var clock := 0.0
	while clock < seconds:
		ModuleRegistry.get_module("combat").player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame
		clock += get_process_delta_time()
		if shoot:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [_folder, _count])
			_count += 1
