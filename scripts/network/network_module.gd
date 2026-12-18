extends GameModule
## Módulo do Agente 02 — Multiplayer LAN.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): ENetMultiplayerPeer, lobby, entrada por IP, transporte que implementa send_intent() e chama GameSession.receive_remote_intent() no host. Descoberta automática só depois da conexão direta validada.


func _init() -> void:
	id = "network"
	agent = 2
	title = "Multiplayer LAN"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core"]


func setup() -> void:
	# Registre aqui handlers de intenção ("network.<acao>") e ouvintes do EventBus.
	pass
