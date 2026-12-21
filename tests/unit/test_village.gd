extends TestCase
## Módulos 04 e 08: vila, movimento, esquiva e conversas.

const REGIONS := ["ardor", "ludegreens", "piratobas"]

var _seq := 0


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Jogador com personagem, dentro da vila, sem campanha em disco.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var character := ModuleRegistry.get_module("character")
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_world().enter_village(pid, "ardor", 99)
	return pid


func test_village_is_deterministic() -> void:
	var a := VillageMap.generate("ardor", 5)
	var b := VillageMap.generate("ardor", 5)
	check_eq(a.trees, b.trees)
	check_eq(a.houses, b.houses)
	check_eq(a.blocked, b.blocked)
	check(a.trees != VillageMap.generate("ardor", 6).trees, "seeds diferentes deram a mesma vila")


func test_everything_is_reachable() -> void:
	for region: String in REGIONS:
		for s in 60:
			var m := VillageMap.generate(region, s)
			check(m.is_free(VillageMap.SPAWN_CELL), "entrada bloqueada")
			var seen := m.reachable_from(VillageMap.SPAWN_CELL)
			var targets: Array = [VillageMap.PORTAL_CELL + Vector2i.DOWN]
			for house in m.houses:
				targets.append(house + Vector2i(1, 3))
			for t: Vector2i in targets:
				check(seen.has(t), "%s seed %d: %s inalcançável" % [region, s, t])
			for npc: String in VillageMap.NPC_CELLS:
				var near := false
				for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					near = near or seen.has(VillageMap.NPC_CELLS[npc] + step)
				check(near, "%s seed %d: %s inalcançável" % [region, s, npc])


func test_walk_run_and_input_validation() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	a.speed_factor = 1.0
	var start: Vector2 = a.position
	check(_send(pid, "world.input", {"dir": [0, 1]}).ok, "direção válida recusada")
	_world().tick(0.1)
	check(absf(a.position.y - start.y - 6.2) < 0.01, str(a.position - start))
	_send(pid, "world.input", {"dir": [0, 1], "run": true})
	_world().tick(5.0)
	check(a.position.y - start.y < 16.0, "delta grande virou teleporte")
	check_eq(_send(pid, "world.input", {"dir": [9, 0]}).get("error"), "dir_too_long")
	check_eq(_send(pid, "world.input", {"dir": ["a", 0]}).get("error"), "bad_dir")
	check_eq(_send(pid, "world.input").get("error"), "bad_dir")
	_world().leave()


func test_never_enters_blocked_cells() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1500:
		if i % 15 == 0:
			var dir := Vector2.from_angle(rng.randf() * TAU)
			_send(pid, "world.input", {"dir": [dir.x, dir.y], "run": true})
			_send(pid, "world.dodge")
		_world().tick(0.05)
		if not _world().map.is_free(VillageMap.cell_of(a.position)):
			check(false, "entrou em célula bloqueada: %s" % a.position)
			break
	_world().leave()


func test_dodge_moves_and_has_cooldown() -> void:
	var pid := _enter()
	var a: Dictionary = _world().actor(pid)
	var start: Vector2 = a.position
	check(_send(pid, "world.dodge").ok, "esquiva recusada")
	check_eq(_send(pid, "world.dodge").get("error"), "cooldown")
	for i in 10:
		_world().tick(0.1)
	check(absf(a.position.distance_to(start) - 46.0) < 0.5, "distância %s" % a.position.distance_to(start))
	check(_send(pid, "world.dodge").ok, "recarga não terminou")
	_world().leave()


func test_position_is_stored_for_saving() -> void:
	var pid := _enter()
	_world().actor(pid).position = VillageMap.center_of(Vector2i(24, 10))
	_world().leave()
	_world().enter_village(pid, "ardor", 99)
	check_eq(VillageMap.cell_of(_world().actor(pid).position), Vector2i(24, 10))
	_world().leave()


func test_dialogue_needs_distance_and_counts_once() -> void:
	var pid := _enter()
	var quests := ModuleRegistry.get_module("quests")
	check_eq(_send(pid, "quests.talk", {"npc": "seu_tonho"}).get("error"), "too_far")
	check_eq(_send(pid, "quests.talk", {"npc": "ninguem"}).get("error"), "unknown_npc")
	_world().actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.seu_tonho + Vector2i.DOWN)
	var r := _send(pid, "quests.talk", {"npc": "seu_tonho"})
	check(r.ok and "Tonho" in r.changes.text and not "{" in r.changes.text, str(r))
	check_eq(_send(pid, "quests.choose", {"option": 9}).get("error"), "bad_option")
	_send(pid, "quests.choose", {"option": 0})
	_send(pid, "quests.choose", {"option": 0})
	check_eq(quests.reputation(pid, "ardor"), 2)
	check(_send(pid, "quests.choose", {"option": 0}).changes.ended, "conversa deveria terminar")
	check_eq(_send(pid, "quests.choose", {"option": 0}).get("error"), "not_talking")
	check(_send(pid, "quests.talk", {"npc": "seu_tonho"}).ok, "não conversou de novo")
	check_eq(quests.reputation(pid, "ardor"), 2)
	_world().leave()


func test_scene_draws_and_talks() -> void:
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var pid: String = GameSession.local_player_id
	var root := (Engine.get_main_loop() as SceneTree).root
	for region: String in REGIONS:
		character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
		character.sheet(pid).identity.region = region
		save.campaign = {"seed": 12, "participants": []}
		var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
		root.get_child(-1).add_child(scene)
		save.campaign = {}  # nada desta cena vai para o disco
		scene._process(0.016)
		_world().actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.dona_zefinha + Vector2i.DOWN)
		scene.interact()
		check(scene.dialogue != null, "conversa não abriu em " + region)
		scene.choose(0)
		scene.choose(1)
		check(scene.dialogue == null, "conversa não fechou")
		scene.free()
		check(_world().map == null, "vila continuou carregada")
	character.unload_all()


func test_tile_masks() -> void:
	var cells := {}
	for y in 3:
		for x in 3:
			cells[Vector2i(x, y)] = true
	var scene: GDScript = load("res://scripts/ui/village_scene.gd")
	check_eq(scene.mask_for(cells, Vector2i(1, 1)), 255)
	check_eq(scene.mask_for(cells, Vector2i(0, 0)), 28)
	check_eq(scene.mask_for({Vector2i.ZERO: true, Vector2i(1, 1): true}, Vector2i.ZERO), 0)
