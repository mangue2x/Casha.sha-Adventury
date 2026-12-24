extends "res://tests/transicoes.gd"
## O jogo vai para segundo plano e volta, com dedos de verdade na tela: andando,
## atacando, numa conversa, dentro de uma sala, no salão e durante uma troca. O
## toque de soltar se perde de propósito, como acontece no celular. Uso:
##   godot --headless --path . res://tests/segundo_plano.tscn -- --papel=fundo --toque
##   ... --papel=fundo_luta --toque
##   ... --papel=fundo_anfitriao e, em outro processo com outra pasta de saves,
##   ... --papel=fundo_amigo, os dois com --toque

const LEFT := Vector2(110, 250)  # onde o polegar esquerdo encosta
const STEP := Vector2(44, 0)
const ROOM := "arcade_igarasselva"


func _at(point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * point


func _touch(finger: int, point: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = _at(point)
	e.pressed = down
	Input.parse_input_event(e)


func _drag(finger: int, point: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = _at(point)
	Input.parse_input_event(e)


func _frames(count := 3) -> void:
	for i in count:
		await get_tree().process_frame


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Um passo que não acontece é falha, e o roteiro segue.
func _soon(done: Callable, what: String) -> void:
	_waiting = what
	for i in 300:
		if done.call():
			return
		await get_tree().process_frame
	_check(false, "não aconteceu: " + what)


func _hold_stick(finger := 0) -> void:
	_touch(finger, LEFT, true)
	await _frames(2)
	_drag(finger, LEFT + STEP)
	await _frames(2)


func _middle(b: TouchScreenButton) -> Vector2:
	return b.get_global_transform_with_canvas() * (b.texture_normal.get_size() / 2.0)


## Toque inteiro num botão comum, pelo caminho da interface.
func _tap_button(b: Button, finger := 0) -> void:
	var point: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2.0)
	_touch(finger, point, true)
	await _frames()
	_touch(finger, point, false)
	await _frames()


func _send(notes: Array) -> void:
	for n: int in notes:
		get_tree().notification(n)


## A ordem do Android: perde o foco, para, volta, ganha o foco.
func _background() -> void:
	_send([NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED])
	_send([NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN])
	await _frames(4)


func _is_released(stick: TouchStick, moment: String) -> void:
	_check(stick.direction == Vector2.ZERO and stick._finger == -1, "analógico preso: " + moment)
	for action in InputMap.get_actions():
		_check(not Input.is_action_pressed(action), "ação %s presa: %s" % [action, moment])


## A pausa está na tela, é uma só, e o toque em Continuar devolve os comandos.
func _continue(moment: String, finger := 0) -> void:
	var v := _scene()
	_check(v.menu != null and v.menu.is_inside_tree(), "sem tela de pausa: " + moment)
	if v.menu == null:
		return
	_check(v.get_children().filter(func(n: Node) -> bool: return n is GameMenu).size() == 1, "pausa repetida: " + moment)
	await _pause(0.25)  # a tela termina de entrar
	await _tap_button(v.menu.find_child("continuar", true, false), finger)
	await _soon(func() -> bool: return v.menu == null, "continuou: " + moment)
	_check(v.blocks().is_empty(), "ficou preso por %s: %s" % [v.blocks(), moment])
	_check(v._touch.visible, "sem controles: " + moment)


## Anda com o dedo e confere que saiu do lugar e que parou ao soltar.
func _walks(moment: String, finger := 0) -> void:
	var v := _scene()
	_open_spot()
	var from: Vector2 = _world.actor(_pid).position
	await _hold_stick(finger)
	_check(v._stick.direction.x > 0.5, "o analógico não respondeu: " + moment)
	await _pause(0.25)
	_check(_world.actor(_pid).position.distance_to(from) > 4.0, "não andou: " + moment)
	_touch(finger, LEFT + STEP, false)
	await _frames(3)
	from = _world.actor(_pid).position
	await _frames(8)
	_check(_world.actor(_pid).position.distance_to(from) < 1.0, "não parou ao soltar: " + moment)
	_drag(finger, LEFT - STEP)  # um arrasto atrasado não vale
	await _frames(2)
	_is_released(v._stick, moment)


## Chão livre à direita, para o passo não bater em nada.
func _open_spot() -> void:
	var start: Vector2i = VillageMap.cell_of(_world.actor(_pid).position)
	for reach in 16:
		for dx in range(-reach, reach + 1):
			for dy in range(-reach, reach + 1):
				var cell: Vector2i = start + Vector2i(dx, dy)
				if range(-1, 5).all(func(i: int) -> bool: return _world.map.is_free(cell + Vector2i(i, 0))):
					_world.actor(_pid).position = VillageMap.center_of(cell)
					return
	_check(false, "nenhum chão livre")


func _enter(try_lobby: bool) -> void:
	_check(not Shortcuts.visible(), "rode com --toque")
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	if try_lobby:
		await _lobby()
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _scene().inventory is MasterPanel, "escolha da classe")
	# A tela que já estava aberta fica, sem outra por cima.
	await _background()
	_check(_scene().inventory is MasterPanel and _scene().menu == null, "a pausa cobriu a escolha da classe")
	_scene().inventory.choose("lutador")
	await _frames()
	_open_spot()


## Salão, vila, conversa e sala.
func _play_fundo() -> void:
	await _enter(true)
	await _walking()
	await _talking()
	await _typing()
	await _indoors()
	await _choosing()


## Luta, trocas de mapa e 20 saídas seguidas.
func _play_fundo_luta() -> void:
	await _enter(false)
	await _leave_by("arredores")
	_open_spot()
	await _fighting()
	await _gamepad()
	await _changing()
	await _many_times()


func _lobby() -> void:
	var lobby := _scene()
	await _photo("salao")
	var from: Vector2 = lobby.player_pos
	await _hold_stick()
	await _pause(0.2)
	_check(lobby.player_pos.x > from.x + 4.0, "o analógico não anda no salão")
	_send([NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED])
	from = lobby.player_pos
	await _frames(6)
	_check(lobby.player_pos == from, "andou no salão fora da tela")
	_send([NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN])
	await _frames()
	_is_released(lobby.controls.stick, "salão")
	await _hold_stick(1)
	_check(lobby.controls.stick.direction.x > 0.5, "o salão não aceitou outro dedo")
	_touch(1, LEFT, false)
	# Chegar perto não abre nada; o botão abre.
	lobby.player_pos = lobby.STATIONS[0].pos + Vector2(0, 26)
	await _frames(20)
	_check(lobby.popup == null, "encostar na estação abriu a tela")
	_touch(2, _middle(lobby.controls._use), true)
	await _frames()
	_touch(2, _middle(lobby.controls._use), false)
	await _frames()
	_check(lobby.popup != null, "o botão Usar não abriu a estação")
	_check(not lobby.controls.visible, "os controles ficaram por cima da tela")
	lobby.close_popup()
	await _frames(20)
	_check(lobby.popup == null and lobby.controls.visible, "a estação reabriu sozinha")


func _walking() -> void:
	var v := _scene()
	await _hold_stick()
	_check(v._stick.direction.x > 0.5, "o analógico não responde na vila")
	await _photo("vila")
	_check(not v._power.visible and v._action.visible, "o Poder ocupa a tela na vila")
	await _background()
	_is_released(v._stick, "andando")
	_check(v._sent_dir == Vector2.ZERO, "o mundo continuou recebendo a direção")
	await _pause(0.25)
	await _photo("pausado")
	await _continue("andando")
	await _walks("depois de andar")
	# Só a perda de foco (barra de notificações) solta tudo e não pausa.
	await _hold_stick()
	_send([NOTIFICATION_APPLICATION_FOCUS_OUT])
	await _frames()
	_is_released(v._stick, "barra de notificações")
	_send([NOTIFICATION_APPLICATION_FOCUS_IN])
	await _frames()
	_check(v.menu == null, "a barra de notificações abriu a pausa")
	await _walks("depois das notificações", 1)
	# Configurações por cima da pausa, e o sistema sai de novo.
	await _background()
	v.menu.open("configuracoes")
	await _background()
	_check(v.menu != null and v.menu.page != null, "a segunda saída fechou as configurações")
	v.menu.page.close()
	await _continue("configurações")
	# Sem pausa automática, os comandos voltam direto.
	Settings.put("pause_on_leave", false)
	await _hold_stick()
	await _background()
	_check(v.menu == null and v.blocks().is_empty(), "bloqueio sem pausa: %s" % [v.blocks()])
	await _walks("sem pausa automática")
	Settings.put("pause_on_leave", true)


func _talking() -> void:
	var v := _scene()
	v._open_panel("Placa", "Texto de teste.", [["Sair", v._close_dialogue]])
	await _frames()
	await _hold_stick()
	_check(v._stick.direction == Vector2.ZERO, "andou durante a conversa")
	_touch(0, LEFT, false)
	await _background()
	_check(v.dialogue != null and v.menu == null, "a conversa não ficou na tela")
	v._close_dialogue()
	await _frames()
	_check(v.blocks().is_empty(), "preso depois da conversa: %s" % [v.blocks()])
	await _walks("depois da conversa")


## O primeiro toque completa a fala, mesmo em cima da resposta; só o segundo responde.
func _typing() -> void:
	var v := _scene()
	var chosen := [0]
	Settings.put("text_speed", 3)  # devagar, para a fala não acabar sozinha num aparelho lento
	var body := "Uma fala comprida, que demora um pouco para aparecer inteira na caixa. " + str(Time.get_ticks_usec())
	v._open_panel("Placa", body, [["Sair", func() -> void: chosen[0] += 1]])
	await _frames(4)
	var typed: TypedText = v.dialogue.find_children("*", "TypedText", true, false)[0]
	var answer: Button = v.dialogue.find_children("*", "Button", true, false)[0]
	_check(typed.typing and answer.modulate.a == 0.0, "a fala não aparece aos poucos")
	var at := answer.get_global_transform_with_canvas() * (answer.size / 2.0)
	for turn: int in 2:
		_touch(3, at, true)
		await _frames(2)
		_touch(3, at, false)
		await _frames(2)
		_check(not typed.typing and chosen[0] == turn, "toque %d: respondeu %d vezes" % [turn + 1, chosen[0]])
		await get_tree().create_timer(TypedText.GUARD + 0.1).timeout
	v._open_panel("Placa", body, [["Sair", v._close_dialogue]])
	await _frames(2)
	_check(not v.dialogue.find_children("*", "TypedText", true, false)[0].typing, "a fala já lida aparece aos poucos de novo")
	Settings.put("text_speed", 2)
	v._close_dialogue()
	await _frames()


func _indoors() -> void:
	var v := _scene()
	v.open_room(ROOM)
	await _frames(20)
	var room: RoomPanel = v.inventory
	var stick := room._controls.stick
	_check(stick.home() == v._stick.home(), "o analógico mudou de lugar ao entrar")
	_check(_middle(room._controls._use).distance_to(_middle(v._action)) < 1.0, "o botão mudou de lugar ao entrar")
	await _photo("sala")
	var from := room.me
	await _hold_stick()
	await _pause(0.3)
	_check(room.me.x > from.x + 4.0, "o analógico não anda na sala")
	await _background()
	_is_released(stick, "sala")
	from = room.me
	await _frames(6)
	_check(room.me == from and v.menu == null and v.inventory == room, "a sala não esperou parada")
	# Encostar não abre; o botão abre; fechar não reabre.
	var piece: Dictionary = room._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == "maquina")[0]
	room.me = room._inside(Vector2(piece.item.at[0], piece.item.at[1] + 6))
	await _pause(0.4)
	_check(room.child == null, "encostar abriu a tela")
	await _photo("sala_perto")
	_touch(1, _middle(room._controls._use), true)
	await _frames()
	_touch(1, _middle(room._controls._use), false)
	await _frames()
	_check(room.child != null, "o botão Usar não abriu a máquina")
	_check(not room._controls.visible, "controles por cima da máquina")
	if room.child != null:
		room.child.close()
	await _frames(20)
	_check(room.child == null and room._controls.visible, "a máquina reabriu sozinha")
	await _hold_stick()
	_check(stick.direction.x > 0.5, "não andou depois de fechar")
	_touch(0, LEFT, false)
	await _frames()
	room.leave()
	await _frames(20)
	_check(v.inventory == null and v.blocks().is_empty(), "preso depois da sala: %s" % [v.blocks()])
	await _walks("depois da sala")


func _fighting() -> void:
	var v := _scene()
	await _hold_stick()
	_touch(1, _middle(v._action), true)
	await _frames()
	_check(v._stick.direction.x > 0.5 and Input.is_action_pressed("attack"), "andar e atacar ao mesmo tempo")
	_check(v._sent_attack, "o ataque não saiu")
	await _photo("luta")
	await _background()
	_is_released(v._stick, "atacando")
	_check(not v._action.is_pressed() and not v._sent_attack, "o ataque ficou preso")
	await _continue("atacando")
	# Sem pausa, o dedo que já encosta no botão ao voltar não ataca.
	Settings.put("pause_on_leave", false)
	await _background()
	_open_spot()
	_touch(1, _middle(v._action), true)
	await _pause(0.6)
	_check(not v._sent_attack, "o primeiro toque depois da volta atacou")
	_touch(1, _middle(v._action), false)
	await _frames()
	_touch(1, _middle(v._action), true)
	await _frames()
	_check(v._sent_attack, "o ataque não voltou")
	_touch(1, _middle(v._action), false)
	await _frames()
	_check(not v._sent_attack, "o ataque não parou ao soltar")
	Settings.put("pause_on_leave", true)
	await _walks("depois do ataque", 1)


## O sistema tira o jogo da tela no meio da troca de mapa.
func _changing() -> void:
	for wait: int in [0, 5, 20, 40]:
		var to := "vila" if _world.map.area == "arredores" else "arredores"
		_world.travel_to(to)
		await _frames(wait + 1)
		await _background()
		await _settled("troca, saída no quadro %d" % wait)
		await _soon(func() -> bool: return _scene().menu != null, "a pausa veio depois da troca")
		_check(_world.map.area == to, "a troca não chegou")
		await _continue("troca")
		await _walks("depois da troca")


## Dois alvos à mesma distância: vale quem está à frente, e ele não fica trocando.
func _choosing() -> void:
	var v := _scene()
	var a: Dictionary = _world.actor(_pid)
	a.facing = "right"
	v._aimed = ""
	_check(v._pull("a", a.position + Vector2(16, 0)) < v._pull("b", a.position + Vector2(-16, 0)), "quem está à frente não ganhou")
	v._aimed = "b"
	a.facing = "up"
	_check(v._pull("b", a.position + Vector2(-16, 0)) < v._pull("a", a.position + Vector2(14, 0)), "o alvo trocou por quase nada")
	# A mestra e o boneco ao lado dela: cada um se escolhe olhando para ele.
	var teacher: Vector2 = VillageMap.center_of(_world.map.npcs["vo_mulesta"])
	var straws: Array = v._dummies.keys().map(func(d: Sprite2D) -> Vector2: return d.position + Vector2(8, -8))
	straws.sort_custom(func(one: Vector2, two: Vector2) -> bool: return one.distance_to(teacher) < two.distance_to(teacher))
	var straw: Vector2 = straws[0]
	print("mestra ", teacher, " boneco ", straw)
	a.position = (straw + teacher) / 2.0 + Vector2(0, 12)
	for turn: Array in [[teacher, "vo_mulesta"], [straw, "treino"]]:
		v._aimed = ""
		a.facing = "right" if turn[0].x > a.position.x else "left"
		_check(v._target().get("id", "") == turn[1], "olhando para %s, o alvo foi %s" % [turn[1], v._target().get("id", "")])
	v._aimed = ""
	for npc: String in _world.map.npcs:
		if v.residents.walking(npc):
			continue
		a.position = VillageMap.center_of(_world.map.npcs[npc]) + Vector2(0, 14)
		a.facing = "up"
		await _pause(0.6)
		_check(v.dialogue == null and v.inventory == null, "encostar em %s abriu uma tela" % npc)
		if v._target().get("id", "") == npc:
			_check(v._aim.visible and v._aim.kind == "fala", "sem balão sobre " + npc)
			_check((v._action.get_child(0) as Label).text == "Falar", "o botão não diz Falar")
			await _photo("morador")
			return
	_check(false, "nenhum morador ficou ao alcance")


## O direcional do controle físico anda como o de toque.
func _gamepad() -> void:
	_open_spot()
	for value: float in [1.0, 0.0]:
		var push := InputEventJoypadMotion.new()
		push.axis = JOY_AXIS_LEFT_X
		push.axis_value = value
		Input.parse_input_event(push)
		await _frames(4)
		_check((_scene()._sent_dir.x > 0.5) == (value > 0.5), "o controle físico não anda ou não para")


func _many_times() -> void:
	for i in 20:
		await _hold_stick(i % 3)
		await _background()
		_is_released(_scene()._stick, "vez %d" % (i + 1))
		await _continue("vez %d" % (i + 1), (i + 1) % 3)
	await _walks("depois de 20 saídas")
	# Um bloqueio sem tela, a causa do travamento antigo, se desfaz sozinho.
	_scene().menu = GameMenu.create(func() -> Dictionary: return {})
	await _frames()
	_check(_scene().blocks().is_empty(), "um bloqueio sem tela continuou valendo")


# --- Em dupla: o aparelho do amigo congela de verdade


const FROZEN_MS := 2500


func _play_fundo_anfitriao() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	var cid: String = ModuleRegistry.get_module("save").campaign.campaign_id
	await _create("clt", "Zefa")
	_scene().host_room(cid)
	await _settled("sala aberta")
	_go_through_portal()
	await _settled("vila")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo entrou no mundo")
	var friend: String = _network.friend()
	for turn in 2:
		await _until(func() -> bool: return _world.actor(friend).get("dir", Vector2.ZERO) != Vector2.ZERO, "o amigo anda")
		var start := Time.get_ticks_msec()
		await _until(func() -> bool: return _world.actor(friend).get("dir", Vector2.ZERO) == Vector2.ZERO, "o amigo parou")
		_check(Time.get_ticks_msec() - start < FROZEN_MS - 700, "o amigo seguiu andando com o aparelho fora do jogo")
		_check(not _combat.player(friend).attacking, "o amigo seguiu atacando com o aparelho fora do jogo")
	await _until(func() -> bool: return _network.friend() == "", "o amigo caiu")
	_check(_world.player_ids().size() == 1, "quem caiu ficou parado no mundo")
	await _until(func() -> bool: return _network.friend() == friend and _world.player_ids().size() == 2, "o amigo voltou")
	await _until(func() -> bool: return _network.friend() == "", "o amigo saiu")


func _play_fundo_amigo() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:  # o anfitrião ainda não abriu
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")
	await _create("crianca", "Tonha")
	await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
	_go_through_portal()
	await _settled("entrei")
	await _soon(func() -> bool: return _scene().inventory is MasterPanel, "escolha da classe")
	_scene().inventory.choose("lutador")
	await _soon(func() -> bool: return _scene().inventory == null, "classe escolhida")
	await _wait(0.5)
	var v := _scene()
	for turn in 2:
		await _hold_stick()
		_touch(1, _middle(v._action), true)
		await _wait(0.4)
		_send([NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED])
		OS.delay_msec(FROZEN_MS)  # nada roda, nem a rede
		_send([NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN])
		await _frames(4)
		_is_released(v._stick, "em dupla")
		_check(v.menu == null and v.blocks().is_empty(), "em dupla ficou preso: %s" % [v.blocks()])
		_check(_network.state == _network.State.ONLINE, "caiu da sala")
		await _wait(0.6)
	_check(_world.player_ids().size() == 2, "personagem repetido ou perdido")
	await _reconnect()


## A conexão cai de verdade: a tela oferece voltar, e o mesmo personagem volta ao mundo.
func _reconnect() -> void:
	var pid := GameSession.local_player_id
	var before: Dictionary = ModuleRegistry.get_module("character").sheet(pid).duplicate(true)
	_network._peer.close()
	await _soon(func() -> bool: return _network.state == _network.State.OFF, "queda percebida")
	await _settled("de volta à abertura")
	var retry: Array = _scene().find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == "Tentar reconectar" and not b.is_queued_for_deletion())
	_check(retry.size() == 1, "sem Tentar reconectar depois da queda")
	if retry.is_empty():
		return
	await _wait(1.0)
	retry[0].pressed.emit()
	await _settled("reconectando")
	_check(_network.state == _network.State.ONLINE, "não reconectou: " + _network.message)
	_check(_scene().lobby, "não voltou ao salão")
	await _until(func() -> bool: return _world.map != null, "o mundo chegou de novo")
	_go_through_portal()
	await _settled("de volta ao mundo")
	var after: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	for key: String in ["identity", "progression", "inventory"]:
		_check(after.get(key) == before.get(key), "%s mudou na volta" % key)
	_check(_world.player_ids().size() == 2 and _world.player_ids().count(pid) == 1, "personagem repetido na volta: %s" % [_world.player_ids()])
	await _wait(1.0)
