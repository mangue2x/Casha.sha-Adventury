class_name SaveMigrations
extends RefCounted
## Migrações de schema de save. Dono: Módulo 10 (padrão definido pelo Módulo 01).
##
## Ao incrementar Schema.SAVE_SCHEMA_VERSION de N para N+1:
## 1. Crie a função _<kind>_v<N>_to_v<N+1>(data) -> Dictionary abaixo.
## 2. Registre-a em _step().
## 3. Adicione um teste em tests/unit/test_save.gd com um save real da versão N
##    (guarde exemplos em tests/fixtures/saves/).
## Migrações NUNCA rerrolam identidade nem apagam itens: só reorganizam/defaultam.


const LINEAGE_OF_RACE := {
	"humano": "crianca", "sylvan": "mendigo", "terrano": "clt",
	"umbrano": "taroba", "feral": "peludinho", "aquaris": "mariapolus",
}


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
		[Schema.KIND_PLAYER, 1]:
			return {"ok": true, "data": _player_v1_to_v2(data)}
		[_, 1]:
			return {"ok": true, "data": data}  # só a ficha do jogador mudou
		_:
			return {"ok": false, "error": "no_migration_%s_v%d" % [kind, version]}


## v0.7: as raças viraram linhagens e o nível máximo caiu de 100 para 50. O
## personagem continua com a aparência, os atributos e os pontos que já tinha.
static func _player_v1_to_v2(data: Dictionary) -> Dictionary:
	var identity: Dictionary = data.get("identity", {})
	if not identity.is_empty() and not identity.has("lineage"):
		identity["lineage"] = LINEAGE_OF_RACE.get(identity.get("race", ""), "crianca")
	var progression: Dictionary = data.get("progression", {})
	if int(progression.get("level", 1)) >= 50:
		progression["level"] = 50
		progression["xp"] = 0
	return data
