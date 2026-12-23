class_name EnemyBase
extends RefCounted
## Módulo 06 — o que um inimigo humanoide tem a mais que as outras criaturas.
## O estado continua no dicionário de CombatModule.enemies, que vai pela rede; os
## números vêm de data/enemies.json (`role`, `ai`, `guard` e `moves`).

const BEHAVIOR := "humanoide"
const ROLES := ["frente", "flanco", "pesado", "guarda", "distancia", "apoio"]
const RANGED := ["distancia", "apoio"]
const AI_KEYS := ["reaction", "prefer", "aggression", "dodge_pct", "block_pct", "recover", "coordination"]
const COMMON := {"coordination": 0.5}   # o que uma criatura comum tem de grupo
const APPEAR_TIME := 0.66


static func is_one(e: Dictionary) -> bool:
	return e.def.behavior == BEHAVIOR


## Campos que toda criatura carrega para a máquina de estados dos humanoides.
static func blank() -> Dictionary:
	return {"span": 0.0, "claim": false, "alarm": -1.0, "wary": 0.0, "seen_at": Vector2.ZERO, "lost": 0.0,
		"orbit": 1.0, "guard": 0.0, "struck": {}, "swing": 0.0, "side": 1.0, "heal_rest": 0.0, "spot": Vector2.ZERO}


static func ai(e: Dictionary, key: String) -> float:
	return float(e.def.get("ai", COMMON)[key])


static func move(e: Dictionary, id: String) -> Dictionary:
	for m: Dictionary in e.def.get("moves", []):
		if m.id == id:
			return m
	return {}


static func is_ranged(e: Dictionary) -> bool:
	return e.def.get("role", "") in RANGED or e.def.behavior == "atirador"


## Problemas na definição, para o self_test do módulo de combate.
static func problems(def: Dictionary) -> PackedStringArray:
	var errs := PackedStringArray()
	var sheet := "res://assets/enemies/humanoids/%s.tres" % def.sprite
	if not ResourceLoader.exists(sheet):
		errs.append("humanoide %s sem animações" % def.id)
	if def.get("role", "") not in ROLES:
		errs.append("humanoide %s sem função" % def.id)
	for key: String in AI_KEYS:
		if not def.get("ai", {}).has(key):
			errs.append("humanoide %s sem %s" % [def.id, key])
	var ids: Array = def.get("moves", []).map(func(m: Dictionary) -> String: return m.id)
	if ids.is_empty():
		errs.append("humanoide %s sem golpes" % def.id)
	for m: Dictionary in def.get("moves", []):
		if m.kind not in EnemyCombat.KINDS:
			errs.append("humanoide %s: golpe %s de tipo desconhecido" % [def.id, m.id])
		if m.has("next") and m.next not in ids:
			errs.append("humanoide %s: %s continua em golpe que não existe" % [def.id, m.id])
	return errs
