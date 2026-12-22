extends Node
## Segundo jogador do teste de rede: um jogo de verdade, em outro processo, que
## entra na sala pelo endereço local. Aberto por tests/unit/test_network.gd.
## Cada etapa cumprida imprime "LAN <etapa>". Sai com 0 se tudo deu certo.

## Tempo sem cumprir etapa nenhuma. Conta de novo a cada etapa, porque num PC
## ocupado o anfitrião anda bem mais devagar que o relógio.
const LIMIT_MS := 60000

var _step := 0
var _since := 0
var _scene: Node
var _start := Vector2.ZERO
var _busy := false
@onready var _network: GameModule = ModuleRegistry.get_module("network")
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _pid: String = GameSession.local_player_id


func _ready() -> void:
	_scene = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(_scene)
	_scene.show_network()
	_scene.join_room("127.0.0.1")
	if _network.state != _network.State.CONNECTING:
		_finish("não abriu a conexão")


func _process(_delta: float) -> void:
	var lost: bool = _step > 0 and _step < 8 and _network.state == _network.State.OFF
	if lost or Time.get_ticks_msec() - _since > LIMIT_MS:
		_finish("parou na etapa %d, rede %s, aviso '%s'" % [_step, _network.State.keys()[_network.state], _network.message])
		return
	var character := ModuleRegistry.get_module("character")
	match _step:
		0:
			if _network.state == _network.State.ONLINE and not _busy:
				_busy = true
				GameSession.request("character.perform_ritual", {"name": "Tonha"}, func(r: Dictionary) -> void:
					if r.ok and character.has_character(_pid):
						_scene.show_origin()
						_scene.enter_lobby()
						if _scene.room_text() == "Na sala de Zefa":
							_next("salao"))
		1:
			if _world.map != null and not _busy:
				_busy = true
				GameSession.request("world.enter", {}, func(r: Dictionary) -> void:
					if r.ok:
						# Sem a escolha da classe, que cobriria a vila.
						GameSession.request("combat.set_class", {"id": ""}, func(c: Dictionary) -> void:
							if c.ok:
								_next("entrou")))
		2:
			if not _world.actor(_pid).is_empty():
				_scene.free()
				_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
				add_child(_scene)
				_start = _world.actor(_pid).position
				_next("cena")
		3:
			# O anfitrião leva o grupo para os arredores e aparece ao lado.
			if _world.map.area == "arredores" and _scene._friends.size() == 1 and not _combat.enemies.is_empty():
				_start = _world.actor(_pid).position
				Input.action_press("move_left")
				_next("arredores")
		4:
			if _world.actor(_pid).position.distance_to(_start) > 24.0:
				Input.action_release("move_left")
				_next("andou")
		5:
			if _world.map is DungeonMap and not _combat.enemies.is_empty() and not _combat.events.is_empty():
				_next("masmorra")
		6:
			# O anfitrião cai ao lado; o amigo ajuda.
			if _combat.downed.ally_near(_pid) != "":
				Input.action_press("interact")  # segura até levantar
				_next("ajudou")
		7:
			if _combat.player(_network.host_id).get("down", true) == false:
				Input.action_release("interact")
				_next("levantou")
		8:
			if _network.state == _network.State.OFF:
				_finish("" if _network.message != "" and GameSession.mode == GameSession.Mode.SOLO else "queda sem aviso")


func _next(done: String) -> void:
	print("LAN %s" % done)
	_step += 1
	_since = Time.get_ticks_msec()
	_busy = false


func _finish(problem: String) -> void:
	set_process(false)
	if problem != "":
		print("LAN FAIL %s" % problem)
	get_tree().quit(0 if problem == "" else 1)
