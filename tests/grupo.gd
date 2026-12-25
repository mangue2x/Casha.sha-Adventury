extends Node
## Sala cheia: um anfitrião e quatro amigos, cada um em um processo com a própria
## pasta de saves. Uso:
##   godot --headless --path . res://tests/grupo.tscn
## O anfitrião abre os outros quatro e sai com 0 se tudo deu certo. Mede também o
## tamanho dos pacotes e o tempo de cada quadro, com 40 criaturas por perto.

const LIMIT_MS := 120000
const FULL := 4
const FOES := 40
const MEASURE_S := 10.0

var _friends := FULL   # com menos de quatro, só mede: --amigos=1 compara a dupla
var _who := 0          # 0 é o anfitrião; de 1 a 4, os amigos
var _scene: Node
var _games: Array = []
var _failed := false
@onready var _network: GameModule = ModuleRegistry.get_module("network")
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _character: GameModule = ModuleRegistry.get_module("character")
@onready var _pid: String = GameSession.local_player_id


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--amigo="):
			_who = int(arg.trim_prefix("--amigo="))
		elif arg.begins_with("--amigos="):
			_friends = int(arg.trim_prefix("--amigos="))
	if _who == 0:
		await _host()
	else:
		await _friend()
	for game: int in _games:
		if OS.is_process_running(game):
			OS.kill(game)
	print("GRUPO %d %s" % [_who, "FALHOU" if _failed else "OK"])
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		_failed = true
		print("FALHA %d: %s" % [_who, text])


## Espera acontecer. Depois da primeira falha ninguém espera mais.
func _until(done: Callable, what: String) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MS
	while not _failed and not done.call():
		if Time.get_ticks_msec() > limit:
			_check(false, "não aconteceu: %s (rede %s, aviso '%s')" % [what, _network.State.keys()[_network.state], _network.message])
			_tell()
		await get_tree().process_frame
	if not _failed:
		print("GRUPO %d %s" % [_who, what])


## Como este jogo estava quando a espera acabou.
func _tell() -> void:
	print("ESTADO %d: área %s, no mundo %s, na sala %s, carregando %s, esperando %s, caídos %s" % [_who,
		"nenhuma" if _world.map == null else _world.map.area, _world.player_ids(), _network.friends(), _world._loading.keys(), _world.waiting(),
		_world.player_ids().filter(func(pid: String) -> bool: return _combat.player(pid).get("down", false))])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _open(path: String) -> void:
	if _scene != null:
		_scene.free()
	_scene = (load(path) as PackedScene).instantiate()
	add_child(_scene)


func _lineage(who: int) -> String:
	return DataRegistry.list_ids("lineages")[who]


func _name_of(who: int) -> String:
	return ["Zefa", "Tonho", "Bia", "Caco", "Dora"][who]


func _pid_of(who: int) -> String:
	for pid: String in _world.player_ids():
		if _character.sheet(pid).get("identity", {}).get("name", "") == _name_of(who):
			return pid
	return ""


func _all_here() -> bool:
	return _world.player_ids().size() == _friends + 1 and not _world.waiting()


# --- Anfitrião


func _host() -> void:
	Roster.pretend([_lineage(0)])
	_network.port = randi_range(20000, 45000)
	OS.set_environment("CASHA_PORTA", str(_network.port))
	_check(ModuleRegistry.get_module("save").new_campaign().ok, "campanha")
	_check(GameSession.submit_intent("character.perform_ritual", {"name": _name_of(0), "lineage": _lineage(0)}).ok, "ritual")
	GameSession.submit_intent("combat.set_class", {"id": ""})
	_check(_network.host() == OK, "sala")
	_world.enter_village(_pid, "ardor", 5)
	_open("res://scenes/world/vila.tscn")
	var home: String = {"Linux": "XDG_DATA_HOME", "Windows": "APPDATA"}[OS.get_name()]
	var old := OS.get_environment(home)
	var base := OS.get_user_data_dir()
	for who in range(1, _friends + 1):
		OS.set_environment(home, base.path_join("g%d_%d" % [who, Time.get_ticks_usec()]))
		_games.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"res://tests/grupo.tscn", "--", "--amigo=%d" % who, "--amigos=%d" % _friends]))
	if old == "":
		OS.unset_environment(home)
	else:
		OS.set_environment(home, old)

	await _until(_all_here, "cinco na vila")
	if _failed:
		return
	_check(_network.has_place() == (_friends < FULL), "vaga errada")
	for who in range(1, _friends + 1):
		_check(_character.sheet(_pid_of(who)).get("identity", {}).get("lineage", "") == _lineage(who), "personagem do amigo %d" % who)
	var from := {}
	for pid: String in _world.player_ids():
		from[pid] = _world.actor(pid).position
	await _until(func() -> bool: return _network.friends().all(func(pid: String) -> bool:
		return not _world.actor(pid).is_empty() and _world.actor(pid).position.distance_to(from[pid]) > 12.0), "todos andaram")
	await _ask_to_close()

	_world.travel_to("arredores")
	await _until(_all_here, "cinco nos arredores")
	await _measure()
	if _friends == FULL:
		await _help_and_return()
	await _finish()


## O ExitGuard pergunta à cena atual, que aqui é o roteiro.
func exit_facts() -> Dictionary:
	return _scene.exit_facts()


## O X do anfitrião com a sala cheia: diz o nome de todos e não para o jogo deles.
func _ask_to_close() -> void:
	_character.sheet(_pid).progression.coins = 21
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(ExitGuard.box != null, "o X não perguntou com a sala cheia")
	if ExitGuard.box == null:
		return
	_check(not get_tree().paused, "a pergunta parou o jogo dos amigos")
	var text: String = (ExitGuard.box.find_child("Texto", true, false) as Label).text
	for who in range(1, _friends + 1):
		_check(_name_of(who) in text, "a pergunta não diz o nome de %s: %s" % [_name_of(who), text])
	await _wait(2.0)
	ExitGuard.box.cancel()
	_check(ExitGuard.box == null and _network.friends().size() == _friends, "a pergunta derrubou alguém")
	ModuleRegistry.get_module("save").checkpoint()
	_check(not ExitRules.at_risk(exit_facts()), "com tudo salvo, ainda perguntaria")
	print("GRUPO 0 pergunta ao fechar")


func _help_and_return() -> void:
	# Um amigo levanta o outro, com mais gente em volta.
	_combat.enemies.clear()
	var fallen := _pid_of(1)
	var back := _pid_of(4)  # anotado já: ele sai assim que o amigo levanta
	_world.place(_pid_of(2), _world.actor(fallen).position)
	_combat.player(fallen).grace = 0.0
	_combat._hurt_player(fallen, 1, 1.0e7, "")
	_check(_combat.player(fallen).down, "o amigo não caiu")
	await _until(func() -> bool:
		_combat.enemies.clear()
		return not _combat.player(fallen).down, "o amigo foi levantado")

	# O quarto amigo cai da sala e volta com o mesmo personagem.
	await _until(func() -> bool: return back not in _network.friends(), "o quarto amigo saiu")
	_check(_world.player_ids().size() == _friends, "a saída de um derrubou outros")
	await _until(func() -> bool: return back in _network.friends() and _all_here(), "o quarto amigo voltou")
	_check(_pid_of(4) == back, "voltou com outro personagem")


func _finish() -> void:
	_world.travel_to("masmorra")
	await _until(_all_here, "cinco na masmorra")
	await _wait(3.0)
	_network.dismiss()
	await _until(func() -> bool: return _network.gone(), "todos saíram")
	_network.close()
	await _until(func() -> bool: return not _games.any(func(game: int) -> bool: return OS.is_process_running(game)), "os quatro jogos fecharam")
	for i in _games.size():
		_check(OS.get_process_exit_code(_games[i]) == 0, "o jogo do amigo %d falhou" % (i + 1))


func _measure() -> void:
	var kinds := DataRegistry.list_ids("enemies")
	var at: Vector2 = _world.actor(_pid).position
	for i in FOES:
		_combat.spawn_enemy(kinds[i % kinds.size()], at + Vector2(i * 4 - 80, (i * 37) % 160 - 80))
	var frames: Array = []
	var biggest := 0
	var worst := ""
	var total := 0
	var states := 0
	var start := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var next := 0.0
	while Time.get_ticks_msec() - start < MEASURE_S * 1000.0:
		for pid: String in _world.player_ids():  # ninguém cai durante a medida
			_combat.player(pid).hp = 1.0e6
			_combat.player(pid).max_hp = 1.0e6
		await get_tree().process_frame
		frames.append((Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
		if Time.get_ticks_msec() - start >= next:
			next += 100.0
			states += 1
			for packet: Dictionary in _network.split(_network.snapshot()):
				var size: int = _network.pack(packet, true).size()
				if size > biggest:
					biggest = size
					worst = "%s %s" % [packet.t, packet.get("parts", {}).keys()]
				total += size
			last = Time.get_ticks_usec()
	frames.sort()
	print("MEDIDA %d jogadores, %d criaturas: maior pacote %d bytes, estado médio %d bytes, envio do anfitrião %d kB/s" % [
		_world.player_ids().size(), _combat.enemies.size(), biggest, roundi(float(total) / states), roundi(float(total) / states * 20 * _friends / 1000.0)])
	print("MEDIDA quadro do anfitrião: mediana %.1f ms, 95%% abaixo de %.1f ms, pior %.1f ms" % [
		frames[floori(frames.size() / 2.0)], frames[int(frames.size() * 0.95)], frames[-1]])
	_check(biggest <= _network.SAFE_PACKET, "pacote de %d bytes: %s" % [biggest, worst])


# --- Amigo


func _friend() -> void:
	Roster.pretend([_lineage(_who)])
	_open("res://scenes/menus/abertura.tscn")
	_scene.show_network()
	_scene.join_room("127.0.0.1")
	await _until(func() -> bool: return _network.state == _network.State.ONLINE, "entrou na sala")
	if _failed:
		return
	var wrong: Dictionary = await _ask("character.perform_ritual", {"name": _name_of(_who), "lineage": _lineage(0)})
	_check(wrong.get("error", "") == "locked_character", "usou um personagem bloqueado: %s" % wrong)
	var ritual: Dictionary = await _ask("character.perform_ritual", {"name": _name_of(_who), "lineage": _lineage(_who)})
	_check(ritual.ok, "ritual: %s" % ritual)
	await _enter()
	await _until(_everyone, "vê os cinco na vila")
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_press(action)
		await _wait(1.0)
		Input.action_release(action)
	await _until(func() -> bool: return _world.map.area == "arredores" and _everyone(), "vê os cinco nos arredores")
	if _friends < FULL:
		pass
	elif _who == 2:
		await _until(func() -> bool: return _combat.downed.ally_near(_pid) != "", "tem um amigo caído ao lado")
		Input.action_press("interact")
		await _until(func() -> bool: return not _combat.player(_pid_of(1)).get("down", true), "levantou o amigo")
		Input.action_release("interact")
	elif _who == 4:
		var fallen := _pid_of(1)
		await _until(func() -> bool: return _combat.player(fallen).get("down", false), "viu o amigo cair")
		await _until(func() -> bool: return not _combat.player(fallen).get("down", true), "viu o amigo levantar")
		_network.close()
		_open("res://scenes/menus/abertura.tscn")
		await _wait(2.0)
		_scene.join_room("127.0.0.1")
		await _until(func() -> bool: return _network.state == _network.State.ONLINE and _character.has_character(_pid), "voltou para a sala")
		await _enter()
	await _until(func() -> bool: return _world.map is DungeonMap and _everyone(), "vê os cinco na masmorra")
	await _until(func() -> bool: return _network.state == _network.State.OFF, "a sala fechou")
	_check(_network.message != "", "queda sem aviso")


func _enter() -> void:
	await _until(func() -> bool: return _world.map != null, "recebeu o mapa")
	_check((await _ask("world.enter", {})).ok, "entrar no mundo")
	await _ask("combat.set_class", {"id": ""})
	await _until(func() -> bool: return not _world.actor(_pid).is_empty(), "está no mundo")
	_open("res://scenes/world/vila.tscn")


## Os quatro outros estão na sala, no mapa e na tela, cada um com a própria ficha.
func _everyone() -> bool:
	return _network.friends().size() == _friends and _world.player_ids().size() == _friends + 1 and _scene.get("_friends") != null \
		and _scene._friends.size() == _friends and range(_friends + 1).all(func(who: int) -> bool: return _pid_of(who) != "")


func _ask(type: String, payload: Dictionary) -> Dictionary:
	var box: Array = []
	GameSession.request(type, payload, func(r: Dictionary) -> void: box.append(r))
	while box.is_empty() and _network.state != _network.State.OFF:
		await get_tree().process_frame
	return {"ok": false, "error": "sem rede"} if box.is_empty() else box[0]
