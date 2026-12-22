extends GameModule
## Módulo 08 — História e quests.
## Diálogos com escolhas. O host guarda em que ponto da conversa cada jogador
## está, então a resposta enviada é só o número da opção.
## Missões: o progresso fica em journal.quests, {id: {step, done}}. Cada etapa
## vencida vale para quem está no grupo e já chegou nela.

const MAX_REPUTATION := 100

var _talks: Dictionary = {}  # player_id -> {npc, node}


func _init() -> void:
	id = "quests"
	agent = 8
	title = "História e quests"
	version = "0.6.0"
	status = Status.WIP
	dependencies = ["core", "character", "world"]


func setup() -> void:
	GameSession.register_handler("quests.talk", _on_talk)
	GameSession.register_handler("quests.choose", _on_choose)
	EventBus.entity_defeated.connect(_on_entity_defeated)


func reputation(player_id: String, region_id: String) -> int:
	var journal: Dictionary = _character().sheet(player_id).get("journal", {})
	return int(journal.get("reputation", {}).get(region_id, 0))


# --- Missões


func _quests_of(player_id: String) -> Dictionary:
	var journal: Dictionary = _character().sheet(player_id).get("journal", {})
	if not journal.has("quests"):
		journal["quests"] = {}
	return journal.quests


func is_done(player_id: String, quest_id: String) -> bool:
	return _quests_of(player_id).get(quest_id, {}).get("done", false)


## Etapa atual da missão. Vazio se não começou ou se já terminou.
func current_step(player_id: String, quest_id: String) -> Dictionary:
	var progress: Dictionary = _quests_of(player_id).get(quest_id, {})
	if progress.is_empty() or progress.done:
		return {}
	return DataRegistry.get_def("quests", quest_id).steps[int(progress.step)]


## Frase curta com o que fazer agora.
func objective(player_id: String) -> String:
	for quest in DataRegistry.list_defs("quests"):
		var step := current_step(player_id, quest.id)
		if not step.is_empty():
			var text: String = step.text
			if step.kind == "entregar":
				text += " (%d/%d)" % [mini(_alchemy().count(player_id, step.item), int(step.amount)), int(step.amount)]
			return text
		if not is_done(player_id, quest.id):
			return "Converse com %s." % DataRegistry.get_def("npcs", quest.giver).name
	return ""


## Missões em aberto do jogador, na ordem de objective(): {quest, state, step, main}.
## state: "disponivel", "ativa" ou "pronta" (só falta falar com quem pediu).
func tracked(player_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for quest in DataRegistry.list_defs("quests"):
		if is_done(player_id, quest.id):
			continue
		var step := current_step(player_id, quest.id)
		var state := "ativa"
		if step.is_empty():
			state = "disponivel"
		elif step.kind == "falar" or (step.kind == "entregar" and _alchemy().count(player_id, step.item) >= int(step.amount)):
			state = "pronta"
		out.append({"quest": quest.id, "state": state, "step": step, "main": out.is_empty() and quest.type != "secundaria"})
	return out


## Espécie que o jogador pode vincular agora, ou "".
func species_to_bond(player_id: String) -> String:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "vincular":
			return step.species
	return ""


## Chamado pelo módulo de Primordiais depois de criar o vínculo.
func bond_done(player_id: String, species: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "vincular" and step.species == species:
			_advance(player_id, quest_id)


func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = ModuleRegistry.get_module("combat").enemies.get(target_id, {})
	if enemy.is_empty():
		return
	for pid: String in _world().player_ids():
		for quest_id in DataRegistry.list_ids("quests"):
			var step := current_step(pid, quest_id)
			if step.get("kind", "") == "derrotar" and step.target == enemy.type:
				_advance(pid, quest_id)


func _advance(player_id: String, quest_id: String) -> void:
	var progress: Dictionary = _quests_of(player_id)[quest_id]
	progress.step = int(progress.step) + 1
	if progress.step >= DataRegistry.get_def("quests", quest_id).steps.size():
		progress.done = true
		_reward(player_id, DataRegistry.get_def("quests", quest_id))
	EventBus.quest_updated.emit(quest_id, "done" if progress.done else str(progress.step))


func _reward(player_id: String, quest: Dictionary) -> void:
	_alchemy().potions(player_id)
	for item: String in quest.rewards.items:
		_alchemy().add_item(player_id, item, int(quest.rewards.items[item]))
	_add_reputation(player_id, int(quest.rewards.reputation))
	var memory := {"id": quest.id, "text": quest.memory}
	_character().sheet(player_id).journal.memories.append(memory)
	EventBus.memory_recorded.emit(quest.id)
	_character().grant_xp(player_id, int(quest.rewards.xp))


## Conversa de missão do morador, ou "" quando ele não tem nada a tratar.
func _quest_node(player_id: String, npc_id: String) -> String:
	for quest in DataRegistry.list_defs("quests"):
		if quest.giver != npc_id or is_done(player_id, quest.id):
			continue
		var step := current_step(player_id, quest.id)
		if step.is_empty():
			return "missao_nova"
		var ready: bool = step.kind == "entregar" and _alchemy().count(player_id, step.item) >= int(step.amount)
		return "missao_%s%s" % [step.id, "_pronto" if ready else ""]
	return ""


## Executa a ação de missão de uma opção. Retorna "" ou um código de erro.
func _quest_action(player_id: String, npc_id: String, action: String) -> String:
	for quest in DataRegistry.list_defs("quests"):
		if quest.giver != npc_id or is_done(player_id, quest.id):
			continue
		var step := current_step(player_id, quest.id)
		match action:
			"aceitar":
				if not step.is_empty():
					return "already_started"
				_quests_of(player_id)[quest.id] = {"step": 0, "done": false}
				EventBus.quest_updated.emit(quest.id, "0")
				return ""
			"entregar":
				if step.get("kind", "") != "entregar" or not _alchemy().spend(player_id, step.item, int(step.amount)):
					return "not_enough_items"
				_advance(player_id, quest.id)
				return ""
			"concluir":
				if step.get("kind", "") != "falar":
					return "wrong_step"
				_advance(player_id, quest.id)
				return ""
	return "no_quest"


# --- Conversas


func _on_talk(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var npc := DataRegistry.get_def("npcs", str(intent.payload.get("npc", "")))
	if npc.is_empty():
		return Intent.fail("unknown_npc")
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _world().is_near_npc(pid, npc.id):
		return Intent.fail("too_far")
	var known := false
	for d: Dictionary in _character().sheet(pid).journal.decisions:
		known = known or str(d.id).begins_with(npc.id + "/")
	_talks[pid] = {"npc": npc.id, "node": npc.start}
	if known:
		var quest_node := _quest_node(pid, npc.id)
		_talks[pid].node = quest_node if quest_node != "" else npc["return"]
	return Intent.ok(_view(pid))


func _on_choose(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _talks.has(pid):
		return Intent.fail("not_talking")
	var talk: Dictionary = _talks[pid]
	if not _world().is_near_npc(pid, talk.npc):
		_talks.erase(pid)
		return Intent.fail("too_far")
	var node: Dictionary = DataRegistry.get_def("npcs", talk.npc).nodes[talk.node]
	var raw: Variant = intent.payload.get("option")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) < 0 or int(raw) >= node.options.size():
		return Intent.fail("bad_option")
	var option: Dictionary = node.options[int(raw)]
	if option.has("quest"):
		var err := _quest_action(pid, talk.npc, option.quest)
		if err != "":
			return Intent.fail(err)
	_record(pid, "%s/%s" % [talk.npc, talk.node], int(raw), int(option.get("reputation", 0)))
	if option.goto == "":
		_talks.erase(pid)
		return Intent.ok({"player_id": pid, "ended": true})
	talk.node = option.goto
	return Intent.ok(_view(pid))


## Cada ponto da conversa conta uma vez só, para não acumular reputação repetindo.
func _record(player_id: String, decision_id: String, option: int, amount: int) -> void:
	var journal: Dictionary = _character().sheet(player_id).journal
	for d: Dictionary in journal.decisions:
		if d.id == decision_id:
			return
	journal.decisions.append({"id": decision_id, "option": option})
	_add_reputation(player_id, amount)


func _add_reputation(player_id: String, amount: int) -> void:
	if amount == 0:
		return
	var journal: Dictionary = _character().sheet(player_id).journal
	var region: String = _world().map.region_id
	var value := clampi(reputation(player_id, region) + amount, -MAX_REPUTATION, MAX_REPUTATION)
	if not journal.has("reputation"):
		journal["reputation"] = {}
	journal.reputation[region] = value


func _view(player_id: String) -> Dictionary:
	var talk: Dictionary = _talks[player_id]
	var npc := DataRegistry.get_def("npcs", talk.npc)
	var node: Dictionary = npc.nodes[talk.node]
	var d: Dictionary = _character().sheet(player_id).identity
	var text: String = str(node.text).format({
		"nome": d.name,
		"familia": DataRegistry.get_def("families", d.family).name,
		"regiao": DataRegistry.get_def("regions", _world().map.region_id).name,
		"afinidade": DataRegistry.get_def("elements", d.affinity).name,
	})
	return {"player_id": player_id, "ended": false, "npc": npc.id, "text": text,
		"options": node.options.map(func(o: Dictionary) -> String: return o.text)}


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for npc in DataRegistry.list_defs("npcs"):
		for first: String in [npc.start, npc["return"]]:
			if not npc.nodes.has(first):
				errs.append("%s: conversa inexistente %s" % [npc.id, first])
		for node_id: String in npc.nodes:
			if npc.nodes[node_id].options.is_empty():
				errs.append("%s/%s sem saída" % [npc.id, node_id])
			for o: Dictionary in npc.nodes[node_id].options:
				if o.goto != "" and not npc.nodes.has(o.goto):
					errs.append("%s/%s leva a %s, que não existe" % [npc.id, node_id, o.goto])
	for quest in DataRegistry.list_defs("quests"):
		var nodes: Dictionary = DataRegistry.get_def("npcs", quest.giver).get("nodes", {})
		if not nodes.has("missao_nova"):
			errs.append("missão %s sem conversa inicial" % quest.id)
		for step: Dictionary in quest.steps:
			if not nodes.has("missao_" + step.id):
				errs.append("missão %s sem conversa para a etapa %s" % [quest.id, step.id])
			if step.kind == "entregar" and not (nodes.has("missao_%s_pronto" % step.id) and DataRegistry.has_def("ingredients", step.item)):
				errs.append("missão %s com entrega inválida" % quest.id)
			if step.kind == "derrotar" and not DataRegistry.has_def("enemies", step.target):
				errs.append("missão %s com alvo inexistente" % quest.id)
			if step.kind == "vincular" and not DataRegistry.has_def("companions", step.species):
				errs.append("missão %s com Primordial inexistente" % quest.id)
	return errs
