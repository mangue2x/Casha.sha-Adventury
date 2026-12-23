extends GameModule
## Módulo 05 — rumores que os frequentadores do Bora Bora contam (data/rumors.json).
## O jogador ouve, confere no mundo e descobre se era verdade. Fica em
## journal.rumors, {id: ""}: vazio é por conferir; depois, o `truth` do rumor.
##
## check.kind: ponto (spots.json), lugar (places.json), conversa (npcs.json),
## vendedor (sellers.json), expedicao, vinculo (Primordial) ou peixe.

const COINS := 10  # pela caminhada, uma vez por rumor
const TRUTHS := {"verdade": "Verdade", "meia_verdade": "Meia verdade", "mentira": "Conversa fiada"}


func _init() -> void:
	id = "rumors"
	agent = 5
	title = "Rumores do Bora Bora"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "scenery", "quests", "companions", "fishing"]


func setup() -> void:
	EventBus.expedition_completed.connect(func(pid: String, expedition: String) -> void: check(pid, "expedicao", expedition))
	EventBus.companion_bonded.connect(func(pid: String, species: String) -> void: check(pid, "vinculo", species))
	EventBus.fish_caught.connect(func(pid: String, fish: String) -> void: check(pid, "peixe", fish))


## Rumores que o jogador já ouviu, na ordem do arquivo: [{def, state}].
func heard(player_id: String) -> Array:
	var book := _book(player_id)
	return DataRegistry.list_defs("rumors").filter(func(r: Dictionary) -> bool: return book.has(r.id)) \
		.map(func(r: Dictionary) -> Dictionary: return {"def": r, "state": str(book[r.id])})


## Só o host. O próximo rumor que esta pessoa ainda não contou, ou "".
func tell(player_id: String, npc: String) -> String:
	for rumor in DataRegistry.list_defs("rumors"):
		if rumor.npc == npc and not _book(player_id).has(rumor.id):
			_character().sheet(player_id).journal.get_or_add("rumors", {})[rumor.id] = ""
			if _knows(player_id, rumor.check):
				_settle(player_id, rumor)
			return rumor.text
	return ""


## O jogador ouviu um rumor sobre este ponto e ainda não foi olhar?
func is_waiting(player_id: String, spot: String) -> bool:
	return heard(player_id).any(func(r: Dictionary) -> bool:
		return r.state == "" and r.def.check.kind == "ponto" and r.def.check.target == spot)


## Só o host. Algo aconteceu: resolve os rumores que dependiam disso.
func check(player_id: String, kind: String, target: String) -> void:
	if not GameSession.is_authority() or not _character().has_character(player_id):
		return
	for r: Dictionary in heard(player_id):
		if r.state == "" and r.def.check.kind == kind and r.def.check.target == target:
			_settle(player_id, r.def)


func _settle(player_id: String, rumor: Dictionary) -> void:
	_character().sheet(player_id).journal.rumors[rumor.id] = rumor.truth
	_character().add_coins(player_id, COINS)


## O jogador já tinha visto isto antes de ouvir o rumor?
func _knows(player_id: String, what: Dictionary) -> bool:
	match what.kind:
		"ponto":
			return ModuleRegistry.get_module("scenery").found(player_id, what.target)
		"expedicao":
			return ModuleRegistry.get_module("quests").expeditions_done(player_id, what.target) > 0
		"vinculo":
			return not ModuleRegistry.get_module("companions").bonded(player_id, what.target).is_empty()
		"peixe":
			return _character().sheet(player_id).journal.get("fish", {}).has(what.target)
	return false


func _book(player_id: String) -> Dictionary:
	var saved: Variant = _character().sheet(player_id).get("journal", {}).get("rumors", {})
	return saved if saved is Dictionary else {}


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func self_test() -> PackedStringArray:
	var kinds := {"ponto": "spots", "lugar": "places", "conversa": "npcs", "vendedor": "sellers", "expedicao": "expeditions",
		"vinculo": "companions", "peixe": "fish"}
	var errs := PackedStringArray()
	for r in DataRegistry.list_defs("rumors"):
		if not DataRegistry.has_def("npcs", r.npc):
			errs.append("rumor %s sem quem conte" % r.id)
		if not TRUTHS.has(r.truth):
			errs.append("rumor %s sem resposta" % r.id)
		if not kinds.has(r.check.kind) or not DataRegistry.has_def(kinds[r.check.kind], r.check.target):
			errs.append("rumor %s não tem como ser conferido" % r.id)
	return errs
