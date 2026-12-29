extends TestCase
## Módulo 07: pets, Casa dos Companheiros e a base da Guerra de Pets.

const DT := 1.0 / 30.0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _pets() -> GameModule:
	return _mod("pets")


func _parent() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_child(-1)


func _enter(area := "vila") -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_mod("transport").trip = {}
	_pets().out.clear()
	_mod("world").enter_village(pid, "ardor", 99)
	if area != "vila":
		_mod("world").travel_to(area)
	_mod("combat").tick(0.0)
	return pid


func _run(seconds: float) -> void:
	for i in ceili(seconds / DT):
		_pets().tick(DT)


func _at_house(pid: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.companheiros)


func _send(intent: String, payload := {}) -> Dictionary:
	return GameSession.submit_intent(intent, payload)


## Uma criatura sozinha, perto do jogador.
func _foe(pid: String, gap := Vector2(40, 0)) -> Dictionary:
	var combat := _mod("combat")
	combat.enemies.clear()
	return combat.enemies[combat.spawn_enemy("slime", _mod("world").actor(pid).position + gap, 1)]


func test_species_are_complete() -> void:
	check_eq(DataRegistry.list_ids("pets").size(), 20)
	check(_pets().self_test().is_empty(), str(_pets().self_test()))
	var heads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/cabecas.json"))
	for id: String in DataRegistry.list_ids("pets"):
		check_eq(heads[id].size(), 64, id)
	for region: String in ["ardor", "igarasselva"]:
		check(VillageMap.places_of(region).any(func(p: Dictionary) -> bool: return p.kind == "companheiros"), "sem casa em " + region)


func test_old_sheets_get_pets_on_the_first_adoption() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).erase("pets")
	check_eq(_pets().active(pid), "")
	_run(0.1)
	check(_pets().adopt(pid, "caramelo"), "não adotou")
	check(not _pets().adopt(pid, "caramelo"), "adotou duas vezes")
	_pets().adopt(pid, "frajola")
	check_eq(_pets().active(pid), "caramelo")
	var e: Dictionary = _pets().entry(pid, "caramelo")
	check(Ids.is_instance_id(e.instance_id, Ids.PREFIX_COMPANION), "id inválido")
	# Vai e volta pelo arquivo, onde todo número vira decimal.
	_mod("character").load_sheet(JSON.parse_string(JSON.stringify(_mod("character").sheet(pid))))
	_run(0.1)
	check_eq(_pets().out[pid].species, "caramelo")
	check_eq(_pets().form(_pets().entry(pid, "caramelo")), 0)
	_mod("world").leave()


func test_pet_and_primordial_walk_together() -> void:
	var pid := _enter()
	_pets().adopt(pid, "caramelo")
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.companions = {"active": "brask", "reserve": [], "sanctuary": [], "bonded": {"brask": {"instance_id": "x", "level": 1, "xp": 0}}}
	check_eq(_pets().walking(pid), "caramelo")
	var rules: Dictionary = _pets().rules()
	rules.with_primordial = false
	check_eq(_pets().walking(pid), "", "a regra de uma vaga só não vale")
	rules.with_primordial = true
	# O pet ajuda menos do que o Primordial.
	for d in DataRegistry.list_defs("pets"):
		var s: Dictionary = _pets().stats(d.id, {"level": 1})
		check(s.attack / float(rules.interval) < float(DataRegistry.get_def("balance", "primordiais").power) / 1.4, "forte demais: " + str(d.id))
	_mod("world").leave()


func test_follows_rests_and_comes_back() -> void:
	var pid := _enter()
	_pets().adopt(pid, "caramelo")
	_run(0.1)
	var f: Dictionary = _pets().out[pid]
	var actor: Dictionary = _mod("world").actor(pid)
	actor.position += Vector2(0, 70)
	_pets().tick(DT)
	check_eq(f.state, "seguindo")
	_run(3.0)
	check(f.pos.distance_to(actor.position) <= _pets().FOLLOW + 1.0, "ficou para trás")
	_run(4.0)
	check_eq(f.state, "explorando")
	_run(45.0)
	check_eq(f.state, "dormindo")
	actor.position = f.pos + Vector2(0, _pets().FOLLOW + 20.0)
	_pets().tick(DT)
	check_eq(f.state, "seguindo", "não acordou")
	actor.position = VillageMap.center_of(_mod("world").map.places.terminal)
	_pets().tick(DT)
	check(f.pos.distance_to(actor.position) < 1.0, "não voltou para perto do dono")
	_mod("world").leave()


func test_commands_change_the_behavior() -> void:
	var pid := _enter("arredores")
	check_eq(_send("pets.mode", {"mode": "seguir"}).error, "no_pet")
	_pets().adopt(pid, "caramelo")
	_run(0.1)
	var f: Dictionary = _pets().out[pid]
	check_eq(_send("pets.mode", {"mode": "dançar"}).error, "bad_mode")
	var foe := _foe(pid, Vector2(24, 0))
	foe.max_hp = 9999
	foe.hp = 9999
	for quiet: String in ["ficar", "recuar"]:
		check(_send("pets.mode", {"mode": quiet}).ok, quiet)
		_run(2.5)
		check_eq(foe.hp, 9999, quiet + " atacou")
	for fight: String in ["seguir", "atacar", "proteger"]:
		var before: int = foe.hp
		f.tired = 0.0
		f.hp = float(f.max_hp)
		check(_send("pets.mode", {"mode": fight}).ok, fight)
		_run(4.0)
		check(foe.hp < before, fight + " não atacou")
		check_eq(f.state, "protegendo" if fight == "proteger" else "atacando")
	check(_pets().defense(pid) > 0.0, "proteger não ajuda a bloquear")
	_mod("world").leave()


func test_tired_pet_recovers_and_is_never_lost() -> void:
	var pid := _enter("arredores")
	_pets().adopt(pid, "frajola")
	_run(0.1)
	var f: Dictionary = _pets().out[pid]
	var foe := _foe(pid, Vector2(20, 0))
	foe.max_hp = 9999
	foe.hp = 9999
	f.hp = 0.5
	_run(4.0)
	check(f.tired > 0.0, "não cansou")
	check_eq(int(_pets().entry(pid, "frajola").history.tired), 1)
	check_eq(_pets().dodge_pct(pid), 0.0, "ajuda mesmo cansado")
	check_eq(_send("pets.special").error, "tired")
	_mod("combat").enemies.clear()
	_run(float(_pets().rules().tired_s) + 0.5)
	check_eq(f.tired, 0.0)
	check_eq(f.hp, float(f.max_hp))
	check(_pets().dodge_pct(pid) > 0.0, "Sete Vidas não voltou")
	_mod("world").leave()


func test_specials() -> void:
	var pid := _enter("arredores")
	var combat := _mod("combat")
	for species: String in ["caramelo", "frajola", "carijo", "macaco", "sapo"]:
		_pets().adopt(pid, species)
		_mod("character").sheet(pid).pets.active = species
		combat.enemies.clear()
		_run(0.1)
		var foe := _foe(pid, Vector2(30, 0))
		foe.max_hp = 9999
		foe.hp = 9999
		combat.player(pid).hp = 2.0
		var gap: float = foe.pos.distance_to(_mod("world").actor(pid).position)
		check(_send("pets.special").ok, species)
		check_eq(_send("pets.special").error, "resting", species)
		match species:
			"caramelo":
				check(_pets().defense(pid) >= 30.0, "Latido Protetor não protege")
				check(foe.pos.distance_to(_mod("world").actor(pid).position) > gap, "não afastou")
			"frajola":
				check(_pets().speed_pct(pid) >= 18.0, "não acelerou")
			"carijo":
				_pets().out[pid].mode = "recuar"
				_run(2.0)
				check(foe.hp < 9999, "as galinhas não atacaram")
			"macaco":
				check_eq(foe.state, combat.State.STUNNED)
			"sapo":
				check(combat.player(pid).hp > 2.0, "não curou")
	_mod("world").leave()


func test_growth_and_affinity() -> void:
	var pid := _enter()
	_pets().adopt(pid, "caramelo")
	var e: Dictionary = _pets().entry(pid, "caramelo")
	var young: Dictionary = _pets().stats("caramelo", e)
	_pets().gain_xp(pid, "caramelo", 29)
	check_eq(int(e.level), 1)
	_pets().gain_xp(pid, "caramelo", 1)
	check_eq(int(e.level), 2)
	check_eq(_send("pets.look", {"pet": "caramelo", "form": 1}).error, "locked")
	_pets().gain_xp(pid, "caramelo", 1000000)
	check_eq([int(e.level), int(e.xp), _pets().top_form(e)], [30, 0, 3])
	check(_pets().stats("caramelo", e).hp > young.hp, "não cresceu")
	check(_send("pets.look", {"pet": "caramelo", "form": 1}).ok, "não voltou à forma antiga")
	check_eq(_pets().form(e), 1)
	check(_send("pets.look", {"pet": "caramelo", "form": 3}).ok, "não voltou à forma nova")
	check_eq(int(e.form), -1)
	check_eq(_send("pets.spec", {"pet": "caramelo", "spec": "cacador"}).error, "too_far")
	_at_house(pid)
	check(_send("pets.spec", {"pet": "caramelo", "spec": "guardiao"}).ok, "não especializou")
	var base: float = _pets().passive_value("caramelo", e)
	_pets().gain_affinity(pid, "caramelo", 500)
	check_eq(_pets().bond(e), 4)
	check(_pets().passive_value("caramelo", e) > base, "a afinidade não ajuda")
	_mod("world").leave()


func test_house_requests() -> void:
	var pid := _enter()
	_pets().adopt(pid, "caramelo")
	_pets().adopt(pid, "frajola")
	check_eq(_send("pets.choose", {"pet": "frajola"}).error, "too_far")
	_at_house(pid)
	check_eq(_send("pets.choose", {"pet": "dragao"}).error, "no_pet")
	check_eq(_send("pets.choose", {"pet": 3}).error, "no_pet")
	check(_send("pets.choose", {"pet": "frajola"}).ok, "não trocou")
	check_eq(_pets().active(pid), "frajola")
	check(_send("pets.choose", {"pet": ""}).ok, "não deixou em casa")
	_run(0.1)
	check(not _pets().out.has(pid), "o pet não ficou em casa")
	check(_send("pets.rename", {"pet": "frajola", "name": "  Bigode "}).ok, "não renomeou")
	check_eq(_pets().entry(pid, "frajola").name, "Bigode")
	for bad: Variant in ["", "a\nb", 7]:
		check_eq(_send("pets.rename", {"pet": "frajola", "name": bad}).error, "bad_name")
	check_eq(_send("pets.wear", {"pet": "frajola", "item": "coroa"}).error, "locked")
	check(_send("pets.wear", {"pet": "frajola", "item": "chapeu_palha"}).ok, "chapéu")
	_mod("character").sheet(pid).progression.coins = 0
	check_eq(_send("pets.train", {"pet": "frajola"}).error, "not_enough_coins")
	_mod("character").sheet(pid).progression.coins = 100
	check(_send("pets.train", {"pet": "frajola"}).ok, "não treinou")
	check_eq(int(_mod("character").sheet(pid).progression.coins), 75)
	check(int(_pets().entry(pid, "frajola").xp) > 0, "treino sem experiência")
	_mod("world").leave()


func test_cuddle_counts_once_in_a_while() -> void:
	var pid := _enter()
	_pets().adopt(pid, "caramelo")
	_run(0.1)
	var r := _send("pets.cuddle")
	check(r.ok and r.changes.fresh, "sem carinho")
	var e: Dictionary = _pets().entry(pid, "caramelo")
	var affinity := int(e.affinity)
	check(affinity > 0, "carinho sem afinidade")
	_pets().tick(DT)
	check_eq(_pets().out[pid].state, "interagindo")
	_run(2.0)
	r = _send("pets.cuddle")
	check(r.ok and not r.changes.fresh, "contou de novo")
	check_eq(int(e.affinity), affinity)
	_mod("world").leave()


func test_exploration_passives() -> void:
	var pid := _enter("arredores")
	var world := _mod("world")
	_mod("combat").enemies.clear()
	_pets().adopt(pid, "caramelo")
	_run(0.1)
	var cell := VillageMap.cell_of(world.actor(pid).position) + Vector2i(-3, 0)
	world.map.features[cell] = {"kind": "bau", "used": false}
	_pets().tick(DT)
	check_eq(_pets().out[pid].state, "procurando")
	world.map.features.erase(cell)
	_pets().adopt(pid, "carijo")
	_mod("character").sheet(pid).pets.active = "carijo"
	_run(0.1)
	var f: Dictionary = _pets().out[pid]
	var bag := func() -> int:
		var total := 0
		for id: String in DataRegistry.list_ids("ingredients"):
			total += _mod("alchemy").count(pid, id)
		return total
	var before: int = bag.call()
	f.find = 999.0
	f.walked = 0.0
	_pets().tick(DT)
	check_eq(bag.call(), before, "achou parado")
	f.walked = 999.0
	_pets().tick(DT)
	check_eq(bag.call(), before + 1)
	_mod("world").leave()


func test_quests_give_the_three_first_pets() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	quests._quests_of(pid)["boas_vindas"] = {"step": 0, "done": true}
	for pair: Array in [["faro_perdido", "caramelo"], ["sete_peixes", "frajola"], ["milho_faisca", "carijo"]]:
		check_eq(quests._quest_action(pid, "nalva", "aceitar"), "", pair[0])
		for step in DataRegistry.get_def("quests", pair[0]).steps:
			quests._advance(pid, pair[0])
		check(_pets().owned(pid).has(pair[1]), "não ganhou " + pair[1])
	check_eq(_pets().active(pid), "caramelo")
	for quest in DataRegistry.list_defs("quests"):
		if quest.giver in ["nalva", "jurema"]:
			var nodes: Dictionary = DataRegistry.get_def("npcs", quest.giver).nodes
			check(nodes.has("missao_nova_" + quest.id), quest.id)
			for step: Dictionary in quest.steps:
				check(nodes.has("missao_" + step.id), step.id)
				check(step.kind != "entregar" or nodes.has("missao_%s_pronto" % step.id), step.id)
	_mod("world").leave()


func test_island_quest_markers() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	for id: String in DataRegistry.list_ids("quests"):
		if id not in ["banana_sumida", "coaxo_doente"]:
			quests._quests_of(pid)[id] = {"step": 0, "done": true}
	var quest := DataRegistry.get_def("quests", "banana_sumida")
	var entry: Dictionary = quests.tracked(pid)[0]
	check_eq(entry.quest, "banana_sumida")
	check_eq(MapMarkers.quest_stop(entry), "igarasselva")
	var map: VillageMap = _mod("world").map
	check_eq(MapMarkers._quest_cells(entry, quest, pid), [map.places.terminal])
	_mod("world").travel_region("igarasselva")
	map = _mod("world").map
	check_eq(MapMarkers._quest_cells(entry, quest, pid), [map.npcs.jurema])
	quests._quest_action(pid, "jurema", "aceitar")
	entry = quests.tracked(pid)[0]
	check_eq(MapMarkers._quest_cells(entry, quest, pid), [map.places.trilha_igarasselva])
	quests._advance(pid, "banana_sumida")
	entry = quests.tracked(pid)[0]
	check_eq(MapMarkers.quest_stop(entry), "igarasselva")  # as bagas crescem na trilha da mata
	check_eq(MapMarkers._quest_cells(entry, quest, pid), [map.exits.arredores])
	_mod("world").leave()


func test_network_copy() -> void:
	var pid := _enter()
	_pets().adopt(pid, "sapo")
	_run(0.2)
	var state: Dictionary = _pets().net_state()
	_pets().out.clear()
	_pets().net_apply(state)
	_pets().net_advance(DT)
	var view := PetView.create("sapo", _pets().entry(pid, "sapo"), _parent())
	view.refresh(_pets().out[pid], _pets().entry(pid, "sapo"), 0.0)
	check_eq(view.position, _pets().out[pid].pos)
	check_eq(view.scale, Vector2(0.5, 0.5))
	check_eq(view.vframes, PetView.COLUMNS)
	check_eq(view.texture.resource_path, "res://assets/pets/sapo.png")
	view.free()
	_pets().net_apply({})
	check(_pets().out.is_empty(), "sobrou pet de quem saiu")
	_mod("world").leave()


func test_panels_draw() -> void:
	var pid := _enter()
	for owned: bool in [false, true]:
		if owned:
			for id: String in DataRegistry.list_ids("pets"):
				_pets().adopt(pid, id)
			_run(0.1)
		var panel := PetsPanel.new()
		_parent().add_child(panel)
		for tab: String in PetsPanel.TABS:
			panel.show_tab(tab)
			panel._process(0.1)
			panel.turn(1)
		if owned:
			panel.show_tab("Evoluir")
			panel.test()
			panel._process(3.0)
			for id: String in ["caramelo", "frajola", "carijo"]:
				panel.toggle(id)
			check_eq(_mod("character").sheet(pid).pets.team.size(), 3)
			panel.toggle("sapo")
			check_eq(_mod("character").sheet(pid).pets.team.size(), 3, "equipe de quatro")
		panel.free()
		var commands := PetCommands.new()
		_parent().add_child(commands)
		commands.free()
	_mod("world").leave()


func test_frajola_shows_the_preview_in_all_forms() -> void:
	for tier in 4:
		var texture: Texture2D = _pets().texture("frajola", tier)
		check_eq(texture.resource_path, "res://assets/pets/frajola_previa.png")
		check_eq(Vector2i(texture.get_size()), Vector2i(192, 192))
	var view := PetView.create("frajola", {"level": 15, "wear": "bone"}, _parent())
	for row in PetView.COLUMNS:
		view.pose(row, 0.0)
		check_eq(view.frame, row * PetView.COLUMNS)
		check_eq(view.scale, Vector2(0.5, 0.5))
	view.free()


func test_league_is_ready_but_closed() -> void:
	check(not PetLeague.is_open(), "a Guerra de Pets está ligada")
	check_eq([PetLeague.matchup("agua", "fogo"), PetLeague.matchup("fogo", "agua"), PetLeague.matchup("", "fogo")], [1.5, 0.75, 1.0])
	check(PetLeague.fighter("golem", 10).hp > PetLeague.fighter("golem", 1).hp, "sem nível na arena")
