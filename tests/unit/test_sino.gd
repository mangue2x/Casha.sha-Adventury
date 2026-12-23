extends TestCase
## Módulos 04 e 08: a missão O Sino sem Corda, etapa por etapa, gravando e
## carregando a ficha no meio, sozinho e em dupla.

const QUEST := "o_sino_sem_corda"
const CHURCH := "igreja_mariapolus"
const CRYPT := "cripta_igreja"
const FRIEND := "plr_00000000000000ab"


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(lineage := "taroba") -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("transport").trip = {}
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	_mod("scenery").clear()
	_mod("bell").plate = {"n": 0, "plate": -1, "by": "", "step": 0, "result": ""}
	_mod("world").enter_village(pid, "igarasselva", 7)
	_mod("world")._loading.clear()
	_to_door(pid)
	return pid


func _to_door(pid: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[CHURCH])


func _to_spot(pid: String, spot: String) -> void:
	_mod("scenery").inside.erase(pid)
	_mod("world").actor(pid).position = _mod("scenery").base_of(DataRegistry.get_def("spots", spot))


func _stand(pid: String, room: String, at: Vector2) -> void:
	_mod("scenery").inside[pid] = {"room": room, "at": at, "facing": "down", "lying": false, "game": ""}


## Fala com alguém e escolhe as respostas pelo texto.
func _talk(npc: String, answers: Array) -> String:
	var r := GameSession.submit_intent("quests.talk", {"npc": npc})
	check(r.ok, "%s: %s" % [npc, r.get("error", "")])
	var first := str(r.get("changes", {}).get("text", ""))
	for answer: String in answers:
		var at: int = r.changes.get("options", []).find(answer)
		check(at >= 0, "%s não oferece %s" % [npc, answer])
		if at < 0:
			return first
		r = GameSession.submit_intent("quests.choose", {"option": at})
	return first


func _luzia(pid: String, answers: Array) -> String:
	_stand(pid, "enfermaria_igreja", Vector2(182, 104))
	return _talk("irma_luzia", answers)


func _bento(pid: String, answers: Array) -> String:
	_stand(pid, "arquivo_igreja", Vector2(198, 100))
	return _talk("irmao_bento", answers)


func _davi(pid: String, answers: Array) -> String:
	_to_spot(pid, "davi_no_acampamento")
	return _talk("davi", answers)


func _touch(pid: String, plate: int) -> Dictionary:
	var piece: Dictionary = _mod("bell").plate_piece(plate)
	_stand(pid, CRYPT, Vector2(piece.at[0], piece.at[1]))
	return _mod("bell")._on_touch({"player_id": pid, "payload": {"plate": plate}})


func _restore(pid: String) -> Dictionary:
	_stand(pid, CHURCH, Vector2(152, 80))
	return _mod("bell")._on_restore({"player_id": pid, "payload": {}})


func _step(pid: String) -> String:
	return str(_mod("quests").current_step(pid, QUEST).get("id", ""))


## Grava e lê de volta, como o jogo faz a cada etapa.
func _reload(pid: String) -> void:
	_mod("character").load_sheet(JSON.parse_string(JSON.stringify(_mod("character").sheet(pid))))


func _accept(pid: String) -> void:
	_luzia(pid, ["Ele está bem?", "Eu busco o Davi.", "Deixe comigo."])


func _solve(pid: String) -> void:
	for n: int in _mod("bell").sequence():
		_touch(pid, n)


func test_whole_quest_saving_after_each_step() -> void:
	for lineage: String in ["taroba", "mariapolus"]:
		var pid := _enter(lineage)
		if lineage == "mariapolus":
			_luzia(pid, ["O que houve por aqui?", "Ele está bem?", "Eu busco o Davi.", "Deixe comigo."])
		else:
			_accept(pid)
		check_eq(_step(pid), "sino_folha")
		_reload(pid)
		_davi(pid, ["Me dê a folha e volte à igreja.", "Vá com cuidado."])
		check_eq(_step(pid), "sino_registro")
		_reload(pid)
		_bento(pid, ["Trouxe esta folha molhada.", "Que reflexo?", "Vou olhar a água."])
		check_eq(_step(pid), "sino_lagoa")
		_reload(pid)
		_to_spot(pid, "flor_da_lagoa")
		check(GameSession.submit_intent("bell.watch").ok, "lagoa")
		check_eq(_step(pid), "sino_cripta")
		_reload(pid)
		_solve(pid)
		check_eq(_step(pid), "sino_mago")
		check_eq(_restore(pid).error, "not_yet")
		_reload(pid)
		_mod("quests")._on_expedition_completed(pid, "masmorra_mago")
		check_eq(_step(pid), "sino_altar")
		_reload(pid)
		check(_restore(pid).ok, "altar")
		_reload(pid)
		check(_mod("quests").is_done(pid, QUEST), "terminou")
		check_eq(_mod("arcade").title_of(pid), "Guardião do Sino")
		check(_mod("character").sheet(pid).identity.stole, "estola")


## Tudo achado antes de aceitar, com o Mago já vencido: a missão vai direto para
## o altar, sem repetir nada.
func test_earlier_discoveries_and_mage_count() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).journal["expeditions"] = {"masmorra_mago": 2}
	_davi(pid, ["Me dê a folha e volte à igreja.", "Vá com cuidado."])
	_bento(pid, ["Trouxe esta folha molhada.", "Que reflexo?", "Vou olhar a água."])
	_to_spot(pid, "flor_da_lagoa")
	GameSession.submit_intent("bell.watch")
	_solve(pid)
	check_eq(_step(pid), "")
	_luzia(pid, ["Eu mandei ele de volta.", "Pode deixar."])
	check_eq(_step(pid), "sino_altar")
	check(_restore(pid).ok, "altar")


func test_sheet_found_first_skips_the_search() -> void:
	var pid := _enter()
	_davi(pid, ["Me dê a folha e volte à igreja.", "Vá com cuidado."])
	_luzia(pid, ["Eu mandei ele de volta.", "Pode deixar."])
	check_eq(_step(pid), "sino_registro")


func test_reward_only_once() -> void:
	var pid := _enter()
	_mod("bell")._write(pid)["found"] = ["folha", "registro", "pulsos", "placas"]
	_mod("character").sheet(pid).journal["expeditions"] = {"masmorra_mago": 1}
	_mod("quests")._quests_of(pid)[QUEST] = {"step": 0, "done": false}
	_mod("quests").settle(pid)
	# Bolsa cheia não atrapalha: título e estola não ocupam lugar.
	for item in DataRegistry.list_defs("ingredients"):
		_mod("alchemy").add_item(pid, item.id, 9999)
	var bag: Array = _mod("character").sheet(pid).inventory.items.duplicate(true)
	check(_restore(pid).ok, "primeiro pedido")
	var after: Dictionary = _mod("character").sheet(pid).duplicate(true)
	check_eq(_restore(pid).error, "not_yet")
	check_eq(_mod("character").sheet(pid), after)
	check_eq(after.inventory.items, bag)
	check_eq(after.journal.memories.filter(func(m: Dictionary) -> bool: return m.id == QUEST).size(), 1)
	# Quem já usa um título continua com ele e pode trocar depois.
	check(GameSession.submit_intent("arcade.title", {"id": ""}).ok, "tirar o título")
	check(GameSession.submit_intent("arcade.title", {"id": "guardiao_do_sino"}).ok, "usar de novo")


func test_stole_is_only_for_who_finished() -> void:
	var pid := _enter()
	check_eq(GameSession.submit_intent("bell.stole", {"on": true}).error, "locked")
	_mod("quests")._quests_of(pid)[QUEST] = {"step": 6, "done": true}
	check(GameSession.submit_intent("bell.stole", {"on": true}).ok, "vestir")
	var identity: Dictionary = _mod("character").sheet(pid).identity
	var with := CharacterComposer.base_sheet(identity).get_image()
	check(GameSession.submit_intent("bell.stole", {"on": false}).ok, "guardar")
	var without := CharacterComposer.base_sheet(identity).get_image()
	var changed := 0
	var outside := 0
	for y in 64:
		for x in 96:
			outside += 1 if with.get_pixel(x, y).a != without.get_pixel(x, y).a else 0
			changed += 1 if with.get_pixel(x, y) != without.get_pixel(x, y) else 0
	check_eq(outside, 0)
	check(changed > 60, "a estola quase não aparece: %d" % changed)


func test_wrong_order_restarts_only_the_try() -> void:
	var pid := _enter()
	_mod("bell").discover(pid, "pulsos")
	var order: Array = _mod("bell").sequence()
	for i in 3:
		check_eq(_touch(pid, order[0]).changes.result, "certo")
		var r := _touch(pid, 1 - order[1])
		check_eq(r.changes.result, "erro")
		check_eq(r.changes.hint, i == 2)
	check(_mod("bell").is_open(pid, CHURCH) and GameSession.submit_intent("scenery.room", {"room": CHURCH, "x": 212, "y": 80}).ok, "a saída travou")
	_mod("character").sheet(pid).journal.decisions.append({"id": "irmao_bento/ola", "option": 0})
	check(_bento(pid, []).contains("São 3 sinais e o primeiro é um círculo"), "dica de Bento")
	# A flor recomeça sem contar como erro.
	_touch(pid, order[0])
	check_eq(_touch(pid, 2).changes.result, "recomeco")
	check_eq(int(_mod("bell").book(pid).tries), 3)
	_solve(pid)
	check(_mod("bell").found(pid, "placas") and not _mod("bell").book(pid).has("tries"), "resolveu")


func _friend(found: Array) -> void:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", FRIEND))
	_mod("character").sheet(FRIEND)["bell"] = {"found": found}


func test_one_person_at_a_time_on_the_plates() -> void:
	var pid := _enter()
	_mod("bell").discover(pid, "pulsos")
	_friend(["pulsos"])
	var order: Array = _mod("bell").sequence()
	_touch(pid, order[0])
	check_eq(_mod("bell").holder(), pid)
	check_eq(_touch(FRIEND, order[1]).error, "busy")
	# Quem segurava a vez saiu ou caiu: a tentativa volta para o começo.
	_mod("scenery").inside.erase(pid)
	check_eq(_mod("bell").holder(), "")
	check_eq(_touch(FRIEND, order[1]).changes.result, "erro")
	_solve(FRIEND)
	check(_mod("bell").found(FRIEND, "placas") and not _mod("bell").found(pid, "placas"), "só quem estava lá")


func test_solving_together_credits_who_saw_the_water() -> void:
	var pid := _enter()
	_mod("bell").discover(pid, "pulsos")
	_friend([])
	_stand(FRIEND, CRYPT, Vector2(100, 110))
	_solve(pid)
	check(_mod("bell").found(pid, "placas"), "quem viu a lagoa")
	check(not _mod("bell").found(FRIEND, "placas"), "quem ainda não viu a lagoa")
	_mod("character").sheet(FRIEND).bell.found.append("pulsos")
	_stand(FRIEND, CRYPT, Vector2(100, 110))
	_solve(pid)
	check(_mod("bell").found(FRIEND, "placas"), "resolver de novo ajuda o amigo")


func test_bell_tolls_once_even_for_old_saves() -> void:
	var pid := _enter()
	check(not _mod("character").sheet(pid).has("bell"), "ficha antiga não tem o campo")
	check(GameSession.submit_intent("bell.toll").changes.fresh, "primeira visita")
	check(not GameSession.submit_intent("bell.toll").changes.fresh, "segunda visita")
	_mod("world").enter_village(pid, "vila_inicial", 7)
	_mod("world")._loading.clear()
	check_eq(GameSession.submit_intent("bell.toll").error, "too_far")


## Davi nunca está em dois lugares para o mesmo jogador.
func test_davi_is_in_one_place() -> void:
	var pid := _enter()
	var spot: Dictionary = DataRegistry.get_def("spots", "davi_no_acampamento")
	for found: Array in [[], ["folha"], ["folha", "registro", "pulsos", "placas"], ["folha", "registro", "pulsos", "placas", "altar"]]:
		_mod("bell")._write(pid)["found"] = found
		var places := 1 if _mod("bell").shows(pid, spot) else 0
		for room in DataRegistry.list_defs("rooms"):
			for item: Dictionary in room.items:
				if item.get("npc", "") == "davi" and _mod("bell").shows(pid, item):
					places += 1
		check_eq(places, 1, str(found))
	var map: VillageMap = _mod("world").map
	check(map.reachable_from(map.spawn).has(Vector2i(_mod("scenery").base_of(spot) / VillageMap.TILE)), "Davi fora de alcance")


func test_map_points_the_way() -> void:
	var pid := _enter()
	var cells := func() -> Array:
		var entry: Dictionary = _mod("quests").tracked(pid).filter(func(e: Dictionary) -> bool: return e.quest == QUEST)[0]
		return MapMarkers._quest_cells(entry, DataRegistry.get_def("quests", QUEST), pid)
	var map: VillageMap = _mod("world").map
	check_eq(cells.call(), [map.places[CHURCH]])
	_accept(pid)
	check_eq(cells.call(), [Vector2i(_mod("scenery").base_of(DataRegistry.get_def("spots", "davi_no_acampamento")) / VillageMap.TILE)])
	for found: String in ["folha", "registro", "pulsos", "placas"]:
		_mod("bell").discover(pid, found)
		check(not cells.call().is_empty(), "sem marca depois de " + found)
