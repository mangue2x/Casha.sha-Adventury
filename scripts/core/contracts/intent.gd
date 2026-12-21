class_name Intent
extends RefCounted
## Contrato de INTENÇÃO: tudo que um jogador quer fazer e que altera estado
## compartilhado (mover, interagir, criar poção, atacar, trocar item...).
## Dono: Módulo 01. Transporte: Módulo 02. Handlers: módulo dono do tipo.
##
## Formato (Dictionary, serializável por RPC/JSON):
## {
##   "v": PROTOCOL_VERSION,    # versão do protocolo
##   "type": "alchemy.craft",  # "<modulo>.<acao>", registrado no GameSession
##   "player_id": "plr_...",   # preenchido pelo HOST a partir da conexão,
##                             # nunca confiado do cliente
##   "seq": 42,                # sequência crescente por jogador (deduplicação)
##   "payload": {...}          # dados validados pelo handler
## }
##
## Resultado de um handler (ver ok()/fail()):
## { "ok": true, "changes": {...} } ou { "ok": false, "error": "codigo_erro" }

const MAX_PAYLOAD_KEYS := 32


static func make(type: String, player_id: String, seq: int, payload: Dictionary = {}) -> Dictionary:
	return {
		"v": Schema.PROTOCOL_VERSION,
		"type": type,
		"player_id": player_id,
		"seq": seq,
		"payload": payload,
	}


## Validação estrutural (não de regra de jogo). Retorna "" se válida,
## ou um código de erro.
static func validate(intent: Variant) -> String:
	if typeof(intent) != TYPE_DICTIONARY:
		return "not_a_dictionary"
	var d: Dictionary = intent
	for key in ["v", "type", "player_id", "seq", "payload"]:
		if not d.has(key):
			return "missing_" + key
	if int(d.v) != Schema.PROTOCOL_VERSION:
		return "protocol_mismatch"
	if typeof(d.type) != TYPE_STRING or not _is_type_name(d.type):
		return "bad_type"
	if typeof(d.player_id) != TYPE_STRING or not Ids.is_instance_id(d.player_id, Ids.PREFIX_PLAYER):
		return "bad_player_id"
	if typeof(d.seq) not in [TYPE_INT, TYPE_FLOAT] or int(d.seq) < 0:
		return "bad_seq"
	if typeof(d.payload) != TYPE_DICTIONARY or (d.payload as Dictionary).size() > MAX_PAYLOAD_KEYS:
		return "bad_payload"
	return ""


static func ok(changes: Dictionary = {}) -> Dictionary:
	return {"ok": true, "changes": changes}


static func fail(error_code: String) -> Dictionary:
	return {"ok": false, "error": error_code}


static func _is_type_name(t: String) -> bool:
	var parts := t.split(".")
	return parts.size() == 2 and Ids.is_def_id(parts[0]) and Ids.is_def_id(parts[1])
