extends Node
## Filma os seis ataques do Entrosa no jogo de verdade, um por vez, na sala de outro chefe.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_entrosa.tscn -- --pasta=/caminho [--so=pedido]

const ACTS := {"pedido": 6.5, "time": 9.0, "toca": 5.0, "junto": 9.0, "empresta": 7.0, "rodinha": 7.0}

var _folder := "user://entrosa"
var _only := ""
var _n := 0
var _clock := 0.0
var _pid := ""
var _boss := {}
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
	view._touch.show()
	if "--sem-hud" in OS.get_cmdline_user_args():
		view._hud.hide()
	world.start_expedition("corte_jokenpo", 5)
	world._open_floor("corte_jokenpo", 3)
	await get_tree().create_timer(2.5).timeout
	combat.rng.seed = 11
	var item: Dictionary = ModuleRegistry.get_module("forge").add_weapon(_pid, "espada", "teste")
	combat.loadout(_pid).weapons[int(combat.loadout(_pid).active)] = item.instance_id
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	var middle := VillageMap.center_of(room.rect.get_center())
	world.actor(_pid).position = middle + Vector2(0, 40)
	combat.tick(0.0)
	combat.enemies.clear()
	for one: Dictionary in world.map.rooms:
		one.enemies = []
	_boss = combat.enemies[combat.spawn_enemy(Entrosa.TYPE, middle, 5)]
	room.enemies = [_boss.id]
	_boss.state = combat.State.CHASE
	_boss.open_left = 1.5
	await _run(1.5, "")
	for act: String in ACTS:
		if _only != "" and act != _only:
			continue
		combat.brain.combat.hazards.clear()
		combat.shots.clear()
		_boss.pos = middle
		world.actor(_pid).position = middle + Vector2(46, 4)
		_boss.open_left = 0.0
		combat.friend._begin(_boss, combat._nearest_player(_boss.pos), act)
		await _run(ACTS[act], act)
	print("ENTROSA OK ", _n)
	get_tree().quit()


func _run(seconds: float, act: String) -> void:
	var until := _clock + seconds
	while _clock < until:
		combat.player(_pid).grace = 1.0
		if act == "" or (act != "" and _boss.attack != act and _boss.open_left <= 0.0):
			_boss.open_left = 0.3  # um ataque por vez
		_walk(act)
		await get_tree().process_frame
		_clock += get_process_delta_time()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%05d.jpg" % [_folder, "cena", _n], 0.9)
		_n += 1


## O herói da filmagem: aceita o pedido, puxa a pulseira, e no resto rodeia o chefe.
func _walk(act: String) -> void:
	var me: Vector2 = world.actor(_pid).position
	var goal := me
	match act:
		"pedido":
			var mark: Dictionary = _boss.bro.get("mark", {}) if _boss.bro.get("mark") is Dictionary else {}
			if mark.has("recusar"):
				goal = mark.recusar
		"junto":
			for h: Dictionary in combat.brain.combat.hazards:
				if h.kind == Entrosa.PUDDLE and _boss.pose == "zerado":
					goal = _boss.pos + _boss.pos.direction_to(h.pos) * 110.0
					break
		"time", "empresta":
			goal = _boss.pos + Vector2.from_angle(_clock * 1.1) * 56.0
	if me.distance_to(goal) > 3.0:
		world.actor(_pid).position = world.slide(me, me.direction_to(goal) * minf(me.distance_to(goal), 4.0))
