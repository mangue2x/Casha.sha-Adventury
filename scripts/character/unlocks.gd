class_name Unlocks
extends RefCounted
## Módulo 03 — regras puras dos desbloqueios (docs/design/DESBLOQUEIOS.md).
## Na ficha: unlocks = {rewards: {linhagem: 0 a 4}, met: [linhagens], tutorial}.
## `rewards` conta as recompensas já recebidas de cada personagem, sempre na ordem
## de STEPS: por isso nenhuma se repete nem é pulada. `met` só diz com quem dá para
## falar de missões: encontrar alguém não libera nada.
## `tutorial`: "" antes do primeiro poder, "bolsa" até a pessoa ver onde ele fica e
## "feito" depois.

const STEPS := ["passiva", "especial", "dominio", "personagem"]
const PASSIVE := 1
const POWER := 2
const DOMAIN := 3
const CHARACTER := 4
const WAITING := "bolsa"
const DONE := "feito"
const NAMES := {"passiva": "Passiva", "especial": "Especial", "dominio": "Expansão de Domínio", "personagem": "Personagem"}


static func blank() -> Dictionary:
	return {"rewards": {}, "met": [], "tutorial": ""}


static func of(sheet: Dictionary) -> Dictionary:
	return sheet.get("unlocks", {})


## Quantas recompensas deste personagem a pessoa já recebeu, de 0 a 4.
static func count(sheet: Dictionary, lineage: String) -> int:
	return clampi(int((of(sheet).get("rewards", {}) as Dictionary).get(lineage, 0)), 0, STEPS.size())


static func has(sheet: Dictionary, lineage: String, step: String) -> bool:
	return step in STEPS and count(sheet, lineage) > STEPS.find(step)


static func met(sheet: Dictionary, lineage: String) -> bool:
	return lineage in of(sheet).get("met", [])


## Libera as missões de um personagem. Retorna true se é a primeira vez.
static func meet(sheet: Dictionary, lineage: String) -> bool:
	if not DataRegistry.has_def("lineages", lineage) or met(sheet, lineage):
		return false
	_open(sheet).met.append(lineage)
	return true


## Entrega a recompensa `step`. Retorna "" ou um código de erro.
static func grant(sheet: Dictionary, lineage: String, step: String) -> String:
	if not DataRegistry.has_def("lineages", lineage) or step not in STEPS:
		return "unknown_reward"
	if has(sheet, lineage, step):
		return "already_granted"
	if count(sheet, lineage) != STEPS.find(step):
		return "out_of_order"
	_open(sheet).rewards[lineage] = count(sheet, lineage) + 1
	return ""


static func _open(sheet: Dictionary) -> Dictionary:
	var u: Dictionary = sheet.get_or_add("unlocks", blank())
	u.merge(blank())
	return u


## Dono de uma passiva ("passive") ou de um poder ("power"), ou "".
static func owner_of(key: String, id: String) -> String:
	if id != "":
		for l in DataRegistry.list_defs("lineages"):
			if l[key] == id:
				return l.id
	return ""


static func can_use(sheet: Dictionary, key: String, id: String) -> bool:
	return has(sheet, owner_of(key, id), "passiva" if key == "passive" else "especial")


## Expansão de Domínio deste personagem, ou "" se ela ainda não existe no jogo.
static func domain_for(lineage: String) -> String:
	var power := str(DataRegistry.get_def("lineages", lineage).get("power", ""))
	for quest in DataRegistry.list_defs("quests"):
		if quest.has("domain") and quest.get("required_power", "") == power:
			return quest.domain
	return ""


## Põe a ficha em ordem ao carregar: o Personalizável não fica com um poder que
## não liberou, nem que o arquivo diga que sim.
static func prepare(sheet: Dictionary) -> void:
	_open(sheet)
	var identity: Dictionary = sheet.get("identity", {})
	if identity.get("custom", false):
		for key: String in ["passive", "power"]:
			if str(identity.get(key, "")) != "" and not can_use(sheet, key, identity[key]):
				identity[key] = ""


## Acesso de uma ficha anterior aos bloqueios. O Personalizável podia usar qualquer
## passiva e qualquer poder, e continua podendo; os domínios que já aprendeu também
## ficam. Os personagens fixos já usam os próprios poderes e não precisam de nada.
static func from_old(sheet: Dictionary) -> Dictionary:
	var out := blank()
	var identity: Dictionary = sheet.get("identity", {})
	if identity.is_empty():
		return out
	out.tutorial = DONE
	if not identity.get("custom", false):
		return out
	var quests: Dictionary = (sheet.get("journal", {}) as Dictionary).get("quests", {})
	for l in DataRegistry.list_defs("lineages"):
		out.rewards[l.id] = POWER
	for quest in DataRegistry.list_defs("quests"):
		if quest.has("domain") and (quests.get(quest.id, {}) as Dictionary).get("done", false):
			out.rewards[owner_of("power", quest.required_power)] = DOMAIN
	return out
