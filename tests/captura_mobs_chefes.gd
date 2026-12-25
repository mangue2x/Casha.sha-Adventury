extends Node
## Fotos dos mobs que anunciam os chefes: cada um preparando, soltando e terminando
## o golpe, na masmorra dele. "--so=masmorra_mago" fotografa só uma.
##   godot --path . --rendering-driver opengl3 res://tests/captura_mobs_chefes.tscn -- --pasta=/caminho

const TIMES := [0.12, 0.55, 0.6]  # depois do golpe, em segundos

var _folder := "user://mobs_chefes"
var _only := ""


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--so="):
			_only = arg.trim_prefix("--so=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	for def in DataRegistry.list_defs("expeditions"):
		if def.has("heralds") and _only in ["", def.id]:
			await _dungeon(def)
	get_tree().quit()


func _dungeon(def: Dictionary) -> void:
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	world.open_expedition(def.id, "" if def.get("arena", false) else "cerveja")
	await get_tree().create_timer(1.0).timeout
	var map: DungeonMap = world.map
	var room: Dictionary = map.rooms.filter(func(r: Dictionary) -> bool: return r.kind in DungeonMap.FIGHTS)[-1]
	room.cleared = true  # sem onda: um mob por vez
	var types: Array = def.heralds + [def.omen]
	if "zero" in def.enemies:
		types = ["zero", "um"] + types
	combat.heralds.reset()
	for type: String in types:
		combat.enemies.clear()
		combat.shots.clear()
		combat.brain.combat.hazards.clear()
		combat.guardian.reset()
		var at := VillageMap.center_of(room.rect.get_center()) + Vector2(-40, 0)
		world.actor(pid).position = at
		combat.player(pid).merge({"hp": 9000.0, "max_hp": 9000, "lent": ""}, true)
		await get_tree().create_timer(0.5).timeout
		var e: Dictionary = combat.enemies[combat.spawn_enemy(type, at + Vector2(24 if DataRegistry.get_def("enemies", type).behavior == "perseguidor" else 62, 0))]
		e.state = combat.State.CHASE
		var limit := 200
		while e.state != combat.State.PREPARE and limit > 0:
			limit -= 1
			await get_tree().process_frame
		await get_tree().create_timer(e.span * 0.7).timeout
		await _shot(type + "_1")
		while e.state == combat.State.PREPARE:
			await get_tree().process_frame
		for i in TIMES.size():
			if e.def.has("leaves") and i == 1:
				combat._defeat_enemy(e, pid, "")
			if e.def.has("leaves") and i == 2:
				world.actor(pid).position = e.pos
			await get_tree().create_timer(TIMES[i]).timeout
			await _shot("%s_%d" % [type, i + 2])


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
