extends Node
## GameSession (autoload) — modo de jogo, identidade local e AUTORIDADE.
## Dono: Módulo 01 (contrato). Transporte de rede: Módulo 02 via set_transport().
##
## Fluxo de toda ação que altera estado compartilhado:
##   UI/input -> GameSession.submit_intent(type, payload)
##     SOLO/HOST : valida e aplica localmente (host é a autoridade)
##     CLIENT    : envia ao host pelo transporte; host chama receive_remote_intent()
##   handler do módulo dono -> Intent.ok(changes) / Intent.fail(erro)
##   EventBus.intent_applied / intent_rejected
##
## Módulos registram handlers em setup(): GameSession.register_handler("alchemy.craft", _on_craft)
## Assinatura do handler: func(intent: Dictionary) -> Dictionary

enum Mode { OFFLINE, SOLO, HOST, CLIENT }

var mode: Mode = Mode.OFFLINE
var local_player_id: String = ""
var campaign_id: String = ""

var _handlers: Dictionary = {}       # type -> Callable
var _last_seq: Dictionary = {}       # player_id -> último seq aplicado
var _local_seq: int = 0
## Objeto do Módulo 02 com método send_intent(intent: Dictionary). Null = sem rede.
var _transport: Object = null
var _waiting: Dictionary = {}       # seq -> Callable à espera do resultado do host


func _ready() -> void:
	_load_or_create_profile()


func set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	_last_seq.clear()
	_waiting.clear()
	GameLog.info("session", "Modo: %s" % Mode.keys()[mode])
	EventBus.session_mode_changed.emit(mode)


func is_authority() -> bool:
	return mode == Mode.SOLO or mode == Mode.HOST or mode == Mode.OFFLINE


func set_transport(transport: Object) -> void:
	assert(transport == null or transport.has_method("send_intent"), "Transporte precisa de send_intent()")
	_transport = transport


func register_handler(type: String, handler: Callable) -> void:
	assert(not _handlers.has(type), "Handler duplicado para %s" % type)
	_handlers[type] = handler


func has_handler(type: String) -> bool:
	return _handlers.has(type)


## Ponto único para ações do jogador LOCAL.
func submit_intent(type: String, payload: Dictionary = {}) -> Dictionary:
	_local_seq += 1
	var intent := Intent.make(type, local_player_id, _local_seq, payload)
	if is_authority():
		return _apply(intent)
	if _transport == null:
		return _reject(intent, "no_transport")
	_transport.send_intent(intent)
	return {"ok": true, "pending": true}


## Como submit_intent(), mas chama done(resultado) quando o resultado existir:
## na hora para a autoridade, depois da resposta do host para o cliente.
## Telas que usam o resultado devem usar este caminho.
func request(type: String, payload: Dictionary = {}, done := Callable()) -> void:
	var result := submit_intent(type, payload)
	if result.get("pending", false):
		if done.is_valid():
			_waiting[_local_seq] = done
	elif done.is_valid():
		done.call(result)


## Chamado pelo transporte no CLIENTE com a resposta do host.
func receive_result(seq: int, result: Dictionary) -> void:
	var done: Callable = _waiting.get(seq, Callable())
	_waiting.erase(seq)
	if done.is_valid():  # a tela pode ter fechado nesse meio-tempo
		done.call(result)


## Quem reconecta recomeça a contagem de intenções do zero.
func forget_player(player_id: String) -> void:
	_last_seq.erase(player_id)


## Chamado pelo transporte (Módulo 02) no HOST ao receber de um cliente.
## sender_player_id vem da conexão autenticada, NÃO do payload do cliente.
func receive_remote_intent(intent: Variant, sender_player_id: String) -> Dictionary:
	if not is_authority():
		return Intent.fail("not_authority")
	if typeof(intent) == TYPE_DICTIONARY:
		(intent as Dictionary)["player_id"] = sender_player_id
	return _apply(intent)


func _apply(intent: Variant) -> Dictionary:
	var err := Intent.validate(intent)
	if err != "":
		return _reject(intent if typeof(intent) == TYPE_DICTIONARY else {}, err)
	var d: Dictionary = intent
	var pid: String = d.player_id
	var seq := int(d.seq)
	if seq <= int(_last_seq.get(pid, 0)):
		return _reject(d, "duplicate_or_old_seq")
	if not _handlers.has(d.type):
		return _reject(d, "unknown_type")
	var result: Variant = (_handlers[d.type] as Callable).call(d)
	if typeof(result) != TYPE_DICTIONARY or not (result as Dictionary).has("ok"):
		return _reject(d, "bad_handler_result")
	_last_seq[pid] = seq
	if result.ok:
		EventBus.intent_applied.emit(d, result)
	else:
		EventBus.intent_rejected.emit(d, str(result.get("error", "rejected")))
	return result


func _reject(intent: Dictionary, reason: String) -> Dictionary:
	GameLog.warn("session", "Intenção rejeitada (%s): %s" % [reason, intent.get("type", "?")])
	EventBus.intent_rejected.emit(intent, reason)
	return Intent.fail(reason)


## ID estável do jogador neste dispositivo (GDD §9: não depende de IP).
func _load_or_create_profile(path: String = Schema.PROFILE_PATH) -> void:
	var res := SaveManager.read(path, Schema.KIND_PROFILE)
	if res.error == "newer_version":
		local_player_id = res.get("player_id", "")
		if local_player_id.is_empty():
			GameLog.error("session", "Perfil mais novo sem identidade válida")
		return
	if res.ok and Ids.is_instance_id(str(res.data.get("player_id", "")), Ids.PREFIX_PLAYER):
		local_player_id = res.data.player_id
	else:
		local_player_id = Ids.new_id(Ids.PREFIX_PLAYER)
		SaveManager.write(path, Schema.KIND_PROFILE, Schema.new_profile(local_player_id))
		GameLog.info("session", "Novo perfil local criado")
	GameLog.info("session", "Jogador local: %s" % local_player_id)
