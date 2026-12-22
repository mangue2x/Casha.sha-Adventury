extends GameModule
## Módulo 07 — Primordiais.
## O vínculo só acontece na etapa "vincular" de uma missão. O companheiro ativo
## segue o jogador e ataca sozinho.

const FOLLOW_DISTANCE := 22.0
const FOLLOW_SPEED := 110.0
const TELEPORT_DISTANCE := 130.0
const MAX_RESERVE := 2

## player_id -> {pos, cooldown, since_attack, facing_left}.
var followers: Dictionary = {}


func _init() -> void:
	id = "companions"
	agent = 7
	title = "Primordiais"
	version = "0.5.0"
	status = Status.WIP
	dependencies = ["core", "combat", "quests"]


func setup() -> void:
	GameSession.register_handler("companions.bond", _on_bond)
	EventBus.entity_defeated.connect(_on_entity_defeated)


## Espécie que acompanha o jogador, ou "".
func active(player_id: String) -> String:
	return str(_character().sheet(player_id).get("companions", {}).get("active", ""))


## Dados do vínculo: {instance_id, level, xp}. Vazio se não houver.
func bonded(player_id: String, species: String) -> Dictionary:
	return _character().sheet(player_id).get("companions", {}).get("bonded", {}).get(species, {})


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	if _world().map == null:
		followers.clear()
		return
	_place_waiting()
	for pid: String in followers.keys():
		if _world().actor(pid).is_empty():
			followers.erase(pid)  # o dono saiu da sala
	var dt := clampf(delta, 0.0, 0.1)
	for pid: String in _world().player_ids():
		var species := active(pid)
		if species == "" or _combat().perks.companion_off():
			followers.erase(pid)
			continue
		var goal: Vector2 = _world().actor(pid).position
		if not followers.has(pid):
			followers[pid] = {"pos": goal, "cooldown": 0.5, "since_attack": 10.0, "facing_left": false}
		var f: Dictionary = followers[pid]
		f.cooldown = maxf(0.0, f.cooldown - dt)
		f.since_attack += dt
		var distance: float = f.pos.distance_to(goal)
		if distance > TELEPORT_DISTANCE:
			f.pos = goal
		elif distance > FOLLOW_DISTANCE:
			f.facing_left = goal.x < f.pos.x
			f.pos = f.pos.move_toward(goal, minf(FOLLOW_SPEED * dt, distance - FOLLOW_DISTANCE))
		if f.cooldown <= 0.0:
			_attack(pid, species, f)


func net_state() -> Dictionary:
	var out := {}
	for pid: String in followers:
		var f: Dictionary = followers[pid]
		out[pid] = [f.pos, f.since_attack, f.facing_left]
	return out


func net_apply(state: Dictionary) -> void:
	for pid: String in followers.keys():
		if not state.has(pid):
			followers.erase(pid)
	for pid: String in state:
		var s: Array = state[pid]
		if not followers.has(pid):
			followers[pid] = {"pos": s[0]}
		followers[pid].merge({"net_pos": s[0], "since_attack": s[1], "facing_left": s[2]}, true)


func net_advance(delta: float) -> void:
	for f: Dictionary in followers.values():
		f.pos = _world().net_glide(f.pos, f.net_pos, delta)
		f.since_attack += delta


func _attack(pid: String, species: String, f: Dictionary) -> void:
	var rules := _rules()
	if _combat().player(pid).get("down", true):
		return
	var target: String = _combat().nearest_enemy(f.pos,
		float(rules.range) * (1.0 + _character().trait_of(pid, "companion_range_pct") / 100.0))
	if target == "":
		return
	var element: String = DataRegistry.get_def("companions", species).element
	var spirit := int(_character().sheet(pid).progression.attributes.get("esp", 0))
	var power := float(rules.power) + spirit * float(rules.power_per_esp) \
		+ float(rules.power_per_level) * (int(bonded(pid, species).get("level", 1)) - 1)
	# Elixir do mesmo elemento fortalece o companheiro.
	if _alchemy().effects(pid).any(func(e: Dictionary) -> bool: return e.element == element):
		power *= float(rules.synergy_mult) + _character().trait_of(pid, "companion_synergy_pct") / 100.0
	power *= 1.0 + _combat().specs.mod(pid, "companion_pct") / 100.0
	power *= _combat().perks.companion_mult(pid)
	f.cooldown = float(rules.interval) / (1.0 + _character().trait_of(pid, "companion_haste_pct") / 100.0)
	f.since_attack = 0.0
	f.facing_left = _combat().enemies[target].pos.x < f.pos.x
	var enemy: Dictionary = _combat().enemies[target]
	enemy.slow = maxf(enemy.slow, _character().trait_of(pid, "companion_slow_s"))
	_combat().companion_hit(pid, target, power, element)


## Coloca o Primordial à espera de quem está na etapa de vínculo: na sala do
## chefe vencido ou, para quem saiu antes, perto da entrada das ruínas.
func _place_waiting() -> void:
	var map: VillageMap = _world().map
	var cell := Vector2i(-1, -1)
	var dungeon := map as DungeonMap
	if dungeon != null:
		for room in dungeon.rooms:
			if room.kind == "chefe" and room.cleared:
				cell = room.rect.get_center()
	elif map is WildMap:
		cell = (map as WildMap).beside_ruins(3.0)
	if cell.x < 0 or map.features.has(cell):
		return
	for pid: String in _world().player_ids():
		var species: String = _quests().species_to_bond(pid)
		if species != "":
			map.features[cell] = {"kind": "primordial", "species": species, "used": false}
			return


func _on_bond(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var species: String = _quests().species_to_bond(pid)
	if species == "":
		return Intent.fail("quest_required")
	var feature: Dictionary = _world().near_feature(pid)
	if feature.get("kind", "") != "primordial" or feature.species != species:
		return Intent.fail("too_far")
	var companions: Dictionary = _character().sheet(pid).companions
	if not companions.has("bonded"):
		companions["bonded"] = {}
	if companions.bonded.has(species):
		return Intent.fail("already_bonded")
	companions.bonded[species] = {"instance_id": Ids.new_id(Ids.PREFIX_COMPANION), "level": 1, "xp": 0}
	if companions.active == "":
		companions.active = species
	elif companions.reserve.size() < MAX_RESERVE:
		companions.reserve.append(species)
	else:
		companions.sanctuary.append(species)
	_quests().bond_done(pid, species)
	# O Primordial continua à vista só se outro jogador ainda precisa dele.
	feature.used = not _world().player_ids().any(func(other: String) -> bool: return _quests().species_to_bond(other) == species)
	EventBus.companion_bonded.emit(pid, species)
	return Intent.ok({"player_id": pid, "species": species})


## O companheiro aprende metade da experiência das criaturas vencidas pelo dono.
func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = _combat().enemies.get(target_id, {})
	for pid: String in enemy.get("hitters", {}):
		var bond := bonded(pid, active(pid))
		if bond.is_empty():
			continue
		bond.xp = int(bond.xp) + int(float(enemy.def.xp) * int(enemy.level) / 2.0)
		while int(bond.level) < int(_rules().max_level) and int(bond.xp) >= CharacterRules.xp_to_next(int(bond.level)):
			bond.xp = int(bond.xp) - CharacterRules.xp_to_next(int(bond.level))
			bond.level = int(bond.level) + 1


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "primordiais")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for c in DataRegistry.list_defs("companions"):
		if not ResourceLoader.exists("res://assets/primordiais/%s.png" % c.id):
			errs.append("primordial %s sem sprite" % c.id)
	return errs
