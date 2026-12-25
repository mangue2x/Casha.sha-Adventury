extends Node
## Quadros do Call Center 17h59 e das habilidades do domínio do CLT dentro do jogo.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 10 res://tests/captura_escritorio.tscn -- --pasta=/caminho

var _folder := "user://escritorio"
var _pid := ""
var _combat: GameModule
var _world: GameModule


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
	_pid = GameSession.local_player_id
	_combat = ModuleRegistry.get_module("combat")
	_world = ModuleRegistry.get_module("world")
	ModuleRegistry.get_module("character").sheet(_pid).progression.level = 30
	ModuleRegistry.get_module("quests")._quests_of(_pid)["fechar_turno"] = {"step": 3, "done": true}
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	for layer: Node in get_child(-1).find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_world.start_expedition("ruinas_fumaca", 5)
	_combat.tick(0.0)
	var room: Dictionary = _world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	var middle := VillageMap.center_of(room.rect.get_center())
	_world.actor(_pid).position = middle
	await _run(3.0, "")
	for foe: Dictionary in _foes():
		foe.max_hp = 40000
		foe.hp = 40000
	_combat.domain.bind_player(_pid)
	_combat.domain.players[_pid].charge = 100.0
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: print("DOMÍNIO ", r))
	await _run(3.0, "")
	var top := VillageMap.center_of(Vector2i(room.rect.get_center().x - 3, room.rect.position.y + 3))
	_world.actor(_pid).position = top
	await _run(1.0, "")
	await _run(0.2, "cenario")
	for i in 2:
		GameSession.submit_intent("combat.power")
		await _run(0.3, "")
	await _run(4.6, "estagiario")
	_jump(12.0)
	await _run(1.0, "cafe")
	_world.actor(_pid).position = _combat.domain.office.cup
	await _run(0.5, "cafe_pego")
	_jump(14.0)
	await _run(4.6, "boleto")
	for foe: Dictionary in _foes().slice(1):
		foe.hp = 0
		_combat._set_state(foe, _combat.State.DEFEATED, 99.0)
	_world.actor(_pid).position = top
	_foes()[0].pos = top + Vector2(-40, 20)
	_jump(34.0)
	await _run(4.6, "boleto_triplo")
	_jump(59.8)
	await _run(2.0, "rescisao")
	print("ESCRITORIO OK")
	get_tree().quit()


func _foes() -> Array:
	return _combat.domain.targets(_combat.domain.room) if _combat.domain.room.has_area() \
		else _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.hp > 0)


func _jump(clock: float) -> void:
	_combat.domain.left = _combat.domain.DURATION - clock + 0.05
	_combat.domain.office._last = clock - 0.05
	_combat.domain.office._round = floori(clock / 10.0)


func _run(seconds: float, title: String) -> void:
	var clock := 0.0
	var shot := 0
	while clock < seconds:
		_combat.player(_pid).grace = 9.0
		await get_tree().process_frame
		clock += get_process_delta_time()
		if title != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_folder, title, shot])
			shot += 1
