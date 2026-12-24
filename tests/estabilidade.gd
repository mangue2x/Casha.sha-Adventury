extends Node
## Repete as trocas de tela e confere que o jogo não acumula nada. Uso:
##   godot --headless --path . res://tests/estabilidade.tscn
## Com "-- --voltas=N" muda a quantidade de voltas medidas.
## Cada volta vai do salão à vila, aos arredores, a uma masmorra e de volta ao salão.
## As primeiras voltas enchem os caches; daí em diante a contagem fica parada.
## Sai com 0 se tudo deu certo.

const LIMIT_MS := 100000
const WARMUP := 2
## Folga por volta para o que varia com o sorteio das salas.
const SLACK_OBJECTS := 12.0

var _laps := 4
var _problems := PackedStringArray()
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _pid: String = GameSession.local_player_id


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voltas="):
			_laps = maxi(1, int(arg.trim_prefix("--voltas=")))
	if get_tree().current_scene == self:
		# Sai do lugar de cena atual para sobreviver às trocas.
		var driver := Node.new()
		driver.name = "Roteiro"
		driver.set_script(get_script())
		get_tree().root.add_child.call_deferred(driver)
		get_tree().change_scene_to_file.call_deferred(LoadingJobs.LOBBY)
		return
	_play()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > LIMIT_MS:
		_problems.append("tempo esgotado")
		_finish()


func _play() -> void:
	await _until(func() -> bool: return _scene() != null and _scene().scene_file_path == LoadingJobs.LOBBY)
	_scene().create_campaign()
	await _settled()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"}, func(_r: Dictionary) -> void: pass)
	await _until(func() -> bool: return ModuleRegistry.get_module("character").has_character(_pid))
	_scene().show_origin()
	_scene().enter_lobby()
	ModuleRegistry.get_module("character").sheet(_pid).progression["combat_class"] = "lutador"
	var first := {}
	var last := {}
	for lap in WARMUP + _laps:
		await _lap()
		last = _count()
		if lap == WARMUP - 1:
			first = last
		print("VOLTA %d  objetos %d  nós %d  órfãos %d  recursos %d  memória %.1f MB" % [lap + 1,
			last.objects, last.nodes, last.orphans, last.resources, last.memory / 1048576.0])
	var growth: float = (last.objects - first.objects) / float(_laps)
	_check(growth <= SLACK_OBJECTS, "sobram %.1f objetos por volta" % growth)
	_check(last.nodes <= first.nodes, "sobraram %d nós" % (last.nodes - first.nodes))
	_check(last.orphans <= first.orphans, "sobraram %d nós fora da árvore" % (last.orphans - first.orphans))
	_finish()


func _lap() -> void:
	_scene().player_pos = _scene().PORTAL_POS + Vector2(0, 30)
	_scene().interact()
	await _settled()
	for area: String in ["arredores", "masmorra", "arredores"]:
		_world.travel_to(area)
		await _settled()
	_scene().return_to_lobby()
	await _settled()
	# A música da masmorra e os sons do lugar saem da memória pouco depois da volta. Se algum ficar preso, o
	# tempo esgota e o teste reprova.
	await _until(func() -> bool: return MusicManager.state == "salao" and MusicManager._voices.size() == 1 \
		and AmbientManager._voices.size() == AmbientManager.wanted.size())
	for i in 10:
		await get_tree().process_frame


func _count() -> Dictionary:
	return {"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"memory": Performance.get_monitor(Performance.MEMORY_STATIC)}


func _scene() -> Node:
	return get_tree().current_scene


func _check(ok: bool, text: String) -> void:
	if not ok:
		_problems.append(text)


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _settled() -> void:
	await get_tree().process_frame
	await _until(func() -> bool: return not Transitions.busy and not _world.waiting())
	await get_tree().process_frame


func _finish() -> void:
	set_process(false)
	for p in _problems:
		print("FALHA ", p)
	print("ESTABILIDADE ", "OK" if _problems.is_empty() else "FALHOU")
	get_tree().quit(0 if _problems.is_empty() else 1)
