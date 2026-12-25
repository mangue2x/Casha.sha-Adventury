extends "res://tests/transicoes.gd"
## Percorre o menu e todas as saídas no jogo de verdade. Uso:
##   godot --headless --path . res://tests/saidas.tscn -- --papel=solo
##   ... --papel=anfitriao   e, em outro processo com outra pasta de saves,
##   ... --papel=amigo
##   ... --papel=fechar   o X da janela com tudo salvo
## No fim, o papel solo fecha o jogo pelo próprio menu.

@onready var _save: GameModule = ModuleRegistry.get_module("save")
@onready var _character: GameModule = ModuleRegistry.get_module("character")


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _snap(title: String) -> void:
	if _photos != "":
		await _wait(0.3)
		await _photo(title)


func _hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	get_viewport().push_input(event, true)


## Salva pelo menu, que já está aberto, e espera a resposta de quem grava.
func _save_by_menu(expected: String) -> void:
	_scene().menu.open("salvar")
	await _until(func() -> bool: return not _scene().menu.saving, "resposta do salvamento")
	_check(_scene().menu._note.text == expected, "aviso do salvamento: " + _scene().menu._note.text)


## Abre o menu, pede a saída e confirma com um toque duplo.
func _exit_by(kind: String, photo := "caixa") -> void:
	await _press("menu")
	if _scene().menu == null:
		var v := _scene()
		_check(false, "o menu não abriu para %s: %s" % [kind, [v.get("dialogue"), v.get("inventory"), v.get("defeat_panel"),
			v.get("offer_panel"), v.get("map_panel"), v.get("results_panel"), Transitions.busy, _world.waiting()]])
		return
	_scene().menu.ask(kind)
	_check(_scene().menu.page is ConfirmBox, "sem confirmação para " + kind)
	await _snap(photo + "_" + kind)
	var box: ConfirmBox = _scene().menu.page
	box.confirm()
	box.confirm()
	print("OK    confirmou ", kind)


func _results() -> void:
	await _until(func() -> bool: return _scene().results_panel != null, "aventura interrompida")
	_check(_combat.blessings.picks.is_empty(), "as perks continuam")
	_check(_world.map.area == "vila" and _world.waiting(), "o mundo não esperou")
	await _snap("resultado")
	_scene().results_panel.close()
	await _settled("vila depois do resultado")
	_check(_scene().results_panel == null and _scene().menu == null, "sobrou painel")
	_check(_world.trip().is_empty(), "a expedição não terminou")
	_check_area()


## Responde já à escolha de classe, que abriria sozinha na primeira visita à vila.
func _create(lineage: String, hero: String) -> void:
	await super(lineage, hero)
	GameSession.request("combat.set_class", {"id": ""}, func(r: Dictionary) -> void:
		_check(r.ok, "classe")
		_save.checkpoint())


func _coins(pid: String) -> int:
	return int(_character.sheet(pid).get("progression", {}).get("coins", 0))


func _check_title() -> void:
	_check(_scene().scene_file_path == LoadingJobs.LOBBY and not _scene().lobby and not _scene().framed, "não está no título")
	_check(_save.campaign.is_empty() and _network.state == _network.State.OFF, "campanha ou sala aberta no título")


func _play_solo() -> void:
	var campaigns := CampaignStore.list(_pid).size()
	_hover(Vector2(240, 208))
	await _snap("titulo")
	_scene().show_settings()
	for tab: String in SettingsPanel.TABS:
		_scene().panel.show_tab(tab)
		await _snap("config_" + tab)
	_scene().panel.close()
	_scene().show_credits()
	await _snap("creditos")
	_scene().show_title()
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	await _press("menu")
	_check(_scene().menu != null, "o menu não abriu no salão")
	await _snap("menu_salao")
	await _press("menu")
	_check(_scene().menu == null, "o menu não fechou")
	_go_through_portal()
	await _settled("vila")
	_hover(_scene()._bag.global_position + Vector2(10, 10))
	await _snap("vila")
	_character.sheet(_pid).progression.coins = 7
	# Com o menu aberto nada anda, nem com a tecla apertada.
	await _press("menu")
	var before: Vector2 = _world.actor(_pid).position
	Input.action_press("move_left")
	Input.action_press("dodge")
	await _wait(0.4)
	await _save_by_menu("Progresso salvo.")
	_check(int(CampaignStore.open(_save.campaign.campaign_id, _pid).player.progression.coins) == 7, "Salvar jogo não gravou")
	_hover(Vector2(400, 150))
	await _snap("menu_vila")
	_check(_world.actor(_pid).position == before, "andou com o menu aberto")
	Input.action_release("move_left")
	Input.action_release("dodge")
	for page: String in ["ficha", "missoes"]:
		_scene().menu.open(page)
		await _snap("menu_" + page)
		_scene().menu.back()
	await _press("ui_cancel")
	_check(_scene().menu == null, "ui_cancel não fechou o menu")
	await _wait(0.3)
	_check(_world.actor(_pid).dodge_cooldown <= 0.0, "esquivou ao fechar o menu")
	await _leave_by("arredores")
	await _leave_by("masmorra", "ruinas_fumaca")
	await _clear_floor()
	await _leave_by("descer")
	_character.sheet(_pid).progression.coins = 7  # as criaturas do andar deixaram moedas
	await _wait(0.2)
	var trip: Dictionary = _world.trip()
	_check(trip.rooms >= 1 and trip.floor == 2 and trip.time > 0.0, "resumo errado: %s" % trip)
	await _press("menu")
	await _snap("menu_masmorra")
	_scene().menu.ask("masmorra")
	_scene().menu.back()
	_check(_scene().menu.page == null and _world.map is DungeonMap, "cancelar não cancelou")
	await _press("menu")
	_check(_scene().menu == null, "o menu não fechou logo depois da caixa")
	await _exit_by("masmorra")
	await _results()
	_check(_coins(_pid) == 7, "perdeu moedas ao abandonar")
	await _exit_by("mundo")
	await _settled("salão")
	_check(_scene().scene_file_path == LoadingJobs.LOBBY and _scene().lobby and _coins(_pid) == 7, "não chegou ao salão")
	await _exit_by("titulo")
	await _settled("título pelo salão")
	_check_title()
	_scene().open_campaign(_scene()._last_campaign())
	await _settled("campanha aberta")
	_check(_coins(_pid) == 7, "perdeu moedas")
	_go_through_portal()
	await _settled("vila de novo")
	await _leave_by("arredores")
	await _leave_by("masmorra")
	_character.sheet(_pid).progression.coins = 9
	await _exit_by("titulo", "caixa_masmorra")
	await _settled("título pela masmorra")
	_check_title()
	_scene().open_campaign(_scene()._last_campaign())
	await _settled("campanha aberta de novo")
	_check(_coins(_pid) == 9, "a saída não salvou")
	_check(CampaignStore.list(_pid).size() == campaigns + 1, "campanha em dobro")
	_go_through_portal()
	await _settled("vila para encerrar")
	await _close_window()
	if _problems.is_empty():
		_character.sheet(_pid).progression.coins = 11
		print("SAIDAS solo: OK, %d trocas; encerrando pelo menu" % _count)
		await _exit_by("jogo")
		await _wait(5.0)
		_check(false, "o jogo não encerrou")


## O X da janela, como o sistema avisa.
func _press_x() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	await get_tree().process_frame


func _close_window() -> void:
	_save.checkpoint()
	await _wait(3.0)  # ficar parado e andar não contam como progresso
	_world.actor(_pid).position += Vector2(6, 0)
	_check(not _save.unsaved(), "parado na vila, diz que falta salvar")
	_character.sheet(_pid).progression.coins = 10
	await _press_x()
	_check(ExitGuard.box != null and get_tree().paused, "o X não perguntou")
	_check(_coins_on_disk() == 9, "gravou antes da resposta")
	await _snap("fechar_vila")
	await _press("ui_cancel")
	_check(ExitGuard.box == null and not get_tree().paused, "Esc não voltou ao jogo")
	_check(_scene().menu == null and not Transitions.busy, "Esc passou para a cena")
	_save.checkpoint()
	await _leave_by("arredores")
	await _leave_by("masmorra")
	_save.checkpoint()
	await _press_x()
	_check(ExitGuard.box != null, "no meio da masmorra, o X não perguntou")
	await _snap("fechar_masmorra")
	ExitGuard.box.cancel()
	_check(ExitGuard.box == null and _world.map is DungeonMap, "Continuar não continuou")


func _coins_on_disk() -> int:
	return int(CampaignStore.open(_save.campaign.campaign_id, _pid, false).player.progression.coins)


## Sem nada a perder, o X fecha direto. Este papel termina com o jogo fechado.
func _play_fechar() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	_go_through_portal()
	await _settled("vila")
	await _wait(1.0)
	_save.checkpoint()
	await _press_x()
	_check(ExitGuard.box == null and Transitions.busy, "com tudo salvo, o X não fechou direto")
	if _problems.is_empty():
		print("SAIDAS fechar: OK")
	await _wait(5.0)
	_check(false, "o jogo não encerrou")


func _play_anfitriao() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	var cid: String = _save.campaign.campaign_id
	await _create("clt", "Zefa")
	_scene().host_room(cid)
	await _settled("sala aberta")
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo entrou")
	var friend: String = _network.friend()
	_character.sheet(friend).progression.coins = 5
	await _wait(0.5)
	# O menu aberto no anfitrião não congela o amigo.
	await _until(func() -> bool: return not _world.waiting(), "amigo carregou")
	await _press("menu")
	_check(_scene().menu != null, "o menu não abriu com a sala aberta: %s" % [[_world.waiting(), Transitions.busy, _scene().inventory, _scene().dialogue]])
	var there: Vector2 = _world.actor(friend).position
	await _until(func() -> bool: return _world.actor(friend).position.distance_to(there) > 10.0, "amigo andou com o meu menu aberto")
	_check(_scene().menu != null, "o menu fechou sozinho")
	await _snap("menu")
	await _press("menu")
	_world.travel_to("arredores")
	await _settled("arredores")
	await _heard("coracao", "arredores")
	# O amigo pode sair antes de a faixa terminar de subir: basta ter começado.
	var heard: Array[String] = []
	MusicManager.track_changed.connect(func(id: String) -> void: heard.append(id))
	await _leave_by("masmorra", "ruinas_fumaca")
	# Quem abandona é o amigo; o grupo sai junto.
	await _results()
	_check("rock" in heard, "sem a música da masmorra, com o amigo")
	_check(_world.player_ids().size() == 2 and _network.friend() == friend, "o amigo ficou para trás")
	await _until(func() -> bool: return _world.player_ids().size() == 1, "amigo foi ao salão")
	_check(_network.friend() == friend, "ir ao salão derrubou o amigo")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo voltou")
	await _until(func() -> bool: return _network.friend() == "", "amigo foi ao título")
	_check(_network.state == _network.State.HOSTING and _world.player_ids().size() == 1, "a sala não continuou")
	_check(_coins(friend) == 5, "a ficha do amigo se perdeu")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo entrou de novo")
	_check(_coins(friend) == 5, "o amigo voltou sem as moedas")
	await _wait(0.5)
	await _exit_by("titulo")
	await _settled("título")
	_check_title()
	var r := CampaignStore.open(cid, friend)
	_check(r.ok and int(r.player.progression.coins) == 5, "a ficha do amigo não foi salva")


func _join() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")


func _enter() -> void:
	await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
	_go_through_portal()
	await _settled("entrei")


func _play_amigo() -> void:
	Settings.put("base_music", 2)  # cada aparelho tem a sua
	await _join()
	await _create("crianca", "Tonha")
	await _enter()
	await _heard("brega", "vila, no amigo")
	# Anda de um lado para o outro até o anfitrião conferir e viajar.
	var turn := 0
	while _world.map != null and _world.map.area == "vila" and Time.get_ticks_msec() < LIMIT_MS:
		var way: String = ["move_left", "move_down", "move_right", "move_up"][turn % 4]
		Input.action_press(way)
		await _wait(0.4)
		Input.action_release(way)
		turn += 1
	await _until(func() -> bool: return _world.difficulty.waiting(), "convite da expedição")
	if _scene().inventory != null:  # a escolha da classe ainda aberta segura o convite
		_scene().inventory.close()
	await _until(func() -> bool: return _world.difficulty.waiting() and _scene().get("dialogue") != null, "convite na tela")
	_scene()._answer_proposal(true)
	await _until(_is_playing_in.bind("masmorra"), "masmorra")
	await _heard("rock", "masmorra, no amigo")
	await _until(func() -> bool: return _world.trip_time > 0.2, "tempo da expedição")
	await _press("menu")
	await _save_by_menu("Salvo. A volta será pela vila.")
	await _press("menu")
	await _exit_by("masmorra")
	await _results()
	_check(_coins(_pid) == 5, "sem as moedas")
	await _exit_by("mundo")
	await _until(_is_in_lobby, "salão")  # antes da troca, espera o anfitrião salvar
	_check(_scene().lobby and _network.state == _network.State.ONLINE, "saiu da sala ao ir para o salão")
	await _wait(0.5)
	await _enter()
	await _wait(0.5)
	await _exit_by("titulo")
	await _until(_is_in_lobby, "título")
	_check(not _scene().lobby and not _scene().framed and _network.state == _network.State.OFF, "não está no título")
	await _wait(0.5)
	await _join()
	_check(_scene().lobby and _coins(_pid) == 5, "o personagem não voltou")
	await _enter()
	await _until(_is_in_lobby, "a sessão acabou")
	_check(_network.message == "O anfitrião encerrou a sessão.", "aviso errado: " + _network.message)
	_check(_scene().framed, "deveria mostrar a tela da rede")
	await _snap("sessao_encerrada")
