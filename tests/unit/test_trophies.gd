extends TestCase
## Módulo 04: troféus das expedições. São só aparência e saem dos recordes.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, payload: Dictionary) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make("world.trophy", pid, _seq, payload), pid)


func _hero() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": "Zefa", "lineage": "crianca"}), pid)
	_seq = 1
	return pid


## Fecha a expedição como o jogo faz e devolve o fato da tela de resultado.
func _finish(pid: String, place: String, mode: String, falls := 0) -> Dictionary:
	var world := _mod("world")
	var combat := _mod("combat")
	world.enter_village(pid, "ardor", 5)
	world.start_expedition(place, 7, mode)
	combat.tick(0.0)
	for i in falls:
		combat.run.fell(pid)
	combat.events.clear()
	combat.run.finish(pid, place)
	return combat.events.filter(func(f: Dictionary) -> bool: return f.type == "result")[0]


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


## Todo troféu aponta para coisas que existem, e a arma é a do chefe de lá.
func test_the_catalog_is_whole() -> void:
	for def in DataRegistry.list_defs("trophies"):
		if def.need.has("quest"):
			check(DataRegistry.has_def("quests", def.need.quest), def.id)
		else:
			check(DungeonDifficulty.exists(def.need.mode) and def.need.rank in DifficultyManager.RANKS, def.id)
			for place: String in def.need.expeditions:
				check(DataRegistry.has_def("expeditions", place), "%s: %s" % [def.id, place])
		if def.has("frame"):
			check_eq((load(Trophies.FRAME % def.frame) as Texture2D).get_size(), Vector2(56, 56), def.id)
		if def.has("weapon"):
			check_eq(DataRegistry.get_def("weapons", def.weapon).group, "chefe", def.id)
			for part: String in def.look:
				var piece := DataRegistry.get_def("weapon_looks", def.look[part])
				check(piece.part == part and piece.trophy, "%s: %s" % [def.id, part])


## Só o Rank S no Destilado rende o prêmio do chefe, e só na primeira vez.
func test_rank_s_on_destilado_wins_the_set_once() -> void:
	var pid := _hero()
	check_eq(_finish(pid, "masmorra_fios", "chicletinho").trophies, [], "outra dificuldade")
	var fact := _finish(pid, "masmorra_fios", "destilado", 3)
	check(fact.rank != "S" and fact.trophies.is_empty(), "sem Rank S")
	check(Trophies.title_of(pid) == "" and Trophies.frame_of(pid) == null, "nada antes da hora")
	fact = _finish(pid, "masmorra_fios", "destilado")
	check_eq([fact.rank, fact.trophies], ["S", ["rita"]])
	check_eq(Trophies.title_of(pid), "Sem Um Fio Fora")
	check(Trophies.frame_of(pid) != null and Trophies.using(pid, "rita", "look"), "já vem vestido")
	check_eq(_finish(pid, "masmorra_fios", "destilado").trophies, [], "de novo")
	var panel := ResultPanel.create(fact)
	check(panel.find_child("Trofeu", true, false) != null, "a tela avisa")
	panel.free()
	_leave()


## Vencer as três conta em qualquer rank, também depois de salvar e abrir.
func test_the_three_dungeons_challenge() -> void:
	var pid := _hero()
	var manager: DifficultyManager = _mod("world").difficulty
	manager.save_record(pid, "ruinas_fumaca", "destilado", "D", 900.0)
	manager.save_record(pid, "templo_gosma", "destilado", "C", 900.0)
	check(Trophies.count(pid, "tres_destilados") == 2 and not Trophies.has(pid, "tres_destilados"), "faltava uma")
	manager.save_record(pid, "masmorra_fios", "destilado", "D", 900.0)
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.journal = JSON.parse_string(JSON.stringify(sheet.journal))
	check_eq(Trophies.all(pid), ["tres_destilados"])
	sheet.journal["honor"] = "estragado"
	check_eq(Trophies.title_of(pid), "")
	check(_send(pid, {"id": "tres_destilados", "kind": "title", "on": true}).ok, "não se recuperou")
	check_eq(Trophies.title_of(pid), "Fígado de Aço")
	check(not _send(pid, {"id": "tres_destilados", "kind": "frame", "on": true}).ok, "este não tem moldura")
	_mod("character").unload_all()


## O visual muda só o desenho, dá para tirar e não acompanha a arma numa troca.
func test_the_boss_weapon_look_is_only_a_look() -> void:
	var pid := _hero()
	var forge := _mod("forge")
	var w: Dictionary = forge.add_weapon(pid, "orbe_pai_sombras", "teste")
	var before: Dictionary = forge.stats(w).duplicate(true)
	check(not before.has("look"), "antes do troféu")
	_mod("world").difficulty.save_record(pid, "ruinas_fumaca", "destilado", "S", 300.0)
	Trophies.award(pid, ["renato"])
	var after: Dictionary = forge.stats(w).duplicate(true)
	check_eq(after.look, {"cor": "cor_trofeu_renato", "efeito": "efeito_trofeu_renato"})
	check(WeaponArt.texture("mao", after) != WeaponArt.texture("mao", before), "desenho igual")
	after.erase("look")
	check_eq(after, before, "atributos mudaram")
	check(forge.stats(forge.add_weapon(pid, "orbe_pai_sombras", "teste")).has("look"), "arma nova vem vestida")
	check(_send(pid, {"id": "renato", "kind": "look", "on": false}).ok, "tirar")
	check(not forge.stats(w).has("look"), "não tirou")
	check(_send(pid, {"id": "renato", "kind": "look", "on": true}).ok, "pôr")
	var friend := _hero()
	forge.weapons(friend).append(w)
	Trophies.dress(friend)
	check(not forge.stats(w).has("look"), "o visual foi junto")
	_mod("character").unload_all()


## Pedidos tortos ou sem o troféu não mudam nada, e a ferraria não vende as peças.
func test_nothing_comes_without_the_challenge() -> void:
	var pid := _hero()
	for payload: Dictionary in [{"id": "rita", "kind": "title", "on": true}, {}, {"id": 3, "kind": "title", "on": true},
			{"id": "nada", "kind": "look", "on": true}, {"id": "rita", "kind": "coins", "on": true}]:
		check(not _send(pid, payload).ok, str(payload))
	check(not _mod("character").sheet(pid).journal.has("honor"), "escreveu na ficha")
	var orb := {"def_id": "orbe_pai_sombras", "element": "sombra", "skills": [], "rank": "S"}
	for part: String in ["cor", "efeito"]:
		check(Fusion.choices(orb, part).all(func(id: String) -> bool: return not id.contains("trofeu")), part)
	_mod("character").unload_all()


## A tela abre vazia e com tudo ganho.
func test_the_panel_opens() -> void:
	var pid := GameSession.local_player_id
	GameSession.forget_player(pid)  # outros testes já numeraram pedidos dele
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": "Zefa"}), pid)
	var root := (Engine.get_main_loop() as SceneTree).root.get_child(-1)
	for full: bool in [false, true]:
		if full:
			for place: String in ["ruinas_fumaca", "masmorra_fios", "templo_gosma"]:
				_mod("world").difficulty.save_record(pid, place, "destilado", "S", 300.0)
		for panel: PagePanel in [TrophyPanel.new(), SheetPanel.new()]:
			root.add_child(panel)
			check(panel.is_inside_tree(), "não abriu")
			panel.free()
	_mod("character").unload_all()
