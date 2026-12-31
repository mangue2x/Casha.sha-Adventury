extends Node
## Filma os seis ataques do Entrosa no jogo de verdade, um por vez, na festa dele.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_entrosa.tscn -- --pasta=/caminho [--so=pedido]

const ACTS := {"pedido": 9.5, "recusa": 6.0, "time": 9.5, "toca": 5.6, "junto": 9.0, "empresta": 7.6, "rodinha": 7.4}

var _folder := "user://entrosa"
var _only := ""
var _n := 0
var _clock := 0.0
var _start := 0.0
var _pid := ""
var _boss := {}
var _view: Node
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
	_view = view
	if "--sem-hud" in OS.get_cmdline_user_args():
		view._hud.hide()
	# a masmorra dele ainda não existe: a festa entra só nesta filmagem
	DataRegistry._defs.expeditions["festa_entrosa"] = DataRegistry.get_def("expeditions", "salao_olorff").merged({"id": "festa_entrosa", "name": "Festa do Entrosa", "boss": "entrosa", "hall": "festa", "region": ""}, true)
	world.start_expedition("festa_entrosa", 5)
	world._open_floor("festa_entrosa", 1)
	combat.tick(0.0)
	await get_tree().create_timer(1.5).timeout
	combat.rng.seed = 11
	var item: Dictionary = ModuleRegistry.get_module("forge").add_weapon(_pid, "espada", "teste")
	combat.loadout(_pid).weapons[int(combat.loadout(_pid).active)] = item.instance_id
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	var middle := FestaView.middle() + Vector2(0, -12)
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
		world.actor(_pid).position = FestaView.middle() + (Vector2(0, 25) if act in ["pedido", "recusa", "toca", "rodinha"] else Vector2(-38, 24))
		world.actor(_pid)["facing"] = "up"
		_boss.open_left = 0.0
		combat.friend._begin(_boss, combat._nearest_player(_boss.pos), "pedido" if act == "recusa" else act)
		_start = _clock
		await _run(ACTS[act], act)
	print("ENTROSA OK ", _n)
	get_tree().quit()


func _run(seconds: float, act: String) -> void:
	var until := _clock + seconds
	while _clock < until:
		if act != "" and _boss.bro.get("act", "") == "" and _boss.open_left <= 0.15:
			return  # o golpe e o cansaço dele já acabaram
		combat.player(_pid).grace = 1.0
		_view._toast_left = 0.0  # sem recado nem fala de abertura por cima da faixa
		_view._boss_speech.modulate.a = 0.0
		_boss.cooldown = 9.0
		if act == "" or (act != "" and _boss.bro.get("act", "") == "" and _boss.open_left <= 0.0):
			_boss.open_left = 0.3  # um ataque por vez
		_walk(act)
		await get_tree().process_frame
		_clock += get_process_delta_time()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%05d.jpg" % [_folder, act if act != "" else "antes", _n], 0.9)
		_n += 1


## O herói da filmagem faz o que o vídeo mostra.
func _walk(act: String) -> void:
	var me: Vector2 = world.actor(_pid).position
	var goal := me
	var t := _clock - _start
	var pace := 4.0
	var middle := FestaView.middle()
	match act:
		"pedido", "recusa":
			var mark: Dictionary = _boss.bro.mark if _boss.bro.get("mark") is Dictionary else {}
			if _boss.pose == "chama" and t > 1.4 and mark.has("aceitar"):
				goal = mark.aceitar if act == "pedido" else mark.recusar
			elif _boss.pose == "grude" and t > 5.2:
				goal = middle + Vector2(52, 16)
				pace = 2.0
		"time":
			# bate nele à toa, chama a garrafada para perto dele e sai na hora
			var h: Dictionary = _boss.bro.mark if _boss.bro.get("mark") is Dictionary else {}
			if _boss.pose == "aliado" and h.get("delay", 0.0) > 0.5:
				goal = _boss.pos + Vector2(-20, 10)
				if h.delay > 1.1 and _n % 8 == 0 and me.distance_to(goal) < 8.0:
					combat._hit_enemy(_boss, _pid, combat.weapon(_pid), Vector2.RIGHT, 1.0)
			elif _boss.pose == "aliado" and h.get("delay", 0.0) > 0.0:
				goal = _boss.pos + Vector2(-90, 22)
				pace = 6.0
		"toca":
			var h: Dictionary = _boss.bro.mark if _boss.bro.get("mark") is Dictionary else {}
			if _boss.pose == "toca" and h.get("delay", 9.0) < 0.12:
				combat.player(_pid).since_attack = 0.0
		"junto":
			if _boss.pose in ["enjoo", "vomita"]:
				goal = _boss.pos + Vector2(-52, -14)
			elif _boss.pose == "zerado":
				for h: Dictionary in combat.brain.combat.hazards:
					if h.kind == Entrosa.PUDDLE and h.pos.y > _boss.pos.y:
						goal = _boss.pos + _boss.pos.direction_to(h.pos) * 124.0
						break
		"empresta":
			if t > 1.6 and t < 3.4:
				goal = middle + Vector2(-44, 24)
			elif t > 4.0 and _boss.pose == "danca":
				goal = _boss.pos + Vector2(22, 8)
				if me.distance_to(goal) < 8.0 and _n % 7 == 0:
					combat._hit_enemy(_boss, _pid, combat.weapon(_pid), Vector2.RIGHT, 1.0)
		"rodinha":
			for h: Dictionary in combat.brain.combat.hazards:
				if h.kind == "roda" and h.delay > 0.0 and h.delay < 1.9:
					goal = h.pos + (h.way as Vector2).normalized() * Vector2(1, Entrosa.FLAT) * 96.0
					pace = 5.0
	if me.distance_to(goal) > 3.0:
		var way := me.direction_to(goal)
		world.actor(_pid)["facing"] = ("right" if way.x > 0.0 else "left") if absf(way.x) > absf(way.y) else ("down" if way.y > 0.0 else "up")
		world.actor(_pid).position = world.slide(me, way * minf(me.distance_to(goal), pace))
