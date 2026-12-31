extends Node
## Fotos e filme da primeira masmorra e da conversa que ensina o caminho até ela.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_ruinas.tscn -- --pasta=/caminho [--so=fotos|conversa|masmorra]

var _folder := "user://ruinas"
var _only := "fotos"
var _n := 0
var _filming := false
var _pid := ""
var _view: Node
@onready var world := ModuleRegistry.get_module("world")
@onready var combat := ModuleRegistry.get_module("combat")
@onready var quests := ModuleRegistry.get_module("quests")


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="): _folder = a.trim_prefix("--pasta=")
		if a.begins_with("--so="): _only = a.trim_prefix("--so=")
	DirAccess.make_dir_recursive_absolute(_folder)
	Shortcuts.touch = true
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	_pid = GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(_pid).journal["prologue"] = {"step": "done"}
	_view = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_view)
	_view._asked_class = true
	var item: Dictionary = ModuleRegistry.get_module("forge").add_weapon(_pid, "espada", "teste")
	combat.loadout(_pid).weapons[int(combat.loadout(_pid).active)] = item.instance_id
	RenderingServer.render_loop_enabled = false
	await _frames(30)
	if _only == "conversa":
		await _talk()
	else:
		quests._quests_of(_pid)["boas_vindas"] = {"step": 0, "done": true}
		quests._quests_of(_pid)["pe_na_estrada"] = {"step": 3, "done": false}
		world.open_expedition("ruinas_antigas", "cerveja")
		combat.rng.seed = 7
		await _frames(50)
		_view._toast_left = 0.0
		if _only == "masmorra":
			await _tour()
		else:
			await _photos()
	get_tree().quit()


## Seu Toin ensina o caminho, e a missão nova aparece no alto.
func _talk() -> void:
	quests._quests_of(_pid)["boas_vindas"] = {"step": 1, "done": false}
	world.actor(_pid).position = VillageMap.center_of(world.map.npcs["seu_tonho"]) + Vector2(0, 16)
	await _frames(20)
	_filming = true
	RenderingServer.render_loop_enabled = true
	_view._talk_to("seu_tonho")
	for i in 5:
		await _frames(95)
		await _shot("fala_%d" % (i + 1))
		_view.choose(0)
	await _frames(40)


func _photos() -> void:
	var map: DungeonMap = world.map
	for i in map.rooms.size():
		var room: Dictionary = map.rooms[i]
		world.actor(_pid).position = VillageMap.center_of(map.spawn if i == 0 else room.rect.get_center() + Vector2i(0, 2))
		combat.player(_pid).grace = 5.0
		await _frames(30)
		await _shot("sala_%d" % (i + 1))
		if room.kind in DungeonMap.FIGHTS:
			world.actor(_pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(0, 2))
			await _frames(6)
			while not room.cleared:
				combat.player(_pid).grace = 5.0
				_smash(room)
				await _frames(4)
			await _frames(30)
			await _shot("sala_%d_vencida" % (i + 1))


func _smash(room: Dictionary) -> void:
	for eid: String in room.enemies.duplicate():
		var e: Dictionary = combat.enemies[eid]
		if e.state != combat.State.DEFEATED and e.attack not in ["explosao", "renascer"]:
			combat.companion_hit(_pid, eid, 1.0e6, "")


## Um robô joga as cinco salas com as teclas de quem joga. O fim da luta com o chefe
## é apressado.
func _tour() -> void:
	RenderingServer.render_loop_enabled = true
	_filming = true
	var map: DungeonMap = world.map
	await _frames(25)
	for room in map.rooms:
		if room.depth > 0 and not map.rooms[room.depth - 1].cleared and map.rooms[room.depth - 1].kind in DungeonMap.FIGHTS:
			return push_error("o robô parou na sala %d" % room.depth)
		var middle: Vector2i = room.rect.get_center()
		if room.kind in DungeonMap.FIGHTS:
			await _go(middle + Vector2i(0, 2), 30.0, func() -> bool: return room.closed)
			await _fight(room, 16.0 if room.kind == "chefe" else 11.0)
		if room.kind in ["tesouro", "descanso"]:
			await _go(middle + Vector2i(0, 2), 12.0, func() -> bool: return world.near_feature(_pid).get("kind", "") in ["bau", "fonte"])
			await _use()
	await _frames(50)
	for panel: Node in _view.find_children("*", "ResultPanel", true, false):
		panel.closed.emit()
	await _frames(10)
	if not map.is_cleared("chefe"):
		return push_error("o robô não venceu")
	var chest: Array = map.features.keys().filter(func(c: Vector2i) -> bool: return map.features[c].get("good", false))
	await _go(chest[0] + Vector2i(0, 1), 12.0, func() -> bool: return world.near_feature(_pid).get("good", false))
	await _use()
	await _frames(20)


func _use() -> void:
	_steer(Vector2.ZERO)
	await _frames(14)
	_view.interact()
	await _frames(36)


func _steer(dir: Vector2) -> void:
	for pair: Array in [["move_left", -dir.x], ["move_right", dir.x], ["move_up", -dir.y], ["move_down", dir.y]]:
		if pair[1] > 0.3:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _toward(cell: Vector2i) -> void:
	var here: Vector2 = world.actor(_pid).position
	var map: DungeonMap = world.map
	var solid: Array = map.features.keys().filter(func(c: Vector2i) -> bool: return world.SOLID_FEATURES.has(map.features[c].kind) and c != VillageMap.cell_of(here))
	for c: Vector2i in solid.duplicate():
		solid.append_array([c + Vector2i.LEFT, c + Vector2i.RIGHT].filter(func(o: Vector2i) -> bool: return not map.blocked.has(o) and o != VillageMap.cell_of(here)))
	for c: Vector2i in solid:
		map.blocked[c] = true
	var route: Array = map.route(VillageMap.cell_of(here), cell)
	for c: Vector2i in solid:
		map.blocked.erase(c)
	if route.is_empty():
		return _steer(Vector2.ZERO)
	var next := VillageMap.center_of(route[0])
	var off := next - here
	# Primeiro alinha no meio da célula, para não prender o corpo numa quina.
	_steer(Vector2(signf(off.x) if absf(off.x) > 2.5 else 0.0, signf(off.y) if absf(off.y) > 2.5 else 0.0))


func _go(cell: Vector2i, limit: float, there: Callable) -> void:
	var last := Vector2.INF
	for i in int(limit * 20.0):
		if i % 40 == 39:
			if last.distance_to(world.actor(_pid).position) < 4.0:
				break  # parou no mesmo lugar por 2 s
			last = world.actor(_pid).position
		if there.call() or VillageMap.cell_of(world.actor(_pid).position) == cell:
			break
		_toward(cell)
		await _frames(1)
	_steer(Vector2.ZERO)


func _fight(room: Dictionary, limit: float) -> void:
	var spent := 0.0
	while not room.cleared and spent < 60.0:
		spent += 0.05
		combat.player(_pid).hp = maxf(combat.player(_pid).hp, 6.0)
		if spent > limit:
			_smash(room)
		var foe := {}
		var here: Vector2 = world.actor(_pid).position
		for eid: String in room.enemies:
			var e: Dictionary = combat.enemies[eid]
			if e.state != combat.State.DEFEATED and (foe.is_empty() or here.distance_to(e.pos) < here.distance_to(foe.pos)):
				foe = e
		if foe.is_empty() or here.distance_to(foe.pos) < 22.0:
			_steer(Vector2.ZERO)
		else:
			_toward(VillageMap.cell_of(foe.pos))
		if not foe.is_empty() and here.distance_to(foe.pos) < 40.0:
			GameSession.submit_intent("combat.attack", {"hold": false, "tap": true})
		await _frames(1)
	_steer(Vector2.ZERO)
	await _frames(20)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		if _filming:
			await RenderingServer.frame_post_draw
			_n += 1
			get_viewport().get_texture().get_image().save_jpg("%s/f%05d.jpg" % [_folder, _n], 0.92)


## Só desenha o que vai para o disco. Precisa de --fixed-fps.
func _shot(title: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
	RenderingServer.render_loop_enabled = _filming
