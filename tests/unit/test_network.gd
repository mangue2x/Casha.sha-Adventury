extends TestCase
## Módulo 02: sala em rede local, com conexões de verdade em 127.0.0.1.

const WAIT_MS := 60000   # espera máxima por uma etapa do segundo jogo

var _host_scene: Node = null


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _net() -> GameModule:
	return _mod("network")


## Abre a sala com uma campanha nova e o personagem do host pronto.
func _open_room() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	check(_mod("save").new_campaign().ok, "campanha")
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa"}).ok, "ritual")
	_find_port()
	check_eq(_net().host(), OK, "sala")
	check_eq(GameSession.mode, GameSession.Mode.HOST)


## Uma porta livre só deste teste. O segundo jogo a recebe pelo ambiente.
func _find_port() -> void:
	for i in 50:
		_net().port = randi_range(20000, 45000)
		var probe := PacketPeerUDP.new()
		if probe.bind(_net().port) == OK:
			probe.close()
			break
	OS.set_environment("CASHA_PORTA", str(_net().port))


func _close_room() -> void:
	_net().close()
	_mod("save").close_campaign()
	check_eq(GameSession.mode, GameSession.Mode.SOLO)


## Conexão crua, sem as regras do cliente, para testar o que o host aceita.
func _connect() -> ENetMultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	check_eq(peer.create_client("127.0.0.1", _net().port), OK)
	for i in 200:
		_pump([peer])
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
	check_eq(peer.get_connection_status(), MultiplayerPeer.CONNECTION_CONNECTED, "não conectou")
	return peer


func _pump(peers: Array, times := 1) -> void:
	for i in times:
		for peer: ENetMultiplayerPeer in peers:
			if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
				peer.poll()
		_net().poll(0.005)
		OS.delay_msec(5)


func _send(peer: ENetMultiplayerPeer, data: Variant) -> void:
	peer.set_target_peer(1)
	peer.put_packet(var_to_bytes(data))


func _receive(peer: ENetMultiplayerPeer) -> Array:
	_pump([peer], 20)
	var out: Array = []
	while peer.get_available_packet_count() > 0:
		out.append(bytes_to_var(peer.get_packet()))
	return out


func _of(packets: Array, type: String) -> Array:
	return packets.filter(func(p: Dictionary) -> bool: return p.t == type)


func _hello(pid: String) -> Dictionary:
	return {"t": "hello", "game": Schema.GAME_VERSION, "proto": Schema.PROTOCOL_VERSION,
		"gen": Schema.GENERATOR_VERSION, "player_id": pid}


func test_room_accepts_four_friends_and_keeps_the_character() -> void:
	_open_room()
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var peer := _connect()
	_send(peer, _hello(pid))
	var packets := _receive(peer)
	check_eq(_of(packets, "welcome").size(), 1, "sem boas-vindas")
	check_eq(_of(packets, "sheet").size(), 2, "faltou ficha")
	check_eq(_net().friend(), pid)
	# Tenta agir em nome do host: quem vale é a conexão.
	_send(peer, {"t": "intent", "intent": Intent.make("character.perform_ritual", GameSession.local_player_id, 1, {"name": "Tonho"})})
	packets = _receive(peer)
	check(_of(packets, "result").size() == 1 and _of(packets, "result")[0].result.ok, "ritual do amigo")
	check_eq(_mod("character").sheet(pid).identity.name, "Tonho")
	check_eq(_mod("character").sheet(GameSession.local_player_id).identity.name, "Zefa", "host foi alterado")

	# Cabem mais três, cada um com a própria lista de personagens liberados.
	var lineages: Array = DataRegistry.list_ids("lineages")
	Roster.everyone = false  # aqui vale a lista que cada aparelho mandou
	var more: Array = []
	var pids: Array = [pid]
	for i in 3:
		check(_net().has_place(), "sem vaga com %d na sala" % (i + 2))
		pids.append(Ids.new_id(Ids.PREFIX_PLAYER))
		more.append(_connect())
		_send(more[i], _hello(pids[-1]).merged({"characters": [lineages[i], "não existe"]}))
		check_eq(_of(_receive(more[i]), "welcome").size(), 1, "amigo %d não entrou" % (i + 2))
	check_eq(_net().friends(), pids)
	check(not _net().has_place(), "sobrou vaga com cinco")
	for i in 3:
		check_eq(_mod("character").roster(pids[i + 1]), [lineages[i]], "lista de personagens do amigo")
		var other: String = lineages[(i + 1) % 3]
		for order: Array in [[1, other, false], [2, lineages[i], true]]:
			_send(more[i], {"t": "intent", "intent": Intent.make("character.perform_ritual", pids[i + 1], order[0], {"name": "Amigo", "lineage": order[1]})})
			check_eq(_of(_receive(more[i]), "result").map(func(p: Dictionary) -> bool: return p.result.ok), [order[2]], "ritual de %s" % order[1])
	Roster.everyone = true
	var told := _of(_receive(peer), "room")
	check(not told.is_empty() and told[-1].players == [GameSession.local_player_id] + pids, "o primeiro amigo não soube dos outros")
	check(_net().quality().has("level"), "conexão com cinco")

	var sixth := _connect()
	_send(sixth, _hello(Ids.new_id(Ids.PREFIX_PLAYER)))
	var refused := _of(_receive(sixth), "refuse")
	check(refused.size() == 1 and refused[0].reason == "full", "sexto jogador entrou")
	sixth.close()
	for other: ENetMultiplayerPeer in more:
		other.close()
	_pump([peer], 40)
	check_eq(_net().friends(), [pid], "quem saiu continua na sala")
	told = _of(_receive(peer), "room")
	check(not told.is_empty() and told[-1].players == [GameSession.local_player_id, pid], "a saída não chegou ao amigo")

	# Cai e volta: mesmo personagem, e a contagem de intenções recomeça.
	peer.close()
	_pump([], 40)
	check_eq(_net().friend(), "", "host não percebeu a saída")
	_mod("character")._sheets.erase(pid)
	peer = _connect()
	_send(peer, _hello(pid))
	_receive(peer)
	check_eq(_mod("character").sheet(pid).get("identity", {}).get("name"), "Tonho", "personagem não voltou")
	_send(peer, {"t": "intent", "intent": Intent.make("combat.swap", pid, 1)})
	var again := _of(_receive(peer), "result")
	check(again.size() == 1 and again[0].result.ok, "intenção recusada depois de voltar")
	peer.close()
	_close_room()


## O amigo evolui pela rede: o host decide, e a ficha nova volta para ele.
func test_friend_evolves_through_the_host() -> void:
	_open_room()
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var peer := _connect()
	_send(peer, _hello(pid))
	_receive(peer)
	_send(peer, {"t": "intent", "intent": Intent.make("character.perform_ritual", pid, 1, {"name": "Tonho"})})
	_receive(peer)
	var progression: Dictionary = _mod("character").sheet(pid).get("progression", {})
	progression["level"] = 5
	Evolution.sync(progression)
	for seq in [2, 3]:  # toque duplo
		_send(peer, {"t": "intent", "intent": Intent.make("character.evolve", pid, seq, {"upgrade": "abre_alas", "level": 1})})
	var packets: Array = []
	for i in 4:
		packets.append_array(_receive(peer))
	var results := _of(packets, "result").map(func(p: Dictionary) -> bool: return p.result.ok)
	check_eq(results, [true, false], "só o primeiro toque vale")
	check_eq(progression.skills, {"points": 0, "levels": {"abre_alas": 1}})
	check(_of(packets, "sheet").any(func(p: Dictionary) -> bool: return "abre_alas" in str(p)), "a ficha nova não voltou")
	peer.close()
	_close_room()


func test_friend_dresses_through_the_host() -> void:
	_open_room()
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var peer := _connect()
	_send(peer, _hello(pid))
	_receive(peer)
	var look: Dictionary = CasualShelf.samples()[0].camadas
	_send(peer, {"t": "intent", "intent": Intent.make("character.perform_ritual", pid, 1, {"name": "Tonho"})})
	_receive(peer)
	_send(peer, {"t": "intent", "intent": Intent.make("character.set_casual", pid, 2, {"look": look.merged({"Camisa": "../../x"}, true)})})
	_send(peer, {"t": "intent", "intent": Intent.make("character.set_casual", pid, 3, {"look": look})})
	var packets: Array = []
	for i in 4:
		packets.append_array(_receive(peer))
	check_eq(_of(packets, "result").map(func(p: Dictionary) -> bool: return p.result.ok), [false, true], "o anfitrião não conferiu a roupa")
	check(_of(packets, "sheet").any(func(p: Dictionary) -> bool: return p.sheet.player_id == pid and Casual.worn(p.sheet.identity) == look),
		"a roupa não voltou para o amigo")
	check(not _mod("character").sheet(GameSession.local_player_id).identity.has("casual"), "vestiu o anfitrião")
	_send(peer, {"t": "intent", "intent": Intent.make("character.dress_friend", pid, 4, {"friend": "ze", "look": look})})
	check_eq(_of(_receive(peer), "result").map(func(p: Dictionary) -> String: return p.result.get("error", "")), ["not_host"])
	# A roupa do anfitrião também chega ao amigo.
	GameSession.submit_intent("character.set_casual", {"look": look})
	packets = []
	for i in 4:
		packets.append_array(_receive(peer))
		_net().tick(1.0)
	packets.append_array(_receive(peer))
	check(_of(packets, "sheet").any(func(p: Dictionary) -> bool:
		return p.sheet.player_id == GameSession.local_player_id and Casual.worn(p.sheet.identity) == look), "o amigo não vê a roupa do anfitrião")
	peer.close()
	_close_room()


func test_room_refuses_strangers() -> void:
	_open_room()
	var mine := GameSession.local_player_id
	var old := _hello(Ids.new_id(Ids.PREFIX_PLAYER))
	old.game = "0.0.1"
	for entry: Array in [[_hello(mine), "already_here"], [_hello("../../x"), "already_here"], [old, "version"]]:
		var peer := _connect()
		_send(peer, entry[0])
		var refused := _of(_receive(peer), "refuse")
		check(refused.size() == 1 and refused[0].reason == entry[1], "esperado %s: %s" % [entry[1], refused])
		peer.close()
		_pump([], 10)
	# Lixo e intenções sem apresentação não derrubam nem mudam nada.
	var rude := _connect()
	for junk: Variant in [7, [], {"t": 3}, {"t": "intent", "intent": Intent.make("combat.swap", mine, 1)}, {"t": "hello", "player_id": 5}]:
		_send(rude, junk)
	check(_of(_receive(rude), "result").is_empty(), "aceitou sem apresentação")
	check_eq(_net().friend(), "")
	rude.close()
	_close_room()


func test_bad_address_is_refused() -> void:
	for address: String in ["", "casa", "192.168.0", "999.1.1.1"]:
		check(_net().join(address) != OK, "aceitou '%s'" % address)
	check(_net().message != "", "sem aviso")
	check_eq(_net().state, _net().State.OFF)
	_net().close()


## A troca vista por quem está do outro lado da conexão.
func test_friend_trades_over_the_network() -> void:
	_open_room()
	var host := GameSession.local_player_id
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var peer := _connect()
	_send(peer, _hello(pid))
	_receive(peer)
	var forge := _mod("forge")
	forge.deals.deal = {}
	_mod("world").enter_village(host, "ardor", 5)
	var seq := [0]
	var ask := func(type: String, payload := {}) -> Array:
		seq[0] += 1
		_send(peer, {"t": "intent", "intent": Intent.make(type, pid, seq[0], payload)})
		return _receive(peer)
	ask.call("character.perform_ritual", {"name": "Tonho"})
	ask.call("world.enter")
	_mod("world").actor(pid).position = _mod("world").actor(host).position + Vector2(12, 0)
	var w: Dictionary = forge.add_weapon(host, "rifle", "compra")
	_mod("character").add_coins(pid, 40)
	check(GameSession.submit_intent("trade.open").ok, "convite")
	var seen := _of(ask.call("trade.open"), "deal")
	check(not seen.is_empty() and seen[-1].deal.state == "aberta", "o amigo não viu a troca abrir")
	check(GameSession.submit_intent("trade.offer", {"weapons": [w.instance_id], "materials": {}, "coins": 0}).ok, "oferta")
	seen = _of(ask.call("trade.offer", {"weapons": [], "materials": {}, "coins": 40}), "deal")
	check(GameSession.submit_intent("trade.confirm", {"rev": forge.deals.deal.rev}).ok, "host confirma")
	var packets: Array = ask.call("trade.confirm", {"rev": forge.deals.deal.rev})
	var done := packets.map(func(p: Dictionary) -> String: return p.t)
	check(done.find("sheet") >= 0 and done.find("sheet") < done.find("deal"), "a ficha chega antes do aviso: " + str(done))
	check_eq(_of(packets, "deal")[-1].deal.state, "feita")
	var mine: Dictionary = _of(packets, "sheet").filter(func(p: Dictionary) -> bool: return p.sheet.player_id == pid)[-1].sheet
	check(mine.inventory.weapons.any(func(o: Dictionary) -> bool: return o.instance_id == w.instance_id), "a arma não chegou na ficha do amigo")
	check_eq([_mod("shops").coins(host), _mod("shops").coins(pid)], [40, 0])
	# Se o amigo cai no meio de outra troca, ela acaba e ninguém perde nada.
	GameSession.submit_intent("trade.open")
	ask.call("trade.open")
	GameSession.submit_intent("trade.offer", {"weapons": [], "materials": {}, "coins": 40})
	peer.close()
	_pump([], 40)
	forge.deals.refresh()
	check_eq([forge.deals.deal.state, _mod("shops").coins(host)], ["cancelada", 40])
	_mod("world").leave()
	_mod("combat").tick(0.0)
	forge.deals.deal = {}
	_close_room()


func test_fallen_friend_waits_for_help() -> void:
	var combat := _mod("combat")
	var world := _mod("world")
	var ids: Array[String] = []
	for name: String in ["Zefa", "Tonho"]:
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		ids.append(pid)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": name, "lineage": "clt"}), pid)
	world.enter_village(ids[0], "ardor", 5)
	world.travel_to("arredores")
	check(GameSession.receive_remote_intent(Intent.make("world.enter", ids[1], 2), ids[1]).ok, "amigo não entrou")
	combat.tick(0.05)
	combat.enemies.clear()
	combat._hurt_player(ids[0], 1, 1.0e6, "")
	check_eq(GameSession.receive_remote_intent(Intent.make("combat.recover", ids[0], 2), ids[0]).get("error"), "wait")
	check(GameSession.receive_remote_intent(Intent.make("combat.help", ids[1], 3, {"hold": true}), ids[1]).ok, "não ajudou")
	for i in 78:
		combat.tick(0.1)
	check(combat.player(ids[0]).down, "levantou antes de 8 s")
	for i in 3:
		combat.tick(0.1)
	check(not combat.player(ids[0]).down and combat.player(ids[0]).hp > 1.0, "não levantou")
	combat.player(ids[0]).grace = 0.0
	var calm: float = DownedSystem.rules().calm_px
	DownedSystem.rules().calm_px = 0  # sem criaturas por perto, a contagem pararia
	combat._hurt_player(ids[0], 1, 1.0e6, "")
	for i in 460:
		combat.tick(0.1)
	DownedSystem.rules().calm_px = calm
	check(combat.player(ids[0]).out, "sem resgate em 45 s, vira espectador")
	check_eq(GameSession.receive_remote_intent(Intent.make("combat.recover", ids[0], 3), ids[0]).get("error"), "wait")
	check_eq(world.map.area, "arredores", "levou o amigo embora")
	combat.player(ids[1]).grace = 0.0
	combat._hurt_player(ids[1], 1, 1.0e6, "")
	for i in 22:
		combat.tick(0.1)
	check_eq(world.map.area, "vila")
	check(not combat.player(ids[0]).down and not combat.player(ids[1]).down, "alguém ficou no chão")
	world.remove_actor(ids[1])
	combat.tick(0.05)
	check(combat.player(ids[1]).is_empty(), "quem saiu continua no combate")
	world.leave()
	combat.tick(0.05)
	_mod("character").unload_all()


## Dois jogos ligados de verdade: este é o anfitrião e o outro processo roda
## tests/lan_client.gd, com a própria pasta de save.
func test_two_games_play_together() -> void:
	var home: String = {"Linux": "XDG_DATA_HOME", "Windows": "APPDATA"}.get(OS.get_name(), "")
	if home == "":
		print("  (pulado: precisa de Linux ou Windows)")
		return
	_open_room()
	var pid := GameSession.local_player_id
	var combat := _mod("combat")
	var world := _mod("world")
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	_host_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(_host_scene)
	var old_home := OS.get_environment(home)
	OS.set_environment(home, OS.get_user_data_dir().path_join("amigo_%d" % Time.get_ticks_usec()))
	var game := OS.create_process(OS.get_executable_path(),
		["--headless", "--path", ProjectSettings.globalize_path("res://"), "res://tests/lan_client.tscn"])
	if old_home == "":
		OS.unset_environment(home)
	else:
		OS.set_environment(home, old_home)
	check(game > 0, "segundo jogo não abriu")

	check(_play_until(func() -> bool: return world.player_ids().size() == 2), "amigo não entrou no mundo")
	var friend: String = _net().friend()
	_play(0.5)
	check(_host_scene._friends.has(friend), "amigo não aparece na tela do anfitrião")
	world.place(friend, VillageMap.center_of(world.map.places[BarSite.PLACE]))
	check(_play_until(func() -> bool: return _mod("character").sheet(friend).journal.decisions.any(func(d: Dictionary) -> bool:
		return str(d.id).begins_with("seu_ednaldo/"))), "amigo não conversou no salão do Bora Bora")
	world.travel_to("arredores")
	combat.tick(0.0)
	var start: Vector2 = world.actor(friend).get("position", Vector2.ZERO)
	check(_play_until(func() -> bool: return world.actor(friend).get("position", start).distance_to(start) > 24.0), "amigo não andou")
	_play(0.5)
	combat.enemies.clear()
	var character := ModuleRegistry.get_module("character")
	character.sheet(friend).progression["coins"] = 500
	world.place(friend, VillageMap.center_of(world.map.places[BarSite.PLACE]))
	check(_play_until(func() -> bool: return int(character.sheet(friend).progression.coins) < 500), "amigo não comprou no Bora Bora")
	check(_play_until(func() -> bool: return not _mod("scenery").inside.has(friend)), "amigo não saiu do bar")
	world.travel_to("masmorra")
	_play(0.5)
	for room in (world.map as DungeonMap).rooms:
		if room.kind == "combate":
			world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
			break
	_play(1.5)
	combat.player(pid).grace = 0.0
	if world.player_ids().size() == 2:
		combat.player(friend).hp = 1.0e6
		world.place(friend, world.actor(pid).position)
		combat._hurt_player(pid, 1, 1.0e6, "")
	check(combat.player(pid).down, "anfitrião não caiu")
	check(_play_until(func() -> bool:
		if not combat.player(friend).is_empty():
			combat.player(friend).hp = 1.0e6
			combat.player(friend).max_hp = 1.0e6
			combat.player(friend).grace = 1.0  # um golpe interromperia a ajuda
		combat.downed.send_signal(pid, "socorro")  # quem ainda carrega o andar não viu a queda
		return not combat.player(pid).down), "amigo não ajudou")
	_play(0.5)
	_host_scene.free()
	_net().close()
	_mod("save").close_campaign()
	for i in 600:
		if not OS.is_process_running(game):
			break
		OS.delay_msec(50)
	check(not OS.is_process_running(game), "segundo jogo não fechou")
	check_eq(OS.get_process_exit_code(game), 0, "segundo jogo falhou, veja as linhas LAN")
	if OS.is_process_running(game):
		OS.kill(game)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.02):
		_net().poll(0.02)
		_host_scene._process(0.02)
		OS.delay_msec(20)


func _play_until(done: Callable) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < WAIT_MS:
		_play(0.1)
		if done.call():
			return true
	return false


## O estado do mundo cabe em pacotes que a rede não corta, mesmo com muita criatura,
## e o amigo remonta tudo igual.
func test_crowded_states_fit_the_network() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pids: Array = []
	for i in 2:
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		check(GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": "Zefa"}), pid).ok, "ritual")
		pids.append(pid)
	_mod("world").enter_village(pids[0], "ardor", 5)
	_mod("world").add_actor(pids[1])
	_mod("world").travel_to("arredores")
	var combat := _mod("combat")
	combat.tick(0.0)
	var kinds := DataRegistry.list_ids("enemies")
	var at: Vector2 = _mod("world").actor(pids[0]).position
	for i in 40:
		combat.spawn_enemy(kinds[i % kinds.size()], at + Vector2(i * 4 - 80, (i * 37) % 160 - 80))
	combat.tick(0.05)
	var gone := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("alchemy")._cooldowns[gone] = [30.0, 30.0, 30.0, 30.0, 30.0]
	_mod("alchemy")._families[gone] = {"nevasca": 30.0}
	var sent: Dictionary = _net().snapshot()
	check(not sent.alchemy.cooldowns.has(gone) and not sent.alchemy.families.has(gone), "mandou a recarga de quem saiu")
	_mod("alchemy")._cooldowns.erase(gone)
	_mod("alchemy")._families.erase(gone)
	var rows: Array = sent.combat.enemies.duplicate()
	check(rows.size() >= 40, "poucas criaturas: %d" % rows.size())
	var got: Array = []
	for packet: Dictionary in _net().split(sent):
		var bytes: PackedByteArray = _net().pack(packet, true)
		check(bytes.size() <= _net().SAFE_PACKET, "pacote de %d bytes" % bytes.size())
		got.append(_net().unpack(bytes))
	check(got.size() > 1, "não dividiu")
	combat.enemies.clear()
	combat.net_apply(got[0].combat)
	for packet: Dictionary in got.slice(1):
		combat.net_apply_enemies(packet.enemies)
	check_eq(combat.enemies.size(), rows.size(), "criaturas do amigo")
	for row: Array in rows:
		check_eq(combat.enemies[row[0]].hp, row[3], "vida")
	combat.net_apply(got[0].combat.merged({"alive": PackedInt32Array([combat.tag(rows[0][0])]), "enemies": []}, true))
	check_eq(combat.enemies.size(), 1, "criatura derrotada continuou no amigo")
	combat.enemies.clear()
	check(_net().unpack(var_to_bytes({"t": "z", "size": 1 << 30, "data": PackedByteArray()})) == null, "aceitou tamanho absurdo")
	_mod("world").leave()
	combat.tick(0.0)
	_mod("character").unload_all()


## Com muitos perigos e tiros no ar, as partes do combate seguem em outros pacotes, e
## o amigo fica com tudo.
func test_busy_combat_splits_and_comes_back() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": "Zefa"}), pid).ok, "ritual")
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	var combat := _mod("combat")
	combat.tick(0.0)
	var sent: Dictionary = _net().snapshot()
	for i in 45:
		var at := Vector2(randf() * 900.0, randf() * 900.0)
		sent.combat.hazards.append(["banana", at, randf() * 20.0, randf(), 1.0, randf(), 1.0, "", Vector2.ZERO])
		sent.combat.shots.append([at * 0.5, at.normalized() * randf(), randf(), "", "", ""])
	var hazards: Array = sent.combat.hazards.duplicate()
	var shots: Array = sent.combat.shots.duplicate()
	var packets: Array = _net().split(sent)
	check(_net().pack(packets[0], true).size() <= _net().SAFE_PACKET, "o estado principal não coube")
	check(packets.size() > 1 and packets[0].t == "state", "não dividiu")
	combat.net_clear()
	combat.net_apply(packets[0].combat)
	for packet: Dictionary in packets.slice(1):
		if packet.t == "more":
			combat.net_apply_loose(packet.parts)
	check_eq([combat.brain.combat.hazards.size(), combat.shots.size()], [hazards.size(), shots.size()], "perigos e tiros do amigo")
	combat.net_clear()
	_mod("world").leave()
	combat.tick(0.0)
	_mod("character").unload_all()


## Quem procura acha a sala pela rede, sem digitar o endereço, e ignora o que não é do jogo.
func test_rooms_are_found_on_the_wifi() -> void:
	_open_room()
	var finder := RoomFinder.new()
	check_eq(finder.search(_net().port), OK)
	finder._queue = ["127.0.0.1"]
	finder._wait = 99.0
	for i in 100:
		_net().poll(0.01)
		if finder.look(0.01, PackedStringArray()):
			break
		OS.delay_msec(5)
	check_eq(finder.rooms.get("127.0.0.1", {}).get("name"), "Zefa", "não achou a sala")
	check(finder.rooms["127.0.0.1"].open and finder.rooms["127.0.0.1"].same, "vaga ou versão")
	for junk: Variant in ["oi", {"casha": 3}, {"casha": "x", "name": [], "open": true}]:
		check(not finder._hear("10.0.0.9", var_to_bytes(junk)), "aceitou lixo")
	finder.look(RoomFinder.FORGET + 1.0, PackedStringArray())
	check(finder.rooms.is_empty(), "sala que sumiu continua na lista")
	finder.stop()
	check_eq(RoomFinder.targets(PackedStringArray(["192.168.0.7"])).size(), 253)
	_close_room()


func test_quality_follows_the_delay() -> void:
	check_eq([_net().rate(20, 0.0), _net().rate(120, 0.0), _net().rate(20, 0.05), _net().rate(400, 0.0)], [0, 1, 1, 2])
	check(_net().quality().is_empty(), "qualidade sem ninguém na sala")
	_open_room()
	var peer := _connect()
	_send(peer, _hello(Ids.new_id(Ids.PREFIX_PLAYER)))
	_receive(peer)
	check(_net().quality().get("level", 9) < 3, "o anfitrião não mede a conexão")
	peer.close()
	_close_room()
