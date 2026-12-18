extends GameModule
## Módulo do Agente 05 — Alquimia e inventário.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Intenções 'alchemy.*' e 'inventory.*' validadas no host; itens como instâncias (Ids.PREFIX_ITEM) separadas das definições em data/.


func _init() -> void:
	id = "alchemy"
	agent = 5
	title = "Alquimia e inventário"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core", "character"]


func setup() -> void:
	# Registre aqui handlers de intenção ("alchemy.<acao>") e ouvintes do EventBus.
	pass
