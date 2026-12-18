extends GameModule
## Módulo do Agente 06 — Combate e inimigos.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Combate automático validado no host; inimigos com State Machine; arena de testes.


func _init() -> void:
	id = "combat"
	agent = 6
	title = "Combate e inimigos"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core", "character", "alchemy"]


func setup() -> void:
	# Registre aqui handlers de intenção ("combat.<acao>") e ouvintes do EventBus.
	pass
