extends GameModule
## Módulo 02 — Multiplayer LAN.
## O host manda em tudo: recebe intenções, simula e devolve o estado. O cliente
## só envia intenções e desenha o que recebe. Sem servidor externo: um aparelho
## abre a sala e até quatro amigos entram pelo endereço IP dele.
##
## Mensagens (dicionários em var_to_bytes, sem objetos):
##   cliente: hello {game, proto, gen, player_id, characters}, intent {intent}
##   host: welcome {host}, room {players} (quem está na sala, com o anfitrião), refuse {reason} (também encerra a sessão), sheet {sheet}, area {area}, deal {deal},
##         trip {trip} (convite ou viagem de ônibus, sempre antes da área nova),
##         proposal {proposal} (expedição e dificuldade a confirmar),
##         reward {reward} (recompensa individual), result {seq, result}, events {list}, state {...} (20 por segundo),
##         herd {enemies} (criaturas que não couberam no state),
##         more {parts} (outras partes que não couberam no state),
##         z {size, data} (um state comprimido, para caber num pacote só)
## Em state, hold avisa que alguém ainda carrega a área e o jogo espera.

signal changed

enum State { OFF, CONNECTING, HOSTING, ONLINE }

const PORT := 24690
const MAX_PLAYERS := 5  # contando o anfitrião
const CONNECT_TIMEOUT := 8.0
const HELLO_TIMEOUT := 5.0
const GOODBYE_TIME := 1.0  # quanto o anfitrião espera o amigo receber o aviso de fim
const MAX_CLIENT_PACKET := 8192
const MAX_EVENTS := 64
const SAFE_PACKET := 1300   # bytes que cabem num pacote só do Wi-Fi, com folga para o cabeçalho
## Partes do estado que podem seguir à parte quando a luta está cheia demais.
const LOOSE: Array[String] = ["patrons", "bora", "fishing", "scenery", "pets", "companions", "alchemy"]
## Partes do combate que também podem, se ainda não couber.
const LOOSE_COMBAT: Array[String] = ["missiles", "scrap", "hazards", "shots", "things", "zones", "turrets", "allies"]
const SILENCE := 1.5        # segundos sem notícia do anfitrião para avisar
const HERD := 12            # criaturas por pacote "herd"
const MAX_STATE := 262144   # maior estado que o cliente aceita descomprimir
const STATE_INTERVAL := 0.05
const SHEET_INTERVAL := 0.25
const REASONS := {
	"full": "A sala já está cheia.",
	"version": "Todos os aparelhos precisam da mesma versão do jogo.",
	"already_here": "Este personagem já está na sala.",
	"save_error": "O anfitrião não conseguiu abrir o seu personagem.",
	"closed": "O anfitrião encerrou a sessão.",
}

var state: State = State.OFF
## Motivo da última desconexão, para a tela mostrar.
var message := ""
var host_id := ""
## Sempre PORT no jogo. Os testes usam CASHA_PORTA, para dois testes no mesmo PC
## não disputarem a sala.
var port := int(OS.get_environment("CASHA_PORTA")) if OS.get_environment("CASHA_PORTA").is_valid_int() else PORT

var _peer: ENetMultiplayerPeer = null
var _players: Dictionary = {}   # host: conexão -> player_id
var _room: Array = []           # cliente: todos os jogadores da sala
var _greeting: Dictionary = {}  # host: conexão -> segundos sem se apresentar
var _sent: Dictionary = {}      # host: conexão -> {area, deal, sheets: {player_id: ficha}}
var _events: Array = []         # cliente: fatos do combate ainda não desenhados
var _goodbye := 0.0             # host: tempo que resta para o amigo sair
var _wait := 0.0
var _state_wait := 0.0
var _sheet_wait := 0.0


## A partida do amigo caiu sem ninguém pedir para sair. A abertura oferece voltar.
var dropped := false
## Procura salas no Wi-Fi ou responde a quem procura.
var finder := RoomFinder.new()

var _addresses := PackedStringArray()
var _addresses_at := 0
var _silence := 0.0  # cliente: tempo desde o último pacote


func _init() -> void:
	id = "network"
	agent = 2
	title = "Multiplayer LAN"
	version = "0.6.0"
	status = Status.WIP
	dependencies = ["core"]


func setup() -> void:
	(Engine.get_main_loop() as SceneTree).process_frame.connect(_on_frame)
	EventBus.quest_rewarded.connect(_send_reward)


func _send_reward(player_id: String, reward: Dictionary) -> void:
	if state != State.HOSTING or player_id == host_id:
		return
	for peer_id: int in _players:
		if _players[peer_id] == player_id:
			_send(peer_id, {"t": "reward", "reward": reward})
			return


## Abre a sala com a campanha já carregada.
func host() -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	# Uma vaga a mais para responder "sala cheia" em vez de deixar esperando.
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		message = "Não foi possível abrir a sala neste aparelho."
		return err
	_peer = peer
	_peer.peer_connected.connect(func(peer_id: int) -> void: _greeting[peer_id] = 0.0)
	_peer.peer_disconnected.connect(_on_peer_left)
	host_id = GameSession.local_player_id
	finder.serve(port)  # sem isto a sala abre igual, só não aparece na busca
	GameSession.set_mode(GameSession.Mode.HOST)
	_set_state(State.HOSTING)
	return OK


func join(address: String) -> Error:
	close()
	address = address.strip_edges().replace(",", ".")  # o teclado do iPhone só tem vírgula
	if not address.is_valid_ip_address():
		message = "Escreva um endereço como 192.168.0.10."
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		message = "Não foi possível usar a rede deste aparelho."
		return err
	_peer = peer
	finder.stop()
	_wait = 0.0
	_silence = 0.0
	_peer.peer_connected.connect(func(_peer_id: int) -> void:
		_send(1, {"t": "hello", "game": Schema.GAME_VERSION, "proto": Schema.PROTOCOL_VERSION,
			"gen": Schema.GENERATOR_VERSION, "player_id": GameSession.local_player_id,
			"characters": Roster.list()}))
	_set_state(State.CONNECTING)
	return OK


## Encerra a sala ou a conexão e volta ao jogo de um jogador.
func close(reason := "", lost := false) -> void:
	message = reason
	dropped = lost
	if state == State.OFF:
		return
	var was_client := state in [State.CONNECTING, State.ONLINE]
	if _peer != null and _peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		if _peer.host != null:
			_peer.host.flush()
		_peer.close()
	_peer = null
	_players.clear()
	_room.clear()
	_greeting.clear()
	_sent.clear()
	_events.clear()
	_goodbye = 0.0
	finder.stop()
	host_id = ""
	GameSession.set_transport(null)
	GameSession.set_mode(GameSession.Mode.SOLO)
	if was_client:
		_character().unload_all()
		_world().apply_area({})
		_combat().net_clear()  # o que o anfitrião mandou não fica com quem saiu
	_set_state(State.OFF)


## O anfitrião vai encerrar a sessão: avisa o amigo, que sai sozinho e vê o
## motivo. Depois de gone(), é só chamar close().
func dismiss() -> void:
	if state == State.HOSTING and not _players.is_empty():
		_goodbye = GOODBYE_TIME
		_broadcast({"t": "refuse", "reason": "closed"})


## true quando não há mais por quem esperar depois de dismiss().
func gone() -> bool:
	return _players.is_empty() or _goodbye <= 0.0


## O primeiro amigo que entrou na sala deste anfitrião, ou "".
func friend() -> String:
	return "" if _players.is_empty() else _players.values()[0]


## Todos os outros jogadores da sala, nos dois lados da conexão. Para os amigos, o
## anfitrião vem primeiro.
func friends() -> Array:
	return _players.values() if state == State.HOSTING else _room.filter(func(pid: String) -> bool: return pid != GameSession.local_player_id)


## true enquanto cabe mais alguém na sala deste anfitrião.
func has_place() -> bool:
	return _players.size() < MAX_PLAYERS - 1


## Como está a conversa com o outro aparelho: {ms, level}. level vai de 0 (boa) a
## 3 (sem resposta). O anfitrião vê a pior das conexões. Vazio sem ninguém do outro lado.
func quality() -> Dictionary:
	var worst := {}
	if _peer == null:
		return worst
	for other: int in ([1] if state == State.ONLINE else _players.keys()):
		var link := _peer.get_peer(other)
		if link == null:
			continue
		var ms := roundi(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
		var lost := link.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / ENetPacketPeer.PACKET_LOSS_SCALE
		var level: int = 3 if state == State.ONLINE and _silence > SILENCE else rate(ms, lost)
		if worst.is_empty() or level > worst.level or (level == worst.level and ms > worst.ms):
			worst = {"ms": ms, "level": level}
	return worst


static func rate(ms: int, lost: float) -> int:
	return 0 if ms < 80 and lost < 0.03 else 1 if ms < 200 and lost < 0.1 else 2


## Endereços deste aparelho na rede local.
func addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for address in IP.get_local_addresses():
		var parts := address.split(".")
		if parts.size() == 4 and (address.begins_with("192.168.") or address.begins_with("10.")
				or (parts[0] == "172" and int(parts[1]) >= 16 and int(parts[1]) <= 31)):
			out.append(address)
	return out


## addresses() custa caro para cada quadro: esta relê de 2 em 2 segundos.
func addresses_now() -> PackedStringArray:
	if Time.get_ticks_msec() >= _addresses_at:
		_addresses_at = Time.get_ticks_msec() + 2000
		_addresses = addresses()
	return _addresses


## Transporte usado por GameSession no cliente.
func send_intent(intent: Dictionary) -> void:
	_send(1, {"t": "intent", "intent": intent})


## Manda já o que está na fila, sem esperar o próximo quadro.
func flush() -> void:
	if _peer != null and _peer.host != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_peer.host.flush()


## Chamado pela cena depois das simulações do quadro.
func tick(delta: float) -> void:
	if state == State.HOSTING:
		if _players.is_empty() or _world().map == null:
			return
		if not _combat().events.is_empty():
			_broadcast({"t": "events", "list": _combat().events})
		_state_wait -= delta
		if _state_wait <= 0.0:
			_state_wait = STATE_INTERVAL
			for packet: Dictionary in split(snapshot()):
				_broadcast(packet, false)
	elif state == State.ONLINE:
		_combat().events.append_array(_events)
		_events.clear()
		_world().net_advance(delta)
		_combat().net_advance(delta)
		_companions().net_advance(delta)
		_pets().net_advance(delta)


## O estado do mundo que o anfitrião manda 20 vezes por segundo.
func snapshot() -> Dictionary:
	return {"t": "state", "seed": _world().map_seed, "area": _world().map.area, "hold": _world().waiting(), "clock": _world().trip_time,
		"actors": _world().net_state(), "combat": _combat().net_state(),
		"alchemy": _alchemy().net_state(), "companions": _companions().net_state(), "pets": _pets().net_state(),
		"scenery": _scenery().net_state(), "fishing": _fishing().net_state(), "bora": _bora().net_state(),
		"patrons": _patrons().net_state()}


func _on_frame() -> void:
	if state != State.OFF:
		poll((Engine.get_main_loop() as SceneTree).root.get_process_delta_time())


## Recebe o que chegou e mantém fichas e mapa em dia.
func poll(delta: float) -> void:
	if _peer == null:
		return
	_peer.poll()
	while _peer != null and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var bytes := _peer.get_packet()
		if state == State.HOSTING:
			_host_receive(from, bytes)
		elif from == 1:
			_silence = 0.0
			_client_receive(bytes)
	if state == State.HOSTING:
		finder.answer(_name(host_id), has_place())
		_goodbye = maxf(0.0, _goodbye - delta)
		for peer_id: int in _greeting.keys():
			_greeting[peer_id] += delta
			if _greeting[peer_id] > HELLO_TIMEOUT:
				_greeting.erase(peer_id)
				_peer.disconnect_peer(peer_id)
		_sheet_wait -= delta
		if _sheet_wait <= 0.0:
			_sheet_wait = SHEET_INTERVAL
			for peer_id: int in _players:
				_sync_sheets(peer_id)
		for peer_id: int in _players:
			_sync_trip(peer_id)
			_sync_proposal(peer_id)
			_sync_sky(peer_id)
			_sync_area(peer_id)
			_sync_deal(peer_id)
	elif _peer != null:
		_wait += delta
		_silence += minf(delta, 0.25)  # um engasgo deste aparelho não é culpa da rede
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			if state == State.ONLINE:
				close("Conexão com a partida interrompida.", true)
			else:
				close("Nenhuma sala respondeu nesse endereço.")
		elif state == State.CONNECTING and _wait > CONNECT_TIMEOUT:
			close("Nenhuma sala respondeu nesse endereço.")


# --- Host


func _host_receive(from: int, bytes: PackedByteArray) -> void:
	if bytes.size() > MAX_CLIENT_PACKET:
		return
	var raw: Variant = bytes_to_var(bytes)
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var packet: Dictionary = raw
	if not _players.has(from):
		if packet.get("t") is String and packet.t == "hello" and _greeting.has(from):
			_greet(from, packet)
		return
	var intent: Variant = packet.get("intent")
	if not (packet.get("t") is String) or packet.t != "intent" or typeof(intent) != TYPE_DICTIONARY \
			or typeof(intent.get("v")) != TYPE_INT or typeof(intent.get("seq")) != TYPE_INT:
		return
	# Quem fala é definido pela conexão, nunca pelo pacote.
	var result := GameSession.receive_remote_intent(intent, _players[from])
	if intent.get("type") is String and intent.type in ["world.input", "combat.target", "scenery.room"]:
		return  # ninguém espera por estas respostas
	_sync_sheets(from)
	_sync_deal(from)
	_send(from, {"t": "result", "seq": intent.seq, "result": result})


func _greet(from: int, hello: Dictionary) -> void:
	_greeting.erase(from)
	var pid: Variant = hello.get("player_id")
	var reason := ""
	var theirs := "%s/%s/%s" % [hello.get("game"), hello.get("proto"), hello.get("gen")]
	if theirs != "%s/%s/%s" % [Schema.GAME_VERSION, Schema.PROTOCOL_VERSION, Schema.GENERATOR_VERSION]:
		reason = "version"
	elif _goodbye > 0.0:
		reason = "closed"
	elif typeof(pid) != TYPE_STRING or not Ids.is_instance_id(pid, Ids.PREFIX_PLAYER) \
			or pid == host_id or pid in _players.values():
		reason = "already_here"
	elif not has_place():
		reason = "full"
	elif _save().join_player(pid) != OK:
		reason = "save_error"
	if reason != "":
		_send(from, {"t": "refuse", "reason": reason})
		_greeting[from] = HELLO_TIMEOUT - 1.0  # tempo para a resposta chegar
		return
	GameSession.forget_player(pid)
	_character().set_roster(pid, hello.get("characters"))
	_players[from] = pid
	# Sem isto, o ENet descarta de propósito os estados quando o aparelho engasga, e
	# o amigo pode ficar preso na tela de carregamento.
	_peer.get_peer(from).throttle_configure(5000, 2, 0)
	_sent[from] = {"area": null, "deal": {}, "trip": {}, "proposal": {}, "sky": [], "sheets": {}}
	_sync_sheets(from)
	_sync_sky(from)
	_sync_area(from)
	_send(from, {"t": "welcome", "host": host_id})
	_tell_room()
	EventBus.player_joined.emit(pid)
	EventBus.toast_requested.emit("%s entrou na sala." % _name(pid))
	changed.emit()


## O personagem do amigo fica guardado na campanha do host para ele voltar.
func _on_peer_left(peer_id: int) -> void:
	_greeting.erase(peer_id)
	_sent.erase(peer_id)
	if not _players.has(peer_id):
		return
	var pid: String = _players[peer_id]
	_players.erase(peer_id)
	_tell_room()
	_save().checkpoint()
	_world().remove_actor(pid)
	EventBus.player_left.emit(pid)
	EventBus.toast_requested.emit("%s saiu da sala." % _name(pid))
	changed.emit()


## Quem entrou ou saiu muda a lista de todos.
func _tell_room() -> void:
	_broadcast({"t": "room", "players": [host_id] + _players.values()})


func _name(pid: String) -> String:
	return str(_character().sheet(pid).get("identity", {}).get("name", "Um amigo"))


func _sync_sheets(peer_id: int) -> void:
	var known: Dictionary = _sent[peer_id].sheets
	for pid: String in [host_id] + _players.values():
		if _character().has_character(pid):
			_alchemy().potions(pid)  # garante os atalhos e as armas antes de copiar
			_combat().loadout(pid)
		var sheet: Dictionary = _character().sheet(pid)
		if not sheet.is_empty() and sheet != known.get(pid, {}):
			known[pid] = sheet.duplicate(true)
			_send(peer_id, {"t": "sheet", "sheet": sheet})


func _sync_area(peer_id: int) -> void:
	var area: Dictionary = _world().net_area()
	if _sent[peer_id].area != area:
		_sent[peer_id].area = area
		_send(peer_id, {"t": "area", "area": area})



## A viagem vai antes do mapa novo, para o amigo ver a mesma animação.
func _sync_trip(peer_id: int) -> void:
	var transport := ModuleRegistry.get_module("transport")
	transport.refresh()
	if _sent[peer_id].trip != transport.trip:
		_sent[peer_id].trip = transport.trip.duplicate(true)
		_sync_sheets(peer_id)
		_send(peer_id, {"t": "trip", "trip": transport.trip})


## Expedição proposta pelo anfitrião, também antes do mapa novo.
func _sync_proposal(peer_id: int) -> void:
	var proposal: Dictionary = _world().difficulty.proposal
	if _sent[peer_id].proposal != proposal:
		_sent[peer_id].proposal = proposal.duplicate(true)
		_send(peer_id, {"t": "proposal", "proposal": proposal})
	var ballot: Dictionary = _world().paths.ballot
	if _sent[peer_id].get("ballot", {}) != ballot:
		_sent[peer_id]["ballot"] = ballot.duplicate(true)
		_send(peer_id, {"t": "ballot", "ballot": ballot})


## Hora e clima. Vão só de vez em quando, porque o amigo também conta o tempo.
func _sync_sky(peer_id: int) -> void:
	var sky := ModuleRegistry.get_module("sky")
	var key: Array = sky.net_key()
	if _sent[peer_id].sky != key:
		_sent[peer_id].sky = key
		_send(peer_id, {"t": "sky", "sky": sky.net_state()})


## A troca deste amigo. As fichas vão antes, para a troca feita já mostrar o resultado.
func _sync_deal(peer_id: int) -> void:
	var deals: PlayerTrade = _forge().deals
	deals.refresh()
	var deal := deals.deal_of(_players[peer_id])
	if _sent[peer_id].deal != deal:
		_sent[peer_id].deal = deal.duplicate(true)
		_sync_sheets(peer_id)
		_send(peer_id, {"t": "deal", "deal": deal})


# --- Cliente


func _client_receive(bytes: PackedByteArray) -> void:
	var raw: Variant = unpack(bytes)
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var packet: Dictionary = raw
	match packet.get("t"):
		"sheet":
			_character().load_sheet(packet.sheet)
		"deal":
			_forge().deals.deal = packet.deal
		"trip":
			ModuleRegistry.get_module("transport").trip = packet.trip
		"sky":
			ModuleRegistry.get_module("sky").net_apply(packet.get("sky"))
		"proposal":
			_world().difficulty.proposal = packet.proposal
		"ballot":
			_world().paths.ballot = packet.ballot
		"area":
			if _world().apply_area(packet.area):
				_combat().net_clear()
				_companions().followers.clear()
				_pets().out.clear()
				_scenery().clear()
				_bora().visits.clear()
				_patrons().clear()
				_events.clear()
		"welcome":
			host_id = packet.host
			GameSession.set_mode(GameSession.Mode.CLIENT)
			GameSession.set_transport(self)
			_set_state(State.ONLINE)
		"room":
			_room = packet.players  # sem changed, que na abertura troca de tela
		"refuse":
			close(REASONS.get(packet.reason, "O anfitrião recusou a entrada."))
		"result":
			GameSession.receive_result(int(packet.seq), packet.result)
		"reward":
			if packet.get("reward") is Dictionary:
				EventBus.quest_rewarded.emit(GameSession.local_player_id, packet.reward)
		"events":
			# Só interessa a quem está vendo o mundo.
			if not _world().actor(GameSession.local_player_id).is_empty() and _events.size() < MAX_EVENTS:
				_events.append_array(packet.list)
		"herd":
			if _world().map != null and packet.area == _world().map.area and packet.seed == _world().map_seed:
				_combat().net_apply_enemies(packet.enemies)
		"more":
			if _world().map != null and packet.area == _world().map.area and packet.seed == _world().map_seed:
				_apply_parts(packet.parts)
		"state":
			# Um estado do mapa anterior pode chegar depois do mapa novo.
			var map: VillageMap = _world().map
			if map != null and packet.area == map.area and packet.seed == _world().map_seed:
				_world().net_hold(packet.hold)
				_world().trip_time = packet.clock
				_world().net_apply(packet.actors)
				_combat().net_apply(packet.combat)
				_apply_parts(packet)


func _apply_parts(from: Dictionary) -> void:
	for part in LOOSE:
		if from.has(part):
			ModuleRegistry.get_module(part).net_apply(from[part])
	_combat().net_apply_loose(from)


# --- Envio


func _broadcast(packet: Dictionary, reliable := true) -> void:
	for peer_id: int in _players:
		var link := _peer.get_peer(peer_id)
		if link != null and link.get_state() == ENetPacketPeer.STATE_CONNECTED:  # outro amigo pode ter caído neste mesmo quadro
			_send(peer_id, packet, reliable)


func _send(peer_id: int, packet: Dictionary, reliable := true) -> void:
	if _peer == null or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.set_target_peer(peer_id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_peer.put_packet(pack(packet, not reliable))


## Um estado maior que o limite da rede seria cortado em pedaços, e perder um
## deles perde o estado inteiro. Por isso ele vai comprimido.
static func pack(packet: Dictionary, squeeze := false) -> PackedByteArray:
	var raw := var_to_bytes(packet)
	if not squeeze or raw.size() <= SAFE_PACKET:
		return raw
	return var_to_bytes({"t": "z", "size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD)})


## Em lutas muito cheias, nem comprimido o estado cabe num pacote. As criaturas que
## sobram seguem em pacotes "herd"; combat.alive diz quais ainda existem. Se nem sem
## elas couber, outras partes seguem em pacotes "more", e por último as do combate.
static func split(state: Dictionary) -> Array:
	var rows: Array = state.combat.enemies
	var share := rows.size()
	while share > 0 and not _fits(state):
		share = floori(share / 2.0)
		state.combat.enemies = rows.slice(0, share)
	var out: Array = [state]
	var more := {"t": "more", "seed": state.seed, "area": state.area, "parts": {}}
	for part in LOOSE + LOOSE_COMBAT:
		if _fits(state):
			break
		var from: Dictionary = state if part in LOOSE else state.combat
		if not from.has(part):
			continue
		var value: Variant = from[part]
		from.erase(part)
		more.parts[part] = value
		if more.parts.size() > 1 and not _fits(more):
			more.parts.erase(part)
			out.append(more)
			more = more.merged({"parts": {part: value}}, true)
	if not more.parts.is_empty():
		out.append(more)
	var at := share
	while at < rows.size():
		var herd := {"t": "herd", "seed": state.seed, "area": state.area, "enemies": rows.slice(at, at + HERD)}
		while herd.enemies.size() > 1 and not _fits(herd):
			herd.enemies = herd.enemies.slice(0, floori(herd.enemies.size() / 2.0))
		at += herd.enemies.size()
		out.append(herd)
	return out


static func _fits(packet: Dictionary) -> bool:
	return pack(packet, true).size() <= SAFE_PACKET


## O dicionário que veio do anfitrião, ou null se não der para ler.
static func unpack(bytes: PackedByteArray) -> Variant:
	var packet: Variant = bytes_to_var(bytes)
	if packet is Dictionary and packet.get("t") is String and packet.t == "z":
		var size: Variant = packet.get("size")
		if not (size is int and size > 0 and size <= MAX_STATE and packet.get("data") is PackedByteArray):
			return null
		var raw: PackedByteArray = packet.data.decompress(size, FileAccess.COMPRESSION_ZSTD)
		return null if raw.size() != size else bytes_to_var(raw)
	return packet


func _set_state(value: State) -> void:
	state = value
	changed.emit()


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _fishing() -> GameModule:
	return ModuleRegistry.get_module("fishing")


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


func _patrons() -> GameModule:
	return ModuleRegistry.get_module("patrons")


func _bora() -> GameModule:
	return ModuleRegistry.get_module("bora")


func _pets() -> GameModule:
	return ModuleRegistry.get_module("pets")


func _companions() -> GameModule:
	return ModuleRegistry.get_module("companions")


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")
