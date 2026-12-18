class_name GameModule
extends RefCounted
## Interface base de um módulo de agente. Dono: Agente 01.
##
## Cada agente expõe exatamente UM ponto de entrada em
## scripts/<modulo>/<modulo>_module.gd que estende GameModule.
## O ModuleRegistry carrega, ordena por dependência e chama setup().
##
## Regras:
## - setup() só registra handlers de intenção, ouve sinais do EventBus e lê
##   definições do DataRegistry. Não cria cenas nem acessa rede/disco direto.
## - self_test() faz checagens rápidas e baratas (roda no boot de debug e nos
##   testes de integração). Retorna lista de erros (vazia = ok).

enum Status { STUB, WIP, READY }

## ID estável do módulo (ex.: "alchemy").
var id: String = ""
## Número do agente dono (1..10).
var agent: int = 0
var title: String = ""
var version: String = "0.0.0"
var status: Status = Status.STUB
## IDs de módulos dos quais este depende (setup roda depois deles).
var dependencies: PackedStringArray = []


func setup() -> void:
	pass


func self_test() -> PackedStringArray:
	return PackedStringArray()


func status_name() -> String:
	return Status.keys()[status].to_lower()


func describe() -> Dictionary:
	return {
		"id": id,
		"agent": agent,
		"title": title,
		"version": version,
		"status": status_name(),
		"dependencies": Array(dependencies),
	}
