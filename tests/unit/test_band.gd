extends TestCase
## Módulos 08 e 09: a banda da praça e a missão O Fole Perdido.

const QUEST := PlazaBand.QUEST

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(traveler := false) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_00000000000000b1", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	if _mod("world").map == null:
		_mod("world").enter_village(pid, "ardor", 99)
	else:
		_mod("world").add_actor(pid)
	if traveler:
		_mod("quests")._quests_of(pid)["passagem"] = {"step": 0, "done": true, "seen": [], "count": 0}
	return pid


func _finish() -> void:
	_mod("world").leave()
	_mod("scenery").clear()
	_mod("patrons").clear()
	_mod("quests")._talks.clear()
	_mod("character").unload_all()


func _talk(pid: String, npc: String, answers: Array = []) -> Dictionary:
	_mod("quests")._talks.erase(pid)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.npcs[npc]) + Vector2(0, 16)
	var view := _send(pid, "quests.talk", {"npc": npc})
	for answer: String in answers:
		var pick: int = view.changes.options.find_custom(func(o: Variant) -> bool: return str(o).contains(answer))
		check(pick >= 0, "%s sem a resposta \"%s\"" % [npc, answer])
		view = _send(pid, "quests.choose", {"option": pick})
		check(view.ok, "%s recusou \"%s\"" % [npc, answer])
	return view


func _spot(pid: String, id: String) -> Dictionary:
	_mod("world").actor(pid).position = _mod("scenery").base_of(_mod("scenery").def(id)) + Vector2(0, 4)
	return _send(pid, "scenery.use", {"spot": id})


func test_the_lost_bellows() -> void:
	var pid := _hero()
	var quests := _mod("quests")
	_talk(pid, PlazaBand.LEADER, ["Até mais"])
	check(str(_talk(pid, PlazaBand.LEADER).changes.text).contains("Sem mim"), "convite antes de conhecer a vila")
	quests._quests_of(pid)["boas_vindas"] = {"step": 0, "done": true, "seen": [], "count": 0}
	_talk(pid, PlazaBand.LEADER, ["Eu acho esse fole"])
	check(not PlazaBand.has_bellows(pid), "fole antes da hora")
	check_eq(_spot(pid, "fole_ninho").get("error", ""), "not_ready", "achou o fole sem seguir o rastro")
	_talk(pid, "ze_zabumba", ["estava onde", "Quase?", "Não prometo"])
	check_eq(quests.current_step(pid, QUEST).id, "fole_versoes", "faltava ouvir Chico")
	_talk(pid, "chico_triangulo", ["viu alguma coisa", "Boa pista"])
	for id: String in ["fole_rastro", "fole_ninho"]:
		check_eq(quests.current_step(pid, QUEST).id, id)
		check(_spot(pid, id).ok, id)
	var had: int = _mod("shops").coins(pid)
	_talk(pid, PlazaBand.LEADER, ["galinha chocou", "bom gosto", "Toque, Mestre"])
	check(quests.is_done(pid, QUEST) and PlazaBand.has_bellows(pid), "não terminou")
	check_eq(_mod("shops").coins(pid), had + 50, "moedas")
	check(str(_talk(pid, PlazaBand.LEADER).changes.text).contains("sete da manhã"), "Mestre não mudou de assunto")
	_finish()


func test_the_band_stands_on_the_plaza() -> void:
	for region: String in ["ardor", "sylvan", "aquaris"]:
		var map := VillageMap.generate(region, 99)
		var walk := map.reachable_from(map.spawn)
		for id in PlazaBand.MEMBERS:
			var cell: Vector2i = map.npcs[id]
			check(map.plaza.has(cell) and walk.has(cell + Vector2i.DOWN), "%s fora do alcance em %s" % [id, region])
			check(CharacterComposer.npc_frames(id).has_animation("gesto_down"), "%s sem instrumento" % id)
		check(PlazaBand.from_leader(VillageMap.center_of(map.spawn).distance_to(VillageMap.center_of(map.npcs[PlazaBand.LEADER]))) < 0.0,
			"a banda toca na chegada")


func test_the_song_grows_on_the_way() -> void:
	check_eq(PlazaBand.from_leader(16.0), 1.0)
	check(PlazaBand.from_leader(60.0) > PlazaBand.from_leader(100.0), "não cresce")
	check_eq(PlazaBand.from_leader(130.0), -1.0, "começou longe demais")
	check(PlazaBand.from_leader(130.0, true) > 0.0, "parou na beirada")
	var full: AudioStream = load(DataRegistry.get_def("music_tracks", PlazaBand.FULL).file)
	var half: AudioStream = load(DataRegistry.get_def("music_tracks", PlazaBand.HALF).file)
	check(absf(full.get_length() - half.get_length()) < 0.05, "as duas versões têm tamanhos diferentes")


func test_the_band_rests() -> void:
	var sky := _mod("sky")
	var before: Variant = sky._loose
	for pair: Array in [[6.5, false], [7.5, true], [21.9, true], [22.1, false]]:
		sky._loose = {"minutes": pair[0] * 60.0}
		if sky.weather() not in PlazaBand.RAIN:
			check_eq(PlazaBand.playing(), pair[1], "%s h" % pair[0])
	sky._loose = before
