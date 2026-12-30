extends TestCase
## Módulos 04 e 06: votações e prêmios com a sala cheia.

var _seq := 0
var _ids: Array = []


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Cinco jogadores na entrada das ruínas; o primeiro é o anfitrião.
func _gather() -> void:
	_ids = [GameSession.local_player_id]
	for i in 4:
		_ids.append(Ids.new_id(Ids.PREFIX_PLAYER))
	for pid: String in _ids:
		GameSession.forget_player(pid)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		check(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"}).ok, "ritual")
	_mod("world").enter_village(_ids[0], "ardor", 5)
	for pid: String in _ids.slice(1):
		_mod("world").add_actor(pid)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	for pid: String in _ids:
		_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.exits.masmorra)


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func test_five_agree_vote_and_get_the_prizes() -> void:
	_gather()
	var world := _mod("world")
	var combat := _mod("combat")
	check(_send(_ids[0], "world.expedition", {"id": "ruinas_fumaca", "difficulty": "chicletinho"}).ok, "convite")
	for i in [1, 2, 3]:
		check(_send(_ids[i], "world.ready", {"id": world.difficulty.proposal.id, "yes": true}).ok, "pronto")
		world.difficulty.tick(0.05)
		check_eq(world.map.area, "arredores", "entrou sem todos")
	_send(_ids[4], "world.ready", {"id": world.difficulty.proposal.id, "yes": true})
	world.difficulty.tick(0.05)
	check_eq(world.map.area, "masmorra", "com os cinco prontos, não entrou")
	combat.tick(0.0)

	# Três contra dois: a maioria vence o anfitrião, e o elixir vale para todos.
	combat.blessings.offer = {"options": [["dano", "comum"], ["vida", "comum"]], "votes": {}, "left": 30.0}
	for i in 5:
		check(not combat.blessings.offer.is_empty(), "decidiu antes de todos")
		check(_send(_ids[i], "combat.choose", {"option": 0 if i < 2 else 1}).ok, "voto")
		combat.tick(0.02)
	check_eq(combat.blessings.picks, [["vida", "comum"]])

	# O chefe paga a cada um, também a quem está no chão.
	var before: Array = _ids.map(func(pid: String) -> int: return _mod("shops").coins(pid))
	world._open_floor("ruinas_fumaca", 3)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	for pid: String in _ids:
		world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	combat.tick(0.0)
	combat.player(_ids[4]).grace = 0.0
	combat._hurt_player(_ids[4], 1, 1.0e6, "")
	for turn in 4:
		for eid: String in room.enemies.duplicate():
			if combat.enemies[eid].state != combat.State.DEFEATED:
				combat.companion_hit(_ids[0], eid, 1.0e6, "")
		combat.tick(0.0)
	for i in 5:
		check_eq(int(world.difficulty.record(_ids[i], "ruinas_fumaca", "chicletinho").get("times", 0)), 1, "sem a vitória do jogador %d" % i)
		check(_mod("shops").coins(_ids[i]) > before[i], "sem moedas para o jogador %d" % i)
	_leave()


## Os golpes de área passam por todos, e não só por dois.
func test_boss_attacks_go_around_the_group() -> void:
	_gather()
	var at: Vector2 = _mod("world").actor(_ids[0]).position
	for i in 5:
		_mod("world").actor(_ids[i]).position = at + Vector2(i * 60, 0)
	var spots: Array = range(5).map(func(i: int) -> Vector2: return _mod("combat").bosses._share(at, i))
	for i in 5:
		check(at + Vector2(i * 60, 0) in spots, "ninguém mirou o jogador %d" % i)
	_leave()


## O empréstimo vale igual para todos: o anfitrião confere o pedido de cada um.
func test_lent_powers_follow_one_rule_for_the_room() -> void:
	var lending: bool = Unlocks.lending
	var look := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
		"cloth": "teal", "accessory": "capa", "gear": "palha"}
	var lineage: Dictionary = DataRegistry.list_defs("lineages")[3]
	for lent: bool in [true, false]:
		Unlocks.lending = lent
		for i in 5:
			var pid := Ids.new_id(Ids.PREFIX_PLAYER)
			_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
			check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": look}).ok, "ritual")
			check_eq(_send(pid, "character.set_build", {"passive": lineage.passive}).ok, lent or _mod("character").passive(pid).get("id", "") == lineage.passive, "jogador %d" % i)
	Unlocks.lending = lending
	_mod("character").unload_all()


## Quem parou no meio da abertura não abre sala; terminada, abre.
func test_no_room_during_the_opening() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var save := _mod("save")
	var network := _mod("network")
	var pid: String = GameSession.local_player_id
	GameSession.forget_player(pid)
	check(save.new_campaign().ok, "campanha")
	var campaign: String = save.campaign.campaign_id
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Dora", "lineage": "clt"}).ok, "ritual")
	_mod("character").sheet(pid).journal["prologue"] = {"step": "casa", "blackouts": 3, "last": ""}
	save.checkpoint()
	save.close_campaign()
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(menu)
	network.port = randi_range(20000, 45000)
	menu._host_room(campaign)
	check_eq(network.state, network.State.OFF, "abriu a sala no meio da abertura")
	save.open_campaign(campaign)
	_mod("character").sheet(pid).journal.prologue.step = "done"
	save.checkpoint()
	save.close_campaign()
	menu._host_room(campaign)
	check_eq(network.state, network.State.HOSTING, "a sala não abriu depois da abertura")
	network.close()
	menu.free()
	save.close_campaign()
	_mod("character").unload_all()
	network.port = network.PORT
