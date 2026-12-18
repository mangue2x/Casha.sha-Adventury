extends GameModule
## Módulo do Agente 03 — Personagem e famílias.
## Status: STUB (Fase 1). Este arquivo é o ÚNICO ponto de entrada do módulo.
## Próximo passo (fase do agente): Ritual da Casha: sorteio único de raça, família (data/families.json), região natal, atributos, classe. Preenche a seção 'identity' do save do jogador uma única vez.


func _init() -> void:
	id = "character"
	agent = 3
	title = "Personagem e famílias"
	version = "0.0.0"
	status = Status.STUB
	dependencies = ["core"]


func setup() -> void:
	# Registre aqui handlers de intenção ("character.<acao>") e ouvintes do EventBus.
	pass
