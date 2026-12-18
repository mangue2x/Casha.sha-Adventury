class_name SaveMigrations
extends RefCounted
## Migrações de schema de save. Dono: Agente 10 (padrão definido pelo Agente 01).
##
## Ao incrementar Schema.SAVE_SCHEMA_VERSION de N para N+1:
## 1. Crie a função _<kind>_v<N>_to_v<N+1>(data) -> Dictionary abaixo.
## 2. Registre-a em _step().
## 3. Adicione um teste em tests/unit/test_save.gd com um save real da versão N
##    (guarde exemplos em tests/fixtures/saves/).
## Migrações NUNCA rerrolam identidade nem apagam itens: só reorganizam/defaultam.


## Leva data da versão `from_version` até Schema.SAVE_SCHEMA_VERSION.
static func migrate(kind: String, from_version: int, data: Dictionary) -> Dictionary:
	if from_version < 1:
		return {"ok": false, "error": "unknown_version"}
	var current := data.duplicate(true)
	var v := from_version
	while v < Schema.SAVE_SCHEMA_VERSION:
		var step := _step(kind, v, current)
		if not step.ok:
			return step
		current = step.data
		v += 1
	return {"ok": true, "data": current}


static func _step(kind: String, version: int, data: Dictionary) -> Dictionary:
	match [kind, version]:
		# Exemplo para a primeira mudança futura:
		# [Schema.KIND_PLAYER, 1]:
		# 	return {"ok": true, "data": _player_v1_to_v2(data)}
		_:
			return {"ok": false, "error": "no_migration_%s_v%d" % [kind, version]}
