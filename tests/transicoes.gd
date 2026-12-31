extends Node
## Percorre as trocas de tela no jogo de verdade, quadro a quadro. Uso:
##   godot --headless --path . res://tests/transicoes.tscn -- --papel=solo
##   ... --papel=anfitriao   e, em outro processo com outra pasta de saves,
##   ... --papel=amigo       para o cooperativo no mesmo computador
##   ... --papel=abertura    a tela animada que abre o jogo, até o título
##   ... --papel=viagem      o ônibus até Igarasselva, sozinho
##   ... --papel=viagem_anfitriao e --papel=viagem_amigo, a mesma viagem em dupla
##   ... --papel=igreja_anfitriao e --papel=igreja_amigo, a viagem em dupla e
##       depois a missão O Sino sem Corda, com queda e volta à sala
## Com --fotos=/pasta (sem --headless) salva uma imagem de cada tela.
## Sai com 0 se tudo deu certo.

const LIMIT_MS := 120000
const LONG_MS := 260000  # a missão em dupla

var _role := "solo"
var _photos := ""
var _problems := PackedStringArray()
var _was_busy := false
var _shot := false
var _last_progress := 0.0
var _slowest := 0.0
var _count := 0
var _title := ""
var _waiting := ""
var _frame_start := 0
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _network: GameModule = ModuleRegistry.get_module("network")
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _pid: String = GameSession.local_player_id


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--papel="):
			_role = arg.trim_prefix("--papel=")
		elif arg.begins_with("--fotos="):
			_photos = arg.trim_prefix("--fotos=")
	if get_parent() == get_tree().root and get_tree().current_scene == self:
		# Sai do lugar de cena atual para sobreviver às trocas.
		var driver := Node.new()
		driver.name = "Roteiro"
		driver.set_script(get_script())
		get_tree().root.add_child.call_deferred(driver)
		get_tree().change_scene_to_file.call_deferred(
			ProjectSettings.get_setting("application/run/main_scene") if _role == "abertura" else LoadingJobs.LOBBY)
		return
	await _until(func() -> bool: return _scene() != null and _scene().scene_file_path == LoadingJobs.LOBBY, "abertura")
	await call("_play_" + _role)
	_finish()


## Vigia cada quadro de todas as trocas.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var spent := (now - _frame_start) / 1000.0
	_frame_start = now
	if Time.get_ticks_msec() > (LONG_MS if _role.begins_with("igreja") else LIMIT_MS):
		var open: Array = ["inventory", "dialogue", "defeat_panel", "offer_panel", "map_panel", "menu", "results_panel", "_tour"].filter(
			func(part: String) -> bool: return _scene() != null and _scene().get(part) != null)
		_problems.append("tempo esgotado esperando: %s. Rede %s, na tela %s" % [_waiting, _network.State.keys()[_network.state], open])
		_finish()
		return
	if Transitions.busy:
		if not _was_busy:
			_shot = false
			_last_progress = 0.0
			_slowest = 0.0
			_count += 1
		else:
			_slowest = maxf(_slowest, spent)
		if Transitions.progress < _last_progress and Transitions.progress > 0.0:  # zero é outra troca emendada
			_problems.append("progresso andou para trás")
		_last_progress = Transitions.progress
		_title = Transitions._screen._place.text
		if _photos != "" and not _shot and Transitions._screen.visible and Transitions._black.modulate.a < 0.02:
			_shot = true
			_photo("carregando_%02d" % _count)
	elif _was_busy:
		print("TROCA %-28s quadro mais longo %3d ms, fim em %d%%" % [_title, _slowest, roundi(_last_progress * 100)])
		if Transitions._black.modulate.a > 0.01 or Transitions._screen.visible:
			_problems.append("tela coberta depois de " + _title)
	_was_busy = Transitions.busy


func _scene() -> Node:
	return get_tree().current_scene


func _photo(title: String) -> void:
	if _photos != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_photos, _role, title])


func _check(ok: bool, text: String) -> void:
	if not ok:
		_problems.append(text)
		print("FALHA ", text)


func _until(done: Callable, what: String) -> void:
	_waiting = what
	while not done.call():
		if not _problems.is_empty() and Time.get_ticks_msec() > LIMIT_MS:
			return
		if not is_inside_tree():
			return
		await get_tree().process_frame
	print("OK    ", what)


func _settled(what: String) -> void:
	await get_tree().process_frame
	await _until(func() -> bool: return not Transitions.busy and not _world.waiting(), what)
	await get_tree().process_frame


func _create(lineage: String, name: String) -> void:
	GameSession.request("character.perform_ritual", {"name": name, "lineage": lineage}, func(r: Dictionary) -> void:
		_check(r.ok, "ritual"))
	await _until(func() -> bool: return ModuleRegistry.get_module("character").has_character(_pid), "personagem")
	_scene().show_origin()
	_scene().enter_lobby()


func _go_through_portal() -> void:
	_scene().player_pos = _scene().PORTAL_POS + Vector2(0, 30)
	_scene().interact()
	_scene().interact()  # toque duplo


## Encosta numa saída, usa e tenta mexer durante a troca.
func _leave_by(exit: String, expedition := "ruinas_antigas") -> void:
	_world.actor(_pid).position = VillageMap.center_of(_world.map.exits[exit])
	_scene().interact()
	if exit == "masmorra":
		_check(_scene().dialogue is ExpeditionPanel, "não abriu a escolha da expedição")
		_scene().dialogue.chosen.emit(expedition)
		_check(_scene().dialogue is DifficultySelection and _world.map.area == "arredores", "não pediu a dificuldade")
		_scene().dialogue.select("chicletinho")
		_scene().dialogue.confirm()
	elif exit == "descer":
		_check(_scene().dialogue != null and _world.map.floor_number > 0, "não abriu a escolha do caminho")
		_scene()._travel("descer", "calma")
	await get_tree().process_frame
	await get_tree().process_frame
	var stick := InputEventKey.new()
	stick.physical_keycode = KEY_A
	stick.pressed = true
	Input.parse_input_event(stick)
	Input.action_press("dodge")
	await _until(func() -> bool: return Transitions.busy and Transitions.progress > 0.9, "carregou")
	var a: Dictionary = _world.actor(_pid)
	_check(a.dir == Vector2.ZERO and a.dodge_left <= 0.0, "andou durante a troca")
	Input.action_release("dodge")
	stick = stick.duplicate()
	stick.pressed = false
	Input.parse_input_event(stick)
	await _settled("chegou em " + str(_world.map.area))
	_check_area()


func _check_area() -> void:
	var views := _scene().find_children("*", "AnimatedSprite2D", true, false).filter(func(n: Node) -> bool:
		return n is PlayerView and not n.is_queued_for_deletion())
	_check(views.size() == _world.player_ids().size(), "%d personagens para %d jogadores" % [views.size(), _world.player_ids().size()])
	_check(get_tree().root.get_children().filter(func(n: Node) -> bool: return n.scene_file_path != "").size() == 1, "cena em dobro")
	for pid: String in _world.player_ids():
		_check(_world.map.is_free(VillageMap.cell_of(_world.actor(pid).position)), "jogador dentro da parede")
	_photo("area_%02d" % _count)


## O título já é a cena atual enquanto a onda desce por cima dele.
func _play_abertura() -> void:
	var over := get_tree().root.get_node_or_null("Carregando")
	_check(over is OpeningScreen, "o jogo não abriu pela tela animada")
	_check(over == null or over.progress >= 1.0, "o título entrou antes de carregar")
	await _until(func() -> bool: return not get_tree().root.has_node("Carregando"), "onda descer")
	_check(not _scene().lobby and _scene().root.get_child_count() > 0, "o título não apareceu")
	_photo("titulo")


func _play_solo() -> void:
	_photo("titulo")
	_scene().create_campaign()
	_scene().create_campaign()  # toque duplo
	await _settled("nova aventura")
	var cid: String = ModuleRegistry.get_module("save").campaign.campaign_id
	await _create("taroba", "Tonho")
	_go_through_portal()
	await _settled("vila")
	_check(_scene().scene_file_path == LoadingJobs.VILLAGE, "não entrou na vila")
	await _until(func() -> bool: return _scene().inventory is MasterPanel, "escolha da classe")
	_photo("classe")
	_scene().inventory.choose("lutador")
	_check(_scene().inventory == null and _combat.classes.current(_pid) == "lutador", "a escolha da classe não fechou")
	_check_area()
	ModuleRegistry.get_module("character").sheet(_pid).progression.coins = 7
	await _leave_by("arredores")
	await _leave_by("masmorra")
	# De uma sala para outra: escurece por um instante, sem parar o jogo.
	var rooms: Array = (_world.map as DungeonMap).rooms
	for i in rooms.size():
		if i > 0 and rooms[i].kind not in DungeonMap.FIGHTS:
			_world.actor(_pid).position = VillageMap.center_of(rooms[i].rect.position + Vector2i(1, 1))
			break
	await _until(func() -> bool: return Transitions._black.modulate.a > 0.3, "escureceu entre salas")
	_check(not Transitions.busy, "a passagem de sala parou o jogo")
	await _until(func() -> bool: return Transitions._black.modulate.a < 0.01, "clareou")
	await _leave_by("arredores")
	await _leave_by("masmorra", "ruinas_fumaca")
	await _clear_floor()
	await _leave_by("descer")
	_check((_world.map as DungeonMap).floor_number == 2, "não desceu a escada")
	_combat.player(_pid).grace = 0.0
	_combat._hurt_player(_pid, 1, 1.0e6, "")
	_scene().recover()
	await _settled("acordou na vila")
	_check(_world.map.area == "vila", "não voltou à vila")
	_check_area()
	# Um lugar salvo dentro de uma casa não prende ninguém.
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.casa_zefinha + Vector2i.UP)
	_check(not _world._fits(_world.actor(_pid).position), "a casa não bloqueia")
	_world.check_spawns()
	_check(_world._fits(_world.actor(_pid).position), "posição inválida aceita")
	_world.actor(_pid).position = VillageMap.center_of(_world.map.exits.salao)
	_scene().interact()
	await _settled("salão")
	_check(_scene().scene_file_path == LoadingJobs.LOBBY and _scene().lobby, "não voltou ao salão")
	# Uma cena que não existe não deixa a tela preta.
	await Transitions.run({"owner": _scene(), "theme": "nenhum", "title": "Lugar nenhum", "scene": "res://nao_existe.tscn"})
	_check(not Transitions.busy and _scene().lobby, "ficou preso depois da falha")
	_scene().show_title()
	_scene().open_campaign(cid)
	await _settled("campanha aberta")
	_check(int(ModuleRegistry.get_module("character").sheet(_pid).progression.get("coins", 0)) >= 7, "perdeu progresso")  # criaturas também deixam moedas
	_go_through_portal()
	await _settled("vila de novo")
	_check_area()


## Vence a última sala do andar, para a escada aparecer.
func _clear_floor() -> void:
	var last: Dictionary = (_world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	last.goal = ""  # um objetivo pediria mais do que vencer as criaturas
	_combat.player(_pid).grace = 1.0e6
	_world.actor(_pid).position = VillageMap.center_of(last.rect.get_center() + Vector2i(0, 1))
	await _until(func() -> bool: return not last.enemies.is_empty(), "luta da última sala")
	_combat.waves.stop()  # só a escada interessa aqui
	for eid: String in last.enemies:
		_combat.companion_hit(_pid, eid, 1.0e6, "")
	await _until(func() -> bool: return _world.map.exits.has("descer"), "escada apareceu")
	_combat.blessings.reset()  # a escolha da bênção pausa quem joga sozinho


func _play_anfitriao() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	var cid: String = ModuleRegistry.get_module("save").campaign.campaign_id
	await _create("clt", "Zefa")
	_scene().host_room(cid)
	await _settled("sala aberta")
	_check(_network.state == _network.State.HOSTING, "sala não abriu")
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo entrou no mundo")
	await _wait(0.5)
	_check_area()
	await _leave_by("arredores")
	await _wait(0.4)
	_check(_world.player_ids().size() == 2, "amigo ficou para trás")
	await _leave_by("masmorra")
	await _wait(0.4)
	# Duas viagens seguidas: a segunda começa antes de o amigo terminar a primeira.
	_world.travel_to("arredores")
	await _wait(0.1)
	_world.travel_to("masmorra")
	await _settled("duas viagens seguidas")
	_check_area()
	_world.travel_to("vila")
	await _settled("vila com o amigo")
	_check(_world.player_ids().size() == 2 and _network.friend() != "", "amigo caiu da sala")
	await _wait(0.5)
	_scene().return_to_lobby()
	await _settled("salão")
	await _wait(1.0)
	_check(_network.friend() != "", "amigo caiu ao voltar ao salão")
	_go_through_portal()
	await _settled("vila de novo")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo voltou ao mundo")
	await _wait(2.0)  # o amigo ainda está abrindo a tela dele
	# A sala fecha no meio de uma troca: o amigo não pode ficar preso.
	_world.travel_to("arredores")
	await _wait(0.1)
	_network.close()


func _play_amigo() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:  # o anfitrião ainda não abriu
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")
	await _create("crianca", "Tonha")
	for visit in 2:
		await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
		_go_through_portal()
		await _settled("entrei")
		_check(not _world.actor(_pid).is_empty(), "sem personagem no mundo")
		_check(not ModuleRegistry.get_module("sky")._seen.is_empty(), "a hora do anfitrião não chegou")
		if visit == 0:
			for area: String in ["arredores", "masmorra", "vila"]:
				if area == "masmorra":
					if _scene().inventory != null:  # a escolha da classe ainda aberta segura o convite
						_scene().inventory.close()
					await _until(func() -> bool: return _world.difficulty.waiting() and _scene().dialogue != null, "convite da expedição")
					_photo("convite_expedicao")
					_scene()._answer_proposal(true)
				await _until(_is_playing_in.bind(area), area)
				_check_area()
		await _until(_is_in_lobby, "salão")
	_check(_network.state == _network.State.OFF and _network.message != "", "queda sem aviso")
	_check(_scene().framed, "deveria mostrar a tela da rede")
	_photo("queda")
	await _wait(0.2)


# --- Ônibus


func _clear_first_region() -> void:
	for id: String in DataRegistry.get_def("routes", "igarasselva").needs:
		ModuleRegistry.get_module("quests")._on_expedition_completed(_pid, id)


func _walk_to_terminal() -> void:
	for id: String in _world.map.places:
		if DataRegistry.get_def("places", id).kind == "terminal":
			_world.actor(_pid).position = VillageMap.center_of(_world.map.places[id])
	await _wait(0.3)


## Abre o quadro pela porta do terminal e escolhe a parada.
func _choose_stop(stop: String) -> void:
	await _walk_to_terminal()
	_scene().interact()
	var room: RoomPanel = _scene().inventory
	room._open(RoomServices.open("terminal", room))
	_check(room.child is TerminalPanel, "o quadro de destinos não abriu")
	room.child.select(stop)
	await _wait(0.2)
	await _photo("quadro_" + stop)
	room.child.show_tab("requisitos")
	await _wait(0.2)
	await _photo("requisitos_" + stop)
	room.child.chosen.emit(stop)


## Acompanha a animação até o fim. Retorna quanto ela durou.
func _ride(name: String, skip := false) -> float:
	await _until(func() -> bool: return Transitions._cover != null, "ônibus na tela")
	var start := Time.get_ticks_msec()
	var phase := -1
	while Transitions._cover != null:
		var cover: TravelView = Transitions._cover
		if skip and cover.phase == TravelView.DRIVE:
			var tap := InputEventAction.new()
			tap.action = "ui_accept"
			tap.pressed = true
			Input.parse_input_event(tap)
		if _photos != "" and cover.phase != phase and cover._phase_time > (1.0 if cover.phase != TravelView.DRIVE else 1.3):
			phase = cover.phase
			await _photo("%s_%d" % [name, phase])
		await get_tree().process_frame
	return (Time.get_ticks_msec() - start) / 1000.0


func _play_viagem() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _scene().inventory is MasterPanel, "escolha da classe")
	_scene().inventory.choose("lutador")
	await _walk_to_terminal()
	await _photo("terminal")
	await _choose_stop("igarasselva")
	await _until(func() -> bool: return _scene().dialogue != null, "resposta do Silvestre")
	_check(_world.map.region_id != "igarasselva" and _scene().dialogue != null, "viajou sem os requisitos")
	await _photo("silvestre")
	_scene()._close_dialogue()
	_clear_first_region()
	await _play_pets()
	await _play_arcade()
	await _choose_stop("igarasselva")
	var time := await _ride("ida")
	print("OK    primeira viagem em %.1f s" % time)
	await _settled("Igarasselva")
	_check(_world.map is IslandMap and _world.map.region_id == "igarasselva", "não chegou a Igarasselva")
	await _until(func() -> bool: return _scene()._tour != null, "apresentação da região")
	await _wait(1.0)
	await _photo("apresentacao")
	await _until(func() -> bool: return _scene()._tour._note.text.begins_with("Anotado"), "fim da apresentação")
	await _wait(1.0)
	await _photo("apresentacao_fim")
	await _until(func() -> bool: return _scene()._tour == null, "câmera de volta")
	_check(_scene()._hud.visible, "os botões não voltaram")
	_check_area()
	await _photo("igarasselva")
	_scene().open_map()
	await _wait(0.4)
	await _photo("mapa_igarasselva")
	for tab: String in ["ilha", "mundo"]:
		_scene().map_panel.show_tab(tab)
		await _wait(0.3)
		await _photo("mapa_" + tab)
	_scene().map_panel._atlas.select("vila_inicial")
	_scene().map_panel.show_tab("ilha")
	await _wait(0.3)
	await _photo("mapa_ilha_inicial")
	_scene().map_panel._atlas.select("tarabajira")
	_scene().map_panel.show_tab("mundo")
	await _wait(0.3)
	await _photo("mapa_mundo_nuvem")
	_scene()._close_map()
	for id: String in _world.map.places:
		_world.actor(_pid).position = VillageMap.center_of(_world.map.places[id])
		await _wait(0.3)
		await _photo(id)
	await _play_mago()
	# Sair e voltar ao jogo continua na ilha.
	_scene().return_to_lobby()
	await _settled("salão")
	_go_through_portal()
	await _settled("Igarasselva de novo")
	_check(_world.map.region_id == "igarasselva", "voltou ao jogo fora da ilha")
	await _choose_stop("vila_inicial")
	time = await _ride("volta", true)
	print("OK    volta pulada em %.1f s" % time)
	_check(time < 5.0, "o toque não pulou a viagem")
	await _settled("de volta à vila")
	_check(_world.map.region_id != "igarasselva" and _world.map.area == "vila", "não voltou para casa")
	_check_area()


## Trilha da mata, masmorra e a luta com o Mago, com fotos.
func _play_mago() -> void:
	var combat := ModuleRegistry.get_module("combat")
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.feira_igarasselva)
	await _wait(0.2)
	_scene().enter_place("feira_igarasselva")
	await _wait(0.2)
	_check(_scene().inventory is RoomPanel, "a feira não abriu")
	await _photo("feira")
	_scene().inventory.close()
	var forge := ForgePanel.new()
	_scene()._open_page(forge)
	await _photo("ferraria_comprar")
	forge.show_tab("Receitas")
	forge.select("receita_garra_de_aroeira")
	await _photo("ferraria_receitas")
	forge.close()
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.trilha_igarasselva)
	await _wait(0.2)
	_scene().interact()
	await _settled("trilha da mata")
	_check(_world.map is IslandMap and _world.map.area == "arredores", "a trilha não abriu")
	combat.player(_pid).hp = 1.0e6
	await _photo("trilha")
	_world.actor(_pid).position = VillageMap.center_of(Vector2i(22, 13))
	await _wait(1.2)
	await _photo("trilha_bichos")
	_world.actor(_pid).position = Vector2(408, 110)
	await _wait(0.4)
	await _photo("trilha_bau")
	_world.travel_to("vila")
	await _settled("volta da trilha")
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.portal_01)
	await _wait(0.4)
	await _photo("portal_01")
	_scene().interact()
	await _wait(0.3)
	_check(_scene().dialogue is ExpeditionPanel, "a entrada não abriu")
	await _photo("masmorra_escolha")
	_scene().dialogue.chosen.emit("masmorra_mago")
	await _settled("masmorra do Mago")
	await _wait(0.4)
	await _photo("masmorra_andar1")
	for floor_number: int in [2, 3]:
		_world._open_floor("masmorra_mago", floor_number)
		await _settled("andar %d" % floor_number)
		combat.player(_pid).hp = 1.0e6
		var last: Dictionary = (_world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
		_world.actor(_pid).position = VillageMap.center_of(last.rect.get_center() + Vector2i(2, 1))
		await _wait(0.8)
		await _photo("sala_%d" % floor_number)
		if floor_number == 2:
			continue
		var boss: Dictionary = combat.enemies[last.enemies[0]]
		for part: Array in [["zero_um", false, "mago_aviso"], ["zero_um", false, "mago_feixe"], ["zero_um", true, "mago_furia"], ["pulso", true, "mago_pulso"]]:
			boss.merge({"attack": part[0], "raged": part[1], "state": combat.State.PREPARE, "timer": 0.5,
				"dir": boss.pos.direction_to(_world.actor(_pid).position)}, true)
			await _wait(0.25 if part[2] in ["mago_aviso", "mago_pulso"] else 0.65)
			await _photo(part[2])
			await _wait(0.6)
		await _photo("mago_macacos")
		_world.travel_to("vila")
		await _settled("vila de Igarasselva")


## Casa dos Companheiros, comandos e pet em campo, com fotos.
func _play_pets() -> void:
	var pets := ModuleRegistry.get_module("pets")
	_check(_scene()._pets.walking(_pid) == "", "pet antes da missão")
	for species: String in ["caramelo", "frajola", "carijo", "macaco"]:
		pets.adopt(_pid, species)
	pets.gain_xp(_pid, "caramelo", 9000)
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.companheiros)
	await _wait(0.8)
	await _photo("casa_fora")
	_scene().enter_place("companheiros")
	_check(_scene().inventory is RoomPanel, "a casa dos pets não abriu")
	_scene().inventory.leave()
	_scene()._open_page(PetsPanel.new())
	for tab: String in PetsPanel.TABS:
		_scene().inventory.show_tab(tab)
		await _wait(0.3)
		await _photo("pets_" + tab.to_lower().replace("á", "a"))
	_scene().inventory.show_tab("Evoluir")
	_scene().inventory.test()
	await _wait(0.4)
	await _photo("pets_testar")
	_scene().inventory.order("pets.wear", {"pet": "caramelo", "item": "chapeu_palha"}, "")
	_check(pets.entry(_pid, "caramelo").wear == "chapeu_palha", "o chapéu não ficou")
	_scene().inventory.close()
	await _wait(0.2)
	_scene().open_pet_commands()
	await _wait(0.3)
	await _photo("pets_comandos")
	_scene().inventory._send("pets.special", {})
	await _wait(0.4)
	_check(pets.out[_pid].rest > 0.0, "o especial não saiu")
	await _photo("pets_especial")
	_scene()._cuddle()
	await _wait(0.5)
	await _photo("pets_carinho")
	print("OK    pets")


## Salão do arcade, os oito jogos, a casa por dentro e os pontos da rua.
func _play_arcade() -> void:
	var arcade := ModuleRegistry.get_module("arcade")
	var scenery := ModuleRegistry.get_module("scenery")
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.arcade)
	await _wait(0.8)
	await _photo("arcade_fora")
	_scene().enter_place("arcade")
	await _wait(0.4)
	var room: RoomPanel = _scene().inventory
	await _photo("arcade_salao")
	for piece: Dictionary in room._pieces.duplicate():
		if piece.item.kind != "maquina":
			continue
		var here: Dictionary = room._pieces.filter(func(p: Dictionary) -> bool: return p.item == piece.item)[0]
		room.use(here)
		var panel: ArcadeGamePanel = room.child
		await _wait(0.2)
		_check(panel.game != null, "a máquina não ligou: " + piece.item.game)
		panel._count = 0.0
		for i in 14:
			for key: String in ["right", "action", "left"]:
				panel.send_key(key, true)
				await _wait(0.05)
				panel.send_key(key, false)
		await _photo("jogo_" + piece.item.game)
		if piece.item.game == "alvo":
			arcade.runs[_pid].at -= 100000
			panel.game.score = 250
			panel.game.done = true
			await _wait(0.3)
			_check(arcade.medal(_pid, "alvo") == 2, "a prata não entrou")
			await _photo("jogo_resultado")
		room.close()
	for def in DataRegistry.list_defs("arcade_games"):
		GameSession.submit_intent("arcade.start", {"game": def.id})
		arcade.runs[_pid].at -= 100000
		GameSession.submit_intent("arcade.finish", {"score": int(def.medals[2])})
	for kind: String in ["recordes", "trofeus"]:
		room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == kind)[0])
		await _wait(0.2)
		if kind == "trofeus":
			room.child.use_title(arcade.prizes(_pid).filter(func(p: String) -> bool: return DataRegistry.get_def("arcade_prizes", p).kind == "titulo")[0])
		await _photo("arcade_" + kind)
		room.close()
	room.me = Vector2(120, 100)
	await _wait(0.3)
	await _photo("arcade_decorado")
	room.leave()
	_check(_scene().inventory == null, "o salão não fechou")
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.casa_zefinha)
	await _wait(0.2)
	_scene().enter_place("casa_zefinha")
	await _wait(0.2)
	room = _scene().inventory
	await _photo("casa_dentro")
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == "cama")[0])
	await _wait(0.3)
	await _photo("casa_cama")
	room.lying = false
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.has("secret"))[0])
	await _wait(0.3)
	_check(scenery.found(_pid, "gaveta_zefinha"), "a gaveta não abriu")
	await _photo("casa_gaveta")
	room.leave()
	for id: String in ["banco_praca", "rede_vila", "poco_vila", "cajueiro_1", "placa_portao", "ficha_perdida", "lampiao_1"]:
		var spot: Dictionary = scenery.def(id)
		_world.actor(_pid).position = scenery.base_of(spot) + Vector2(0, 8)
		await _wait(0.5)
		if id == "ficha_perdida":
			await _photo("rua_brilho")
		_scene()._use_spot(spot)
		await _wait(0.4)
		await _photo("rua_" + id)
		if _scene().dialogue != null:
			_scene()._close_dialogue()
		scenery.poses.erase(_pid)
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places.casa_sul)
	await _wait(0.5)
	_scene().enter_place("casa_sul")
	await _wait(0.2)
	_check(_scene().inventory is RoomPanel, "o quarto não abriu")
	_scene().inventory.leave()
	print("OK    arcade e cenário")


func _play_viagem_anfitriao() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	var cid: String = ModuleRegistry.get_module("save").campaign.campaign_id
	await _create("clt", "Zefa")
	_scene().host_room(cid)
	await _settled("sala aberta")
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _world.player_ids().size() == 2 and not _world.waiting(), "amigo entrou no mundo")
	_scene().inventory.choose("lutador")
	for pid: String in _world.player_ids():
		ModuleRegistry.get_module("pets").adopt(pid, "frajola")
	var friend: String = _world.player_ids().filter(func(pid: String) -> bool: return pid != _pid)[0]
	_clear_first_region()
	await _choose_stop("igarasselva")
	await _until(func() -> bool: return _scene().dialogue != null, "resposta do Silvestre")
	_check(ModuleRegistry.get_module("transport").trip.get("state", "") != "convite", "saiu sem o amigo ter liberado")
	_scene()._close_dialogue()
	for id: String in DataRegistry.get_def("routes", "igarasselva").needs:
		ModuleRegistry.get_module("quests")._on_expedition_completed(friend, id)
	for turn in 2:  # na primeira o amigo recusa
		var before: int = ModuleRegistry.get_module("transport").trip.get("id", 0)
		await _choose_stop("igarasselva")
		await _until(func() -> bool:
			var trip: Dictionary = ModuleRegistry.get_module("transport").trip
			return int(trip.get("id", 0)) != before and trip.state != "convite", "resposta do amigo")
		_check(ModuleRegistry.get_module("transport").trip.state == ["recusada", "viajando"][turn], "resposta errada")
		await _wait(0.2)
	await _ride("dupla")
	await _settled("Igarasselva")
	_check(_world.player_ids().size() == 2, "amigo ficou para trás")
	_check_area()
	await _wait(1.0)
	for pid: String in _world.player_ids():
		_world.actor(pid).position = VillageMap.center_of(_world.map.places.arcade_igarasselva)
	await _meet("arcade_igarasselva", friend)
	await _until(func() -> bool: return _scene().inventory._guests.is_empty(), "o amigo saiu do salão")
	_scene().inventory.leave()
	if _role.begins_with("igreja"):
		await _church_host(friend)
	await _wait(1.0)
	_network.close()


func _play_viagem_amigo() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")
	await _create("crianca", "Tonha")
	await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
	_go_through_portal()
	await _settled("entrei")
	await _until(func() -> bool: return _scene().inventory is MasterPanel, "escolha da classe")
	_scene().inventory.choose("lutador")
	await _until(func() -> bool: return _scene().inventory == null, "classe escolhida")
	var transport := ModuleRegistry.get_module("transport")
	for yes: bool in [false, true]:
		await _until(func() -> bool: return transport.trip.get("state", "") == "convite" and _scene().dialogue != null, "convite")
		await _photo("convite")
		_scene()._answer_trip(yes)
		if not yes:
			await _until(func() -> bool: return transport.trip.state == "recusada", "recusa chegou")
	await _ride("amigo")
	await _until(_is_playing_in.bind("vila"), "Igarasselva")
	_check(_world.map.region_id == "igarasselva" and _world.player_ids().size() == 2, "amigo em outro lugar")
	_check(ModuleRegistry.get_module("pets").out.size() == 2 and _scene()._pet_nodes.size() == 2, "faltam os pets da dupla")
	_check_area()
	await _until(func() -> bool: return _world.near_place(_pid) == "arcade_igarasselva", "porta do arcade")
	var host: String = _world.player_ids().filter(func(pid: String) -> bool: return pid != _pid)[0]
	await _meet("arcade_igarasselva", host)
	_scene().inventory.leave()
	if _role.begins_with("igreja"):
		await _church_friend(host)
	await _until(_is_in_lobby, "sala fechada")


func _play_igreja_anfitriao() -> void:
	await _play_viagem_anfitriao()


func _play_igreja_amigo() -> void:
	await _play_viagem_amigo()


const CHURCH := "igreja_mariapolus"
const BELL_QUEST := "o_sino_sem_corda"
@onready var _bell: GameModule = ModuleRegistry.get_module("bell")
@onready var _scenery: GameModule = ModuleRegistry.get_module("scenery")
@onready var _quests: GameModule = ModuleRegistry.get_module("quests")


func _put(pid: String, at: Vector2) -> void:
	_world.actor(pid).position = at


func _room_of(pid: String) -> String:
	return _scenery.inside.get(pid, {}).get("room", "")


## O anfitrião leva cada um até o lugar; quem fala, olha e pisa é cada aparelho.
func _church_host(friend: String) -> void:
	var door := VillageMap.center_of(_world.map.places[CHURCH])
	await _until(func() -> bool: return _bell.found(friend, "chegada") and _bell.found(_pid, "chegada"), "o sino tocou para os dois")
	_put(friend, _scenery.base_of(_scenery.def("davi_no_acampamento")) + Vector2(10, 6))
	_put(_pid, door)
	await _until(func() -> bool: return _bell.found(friend, "folha"), "o amigo falou com Davi")
	_check(not _bell.found(_pid, "folha"), "a folha do amigo veio para mim")
	_put(friend, _scenery.base_of(_scenery.def("flor_da_lagoa")) + Vector2(0, 6))
	await _until(func() -> bool: return _bell.found(friend, "pulsos"), "o amigo viu a lagoa")
	_put(friend, door)
	await _until(func() -> bool: return not _scene()._is_busy(), "tela livre")
	_scene().enter_place(CHURCH)
	var room: RoomPanel = _scene().inventory
	await _until(func() -> bool: return _room_of(friend) == "enfermaria_igreja", "o amigo na enfermaria")
	room.go("arquivo_igreja", [278, 78])
	await _wait(0.6)
	_check(room._guests.is_empty(), "o amigo aparece em outra sala")
	room.go(CHURCH, [26, 78])
	await _until(func() -> bool: return room._guests.has(friend), "o amigo de volta na nave")
	# Eu ainda não vi a lagoa: entro na cripta porque o amigo já viu.
	_check(_bell.is_open(_pid, "cripta_igreja"), "a cripta não abre para a dupla")
	room.go("cripta_igreja", [104, 118])
	await _until(func() -> bool: return _bell.plate.by == friend and _bell.holder() == friend, "o amigo começou a ordem")
	await _wait(0.3)
	room.me = Vector2(152, 124)
	await _wait(0.3)
	_check(GameSession.submit_intent("bell.touch", {"plate": 1}).get("error") == "busy", "duas pessoas nas placas")
	await _until(func() -> bool: return _bell.found(friend, "placas"), "o amigo resolveu as placas")
	_check(not _bell.found(_pid, "placas"), "valeu para quem não viu a lagoa")
	await _wait(0.5)
	# A volta ao altar: os dois na mesma etapa, pedindo no mesmo instante.
	for pid: String in [_pid, friend]:
		for what: String in ["folha", "registro", "pulsos", "placas"]:
			_bell.discover(pid, what)
		_quests._quests_of(pid)[BELL_QUEST] = {"step": 0, "done": false}
		_quests._on_expedition_completed(pid, "masmorra_mago")
	room.go(CHURCH, [152, 80])
	await _until(func() -> bool: return _room_of(friend) == CHURCH, "o amigo no altar")
	await _wait(0.5)
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("mark", "") == "altar")[0])
	await _until(func() -> bool: return _quests.is_done(friend, BELL_QUEST) and _quests.is_done(_pid, BELL_QUEST), "os dois terminaram")
	for pid: String in [_pid, friend]:
		var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
		_check(sheet.journal.memories.filter(func(m: Dictionary) -> bool: return m.id == BELL_QUEST).size() == 1, "recompensa repetida")
		_check(sheet.identity.get("stole", false), "faltou a estola")
	await _wait(0.5)
	await _photo("sino_dupla")
	# O amigo começa a ordem, a conexão cai e a vez fica livre.
	room.go("cripta_igreja", [104, 118])
	await _until(func() -> bool: return _bell.holder() == friend, "o amigo pisou de novo")
	await _until(func() -> bool: return _network.friend() == "", "a conexão do amigo caiu")
	await _wait(0.5)
	_check(_room_of(friend) == "" and _bell.holder() == "", "a queda prendeu as placas")
	_check(GameSession.submit_intent("bell.touch", {"plate": 0}).ok, "a vez não voltou")
	await _until(func() -> bool: return _world.player_ids().size() == 2 and not _world.waiting(), "o amigo voltou ao mundo")
	_check(_quests.is_done(friend, BELL_QUEST), "o amigo perdeu a missão")
	room.leave()
	await _wait(2.0)
	_check(_world.near_place(_pid) == CHURCH and _scene().inventory == null, "não voltei para a clareira")


func _church_friend(host: String) -> void:
	await _until(func() -> bool: return _bell.found(_pid, "chegada"), "o sino da chegada")
	await _until(func() -> bool: return _scene()._target().get("spot", {}).get("id", "") == "davi_no_acampamento", "Davi ao lado")
	await _until(func() -> bool: return not _scene()._is_busy(), "tela livre")
	_scene()._talk_to("davi")
	await _until(func() -> bool: return _scene().dialogue != null, "Davi respondeu")
	_scene().choose(0)
	await _until(func() -> bool: return _bell.found(_pid, "folha"), "a folha chegou")
	_scene()._close_dialogue()
	await _until(func() -> bool: return _scene()._target().get("spot", {}).get("id", "") == "flor_da_lagoa", "a lagoa ao lado")
	_check(not _scene()._people["davi_no_acampamento"].visible, "Davi ainda está no acampamento")
	_scene()._show_pulses()
	await _until(func() -> bool: return _bell.found(_pid, "pulsos"), "os pulsos valeram")
	_scene().inventory.close()
	await _until(func() -> bool: return _world.near_place(_pid) == CHURCH and not _scene()._is_busy(), "porta da igreja")
	_scene().enter_place(CHURCH)
	var room: RoomPanel = _scene().inventory
	await _until(func() -> bool: return _room_of(_pid) == CHURCH, "entrei na nave")
	room.go("enfermaria_igreja", [26, 78])
	await _until(func() -> bool: return _room_of(_pid) == "enfermaria_igreja", "enfermaria")
	_check(room._pieces.any(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "davi"), "Davi não está na cama")
	await _until(func() -> bool: return _room_of(host) == "arquivo_igreja", "o anfitrião no arquivo")
	room.go(CHURCH, [278, 78])
	await _until(func() -> bool: return _room_of(host) == "cripta_igreja", "o anfitrião desceu")
	room.go("cripta_igreja", [36, 82])
	await _until(func() -> bool: return _room_of(_pid) == "cripta_igreja", "desci também")
	var order: Array = _bell.sequence()
	await _step_on(room, order[0])
	await _wait(1.5)  # tempo de o anfitrião tentar entrar no meio
	for i in range(1, order.size()):
		await _step_on(room, order[i])
	await _until(func() -> bool: return _bell.found(_pid, "placas"), "as placas valeram")
	await _wait(0.4)
	await _photo("cripta_dupla")
	_check(room._pieces.any(func(p: Dictionary) -> bool: return p.item.label == "Mural dos três arcos"), "o mural não apareceu")
	await _until(func() -> bool: return _bell.wanted(_pid) == "altar", "falta só o altar")
	room.go(CHURCH, [152, 80])
	await _until(func() -> bool: return _room_of(_pid) == CHURCH, "nave")
	# Dois toques seguidos: a recompensa sai uma vez.
	var altar: Dictionary = room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("mark", "") == "altar")[0]
	room.use(altar)
	room.use(altar)
	await _until(func() -> bool: return _quests.is_done(_pid, BELL_QUEST), "terminei a missão")
	await _until(func() -> bool: return _room_of(host) == "cripta_igreja", "o anfitrião desceu de novo")
	room.go("cripta_igreja", [36, 82])
	await _until(func() -> bool: return _room_of(_pid) == "cripta_igreja", "cripta de novo")
	await _step_on(room, order[0])
	await _wait(1.0)
	_network.close()
	await _until(_is_in_lobby, "caí da sala")
	await _wait(1.0)
	while _network.state != _network.State.ONLINE:
		_scene().join_room("127.0.0.1")
		await _settled("voltando à sala")
		await _wait(0.3)
	_go_through_portal()
	await _settled("voltei")
	await _until(_is_playing_in.bind("vila"), "Igarasselva de novo")
	_check(_quests.is_done(_pid, BELL_QUEST) and _world.map.region_id == "igarasselva", "voltei sem a missão")


func _step_on(room: RoomPanel, plate: int) -> void:
	var before: int = _bell.plate.n
	var piece: Dictionary = room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("plate", -1) == plate)[0]
	room.me = room._inside(Vector2(piece.item.at[0], piece.item.at[1] + 6))
	await _wait(0.5)
	room.use(piece)
	await _until(func() -> bool: return int(_bell.plate.n) != before, "a placa respondeu")


## Os dois dentro do mesmo cômodo: corpo, pet, passos e o jogo de cada um.
func _meet(place: String, friend: String) -> void:
	var is_host: bool = _role.ends_with("_anfitriao")
	await _until(func() -> bool: return not _scene()._is_busy(), "tela livre")
	_scene().enter_place(place)
	var room: RoomPanel = _scene().inventory
	await _until(func() -> bool: return room._guests.has(friend), "o amigo apareceu no salão")
	_check(room._guests[friend].pet != null, "o pet do amigo não entrou")
	var spot := Vector2(110, 100) if is_host else Vector2(190, 100)
	var other := Vector2(190, 100) if is_host else Vector2(110, 100)
	room._goal = spot
	await _until(func() -> bool: return room._guests[friend].at.distance_to(other) < 3.0, "o amigo andou")
	await _wait(0.5)
	_check(not _scene()._friends[friend].visible, "o amigo continua na rua")
	await _photo("salao_dupla")
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == "maquina")[1 if is_host else 5])
	await _until(func() -> bool: return ModuleRegistry.get_module("scenery").inside.get(friend, {}).get("game", "") != "", "o amigo joga")
	await _wait(0.5)
	room.close()
	await _wait(0.3 if is_host else 1.0)
	await _photo("salao_jogando")


func _is_playing_in(area: String) -> bool:
	return _world.map != null and _world.map.area == area and not Transitions.busy and not _world.waiting() \
		and _scene()._drawn_map == _world.map


func _is_in_lobby() -> bool:
	return _scene() != null and _scene().scene_file_path == LoadingJobs.LOBBY and not Transitions.busy


## Espera a faixa ficar sozinha, ou o silêncio se for "".
func _heard(id: String, what: String) -> void:
	await _until(func() -> bool:
		var voices: Dictionary = MusicManager._voices
		var on := voices.keys().filter(func(v: String) -> bool: return not voices[v].player.stream_paused)
		return MusicManager.track == id and on == ([] if id == "" else [id]) and (id == "" or voices[id].level >= 1.0),
		"música: %s em %s" % [id if id != "" else "silêncio", what])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	set_process(false)
	for i in 3:
		await get_tree().process_frame
	Node.print_orphan_nodes()
	for problem in _problems:
		printerr("TRANSICOES FALHA: " + problem)
	print("TRANSICOES %s: %s, %d trocas" % [_role, "OK" if _problems.is_empty() else "FALHOU", _count])
	get_tree().quit(0 if _problems.is_empty() else 1)
