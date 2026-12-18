extends GameModule
## Módulo do Agente 09 — Arte, interface e áudio.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Telas do GDD §8, joystick touch, áreas seguras, pixel art sem filtro. UI só lê estado e chama GameSession.submit_intent().


func _init() -> void:
	id = "ui"
	agent = 9
	title = "Arte, interface e áudio"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core"]


func setup() -> void:
	# Registre aqui handlers de intenção ("ui.<acao>") e ouvintes do EventBus.
	pass
