extends Node
## Filma os especiais fracos e a espada do Hexu, para conferir o desenho.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_fracos.tscn -- --pasta=/caminho

var _folder := "user://fracos"


func _ready() -> void:
	Roster.pretend([])
	Unlocks.lending = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "look": {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul",
		"hat": "chapeu", "outfit": "manto", "cloth": "teal", "accessory": "capa", "gear": "palha"}})
	opening.free()
	var character := ModuleRegistry.get_module("character")
	if character.sheet(pid).is_empty():
		push_error("sem ficha")
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	world.start_expedition("ruinas_fumaca", 5, "chicletinho")
	combat.tick(0.0)
	await get_tree().create_timer(2.5).timeout
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	var spot := VillageMap.center_of(room.rect.get_center())
	for take: Array in [["choro", false], ["robo_lixo", false], ["hora_extra", false], ["hexu", false], ["estouro", false], ["invocacao", false], ["mao_leve", false], ["hexu", true]]:
		character.sheet(pid).identity.power = take[0]
		if take[1]:
			character.grant_unlock(pid, "taroba", "passiva")
			character.grant_unlock(pid, "taroba", "especial")
		var p: Dictionary = combat.player(pid)
		p.merge({"power": "", "power_rest": 0.0, "after": "", "hp": float(p.max_hp)}, true)
		world.actor(pid).position = spot
		p.grace = 1.0e6
		combat.enemies.clear()
		for r: Dictionary in world.map.rooms:
			if r.has("enemies"):
				r.enemies.clear()
		combat.shots.clear()
		for x: float in [-34.0, 34.0]:
			combat.arrive(room, "slime", spot + Vector2(x, 8), 30)
		await get_tree().create_timer(0.6).timeout
		GameSession.submit_intent("combat.power", {})
		print(take, " ", p.power, " ", p.weak)
		for i in 32:
			if i > 5:
				GameSession.submit_intent("combat.attack", {"hold": false, "tap": true})
			await get_tree().create_timer(0.1).timeout
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.save_png("%s/%s_%d_%02d.png" % [_folder, take[0], int(take[1]), i])
	get_tree().quit()
