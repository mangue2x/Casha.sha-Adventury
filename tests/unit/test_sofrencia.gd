extends TestCase
## As histórias do Bora Bora: missões com pistas, testemunhas e finais, e os
## rumores que o jogador confere.

const HALL := "salao_bora"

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


func _go_to(region: String, area: String) -> void:
	_mod("world").map = _mod("world")._generate(region, area, 99)


## Conversa com alguém, no salão ou na rua, e escolhe as respostas pelo texto.
func _talk(pid: String, npc: String, answers: Array = []) -> Dictionary:
	_mod("quests")._talks.erase(pid)
	var map: VillageMap = _mod("world").map
	if DataRegistry.has_def("patrons", npc):
		_mod("world").actor(pid).position = VillageMap.center_of(map.places[BarSite.PLACE])
		_send(pid, "scenery.room", {"room": BarSite.PLACE, "x": 36, "y": 124, "facing": "up"})
		_send(pid, "scenery.room", {"room": HALL, "x": 36, "y": 124, "facing": "up"})
		_mod("patrons").tick(0.1)
		var at: Vector2 = _mod("patrons").place_of(npc)
		check(_send(pid, "scenery.room", {"room": HALL, "x": at.x, "y": at.y + 8.0, "facing": "up"}).ok, "não entrou no salão")
	elif npc == "outro_jailson":
		_mod("world").actor(pid).position = VillageMap.center_of(map.places.gruta_espelho)
		check(_send(pid, "scenery.room", {"room": "gruta_espelho", "x": 180, "y": 112, "facing": "up"}).ok, "não entrou na gruta")
	else:
		_send(pid, "scenery.room", {"room": ""})
		_mod("world").actor(pid).position = VillageMap.center_of(map.npcs[npc]) + Vector2(0, 16)
	var view := _send(pid, "quests.talk", {"npc": npc})
	check(view.ok, "%s não conversou: %s" % [npc, view.get("error", "")])
	for answer: String in answers:
		var options: Array = view.changes.get("options", []).map(func(o: Variant) -> String: return o if o is String else o.text)
		var pick := -1
		for i in options.size():
			if str(options[i]).contains(answer):
				pick = i
		check(pick >= 0, "%s sem a resposta \"%s\": %s" % [npc, answer, options])
		if pick < 0:
			return view
		view = _send(pid, "quests.choose", {"option": pick})
		check(view.ok, "%s recusou \"%s\"" % [npc, answer])
	return view


## A primeira conversa: qualquer resposta já deixa a pessoa conhecida.
func _meet(pid: String, npc: String) -> void:
	_talk(pid, npc)
	check(_send(pid, "quests.choose", {"option": 0}).ok, npc)


func _spot(pid: String, id: String) -> Dictionary:
	_send(pid, "scenery.room", {"room": ""})
	_mod("world").actor(pid).position = _mod("scenery").base_of(_mod("scenery").def(id)) + Vector2(0, 4)
	return _send(pid, "scenery.use", {"spot": id})


func _coins(pid: String) -> int:
	return _mod("shops").coins(pid)


func test_modules_agree_with_the_data() -> void:
	for id: String in ["quests", "rumors", "scenery"]:
		check_eq(Array(_mod(id).self_test()), [], id)


## 01: a fotografia é do cachorro, e as pistas só existem para quem procura.
func test_the_photograph() -> void:
	var pid := _hero()
	var quests := _mod("quests")
	check_eq(_spot(pid, "rastro_poco").get("error", ""), "not_ready", "pista antes da missão")
	_meet(pid, "seu_ednaldo")
	_talk(pid, "seu_ednaldo", ["Eu acho essa foto"])
	check_eq(_spot(pid, "fotografia").get("error", ""), "not_ready", "achou a foto sem seguir o rastro")
	for id: String in ["rastro_lago", "rastro_praca", "rastro_poco"]:
		check(_spot(pid, id).ok, id)
	check_eq(quests.current_step(pid, "muie_me_deixou").id, "foto_achar")
	check(_spot(pid, "fotografia").ok, "fotografia")
	check_eq(_spot(pid, "fotografia").get("error", ""), "not_ready", "pegou a foto duas vezes")
	var had := _coins(pid)
	var view := _talk(pid, "seu_ednaldo", ["isso é um cachorro"])
	check(str(view.changes.text).contains("Xodó"), "sem a revelação")
	_talk(pid, "seu_ednaldo", ["isso é um cachorro", "saudade era dele", "sente sua falta"])
	check(quests.is_done(pid, "muie_me_deixou"), "não terminou")
	check_eq(_coins(pid), had + 60, "moedas")
	check(Trophies.has(pid, "conselheiro") and not Trophies.has(pid, "fiscal_gaia"), "título errado")
	check(quests.friendship(pid, "seu_ednaldo") >= 3, "sem amizade")
	view = _talk(pid, "seu_ednaldo")
	check(str(view.changes.text).contains("Escrevi pra ela"), "não lembrou da missão")
	_finish()


## 04: dá para ouvir os dois lados, e o gato só aparece para quem investigou.
func test_both_sides_and_the_cat() -> void:
	for cat: bool in [false, true]:
		var pid := _hero()
		_meet(pid, "dona_creuza")
		_talk(pid, "dona_creuza", ["ouvir os dois"])
		_talk(pid, "pescador", ["Entendi"])
		check_eq(_mod("quests").current_step(pid, "quem_ama_cuida").id, "briga_lados", "decidiu com um lado só")
		_talk(pid, "dona_zefinha", ["lado dele"])
		check_eq(_mod("quests").current_step(pid, "quem_ama_cuida").id, "briga_decisao")
		if cat:
			check(_spot(pid, "pegadas_gato").ok, "pegadas")
		var view := _talk(pid, "dona_creuza")
		var texts := str(view.changes.options)
		check_eq(texts.contains("Foi o gato"), cat, "a resposta do gato")
		_talk(pid, "dona_creuza", ["Foi o gato", "resolvido"] if cat else ["Pescador. Espinha", "Fiz o que pude"])
		check_eq(_mod("quests").ending(pid, "quem_ama_cuida"), "gato" if cat else "culpa")
		check_eq(str(_mod("character").sheet(pid).journal.memories[-1].text).contains("gato"), cat, "lembrança")
		check_eq(str(_talk(pid, "dona_creuza").changes.text).contains("três peixes"), cat, "continuação")
		_finish()


## 02: a gruta fica na trilha da mata, e o outro Jailson só espera quem o procura.
func test_the_other_jailson() -> void:
	for truth: bool in [true, false]:
		var pid := _hero(true)
		_meet(pid, "jailson")
		_go_to("igarasselva", "arredores")
		_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.gruta_espelho)
		check(not _mod("scenery").pieces("gruta_espelho", pid).any(func(i: Dictionary) -> bool: return i.kind == "conversa"), "clone antes da missão")
		_go_to("ardor", "vila")
		_talk(pid, "jailson", ["Pode deixar"])
		_go_to("igarasselva", "arredores")
		_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.gruta_espelho)
		check(_send(pid, "quests.visit", {"place": "gruta_espelho"}).ok, "não visitou a gruta")
		_talk(pid, "outro_jailson", ["encontrando com Renata", "o que tu disse", "não teve gaia"])
		check_eq(_mod("quests").current_step(pid, "gaia_interdimensional").id, "gaia_volta")
		_go_to("ardor", "vila")
		_talk(pid, "jailson", ["pediu desculpa", "guardou a chave"] if truth else ["Durma em paz", "tentar"])
		check(_mod("quests").is_done(pid, "gaia_interdimensional"), "não terminou")
		check_eq(_mod("alchemy").count(pid, "fragmento_dimensional"), 1, "fragmento")
		check(Trophies.has(pid, "fiscal_gaia"), "sem o título")
		check_eq(str(_talk(pid, "jailson").changes.text).contains("mentiu"), not truth, "final trocado")
		_finish()


## 03: três finais, conforme o que se diz a Jurema.
func test_the_letter_has_three_endings() -> void:
	var said := {"verdade": "se curando", "bravata": "derrotou o Mago", "silencio": "ele quem tem"}
	var heard := {}
	for id: String in said:
		var pid := _hero(true)
		_meet(pid, "valdir")
		_talk(pid, "valdir", ["Entrego em mãos"])
		_go_to("igarasselva", "vila")
		_talk(pid, "jurema", ["Pode ler", said[id]])
		check_eq(_mod("quests").ending(pid, "ultimo_romantico"), id)
		_go_to("ardor", "vila")
		var view := _talk(pid, "valdir")
		heard[view.changes.text] = true
		var answer: Variant = view.changes.options[0]
		_talk(pid, "valdir", [answer if answer is String else answer.text])
		check(_mod("quests").is_done(pid, "ultimo_romantico"), id)
		heard[_talk(pid, "valdir").changes.text] = true
		_finish()
	check_eq(heard.size(), 6, "finais iguais")


## Cada um tem o seu progresso, e as missões de viagem esperam a passagem.
func test_progress_is_individual() -> void:
	var ana := _hero()
	var bia := _hero()
	_meet(ana, "seu_ednaldo")
	_talk(ana, "seu_ednaldo", ["Eu acho essa foto"])
	check(_spot(ana, "rastro_poco").ok, "ana")
	check_eq(_spot(bia, "rastro_poco").get("error", ""), "not_ready", "bia viu a pista da amiga")
	check(not _mod("quests").has_started(bia, "muie_me_deixou"), "progresso misturado")
	_meet(bia, "valdir")
	check(not str(_talk(bia, "valdir").changes.text).contains("Jurema"), "carta antes da passagem")
	_finish()


## Ouvir, conferir uma vez e receber uma vez.
func test_a_rumor_is_heard_and_checked() -> void:
	var pid := _hero()
	var rumors := _mod("rumors")
	_mod("quests")._quests_of(pid)["muie_me_deixou"] = {"step": 0, "done": true, "seen": [], "count": 0}
	check_eq(_spot(pid, "botija").get("error", ""), "not_ready", "cavou sem ouvir o rumor")
	_meet(pid, "seu_ednaldo")
	var view := _talk(pid, "seu_ednaldo", ["povo anda dizendo"])
	check(str(view.changes.text).contains("botija"), "não contou")
	check_eq(rumors.heard(pid).map(func(r: Dictionary) -> String: return r.state), [""])
	var had := _coins(pid)
	check(_spot(pid, "botija").ok, "não cavou")
	check_eq(rumors.heard(pid)[0].state, "mentira")
	check_eq(_coins(pid), had + rumors.COINS)
	rumors.check(pid, "ponto", "botija")
	check_eq(_coins(pid), had + rumors.COINS, "pagou duas vezes")
	view = _talk(pid, "seu_ednaldo", ["povo anda dizendo"])
	check(str(view.changes.text).contains("lago"), "repetiu o rumor")
	view = _talk(pid, "seu_ednaldo", ["povo anda dizendo"])
	check(str(view.changes.text).contains("só tenho notícia minha"), "não acabou")
	EventBus.fish_caught.emit(pid, "peixe_luminoso")
	check_eq(rumors.heard(pid)[1].state, "verdade")
	_finish()


## Quem já viu descobre na hora.
func test_a_rumor_already_known() -> void:
	var pid := _hero()
	check(_spot(pid, "ficha_perdida").ok, "ficha")
	check(_mod("rumors").tell(pid, "dona_creuza") != "", "não contou")
	check_eq(_mod("rumors").heard(pid)[0].state, "verdade")
	_finish()


## As telas abrem com o diário vazio e cheio, e a caixa de conversa também.
func test_the_panels_open() -> void:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_00000000000000b1", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 99)
	var root := (Engine.get_main_loop() as SceneTree).root.get_child(-1)
	for full: bool in [false, true]:
		if full:
			for r in DataRegistry.list_defs("rumors"):
				_mod("rumors").tell(pid, r.npc)
			_mod("rumors").check(pid, "ponto", "botija")
			_mod("quests")._quests_of(pid)["muie_me_deixou"] = {"step": 0, "done": true, "seen": [], "count": 0}
		var panel := QuestsPanel.new()
		root.add_child(panel)
		panel._show("Rumores")
		check(panel.is_inside_tree(), "não abriu")
		panel.free()
	_meet(pid, "seu_ednaldo")
	var view := _talk(pid, "seu_ednaldo")
	var talk := TalkPanel.create(view.changes)
	root.add_child(talk)
	check_eq(talk._buttons.size(), 3, "respostas na caixa")
	talk.free()
	_finish()


## O mapa aponta a porta do bar, as pistas que faltam e a fenda na trilha.
func test_the_map_points_at_the_clues() -> void:
	var pid := _hero(true)
	_meet(pid, "seu_ednaldo")
	_talk(pid, "seu_ednaldo", ["Eu acho essa foto"])
	var map: VillageMap = _mod("world").map
	check_eq(MapMarkers._person_cells(map, "valdir"), [map.places[BarSite.PLACE]])
	var entry: Dictionary = _mod("quests").tracked(pid).filter(func(e: Dictionary) -> bool: return e.quest == "muie_me_deixou")[0]
	check_eq(MapMarkers._quest_cells(entry, DataRegistry.get_def("quests", "muie_me_deixou"), pid).size(), 3, "três rastros")
	_spot(pid, "rastro_poco")
	entry = _mod("quests").tracked(pid).filter(func(e: Dictionary) -> bool: return e.quest == "muie_me_deixou")[0]
	check_eq(MapMarkers._quest_cells(entry, DataRegistry.get_def("quests", "muie_me_deixou"), pid).size(), 2, "sobraram dois")
	check_eq(MapMarkers.quest_stop({"quest": "gaia_interdimensional", "step": DataRegistry.get_def("quests", "gaia_interdimensional").steps[0]}), "igarasselva")
	_finish()


## A fonte do jogo tem desenho para toda letra das falas, pistas e rumores.
func test_the_font_can_write_everything() -> void:
	var words := ""
	for npc in DataRegistry.list_defs("npcs"):
		for node: Dictionary in npc.nodes.values():
			words += node.text + "".join(node.options.map(func(o: Dictionary) -> String: return o.text))
	for spot in DataRegistry.list_defs("spots"):
		words += spot.get("text", "")
	for r in DataRegistry.list_defs("rumors"):
		words += r.name + r.topic + r.text + r.hint + r.result
	for room in DataRegistry.list_defs("rooms"):
		for item: Dictionary in room.items:
			words += "".join(item.get("lines", []))
	var missing := {}
	for c in words:
		if c not in "{}_" and not PagePanel.FONT.has_char(c.unicode_at(0)):
			missing[c] = true
	check_eq(missing.keys(), [])


## 05: as folhas ficam em duas vilas, a sanfona precisa estar inteira, e a música
## só entra na máquina de quem terminou.
func test_the_song_she_liked() -> void:
	var pid := _hero(true)
	var quests := _mod("quests")
	_meet(pid, "betinho")
	_talk(pid, "betinho", ["junto essas folhas"])
	check_eq(_spot(pid, "folha_feira").get("error", ""), "too_far", "achou a folha de outra vila")
	check(_spot(pid, "folha_companheiros").ok and _spot(pid, "folha_rua").ok, "folhas da vila")
	check_eq(quests.current_step(pid, "musica_dela").id, "partitura_mata")
	_go_to("igarasselva", "vila")
	check(_spot(pid, "folha_feira").ok, "folha da feira")
	_go_to("igarasselva", "arredores")
	check(_spot(pid, "folha_trilha").ok, "folha da trilha")
	check_eq(quests.current_step(pid, "musica_dela").id, "partitura_sanfona")
	_go_to("ardor", "vila")
	if DataRegistry.has_def("quests", "fole_perdido"):
		check(not str(_talk(pid, "mestre_sanfona").changes.text).contains("Betinho"), "tocou sem o fole")
	quests._quests_of(pid)["fole_perdido"] = {"step": 0, "done": true}
	_talk(pid, "mestre_sanfona", ["quatro folhas", "letra de Nair", "Escutar"])
	check_eq(quests.current_step(pid, "musica_dela").id, "partitura_volta")
	var had := _coins(pid)
	_talk(pid, "betinho", ["bilhete", "gostava da música"])
	check(quests.is_done(pid, "musica_dela"), "não terminou")
	check_eq(_coins(pid), had + 120, "moedas")
	check(str(_talk(pid, "betinho").changes.text).contains("acenou"), "Betinho não lembrou")
	_finish()


## O progresso é de cada um: o amigo que não fez a missão não ganha a música.
func test_the_song_is_personal() -> void:
	var me := _hero(true)
	var friend := _hero(true)
	var before := GameSession.local_player_id
	_mod("quests")._quests_of(me)["musica_dela"] = {"step": 3, "done": true}
	GameSession.local_player_id = friend
	check("musica_dela" not in BarMusic.songs(), "tocou para quem não fez a missão")
	GameSession.local_player_id = me
	check("musica_dela" in BarMusic.songs(), "não liberou a música")
	GameSession.local_player_id = before
	_finish()
