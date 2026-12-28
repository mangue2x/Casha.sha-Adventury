extends Node
## Quadros da cena de entrada e de saída de um domínio dentro do jogo.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_cena.tscn -- --dominio=taroba --pasta=/caminho
## Com --luta=0,8,20:2.5 ele mostra também estes momentos do domínio, em segundos;
## o número depois dos dois-pontos é a duração de cada um (padrão 3). Com --poder ele
## aperta o Poder no começo de cada momento.

var _folder := "user://cena"
var _kind := "taroba"
var _count := 0
var _moments: Array = []
var _press := false
var _photos := true


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--dominio="):
			_kind = arg.trim_prefix("--dominio=")
		elif arg == "--poder":
			_press = true
		elif arg == "--sem-fotos":
			_photos = false
		elif arg.begins_with("--luta="):
			_moments = Array(arg.trim_prefix("--luta=").split(","))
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
	var opened := GameSession.submit_intent("combat.domain")
	print("DOMÍNIO ", opened)
	if not opened.ok:
		get_tree().quit(1)
		return
	await _run(2.0 if not _moments.is_empty() else 4.0, true)
	for moment: String in _moments:
		var part := moment.split(":")
		combat.domain.left = combat.domain.DURATION - float(part[0])
		_gather(room)
		if _press:
			GameSession.request("combat.power", {}, func(r: Dictionary) -> void: print("PODER ", r))
		await _run(float(part[1]) if part.size() > 1 else 3.0, true)
	combat.domain.left = minf(combat.domain.left, 0.6)
	await _run(3.2, true)
	print("CENA OK ", _count)
	get_tree().quit()


## No relógio do jogo: rode com --fixed-fps para os quadros saírem no passo certo.
func _run(seconds: float, shoot: bool) -> void:
	var clock := 0.0
	while clock < seconds:
		if not _moments.is_empty():
			_fight()
		ModuleRegistry.get_module("combat").player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame
		clock += get_process_delta_time()
		if shoot and _photos:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [_folder, _count])
			_count += 1


## Junta todo mundo no meio da sala antes de cada momento.
func _gather(room: Dictionary) -> void:
	var world := ModuleRegistry.get_module("world")
	var middle: Vector2 = (Vector2(room.rect.position) + Vector2(room.rect.size) / 2.0) * VillageMap.TILE
	world.actor(GameSession.local_player_id).position = middle + Vector2(0, 4)
	var foes: Array = ModuleRegistry.get_module("combat").domain.targets(room.rect)
	for i in foes.size():
		foes[i].pos = world.slide(middle, Vector2.from_angle(TAU * i / foes.size() + 0.3) * Vector2(62, 34))


## O herói bate no inimigo mais perto, sem sair do meio da sala, onde a tela mostra tudo.
func _fight() -> void:
	var combat := ModuleRegistry.get_module("combat")
	var world := ModuleRegistry.get_module("world")
	var pid := GameSession.local_player_id
	if not combat.domain.active(pid):
		return
	var me: Dictionary = world.actor(pid)
	var foe: Dictionary = combat.enemies.get(combat.nearest_enemy(me.position, 300.0), {})
	if foe.is_empty():
		return
	var step: Vector2 = foe.pos - me.position
	if step.length() > 24.0:
		var middle: Vector2 = (Vector2(combat.domain.room.position) + Vector2(combat.domain.room.size) / 2.0) * VillageMap.TILE
		var next: Vector2 = me.position + step.normalized() * 4.0
		me.position = world.slide(me.position, middle + (next - middle).limit_length(60.0) - me.position)
	if step.length() <= 40.0 and Engine.get_process_frames() % 10 == 0:
		GameSession.request("combat.attack", {"hold": false, "tap": true}, func(_r: Dictionary) -> void: pass)
