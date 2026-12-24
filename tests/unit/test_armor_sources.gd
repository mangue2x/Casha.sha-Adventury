extends TestCase
## Módulo 11: de onde vêm as armaduras — molde e peça à escolha na primeira
## conquista, material a cada repetição, a troca do Pescador e a Vigília na Mata.

const ALL := {"ferro": 1, "aratu": 1, "cacto": 3, "nevoa": 1, "tranca": 1, "rainha": 1, "mata": 2, "templo": 1, "zero": 1}

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _bag(pid: String) -> Dictionary:
	return _mod("character").sheet(pid).inventory


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _material(pid: String, set_id: String) -> int:
	return _mod("alchemy").count(pid, DataRegistry.get_def("armors", set_id).material)


## Moldes, escolhas e material de um conjunto.
func _state(pid: String, set_id: String) -> Array:
	return [set_id in _bag(pid).armor_molds, set_id in _bag(pid).armor_choices, _material(pid, set_id)]


func test_every_set_has_a_source() -> void:
	for kit in DataRegistry.list_defs("armors"):
		check_eq(kit.has("source"), ALL.has(kit.id), kit.id)
		if ALL.has(kit.id):
			check_eq(ArmorSources.needed(kit.id), ALL[kit.id], kit.id)


## Vale para os nove conjuntos: molde e escolha uma vez só, e depois material.
func test_first_time_gives_the_mold_and_then_material() -> void:
	var pid := _enter()
	var sources: ArmorSources = _mod("armor").sources
	for set_id: String in ALL:
		for i in int(ALL[set_id]) - 1:
			sources.earned(pid, set_id)
			check_eq(_state(pid, set_id), [false, false, 0], set_id)
			check_eq(ArmorSources.progress(_mod("character").sheet(pid), set_id), i + 1)
		sources.earned(pid, set_id)
		check_eq(_state(pid, set_id), [true, true, 0], set_id)
		check_eq(_send(pid, "armor.choose", {"set": set_id, "slot": "rabo"}).error, "bad_slot")
		var r := _send(pid, "armor.choose", {"set": set_id, "slot": "luvas"})
		check(r.ok and r.changes.piece.def_id == set_id + "_luvas", "%s: %s" % [set_id, r])
		check_eq(_send(pid, "armor.choose", {"set": set_id, "slot": "luvas"}).error, "no_choice", "duas peças")
		sources.earned(pid, set_id)
		check_eq(_state(pid, set_id), [true, false, 1], set_id)
	check_eq(_bag(pid).armor_hunt, {})
	check_eq(_send(pid, "armor.choose", {"set": "couro", "slot": "luvas"}).error, "no_choice")
	_leave()


func test_full_bag_keeps_the_choice() -> void:
	var pid := _enter()
	_mod("armor").sources.earned(pid, "nevoa")
	while _mod("armor").has_room(pid):
		_mod("armor").add_piece(pid, "couro_luvas", "teste")
	check_eq(_send(pid, "armor.choose", {"set": "nevoa", "slot": "luvas"}).error, "armor_full")
	check("nevoa" in _bag(pid).armor_choices, "perdeu a escolha")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_mod("character").sheet(pid)))
	Armor.prepare(saved)
	check_eq([saved.inventory.armor_molds, saved.inventory.armor_choices], [["nevoa"], ["nevoa"]])
	_leave()


func test_bosses_pay_their_own_set() -> void:
	var pid := _enter()
	for pair: Array in [["ruinas_fumaca", "nevoa"], ["masmorra_fios", "tranca"], ["templo_gosma", "rainha"], ["masmorra_mago", "zero"]]:
		EventBus.expedition_completed.emit(pid, pair[0])
		check(pair[1] in _bag(pid).armor_molds, pair[0])
	check_eq(_bag(pid).armor_molds.size(), 4)
	EventBus.expedition_completed.emit(pid, "ruinas_antigas")
	check("ferro" not in _bag(pid).armor_molds, "o molde das ruínas está no baú, não na vitória")
	_leave()


## Baú final das Ruínas Antigas e baú atrás da parede rachada em Igarasselva.
func test_chests() -> void:
	var pid := _enter()
	var sources: ArmorSources = _mod("armor").sources
	var world := _mod("world")
	world.travel_to("masmorra")
	_mod("combat").tick(0.0)
	var map: DungeonMap = world.map
	var last: Dictionary = map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	for room in map.rooms:
		room.enemies.clear()
		room.cleared = true
	map.open_room(last)
	world.actor(pid).position = VillageMap.center_of(last.rect.end - Vector2i(2, 2))
	check(_send(pid, "combat.use").ok, "não abriu o baú final")
	check("ferro" in _bag(pid).armor_molds, "sem o molde das ruínas")
	var hidden := {"kind": "secreta", "rect": Rect2i(-20, -20, 5, 5)}
	map.rooms.append(hidden)
	sources.chest_opened(map, Vector2i(-18, -18))
	check_eq(_bag(pid).armor_hunt, {}, "sala secreta de outra região")
	map.region_id = "igarasselva"
	sources.chest_opened(map, Vector2i(-18, -18))
	check_eq(int(_bag(pid).armor_hunt.mata), 1)
	sources.spot_opened(pid, "bau_ancestral")
	check("mata" in _bag(pid).armor_molds, "a trilha também conta")
	sources.spot_opened(pid, "pena_azul")
	check_eq(_material(pid, "mata"), 0, "brilho no chão não é baú")
	_leave()


## Só quem bateu, só elite e só na região inicial.
func test_elites() -> void:
	var pid := _enter()
	_mod("world").start_expedition("ruinas_fumaca", 5)
	_mod("combat").tick(0.0)
	var combat := _mod("combat")
	var beat := func(rank: String, crowned: Array, hit: bool) -> void:
		var id: String = combat.spawn_enemy("fumacito", Vector2.ZERO, 1)
		combat.enemies[id].rank = rank
		combat.enemies[id].elite = crowned
		if hit:
			combat.enemies[id].hitters[pid] = true
		_mod("armor").sources._on_entity_defeated(id, pid)
	beat.call("", [], true)
	beat.call("chefe", ["veloz"], true)
	beat.call("elite", [], false)
	check_eq(_bag(pid).armor_hunt, {})
	beat.call("elite", [], true)
	beat.call("", ["veloz"], true)
	check_eq(int(_bag(pid).armor_hunt.cacto), 2)
	beat.call("elite", [], true)
	check_eq(_state(pid, "cacto"), [true, true, 0])
	_leave()


## Três peixes por troca, sempre os mais baratos, e nada some se não der.
func test_fisherman_trade() -> void:
	var pid := _enter()
	var alchemy := _mod("alchemy")
	var sources: ArmorSources = _mod("armor").sources
	alchemy.add_item(pid, "peixe_luminoso", 1)
	alchemy.add_item(pid, "tilapia", 1)
	check(not sources.trade_fish(pid), "trocou com dois")
	check_eq(alchemy.count(pid, "tilapia"), 1)
	alchemy.add_item(pid, "piabinha", 2)
	check(sources.trade_fish(pid), "não trocou")
	check_eq(["piabinha", "tilapia", "peixe_luminoso"].map(func(f: String) -> int: return alchemy.count(pid, f)), [0, 0, 1])
	check("aratu" in _bag(pid).armor_molds, "sem o molde")
	alchemy.add_item(pid, "piabinha", 9)
	alchemy.add_item(pid, "quitina_mare", 999)
	check(not sources.trade_fish(pid), "bolsa cheia")
	check_eq(alchemy.count(pid, "piabinha"), 9)
	_leave()


func test_fisherman_dialogue() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	quests._quests_of(pid)["linha_e_anzol"] = {"step": 3, "done": true}
	_mod("character").sheet(pid).journal.decisions.append({"id": "pescador/ola", "option": 0})
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.npcs.pescador)
	_mod("alchemy").add_item(pid, "piabinha", 3)
	var r := _send(pid, "quests.talk", {"npc": "pescador"})
	var at: int = r.changes.options.find("Troca peixe por quitina?")
	check(at >= 0, "sem a troca: %s" % [r])
	_send(pid, "quests.choose", {"option": at})
	check(_send(pid, "quests.choose", {"option": 0}).changes.text.begins_with("Fechado"), "primeira")
	check(_send(pid, "quests.choose", {"option": 0}).changes.text.begins_with("Assim não dá"), "sem peixe")
	check("aratu" in _bag(pid).armor_molds, "sem o molde")
	_leave()


## A vigília conta qualquer criatura da trilha e pode ser refeita, sem pagar de
## novo o que só se ganha uma vez.
func test_vigil_can_be_repeated() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	var quest := DataRegistry.get_def("quests", "vigilia_na_mata")
	check(not quests.is_open(pid, quest), "aberta antes do sino")
	quests._quests_of(pid)["o_sino_sem_corda"] = {"step": 9, "done": true}
	check(quest in quests.open_quests(pid), "fechada depois do sino")
	var sheet: Dictionary = _mod("character").sheet(pid)
	_mod("world").enter_village(pid, "igarasselva", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	var foe: String = _mod("combat").spawn_enemy("mutucao", Vector2.ZERO, 1)
	for turn in 3:
		check_eq(quests._quest_action(pid, "irma_luzia", "aceitar"), "", "volta %d" % turn)
		check_eq(quests._quest_action(pid, "irma_luzia", "aceitar"), "already_started")
		check_eq(quests._quest_action(pid, "irma_luzia", "concluir"), "wrong_step")
		quests._mark(pid, "visitar", "trilha_igarasselva")
		check(MapMarkers.quest_place({"quest": quest.id, "state": "ativa", "step": quests.current_step(pid, quest.id), "seen": []}) == "arredores", "mapa")
		for i in 5:
			quests._on_entity_defeated(foe, pid)
		check(quests.is_done(pid, quest.id) == (turn > 0), "terminou antes da conversa")
		check_eq(quests._quest_action(pid, "irma_luzia", "concluir"), "")
		check(quests.is_done(pid, quest.id) and quest not in quests.open_quests(pid), "ainda no diário")
		check_eq(quests._quest_node(pid, "irma_luzia"), "missao_nova_vigilia_na_mata", "não oferece de novo")
		check_eq(_state(pid, "templo"), [true, true, turn])
	check_eq(sheet.journal.memories.filter(func(m: Dictionary) -> bool: return m.id == quest.id).size(), 1, "memória repetida")
	_leave()


func test_diary_page() -> void:
	var pid := _enter()
	var before: String = GameSession.local_player_id
	GameSession.local_player_id = pid
	GameSession._local_seq = maxi(GameSession._local_seq, _seq)
	_mod("armor").sources.earned(pid, "zero")
	var root: Node = Engine.get_main_loop().root.get_child(-1)
	var ficha := ArmorPanel.new()
	root.add_child(ficha)
	ficha.open_guide()
	var guide := ficha.get_children().filter(func(n: Node) -> bool: return n is QuestsPanel)[0] as QuestsPanel
	check_eq(guide.tab, "Armaduras")
	guide.choose("zero", "capacete")
	check_eq(Armor.owned(_mod("character").sheet(pid)).map(func(p: Dictionary) -> String: return p.def_id), ["zero_capacete"])
	check(guide.message.contains("é sua"), guide.message)
	for id: String in QuestsPanel.TABS:
		guide._show(id)
	ficha.free()
	_seq = GameSession._local_seq
	GameSession.local_player_id = before
	_leave()
