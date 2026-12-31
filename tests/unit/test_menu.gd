extends TestCase
## Módulo 09: menu de pausa, saídas e configurações. As saídas inteiras, com
## telas de carregamento e dois jogos, ficam em res://tests/saidas.tscn.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _world() -> GameModule:
	return _mod("world")


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_child(-1)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(pid: String, name: String) -> void:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": name, "lineage": "crianca"})


func _scene() -> Node:
	var pid := GameSession.local_player_id
	GameSession.set_mode(GameSession.Mode.SOLO)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	check(GameSession.submit_intent("combat.set_class", {"id": ""}).ok, "sem isso, a vila abre a escolha de classe")
	_mod("save").campaign = {"seed": 12, "participants": []}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	_root().add_child(scene)
	_mod("save").campaign = {}
	scene._process(0.016)
	return scene


func _end(scene: Node) -> void:
	scene.free()
	_mod("character").unload_all()


func _facts(place: String, role := "solo", friend := "") -> Dictionary:
	var trip := {"name": "Ruínas da Fumaça", "floor": 2, "floors": 3, "time": 125.0, "rooms": 4, "done": false} if place == "masmorra" else {}
	return {"place": place, "role": role, "friend": friend, "trip": trip}


func test_exits_of_each_place() -> void:
	for place: String in ["vila", "arredores", "woodlist_old_town"]:
		check_eq(",".join(ExitRules.exits(_facts(place), false)), "mundo,titulo", place)
	check_eq(",".join(ExitRules.exits(_facts("masmorra"), false)), "masmorra,mundo,titulo")
	check_eq(",".join(ExitRules.exits(_facts("salao"), false)), "titulo")
	check_eq(",".join(ExitRules.exits(_facts("vila"), true)), "mundo,titulo,jogo")
	check("mapa" not in ExitRules.pages(_facts("salao")), "mapa no salão")
	check("mapa" in ExitRules.pages(_facts("vila")), "sem mapa na vila")
	check("perks" not in ExitRules.pages(_facts("vila")), "perks fora da masmorra")
	check_eq("habilidades" in ExitRules.pages(_facts("vila")), ResourceLoader.exists(ExitRules.SKILLS))
	check_eq("perks" in ExitRules.pages(_facts("masmorra")), ResourceLoader.exists(ExitRules.PERKS))
	for id: String in ExitRules.LABELS:
		check(ExitRules.icon(id) != null, "%s sem ícone" % id)


func test_questions_tell_the_consequences() -> void:
	var q := ExitRules.question("masmorra", _facts("masmorra"))
	for part: String in ["Ruínas da Fumaça", "andar 2 de 3", "2:05", "Salas concluídas: 4", "elixires"]:
		check(part in q.text, "faltou %s em: %s" % [part, q.text])
	check_eq(q.title, "Abandonar a masmorra?")
	check("Tonha" in ExitRules.question("masmorra", _facts("masmorra", "anfitriao", "Tonha")).text, "não diz que o grupo sai junto")
	q = ExitRules.question("titulo", _facts("vila", "anfitriao", "Tonha"))
	check_eq(q.title, "Encerrar sessão cooperativa?")
	check("Tonha será desconectado" in q.text, q.text)
	q = ExitRules.question("titulo", _facts("vila", "convidado", "Zefa"))
	check("A partida de Zefa continua" in q.text, q.text)
	var crowd := _facts("vila", "anfitriao", ExitRules.listing(["Bia", "Caco", "Dora"])).merged({"many": true})
	check("Bia, Caco e Dora serão desconectados" in ExitRules.question("titulo", crowd).text, "aviso com três amigos")
	check("Bia, Caco e Dora voltam ao salão" in ExitRules.question("mundo", crowd).text, "volta com três amigos")
	var visit := _facts("masmorra", "convidado", "Zefa").merged({"group": "Zefa e Bia", "many": true})
	check("Zefa e Bia também voltam" in ExitRules.question("masmorra", visit).text, "o convidado não vê o grupo todo")
	check("Zefa continua nela" in ExitRules.question("mundo", visit).text, "a expedição é do anfitrião")
	check("elixires se perdem" in ExitRules.question("mundo", _facts("masmorra")).text, "sem aviso da masmorra")
	check("elixires" not in ExitRules.question("mundo", _facts("vila")).text, "aviso de masmorra na vila")


func test_every_question_fits_the_screen() -> void:
	for place: String in ExitRules.EXITS:
		for role: Array in [["solo", ""], ["anfitriao", "Nome Bem Comprido"], ["convidado", "Nome Bem Comprido"],
				["anfitriao", ExitRules.listing(["Nome Bem Comprido", "Nome Bem Comprido", "Nome Bem Comprido", "Nome Bem Comprido"])]]:
			for kind: String in ExitRules.exits(_facts(place, role[0], role[1]), true):
				var box := ConfirmBox.create(ExitRules.question(kind, _facts(place, role[0], role[1])))
				_root().add_child(box)
				var extent := (box.get_node("Janela") as Control).get_combined_minimum_size()
				check(extent.x <= 640 and extent.y <= 350, "%s em %s: %s" % [kind, place, extent])
				box.free()


func test_box_answers_once_and_starts_on_cancel() -> void:
	var heard := []
	var box := ConfirmBox.create({"title": "Sair?", "text": "Fim."}).on(heard.append.bind("sim"), heard.append.bind("não"))
	_root().add_child(box)
	check((box.find_child("Cancelar", true, false) as Button).has_focus(), "o foco não está em Cancelar")
	box.confirm()
	box.confirm()
	box.cancel()
	check_eq(heard, ["sim"])


func test_menu_pauses_solo_and_blocks_commands() -> void:
	var scene := _scene()
	var pid := GameSession.local_player_id
	scene.open_menu()
	var menu: GameMenu = scene.menu
	check(menu != null and not scene._touch.visible and not scene.minimap.visible, "menu não abriu")
	scene.open_menu()
	check(scene.menu == menu, "abriu dois menus")
	var before: Vector2 = _world().actor(pid).position
	Input.action_press("move_down")
	Input.action_press("dodge")
	for i in 10:
		scene._process(0.05)
	Input.action_release("move_down")
	Input.action_release("dodge")
	check_eq(_world().actor(pid).position, before, "andou")
	check(not _world().is_dodging(pid), "esquivou")
	scene.open_inventory()
	check(scene.inventory == null, "abriu a bolsa por baixo do menu")
	menu.back()
	check(scene.menu == null and scene._touch.visible and scene.minimap.visible, "não voltou ao jogo")
	_end(scene)


## Avisos seguidos não se apagam: até três na caixa, e o ganho repetido soma.
func test_notes_pile_up() -> void:
	var scene := _scene()
	scene._toast_left = 0.0
	for text: String in ["um", "+1 Mel", "+1 Mel", "três"]:
		scene.toast(text)
	check_eq(scene._toast.text, "um\n+1 Mel x2\ntrês")
	scene.toast("quatro", 5.0)
	check_eq(scene._toast.text, "+1 Mel x2\ntrês\nquatro")
	scene._age_notes(3.0)
	check_eq(scene._toast.text, "quatro")
	scene._age_notes(3.0)
	check(scene._toast_left <= 0.0, "aviso não some")
	_end(scene)


## Os avisos ficam no pé da tela, sem encostar nos botões, no analógico, na ação nem
## na fala do chefe. Vale para destro e canhoto, no teclado e no toque.
func test_notes_stay_out_of_the_way() -> void:
	var scene := _scene()
	var was_touch := Shortcuts.touch
	var was_left: bool = Settings.value("left_handed")
	var view: Vector2 = scene.get_viewport_rect().size
	for touch: bool in [false, true]:
		for left: bool in [false, true]:
			var mode := "toque %s, canhoto %s" % [touch, left]
			Shortcuts.touch = touch
			Settings._values["left_handed"] = left
			scene._layout_touch()
			scene._notes.clear()
			scene._toast_left = 0.0
			scene.toast("Segure a Carga e solte quando o anel ficar preto.")
			scene._toast.show()
			scene._hint.text = "Abrir baú"
			scene._place_notices()
			var note: Rect2 = scene._toast.get_rect()
			check(note.position.y > view.y * 0.6 and note.end.y <= view.y, "%s: aviso fora do pé da tela: %s" % [mode, note])
			check(not note.intersects(scene._hint.get_rect()), mode + ": aviso em cima da ação")
			for pad: Array in scene._pads:
				var b: TouchScreenButton = pad[0]
				var face := Rect2(b.position, b.texture_normal.get_size() * b.scale)
				for box: Rect2 in [note, scene._hint.get_rect()]:
					check(not box.intersects(face), "%s: %s em cima de um botão %s" % [mode, box, face])
			if touch:
				var stick := Rect2(scene._stick.home(), Vector2.ZERO).grow(TouchStick.radius())
				check(not note.intersects(stick), "%s: aviso no analógico" % mode)
	Shortcuts.touch = was_touch
	Settings._values["left_handed"] = was_left
	scene._layout_touch()
	scene._boss_speech.size = Vector2(300, 40)
	scene._boss_speech.position = scene._boss_speech.base - Vector2(0, 40)
	scene._boss_speech.show()
	scene._place_notices()
	check(not scene._toast.get_rect().intersects(scene._boss_speech.get_rect()), "aviso em cima da fala do chefe")
	_end(scene)


## O cartão da arma no chão: seta contra a da mão e qual fica no lugar.
func test_weapon_card_is_short() -> void:
	var scene := _scene()
	var pid := GameSession.local_player_id
	for id: String in ["manoplas_de_bronze", "espada"]:
		_mod("forge").add_weapon(pid, id, "achada")
	var hand: Dictionary = _mod("combat").weapon(pid).duplicate(true)
	for step: Array in [[2.0, 1], [0.5, -1], [1.0, 0]]:
		var w := hand.duplicate(true)
		w.damage = float(hand.damage) * step[0]
		w.cost = float(hand.cost) + step[1]  # bate mais e gasta mais
		scene._offered = w
		scene._hint.text = "Pegar"
		scene._place_notices()
		var card: WeaponCard = scene._weapon_card
		check(card.visible and not scene._hint.visible, "o cartão não tomou o lugar da ação")
		check_eq(card.numbers[0][1], step[1], "seta com dano x%s" % step[0])
		check_eq(card.numbers[1], ["Gasta " + ForgePanel.drain_text(w.cost), -step[1]], "gastar menos é melhor")
		check(card.out_name != "", "não diz qual fica no chão")
		check(card.size.y <= 40.0 and card.get_rect().end.x <= scene._note_to, "cartão grande: %s" % card.size)
	scene._hint.text = ""
	scene._place_notices()
	check(not scene._weapon_card.visible, "o cartão não some")
	_end(scene)


## Voltar fecha a conversa pela saída dela, sem abrir o menu por cima.
func test_back_leaves_the_conversation() -> void:
	var scene := _scene()
	var left := [0]
	scene._open_panel("Placa", "Texto", [["Outra", func() -> void: left[0] += 10], ["Sair", func() -> void:
		left[0] += 1
		scene._close_dialogue()]])
	scene._go_back(true)
	check(left[0] == 1 and scene.dialogue == null and scene.menu == null, "Voltar na conversa: %s" % [left])
	_mod("world").actor(GameSession.local_player_id).position = VillageMap.center_of(VillageMap.NPC_CELLS.dona_zefinha + Vector2i.DOWN)
	scene.interact()
	check(scene.dialogue != null, "conversa não abriu")
	scene._go_back(true)
	check(scene.dialogue == null and scene.menu == null, "Voltar não fechou a conversa da rua")
	_end(scene)


## A cena avisa de cada arma nova e, na primeira, que ela já está em uso.
func test_the_scene_announces_new_weapons() -> void:
	var scene := _scene()
	var pid := GameSession.local_player_id
	scene._watch_weapons()
	var quiet: String = scene._toast.text
	check("Arma nova" not in quiet, "avisou do que já tinha")
	scene.toast("+3 Folha Lunar")
	_mod("forge").add_weapon(pid, "espada", "achada")
	scene._watch_weapons()
	check("Folha Lunar" in scene._toast.text, "apagou os ingredientes do baú")
	scene._toast_left = 0.0
	scene._watch_weapons()
	check("Espada da Vila" in scene._toast.text and "Já está na sua mão" in scene._toast.text, scene._toast.text)
	_mod("forge").add_weapon(pid, "adaga", "achada")
	scene._toast_left = 0.0
	scene._watch_weapons()
	check("botão Arma" in scene._toast.text, scene._toast.text)
	_end(scene)


func test_menu_pages_return_to_the_menu() -> void:
	var scene := _scene()
	scene.open_menu()
	var menu: GameMenu = scene.menu
	for id: String in ExitRules.pages(_facts("vila")):
		if id in ["continuar", "salvar", "preso"]:  # agem na hora, sem abrir tela
			continue
		menu.open(id)
		var page := menu.page
		check(page != null, "%s não abriu" % id)
		menu.open("ficha")
		check(menu.page == page, "duas telas ao mesmo tempo")
		menu.back()
		check(menu.page == null and scene.menu == menu, "%s não voltou ao menu" % id)
	menu.ask("masmorra")
	check(menu.page == null, "sair da masmorra fora dela")
	menu.open("continuar")
	check(scene.menu == null, "continuar não fechou")
	_end(scene)


func test_buttons_never_overlap() -> void:
	for left: bool in [false, true]:
		Settings.put("left_handed", left)
		_check_buttons(left)
	Settings.put("left_handed", false)


func _check_buttons(left: bool) -> void:
	var scene := _scene()
	var keys := ["button_size", "button_side", "button_height", "minimap", "drinks"]
	var before := keys.map(func(key: String) -> Variant: return Settings.value(key))
	scene._pads[-1][1] = Vector2(309, 128)  # a vaga da carga quando todos os outros aparecem
	var view: Rect2 = scene.get_viewport_rect()
	for size: float in [0.8, 1.0, 1.2]:
		for shift: int in [0, 60]:
			for mini: bool in [true, false]:
				for i in 4:
					Settings.put(keys[i], [size, shift, shift, mini][i])
				Settings.put("drinks", [31, 5][shift / 60])
				check_eq(scene.minimap.visible, mini)
				var used: Array[Rect2] = []
				if mini:
					used.append(Rect2(scene.minimap.position, scene.minimap.size))
				for b: TouchScreenButton in scene._touch.get_children():
					if b in scene._potion_buttons and not b.visible:
						continue  # fora da ilhinha
					var area := Rect2(b.position, b.texture_normal.get_size() * b.scale)
					for other in used:
						check(not area.intersects(other), "%s %s cobre %s (%s %s %s)" % [b.action, area, other, size, shift, mini])
					used.append(area)
					check(view.encloses(area), "%s fora da tela" % b.action)
				for pad: Array in scene._pads:
					var edge: float = pad[0].position.x + (pad[0].texture_normal.get_width() * pad[0].scale.x if left else 0.0)
					check(edge <= view.size.x * 0.5 + 0.01 if left else edge >= view.size.x * 0.5 - 0.01, "%s em cima do analógico" % pad[0].action)
	for i in keys.size():
		Settings.put(keys[i], before[i])
	_end(scene)


## A ficha sem os feitos: o histórico guarda também a expedição largada.
func _without_chronicle(pid: String) -> String:
	var sheet: Dictionary = _mod("character").sheet(pid).duplicate(true)
	sheet.erase("chronicle")
	return JSON.stringify(sheet)


func test_abandon_keeps_items_and_shows_the_summary() -> void:
	var scene := _scene()
	var pid := GameSession.local_player_id
	_mod("character").sheet(pid).progression.coins = 7
	_mod("alchemy").add_item(pid, DataRegistry.list_ids("ingredients")[0], 2)
	check_eq(GameSession.submit_intent("world.abandon", {"seed": _world().map_seed}).get("error"), "not_in_dungeon")
	_world().start_expedition("ruinas_fumaca", 7)
	scene._process(0.016)
	_mod("combat").blessings.picks.append([DataRegistry.list_ids("blessings")[0], "comum"])
	for i in 5:
		_world().tick(0.1)
	check(_world().trip().time > 0.4, "o tempo não corre")
	var before := _without_chronicle(pid)
	check_eq(GameSession.submit_intent("world.abandon", {"seed": 1}).get("error"), "old_area", "aceitou pedido atrasado")
	check(_world().map is DungeonMap, "saiu com pedido inválido")
	scene.open_menu()
	scene.menu.ask("masmorra")
	(scene.menu.page as ConfirmBox).confirm()
	check_eq(_world().map.area, "vila")
	check_eq(_world().interrupted.get("name"), "Ruínas da Fumaça")
	scene._process(0.016)
	check(scene.results_panel != null and scene.menu == null, "sem a tela de resultado")
	check(_mod("combat").blessings.picks.is_empty(), "as perks não acabaram")
	scene._process(0.016)
	check(scene._drawn_map is DungeonMap, "não esperou o jogador")
	check_eq(_without_chronicle(pid), before, "mudou a ficha")
	check_eq(_mod("combat").chronicle.of(pid).trips[0].done, false, "a desistência não ficou no histórico")
	scene.results_panel.close()
	scene._process(0.016)
	check(scene.results_panel == null and scene._drawn_map == _world().map, "não chegou à vila")
	_world().travel_to("arredores")
	check(_world().interrupted.is_empty(), "o resumo não acabou")
	_end(scene)


func test_finished_expedition_is_not_interrupted() -> void:
	var scene := _scene()
	_world().start_expedition("ruinas_fumaca", 7)
	_world()._open_floor("ruinas_fumaca", 3)
	for room in (_world().map as DungeonMap).rooms:
		if room.kind == "chefe":
			_world().map.open_room(room)
	check(_world().trip().done, "chefe vencido e não concluída")
	check(GameSession.submit_intent("world.abandon", {"seed": _world().map_seed}).ok, "não saiu")
	check(_world().interrupted.is_empty(), "expedição concluída virou interrompida")
	_end(scene)


func test_friend_abandons_for_the_group() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var host := GameSession.local_player_id
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	_hero(host, "Zefa")
	_hero(friend, "Tonha")
	_world().enter_village(host, "ludegreens", 12)
	check_eq(_send(friend, "world.abandon", {"seed": 12}).get("error"), "not_in_world")
	_world().add_actor(friend)
	_world().start_expedition("ruinas_fumaca", 7)
	for bad: Variant in [null, "7", 1.5, 3]:
		check(not _send(friend, "world.abandon", {"seed": bad}).ok, "aceitou %s" % bad)
	_world().set_frozen(friend, true)
	check_eq(_send(friend, "world.abandon", {"seed": _world().map_seed}).get("error"), "down")
	_world().set_frozen(friend, false)
	check(_send(friend, "world.abandon", {"seed": _world().map_seed}).ok, "amigo não conseguiu")
	check_eq(_world().map.area, "vila")
	check_eq(_world().player_ids().size(), 2, "alguém ficou")
	check_eq(_world().net_area().interrupted.get("floors"), 3, "o amigo não recebe o resumo")
	_world().leave()
	_mod("character").unload_all()


func _open_menu(kinds: Array) -> GameMenu:
	var menu := GameMenu.create(_facts.bind("vila"))
	menu.leave.connect(func(kind: String) -> void: kinds.append(kind))
	_root().add_child(menu)
	return menu


func test_save_error_lets_the_player_choose() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var save := _mod("save")
	var kinds := []
	var menu := _open_menu(kinds)
	# No lugar da pasta da campanha há um arquivo: não dá para gravar.
	var cid := Ids.new_id(Ids.PREFIX_CAMPAIGN)
	var dir := Schema.campaign_dir(cid)
	DirAccess.make_dir_recursive_absolute(dir.get_base_dir())
	FileAccess.open(dir, FileAccess.WRITE).store_string("ocupado")
	save.campaign = Schema.new_campaign_save(cid, 12, GameSession.local_player_id)
	menu.ask("mundo")
	(menu.page as ConfirmBox).confirm()
	check(kinds.is_empty(), "saiu sem salvar e sem perguntar")
	check(menu.page is ConfirmBox and menu.page.find_child("Outro", true, false) != null, "sem a caixa de erro")
	(menu.page as ConfirmBox).cancel()
	check(menu.page == null and not menu.busy, "não voltou ao menu")
	menu.ask("mundo")
	(menu.page as ConfirmBox).confirm()
	(menu.page.find_child("Outro", true, false) as Button).pressed.emit()
	check_eq(kinds, ["mundo"], "sair sem salvar")
	menu.free()
	save.campaign = {}
	DirAccess.remove_absolute(dir)


func test_menu_gives_up_waiting_for_the_host() -> void:
	var menu := _open_menu([])
	menu._go("masmorra")
	menu.back()
	check(menu.busy, "fechou no meio da saída")
	menu._process(GameMenu.ANSWER_TIME + 1.0)
	check(not menu.busy and menu.page == null, "ficou preso esperando")
	menu.free()


func test_save_from_the_menu_and_by_itself() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	var save := _mod("save")
	check(save.new_campaign().ok, "campanha")
	var cid: String = save.campaign.campaign_id
	var on_disk := func() -> int: return int(CampaignStore.open(cid, pid).player.progression.get("coins", 0))
	var menu := _open_menu([])
	_mod("character").sheet(pid).progression.coins = 41
	check_eq(on_disk.call(), 0, "gravou antes da hora")
	menu.open("salvar")
	check_eq(on_disk.call(), 41, "Salvar jogo não gravou")
	check_eq(menu._note.text, "Progresso salvo.")
	check(menu.page == null and not menu.busy and not menu.saving, "não continuou no menu")
	_mod("character").sheet(pid).progression.coins = 42
	save.autosave()
	check_eq(on_disk.call(), 42, "a gravação automática não gravou")
	check(save._clock.wait_time <= 60.0 and not save._clock.is_stopped(), "sem relógio")
	# Resposta que não chega: o menu avisa e continua respondendo.
	menu.saving = true
	menu._patience = 0.1
	menu._process(1.0)
	check(not menu.saving and "Não deu" in menu._note.text, menu._note.text)
	menu.free()
	save.close_campaign()


func test_asks_to_quit_only_with_something_to_lose() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	var save := _mod("save")
	check(not save.unsaved(), "sem campanha não há o que perder")
	check(save.new_campaign().ok, "campanha")
	check(not save.unsaved(), "campanha recém-criada")
	var cid: String = save.campaign.campaign_id
	_mod("character").sheet(pid).location.position = [40, 50]
	check(not save.unsaved(), "a posição contou como progresso")
	_mod("character").sheet(pid).progression.coins = 5
	check(save.unsaved(), "moedas novas não contaram")
	check(ExitRules.at_risk(ExitRules.facts("vila")), "não avisaria na vila")
	check_eq(save.checkpoint(), OK)
	check(not save.unsaved(), "continuou pendente depois de gravar")
	check(not ExitRules.at_risk(ExitRules.facts("vila")), "avisaria com tudo salvo")
	check(save.open_campaign(cid).ok, "reabrir")
	check(not save.unsaved(), "abrir contou como progresso")
	save.close_campaign()
	check(ExitRules.at_risk(_facts("masmorra")), "a expedição em curso se perde")
	var trip := _facts("masmorra")
	trip.trip.done = true
	check(not ExitRules.at_risk(trip), "a expedição vencida já conta")
	# No menu, com tudo salvo, Fechar jogo não pergunta.
	var left: Array[String] = []
	var menu := GameMenu.create(_facts.bind("vila"))
	_root().add_child(menu)
	menu.leave.connect(func(kind: String) -> void: left.append(kind))
	menu.ask(ExitRules.QUIT)
	check_eq(left, ["jogo"] as Array[String], "perguntou com tudo salvo")
	menu.free()
	menu = GameMenu.create(_facts.bind("masmorra"))
	_root().add_child(menu)
	menu.ask(ExitRules.QUIT)
	check(menu.page is ConfirmBox, "não perguntou na masmorra")
	menu.free()


func test_friend_asks_the_host_to_save() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var save := _mod("save")
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	check(save.new_campaign().ok, "campanha")
	var cid: String = save.campaign.campaign_id
	check_eq(save.join_player(friend), OK)
	_mod("character").sheet(friend).progression.coins = 13
	check(_send(friend, "save.request").ok, "o anfitrião recusou")
	check_eq(int(CampaignStore.open(cid, friend).player.progression.coins), 13, "não gravou o amigo")
	save.close_campaign()


func test_every_button_answers_to_the_mouse() -> void:
	var b := MenuKit.button("Teste", Rect2(300, 200, 100, 30), Callable(), _root())
	check(b.has_meta("feel"), "Button sem resposta")
	check_eq(ButtonFeel.state_of(b), "")
	b.disabled = true
	check_eq(ButtonFeel.state_of(b), "")
	b.disabled = false
	b.button_down.emit()
	check(b.scale.x < 1.0, "não encolheu ao ser apertado")
	b.button_up.emit()
	check_eq([b.scale, b.pivot_offset], [Vector2.ONE, Vector2.ZERO], "não voltou ao tamanho")
	var touch := Shortcuts.touch
	Shortcuts.touch = true
	for on: bool in [true, false]:
		Settings.put("button_sound", on)
		Settings.put("vibration", on)
		var before := [ButtonFeel.clicks, ButtonFeel.buzzes]
		b.pressed.emit()
		check_eq([ButtonFeel.clicks - before[0], ButtonFeel.buzzes - before[1]], [int(on), int(on)], "som e vibração: %s" % on)
	Settings.put("button_sound", true)
	Shortcuts.touch = touch
	b.free()
	var pad := TouchScreenButton.new()
	pad.texture_normal = load("res://assets/ui/atalho.png")
	pad.position = Vector2(50, 50)
	_root().add_child(pad)
	check(pad.has_meta("feel"), "botão de toque sem resposta")
	ButtonFeel.hover_at(Vector2(55, 55))
	check(ButtonFeel.over == pad, "não viu o mouse")
	ButtonFeel.hover_at(Vector2(5, 5))
	check(ButtonFeel.over == null, "não viu o mouse sair")
	ButtonFeel.hover_at(Vector2(55, 55))
	pad.free()
	check(ButtonFeel.over == null, "guardou um botão que não existe mais")


func test_settings_validate_and_persist() -> void:
	var before: Variant = Settings.value("button_size")
	check_eq(Settings.accept("button_size", 99), 1.0)
	check_eq(Settings.accept("muted", "sim"), false)
	check_eq(Settings.accept("fps_limit", 30.0), 30)
	check_eq(Settings.accept("language", null), "pt_BR")
	Settings.put("button_size", 1.2)
	check_eq(Settings.flush(), OK)
	var r := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	check_eq(r.data.player_id, GameSession.local_player_id, "o perfil perdeu o jogador")
	Settings.reload()
	check_eq(Settings.value("button_size"), 1.2, "não guardou")
	Settings.put("button_size", before)
	Settings.flush()


func test_settings_page_shows_every_option() -> void:
	var shown := []
	for tab: String in SettingsPanel.TABS:
		for row: Array in SettingsPanel.TABS[tab]:
			shown.append(row[0])
			check(SettingsPanel.value_text(row) != "", "%s sem valor" % row[0])
			check(row[0] == "minimap" or row[0] in MenuKit.ICONS or ResourceLoader.exists("res://assets/ui/icone_%s.png" % row[0]), "%s sem ícone" % row[0])
			if row[2] is Array:
				check_eq(row[2].size(), Settings.OPTIONS[row[0]][1].size(), row[0])
	var all := Settings.OPTIONS.keys()
	all.erase("drinks")  # escolhida na ilhinha da tela
	all.erase("base_music")  # tem página própria, MusicPage
	shown.sort()
	all.sort()
	check_eq(shown, all)
	var panel := SettingsPanel.new()
	_root().add_child(panel)
	for tab: String in SettingsPanel.TABS:
		panel.show_tab(tab)
	panel.free()


func test_settings_change_the_scene() -> void:
	var scene := _scene()
	for key: String in ["compact_hud", "lights", "particles"]:
		var before: Variant = Settings.value(key)
		Settings.put(key, not before)
		if key == "compact_hud":
			check_eq(scene._xp_bar.visible, before, key)
		else:
			var group: String = Glow.GROUP if key == "lights" else scene.PARTICLES
			var nodes: Array = scene.get_tree().get_nodes_in_group(group)
			check(not nodes.is_empty(), "nada em " + group)
			for s: Node in nodes:
				check_eq(s.visible, not before, key)
		Settings.put(key, before)
	_end(scene)


func test_shortcuts_swap_persist_and_reset() -> void:
	check_eq(Shortcuts.key("weapons"), KEY_T)
	check_eq(Shortcuts.changes(), {})
	check(not Shortcuts.bind("dodge", KEY_ESCAPE), "Esc é fixo")
	check(Shortcuts.bind("dodge", KEY_J), "não trocou")
	check_eq(Shortcuts.key("dodge"), KEY_J)
	check_eq(Shortcuts.key("attack"), KEY_SPACE, "as duas deviam trocar")
	Settings.put_keys(Shortcuts.changes())
	check_eq(Settings.flush(), OK)
	Shortcuts.apply({})
	Settings.reload()
	check_eq(Shortcuts.key("dodge"), KEY_J, "não guardou")
	Shortcuts.apply({"dodge": "x", "nada": 5, "attack": KEY_ESCAPE})
	check_eq(Shortcuts.changes(), {}, "aceitou arquivo estranho")
	Settings.put_keys({})
	Settings.flush()


func test_keys_page_waits_for_a_key() -> void:
	var page := KeysPage.new()
	_root().add_child(page)
	page.ask("map")
	page.take(KEY_ESCAPE)
	check_eq(Shortcuts.key("map"), KEY_M, "Esc devia desistir")
	page.ask("map")
	page.take(KEY_N)
	check_eq(Shortcuts.key("map"), KEY_N)
	page.reset()
	check_eq(Shortcuts.key("map"), KEY_M)
	page.free()
	Settings.flush()


func test_damage_lights_up_the_screen() -> void:
	var scene := _scene()
	scene._combat.events.append({"type": "hurt", "player": scene._pid, "shield": false, "pos": Vector2.ZERO,
		"amount": 3, "crit": false, "element": ""})
	scene._feel_hurt(0.01)
	check(scene._hurt.modulate.a > 0.5, "borda apagada")
	check(scene._shake > 0.0, "sem tremor")
	check_eq(scene._player.hurt_at, scene._time)
	scene._combat.events.clear()
	for i in 40:
		scene._feel_hurt(0.05)
	check(scene._camera.offset == Vector2.ZERO, "continua tremendo")
	_end(scene)


## A ilhinha mostra só as bebidas escolhidas; as teclas continuam valendo para todas.
func test_drink_island_shows_the_picked_ones() -> void:
	var scene := _scene()
	var before: int = Settings.value("drinks")
	Settings.put("drinks", 0)
	var shown := func() -> Array: return range(5).filter(func(i: int) -> bool: return scene._potion_buttons[i].visible)
	check_eq(shown.call(), [])
	scene.open_drink_picker()
	var panel: DrinkPicker = scene.inventory
	panel.toggle(1)
	panel.toggle(4)
	check_eq(shown.call(), [1, 4])
	check(scene._potion_buttons[4].position.x > scene._potion_buttons[1].position.x, "fora de ordem")
	panel.toggle(1)
	check_eq(shown.call(), [4])
	panel.close()
	check(scene.inventory == null, "não fechou")
	Settings.put("drinks", 99)
	check_eq(Settings.value("drinks"), 7, "valor estranho volta ao padrão")
	Settings.put("drinks", before)
	_end(scene)
