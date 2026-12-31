extends Node
## Filma a luta do Comandante Olorff e do Orlof no salão dele, golpe por golpe.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_olorff.tscn -- --pasta=/caminho [--so=bote]

const ACTS := {"passo": 5.0, "nado": 4.0, "acorda": 5.0, "bote": 6.2, "saideira": 6.5, "rolha": 6.6, "guarda": 9.0, "dominio": 7.0, "dose_final": 12.0, "tiros": 3.2, "dose": 5.6, "mesa": 7.6, "rodada": 6.6}

var _folder := "user://olorff"
var _only := ""
var _n := 0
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
	GameSession.request("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	_pid = GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(_pid).progression.level = 30
	var view: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(view)
	view._asked_class = true
	view._touch.hide()
	world.enter_village(_pid, "igarasselva", 5)
	world.open_expedition("salao_olorff", "cerveja")
	await get_tree().create_timer(3.0).timeout
	combat.rng.seed = 11
	var item: Dictionary = ModuleRegistry.get_module("forge").add_weapon(_pid, "arco_das_raizes" if _only not in ["passo", "bote", "saideira", "rolha", "guarda", "dominio"] else "espada", "teste")
	combat.loadout(_pid).weapons[int(combat.loadout(_pid).active)] = item.instance_id
	if _only in ["", "acorda"]:
		await _film(1.2, "dorme")
	combat.wake_statue(_pid)
	for e: Dictionary in combat.enemies.values():
		if Olorff.is_one(e): _boss = e
	if _only in ["", "acorda"]:
		await _film(ACTS.acorda, "acorda")
	await get_tree().process_frame
	for act: String in ACTS:
		if act == "acorda" or (_only != "" and act != _only):
			continue
		await _scene(act)
	print("OLORFF OK ", _n)
	get_tree().quit()


func _scene(act: String) -> void:
	combat.brain.combat.hazards.clear()
	for e: Dictionary in combat.enemies.values():
		if Olorff.is_statue(e): e.state = combat.State.DEFEATED
	var middle: Vector2 = SalaoView.home() + Vector2(264, 150)
	_boss.pos = middle
	_boss.open_left = 0.0
	if not _boss.has("ol"): combat.tick(0.05)
	combat.commander._rest(_boss)
	_boss.raged = act in ["tiros", "nado", "dose", "mesa", "rodada"]
	world.actor(_pid).position = middle + Vector2(-80, 14)
	match act:
		"dose_final":
			_boss.hp = 1
			combat.commander._change(_boss)
		"tiros", "passo", "nado":
			_boss.cooldown = 99.0
		"dominio":
			var d = combat.domain
			for quest: Dictionary in DataRegistry.list_defs("quests"):
				if quest.get("domain", "") == "crianca":
					ModuleRegistry.get_module("quests")._quests_of(_pid)[quest.id] = {"step": quest.steps.size(), "done": true}
			d.bind_player(_pid)
			d.players[_pid].charge = 100.0
			print("dominio ", GameSession.submit_intent("combat.domain"))
			await _film(4.0, "abre")
			print("dono ", d.owner, " ", d.intro, " ", d.left, " ", d.room)
			_boss.pos = middle
			world.actor(_pid).position = middle + Vector2(-80, 14)
			combat.commander._begin(_boss, combat._nearest_player(_boss.pos), "guarda")
		_:
			combat.commander._begin(_boss, combat._nearest_player(_boss.pos), act)
	await _film(ACTS[act], act)


func _film(seconds: float, act: String) -> void:
	for i in int(seconds * 20.0):
		combat.player(_pid).grace = 1.0
		var t := i / 20.0
		if act not in ["dorme", "acorda", "dose_final", "abre"]:
			_walk(act, t)
			_boss.cooldown = maxf(_boss.cooldown, 0.5)
		if (act == "tiros" and i % 14 == 4) or (str(_boss.get("pose", "")).begins_with("denso") and i % 9 == 0):
			_shoot("gelo" if act == "tiros" and t > 2.0 else "fogo")
		if act == "guarda" and t > 5.0 and i % 20 == 0:
			for e: Dictionary in combat.enemies.values():
				if Olorff.is_statue(e) and e.state != combat.State.DEFEATED:
					combat.domain_hit(e, _pid, 999, "teste")
					break
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [_folder, act, i], 0.9)
		_n += 1


func _shoot(element: String) -> void:
	var me: Vector2 = world.actor(_pid).position
	combat.shots.append({"pos": me, "vel": me.direction_to(_boss.pos) * 220.0, "left": 260.0, "flown": 0.0, "owner": _pid, "level": 5, "damage": 3.0,
		"weapon": combat.weapon(_pid), "element": element, "strength": 1.0})


func _walk(act: String, t: float) -> void:
	var me: Vector2 = world.actor(_pid).position
	var goal: Vector2 = _boss.pos + Vector2.from_angle(PI + sin(t * 1.3) * 0.9) * (84.0 if act in ["bote", "guarda", "dominio"] else 62.0)
	if act == "rodada" and _boss.pose == "rodada":
		goal = _boss.pos + Vector2(-14, 16)
	elif act == "tiros":
		goal = _boss.pos + Vector2(-95, 6)
	if act in ["passo", "nado"]:  # foge em volta do salão, e ele vem andando
		goal = SalaoView.home() + Vector2(264, 150) + Vector2(120, 60) * Vector2.from_angle(PI + t * 1.1)
	if me.distance_to(goal) > 3.0:
		world.actor(_pid).position = world.slide(me, me.direction_to(goal) * minf(me.distance_to(goal), 3.6))
