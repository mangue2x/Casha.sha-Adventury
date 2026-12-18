extends GameModule
## Módulo do Agente 04 — Mundo procedural.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Gerador determinístico (seed + Schema.GENERATOR_VERSION), TileMapLayer, região inicial primeiro, AStarGrid2D para garantir objetivos alcançáveis.


func _init() -> void:
	id = "world"
	agent = 4
	title = "Mundo procedural"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core"]


func setup() -> void:
	# Registre aqui handlers de intenção ("world.<acao>") e ouvintes do EventBus.
	pass
