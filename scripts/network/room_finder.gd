class_name RoomFinder
extends RefCounted
## Módulo 02 — acha salas no mesmo Wi-Fi sem digitar o endereço. Quem procura
## pergunta a cada endereço da própria rede, um por um; quem abriu a sala
## responde com o nome e se há vaga. Não usa broadcast: no iPhone ele exige uma
## licença especial da Apple, e alguns Android o descartam.

const ASK := "casha.sha?"
const ASK_EVERY := 2.0     # segundos entre uma volta e outra pela rede
const FORGET := 7.0        # sala que parou de responder some da lista
const PER_FRAME := 32      # perguntas por quadro, para não entupir o Wi-Fi
const MAX_ROOMS := 2
const MAX_PACKET := 256
const NAME_MAX := 24

## Endereço -> {name, open, same, age}.
var rooms: Dictionary = {}

var _udp := PacketPeerUDP.new()
var _port := 0
var _queue: Array[String] = []
var _wait := 0.0


## Começa a responder a quem procura. `port` é a da sala; a das perguntas é a seguinte.
func serve(port: int) -> Error:
	stop()
	return _udp.bind(port + 1, "0.0.0.0", 8192)


func search(port: int) -> Error:
	stop()
	_port = port + 1
	return _udp.bind(0, "0.0.0.0", 65536)


func stop() -> void:
	_udp.close()
	_port = 0
	_queue.clear()
	rooms.clear()
	_wait = 0.0


## Responde às perguntas que chegaram.
func answer(name: String, open: bool) -> void:
	if not _udp.is_bound():
		return
	for i in mini(_udp.get_available_packet_count(), PER_FRAME):
		var asked := _udp.get_packet()
		if asked.size() == ASK.length() and asked.get_string_from_ascii() == ASK:
			_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
			_udp.put_packet(var_to_bytes({"casha": Schema.GAME_VERSION, "name": name.left(NAME_MAX), "open": open}))


## Pergunta e ouve. `mine` são os endereços deste aparelho. true se a lista mudou.
func look(delta: float, mine: PackedStringArray) -> bool:
	if _port == 0 or not _udp.is_bound():
		return false
	_wait -= delta
	if _wait <= 0.0 and _queue.is_empty():
		_wait = ASK_EVERY
		_queue = targets(mine)
	for i in mini(PER_FRAME, _queue.size()):
		_udp.set_dest_address(_queue.pop_back(), _port)
		_udp.put_packet(ASK.to_ascii_buffer())
	var changed := false
	while _udp.get_available_packet_count() > 0:
		var bytes := _udp.get_packet()
		changed = _hear(_udp.get_packet_ip(), bytes) or changed
	for address: String in rooms.keys():
		rooms[address].age += delta
		if rooms[address].age > FORGET:
			rooms.erase(address)
			changed = true
	return changed


## Os vizinhos de cada endereço deste aparelho.
static func targets(mine: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for address in mine:
		var base := address.substr(0, address.rfind(".") + 1)
		for last in range(1, 255):
			var other := base + str(last)
			if other != address and other not in out:
				out.append(other)
	return out


## Qualquer aparelho da rede pode responder: só vale o que tem o formato certo.
func _hear(address: String, bytes: PackedByteArray) -> bool:
	if bytes.size() > MAX_PACKET:
		return false
	var said: Variant = bytes_to_var(bytes)
	if not (said is Dictionary and said.get("casha") is String and said.get("name") is String and said.get("open") is bool):
		return false
	if not rooms.has(address) and rooms.size() >= MAX_ROOMS:
		return false
	var room := {"name": str(said.name).left(NAME_MAX), "open": said.open, "same": said.casha == Schema.GAME_VERSION}
	var before: Dictionary = rooms.get(address, {}).duplicate()
	before.erase("age")
	rooms[address] = room.merged({"age": 0.0})
	return before != room
