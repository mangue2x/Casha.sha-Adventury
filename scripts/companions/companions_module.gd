extends GameModule
## Módulo do Agente 07 — Primordiais.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Catálogo em data/companions.json; vínculo só via Quest de Vinculação; começar por Brask.


func _init() -> void:
	id = "companions"
	agent = 7
	title = "Primordiais"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core", "combat", "quests"]


func setup() -> void:
	# Registre aqui handlers de intenção ("companions.<acao>") e ouvintes do EventBus.
	pass
