extends Node
## Filma a masmorra do Entrosa do começo: a sala escurece, o Olorff volta com duas garrafas,
## e o Entrosa rouba a luta.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_revanche.tscn -- --pasta=/caminho [--so=volta|luta|roubo|curta|painel]

const ACTS := {"volta": 9.8, "luta": 17.0, "roubo": 25.0, "curta": 12.5}

var _folder := "user://revanche"
var _only := ""
var _n := 0
var _t := 0.0
var _pid := ""
@onready var world := ModuleRegistry.get_module("world")
@onready var combat := ModuleRegistry.get_module("combat")


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="): _folder = a.trim_prefix("--pasta=")
		if a.begins_with("--so="): _only = a.trim_prefix("--so=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "lineage": "mendigo"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	_pid = GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(_pid).progression.level = 12
	var view: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(view)
	view._asked_class = true
	view._touch.hide()
	world.enter_village(_pid, "igarasselva", 5)
	if _only == "painel":
		await _panel(view)
		return
	combat.seen_theft = _only == "curta"
	world.open_expedition("festa_entrosa", "cerveja")
	combat.rng.seed = 11
	var item: Dictionary = ModuleRegistry.get_module("forge").add_weapon(_pid, "espada", "teste")
	combat.loadout(_pid).weapons[int(combat.loadout(_pid).active)] = item.instance_id
	while Transitions.busy or combat.enemies.is_empty():
		_hold(true)
		await get_tree().process_frame
	view._toast_left = 0.0
	for i in 12:
		_hold(true)
		await get_tree().process_frame
	if _only in ["luta", "roubo", "curta"]:
		var e := _knight()
		e.ol.act = ""
		e.pose = ""
		e.attack = ""
		combat._set_state(e, combat.State.CHASE)
		view._boss_speech._said[e.id] = ["open", "low"]
		if _only == "luta":
			e.ol.bag = ["saideira"]
			e.cooldown = 0.2
		else:
			e.pos = FestaView.middle() + Vector2(30, 8)
			for i in 40:
				_hold(false)
				e.cooldown = 9.0
				e.pos = FestaView.middle() + Vector2(30, 8)
				await get_tree().process_frame
			e.hp = int(e.max_hp * 0.72)
	var until: float = ACTS[_only]
	while _t < until:
		view._toast_left = 0.0
		_play(delta())
		await get_tree().process_frame
		_t += delta()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%05d.jpg" % [_folder, _only, _n], 0.9)
		_n += 1
	print("REVANCHE OK ", _n, " ", combat.enemies.values().map(func(e: Dictionary) -> Array: return [e.type, e.pose, e.hp, e.state]))
	get_tree().quit()


## A lista de masmorras, com a dele trancada.
func _panel(view: Node) -> void:
	world.travel_to("arredores")
	for i in 30:
		await get_tree().process_frame
	world.place(_pid, VillageMap.center_of(world.map.exits.masmorra))
	combat.enemies.clear()
	view._show_expeditions("festa_entrosa")
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder + "/painel.png")
	print("REVANCHE OK painel")
	get_tree().quit()


func delta() -> float:
	return 0.05


func _knight() -> Dictionary:
	for e: Dictionary in combat.enemies.values():
		if Olorff.is_one(e) and e.state != combat.State.DEFEATED:
			return e
	return {}


## Antes da filmagem, o tempo da cena fica parado.
func _hold(freeze: bool) -> void:
	combat.player(_pid).grace = 1.0
	var e := _knight()
	if freeze and not e.is_empty() and e.has("ol"):
		e.timer = e.span
	world.actor(_pid).position = FestaView.middle() + Vector2(0, 52)
	world.actor(_pid)["facing"] = "up"


func _play(dt: float) -> void:
	combat.player(_pid).grace = 1.0
	var e := _knight()
	if e.is_empty():
		return
	var me: Vector2 = world.actor(_pid).position
	if _only in ["roubo", "curta"] and _t > 0.5 and Olorff.theft(e) == "":
		if me.distance_to(e.pos) > 22.0:
			_step(me, e.pos, dt * 90.0)
		else:
			combat.domain_hit(e, _pid, 3, "teste")
	elif _only in ["roubo", "curta"] and e.pose == "toc":
		_step(me, FestaView.middle() + Vector2(24, 52), dt * 70.0)
	elif _only == "luta":
		var side := Vector2(cos(_t * 1.3) * 80.0, 34.0 + sin(_t * 2.1) * 16.0)
		var goal := FestaView.middle() + side
		if me.distance_to(goal) > 4.0:
			_step(me, goal, dt * 80.0)


func _step(from: Vector2, to: Vector2, pace: float) -> void:
	world.actor(_pid).position = world.slide(from, (to - from).limit_length(pace))
	var way := to - from
	world.actor(_pid)["facing"] = ("right" if way.x > 0.0 else "left") if absf(way.x) > absf(way.y) else ("down" if way.y > 0.0 else "up")
