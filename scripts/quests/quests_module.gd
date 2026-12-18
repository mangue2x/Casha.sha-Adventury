extends GameModule
## Módulo do Agente 08 — História e quests.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Quests por IDs estáveis, Livro de Memórias (append-only), biografia offline gerada a partir da identidade.


func _init() -> void:
	id = "quests"
	agent = 8
	title = "História e quests"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core", "character"]


func setup() -> void:
	# Registre aqui handlers de intenção ("quests.<acao>") e ouvintes do EventBus.
	pass
