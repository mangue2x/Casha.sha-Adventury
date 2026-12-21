extends GameModule
## Módulo 08 — História e quests.
## Diálogos com escolhas. O host guarda em que ponto da conversa cada jogador
## está, então a resposta enviada é só o número da opção.

const MAX_REPUTATION := 100

var _talks: Dictionary = {}  # player_id -> {npc, node}


func _init() -> void:
	id = "quests"
	agent = 8
	title = "História e quests"
	version = "0.2.0"
	status = Status.WIP
	dependencies = ["core", "character", "world"]


func setup() -> void:
	GameSession.register_handler("quests.talk", _on_talk)
	GameSession.register_handler("quests.choose", _on_choose)


func reputation(player_id: String, region_id: String) -> int:
	var journal: Dictionary = _character().sheet(player_id).get("journal", {})
	return int(journal.get("reputation", {}).get(region_id, 0))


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
	_talks[pid] = {"npc": npc.id, "node": npc["return"] if known else npc.start}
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
	if amount == 0:
		return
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
	return errs
