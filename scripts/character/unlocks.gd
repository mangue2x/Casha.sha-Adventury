class_name Unlocks
extends RefCounted
## Módulo 03 — regras puras dos desbloqueios (docs/design/DESBLOQUEIOS.md).
## Na ficha: unlocks = {rewards: {linhagem: 0 a 4}, met: [linhagens], tutorial}.
## `rewards` conta as recompensas já recebidas de cada personagem, sempre na ordem
## de STEPS: por isso nenhuma se repete nem é pulada. `met` só diz com quem dá para
## falar de missões: encontrar alguém não libera nada.
## `tutorial`: "" antes do primeiro poder, "bolsa" até a pessoa ver onde ele fica e
## "feito" depois.

## Empréstimo: enquanto as missões não ficam prontas, o Personalizável usa qualquer
## passiva, qualquer especial e as Expansões de Domínio que já existem, em qualquer
## nível. Nada disso é gravado como recompensa. Para retirar,
## troque por false: prepare() tira de cada ficha o que não foi ganho de verdade.
const LENDING := false
## Nível da Expansão de Domínio, para todos.
const DOMAIN_LEVEL := 30
const EARLY_LEVEL := 10  # o que ela pedia até a v0.304.0
## Personagens com domínio pronto e sem prova do Mestre das Expansões.
const WITHOUT_TRIAL := ["peludinho", "mariapolus", "ratao"]

const STEPS := ["passiva", "especial", "dominio", "personagem"]
const PASSIVE := 1
const POWER := 2
const DOMAIN := 3
const CHARACTER := 4
const WAITING := "bolsa"
const DONE := "feito"
const NAMES := {"passiva": "Passiva", "especial": "Especial", "dominio": "Expansão de Domínio", "personagem": "Personagem"}


## O valor em uso. Só os testes mudam.
static var lending := LENDING


static func blank() -> Dictionary:
	return {"rewards": {}, "met": [], "tutorial": ""}


static func of(sheet: Dictionary) -> Dictionary:
	return sheet.get("unlocks", {})


## Fichas antigas deixam ligadas todas as melhorias que já ganharam.
static func upgrade_on(sheet: Dictionary, power: String) -> bool:
	return power not in of(sheet).get("disabled_upgrades", [])


static func set_upgrade(sheet: Dictionary, power: String, enabled: bool) -> void:
	var unlocks := _open(sheet)
	var disabled: Array = unlocks.get_or_add("disabled_upgrades", [])
	if enabled:
		disabled.erase(power)
		if disabled.is_empty():
			unlocks.erase("disabled_upgrades")
	elif power not in disabled:
		disabled.append(power)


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


## Prêmio de chefe: nada deste personagem é emprestado nem sorteado. Só se ganha
## derrotando o chefe de `prize_of`.
static func is_prize(lineage: String) -> bool:
	return lineage != "" and DataRegistry.get_def("lineages", lineage).has("prize_of")


static func prize_hint(lineage: String) -> String:
	return "Derrote %s para jogar com este personagem." % DataRegistry.get_def("enemies", DataRegistry.get_def("lineages", lineage).prize_of).name


## Dono de uma passiva ("passive") ou de um poder ("power"), ou "".
static func owner_of(key: String, id: String) -> String:
	if id != "":
		for l in DataRegistry.list_defs("lineages"):
			if l[key] == id:
				return l.id
	return ""


static func can_use(sheet: Dictionary, key: String, id: String) -> bool:
	return is_free(sheet, owner_of(key, id), "passiva" if key == "passive" else "especial")


## O especial do Personalizável ainda é a versão fraca (`weak` em data/powers.json)?
## Ela é livre desde o começo e vira a base com a missão do especial.
static func is_weak(sheet: Dictionary, power: String) -> bool:
	var owner := owner_of("power", power)
	return not lending and owner != "" and sheet.get("identity", {}).get("custom", false) and not has(sheet, owner, "especial") \
		and DataRegistry.get_def("powers", power).has("weak")


## O Personalizável pode usar isto agora: ganhou de verdade ou está emprestado. Do
## especial, a versão fraca é sempre livre.
static func is_free(sheet: Dictionary, lineage: String, step: String) -> bool:
	if has(sheet, lineage, step):
		return true
	if not DataRegistry.has_def("lineages", lineage) or is_prize(lineage):
		return false
	if step == "especial":
		return true
	if not lending:
		return false
	return step == "passiva" or (step == "dominio" and domain_for(lineage) != "")


## Prova do Mestre das Expansões que ensina o domínio deste personagem, ou {}.
static func trial_of(lineage: String) -> Dictionary:
	var power := str(DataRegistry.get_def("lineages", lineage).get("power", ""))
	for quest in DataRegistry.list_defs("quests"):
		if quest.has("domain") and quest.get("required_power", "") == power:
			return quest
	return {}


static func passed_trial(sheet: Dictionary, lineage: String) -> bool:
	var quests: Dictionary = (sheet.get("journal", {}) as Dictionary).get("quests", {})
	return (quests.get(trial_of(lineage).get("id", ""), {}) as Dictionary).get("done", false)


## Nível que o domínio pede. Durante o empréstimo, qualquer um serve.
static func domain_level() -> int:
	return 1 if lending else DOMAIN_LEVEL


## Expansão de Domínio deste personagem, ou "" se ela ainda não existe no jogo.
static func domain_for(lineage: String) -> String:
	return trial_of(lineage).get("domain", lineage if lineage in WITHOUT_TRIAL else "")


## Põe a ficha em ordem ao carregar: o Personalizável não fica com um poder que
## não liberou, nem que o arquivo diga que sim. No lugar entra o primeiro que ele
## ganhou, se houver. O especial vazio recebe o da linhagem dele, na versão a que
## tiver direito; a passiva, só durante o empréstimo.
static func prepare(sheet: Dictionary) -> void:
	_open(sheet)
	_keep_early_domain(sheet)
	var identity: Dictionary = sheet.get("identity", {})
	if identity.get("custom", false):
		for key: String in ["passive", "power"]:
			if str(identity.get(key, "")) != "" and not can_use(sheet, key, identity[key]):
				identity[key] = _first_earned(sheet, key)
			if (lending or key == "power") and str(identity.get(key, "")) == "" and not is_prize(identity.get("lineage", "")):
				identity[key] = DataRegistry.get_def("lineages", identity.get("lineage", "")).get(key, "")


## O domínio já pediu nível 10. Quem o tinha antes de ele pedir 30 não perde: a
## ficha é olhada uma vez só, na primeira carga, e guarda a resposta.
static func _keep_early_domain(sheet: Dictionary) -> void:
	var unlocks: Dictionary = sheet.unlocks
	if unlocks.has("early_domain"):
		return
	var level := int(sheet.get("progression", {}).get("level", 1))
	var identity: Dictionary = sheet.get("identity", {})
	var lineage := str(identity.get("lineage", ""))
	var owned: bool = passed_trial(sheet, lineage) or (trial_of(lineage).is_empty() and domain_for(lineage) != "")
	if identity.get("custom", false):
		owned = Array(DataRegistry.list_ids("lineages")).any(func(l: String) -> bool: return has(sheet, l, "dominio"))
	unlocks["early_domain"] = owned and level >= EARLY_LEVEL and level < DOMAIN_LEVEL


## Pode abrir o domínio antes do nível, por já ter podido um dia?
static func has_early_domain(sheet: Dictionary) -> bool:
	return of(sheet).get("early_domain", false)


static func _first_earned(sheet: Dictionary, key: String) -> String:
	for l in DataRegistry.list_defs("lineages"):
		if has(sheet, l.id, "passiva" if key == "passive" else "especial"):
			return l[key]
	return ""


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
		if is_prize(l.id):
			continue
		out.rewards[l.id] = POWER
	for quest in DataRegistry.list_defs("quests"):
		if quest.has("domain") and (quests.get(quest.id, {}) as Dictionary).get("done", false):
			out.rewards[owner_of("power", quest.required_power)] = DOMAIN
	return out
