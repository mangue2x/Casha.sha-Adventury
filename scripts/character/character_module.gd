extends GameModule
## Módulo 03 — Personagem e famílias.
## Guarda as fichas da sessão (player_id -> save do jogador) e valida no host
## o Ritual da Casha e o gasto de pontos de atributo.

var _sheets: Dictionary = {}


func _init() -> void:
	id = "character"
	agent = 3
	title = "Personagem e famílias"
	version = "0.7.0"
	status = Status.WIP
	dependencies = ["core"]


func setup() -> void:
	GameSession.register_handler("character.perform_ritual", _on_perform_ritual)
	GameSession.register_handler("character.spend_points", _on_spend_points)


## Entrega ao módulo a ficha carregada do save (ou nova, sem identidade).
func load_sheet(sheet: Dictionary) -> void:
	_sheets[str(sheet.player_id)] = sheet


func unload_all() -> void:
	_sheets.clear()


func sheet(player_id: String) -> Dictionary:
	return _sheets.get(player_id, {})


## Valores de combate da ficha, sem elixires nem arma.
func stats(player_id: String) -> Dictionary:
	var s := sheet(player_id)
	var out := CharacterRules.derived(s.get("progression", {}).get("attributes", {}), lineage(player_id))
	out.speed += trait_of(player_id, "speed_pct") / 100.0
	out.dodge_wait *= 1.0 + trait_of(player_id, "dodge_wait_pct") / 100.0
	out.heal_mult *= 1.0 + trait_of(player_id, "heal_taken_pct") / 100.0
	out.power_mult += trait_of(player_id, "power_pct") / 100.0
	out.elixir_power *= 1.0 + trait_of(player_id, "elixir_pct") / 100.0
	out.elixir_duration *= 1.0 + trait_of(player_id, "elixir_pct") / 100.0
	return out


func lineage(player_id: String) -> Dictionary:
	return DataRegistry.get_def("lineages", str(sheet(player_id).get("identity", {}).get("lineage", "")))


func passive(player_id: String) -> Dictionary:
	return DataRegistry.get_def("passives", str(lineage(player_id).get("passive", "")))


## Id do Poder de Raça.
func power(player_id: String) -> String:
	return str(lineage(player_id).get("power", ""))


## Soma do modificador `key` na vantagem, na fraqueza e na passiva. 0 se não houver.
func trait_of(player_id: String, key: String) -> float:
	return float(lineage(player_id).get("mods", {}).get(key, 0.0)) + float(passive(player_id).get("mods", {}).get(key, 0.0))


## Só o host chama.
func add_coins(player_id: String, amount: int) -> void:
	if GameSession.is_authority() and has_character(player_id):
		var p: Dictionary = sheet(player_id).progression
		p["coins"] = int(p.get("coins", 0)) + amount


func has_character(player_id: String) -> bool:
	return not (sheet(player_id).get("identity", {}) as Dictionary).is_empty()


## Dá experiência a um personagem. Só o host chama.
func grant_xp(player_id: String, amount: int) -> int:
	if not GameSession.is_authority() or not has_character(player_id):
		return 0
	var s := sheet(player_id)
	var gained := CharacterRules.grant_xp(s.progression, amount,
		int(s.identity.bonus.learning_pct) + int(trait_of(player_id, "xp_pct")),
		str(s.identity.lineage))
	if gained > 0:
		EventBus.player_leveled_up.emit(player_id, int(s.progression.level))
	return gained


func _on_perform_ritual(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _sheets.has(pid):
		return Intent.fail("no_sheet")
	if has_character(pid):
		return Intent.fail("ritual_already_done")
	if typeof(intent.payload.get("name")) != TYPE_STRING:
		return Intent.fail("bad_name")
	var name := Ritual.clean_name(intent.payload.name)
	if name.is_empty():
		return Intent.fail("bad_name")
	var lineage: Variant = intent.payload.get("lineage", "")
	if typeof(lineage) != TYPE_STRING or (lineage != "" and not DataRegistry.has_def("lineages", lineage)):
		return Intent.fail("bad_lineage")
	# A seed é sorteada pelo host e nunca vem do jogador.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := Ritual.perform(name, rng.randi(), lineage)
	var s := sheet(pid)
	s.identity = result.identity
	s.progression = {"level": 1, "xp": 0, "points": 0, "coins": 0, "attributes": result.attributes, "mastery": {}}
	s.journal.biography = result.biography
	s.location.region_id = result.identity.region
	EventBus.character_created.emit(pid)
	return Intent.ok({"player_id": pid, "identity": s.identity.duplicate(true),
		"progression": s.progression.duplicate(true), "biography": result.biography})


func _on_spend_points(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	var p: Dictionary = intent.payload
	if typeof(p.get("attribute")) != TYPE_STRING or typeof(p.get("amount")) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_payload")
	var err := CharacterRules.spend_points(sheet(pid).progression, p.attribute, int(p.amount))
	if err != "":
		return Intent.fail(err)
	return Intent.ok({"player_id": pid, "progression": sheet(pid).progression.duplicate(true)})


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for l in DataRegistry.list_defs("lineages"):
		for a: String in [l.primary, l.secondary]:
			if not DataRegistry.has_def("attributes", a):
				errs.append("linhagem %s com atributo inexistente %s" % [l.id, a])
		if not DataRegistry.has_def("passives", l.passive):
			errs.append("linhagem %s com passiva inexistente" % l.id)
		if not DataRegistry.has_def("powers", l.power):
			errs.append("linhagem %s com poder inexistente" % l.id)
		if l.primary == l.secondary:
			errs.append("linhagem %s com atributos iguais" % l.id)
	for t in DataRegistry.list_defs("talents"):
		if not DataRegistry.has_def("attributes", t.attribute):
			errs.append("talento %s com atributo inexistente" % t.id)
	for c in DataRegistry.list_ids("classes"):
		if not Ritual.CLASS_OUTFIT.has(c) or not Ritual.CLASS_WEAPON.has(c):
			errs.append("classe %s sem roupa ou arma de origem" % c)
	return errs
