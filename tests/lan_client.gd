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
var _visited := false  # já passou no salão do Bora Bora
@onready var _network: GameModule = ModuleRegistry.get_module("network")
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _pid: String = GameSession.local_player_id


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	_scene = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(_scene)
	_scene.show_network()
	_scene.join_room("127.0.0.1")
	if _network.state != _network.State.CONNECTING:
		_finish("não abriu a conexão")


func _process(_delta: float) -> void:
	var lost: bool = _step > 0 and _step < 9 and _network.state == _network.State.OFF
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
						if _scene.room_text().begins_with("Na sala de Zefa\nConexão "):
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
			# Antes, na vila, o anfitrião deixa o amigo na porta do Bora Bora.
			if not _visited and _world.map.area == "vila" and _world.near_place(_pid) == BarSite.PLACE:
				_visited = true
				_hall()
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
			# O anfitrião deixa o amigo na porta do Bora Bora com 500 moedas.
			if _world.near_place(_pid) == BarSite.PLACE and _coins() == 500 and not _busy:
				_busy = true
				_shop()
		6:
			if _world.map is DungeonMap and not _combat.enemies.is_empty() and not _combat.events.is_empty():
				_next("masmorra")
		7:
			# O anfitrião cai ao lado; o amigo ajuda.
			if _combat.downed.ally_near(_pid) != "":
				Input.action_press("interact")  # segura até levantar
				_next("ajudou")
		8:
			if _combat.player(_network.host_id).get("down", true) == false:
				Input.action_release("interact")
				_next("levantou")
		9:
			if _network.state == _network.State.OFF:
				_finish("" if _network.message != "" and GameSession.mode == GameSession.Mode.SOLO else "queda sem aviso")


func _coins() -> int:
	return ModuleRegistry.get_module("shops").coins(_pid)


## Compra um selo e repete o mesmo pedido: a segunda vez não pode cobrar.
func _shop() -> void:
	var at: Vector2 = ModuleRegistry.get_module("bora").counter_of("ronaldo")
	GameSession.submit_intent("scenery.room", {"room": BarSite.PLACE, "x": at.x, "y": at.y})  # o anfitrião não responde a este
	var visit: Dictionary = await _ask("bora.visit", {"seller": "ronaldo"})
	if not visit.ok:
		return _finish("Ronaldo não atendeu: %s" % visit.error)
	var seal: String = visit.changes.goods[0][0]
	var had: int = ModuleRegistry.get_module("alchemy").count(_pid, seal)
	var order := {"visit": visit.changes.id, "seal": seal, "amount": 1, "request": "lan"}
	var first: Dictionary = await _ask("bora.buy", order)
	var again: Dictionary = await _ask("bora.buy", order)
	await get_tree().create_timer(0.5).timeout  # a ficha nova chega
	if not first.ok or again.get("error", "") != "repeated":
		return _finish("compra: %s, repetida: %s" % [first, again])
	if _coins() != 500 - int(Seals.def(seal).price) or ModuleRegistry.get_module("alchemy").count(_pid, seal) != had + 3:
		return _finish("a ficha não recebeu a compra")
	await _ask("bora.leave", {})
	GameSession.submit_intent("scenery.room", {"room": ""})  # o anfitrião não responde a este
	_next("comprou")


## No salão, o amigo vê os fregueses que o anfitrião comanda e conversa com eles.
func _hall() -> void:
	var patrons := ModuleRegistry.get_module("patrons")
	GameSession.submit_intent("scenery.room", {"room": BarSite.PLACE, "x": 268.0, "y": 122.0})
	GameSession.submit_intent("scenery.room", {"room": patrons.ROOM, "x": 140.0, "y": 124.0})
	var limit := Time.get_ticks_msec() + 15000
	while patrons.line.is_empty() and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	if patrons.line.is_empty():
		return _finish("o salão não chegou ao amigo")
	var talk: Dictionary = await _ask("quests.talk", {"npc": "seu_ednaldo"})
	if not talk.ok:
		return _finish("Ednaldo não conversou: %s" % talk.error)
	print("LAN conversou no salão")
	await _ask("quests.choose", {"option": 2})
	# O amigo aceita uma missão: ela entra no diário dele, e só no dele.
	await _ask("quests.talk", {"npc": "seu_ednaldo"})
	await _ask("quests.choose", {"option": 0})
	var quests := ModuleRegistry.get_module("quests")
	limit = Time.get_ticks_msec() + 5000
	while not quests.has_started(_pid, "muie_me_deixou") and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	if not quests.has_started(_pid, "muie_me_deixou") or quests.has_started(_network.host_id, "muie_me_deixou"):
		return _finish("a missão não chegou só ao diário do amigo")
	print("LAN aceitou missão no salão")
	GameSession.submit_intent("scenery.room", {"room": ""})


func _ask(type: String, payload: Dictionary) -> Dictionary:
	var box: Array = []
	GameSession.request(type, payload, func(r: Dictionary) -> void: box.append(r))
	while box.is_empty():
		await get_tree().process_frame
	return box[0]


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
