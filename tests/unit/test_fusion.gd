extends TestCase
## Módulo 11: Fusão Alcoólica e minigame da forja.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _forge() -> GameModule:
	return _mod("forge")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(rarity := "comum", name := "Zefa") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": name, "lineage": "clt"})
	if _mod("world").map == null:
		_mod("world").enter_village(pid, "ardor", 5)
	else:
		_mod("world").add_actor(pid)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_forge().smith(pid).rarities.append(rarity)
	_arm(pid)
	return pid


## Uma espada e uma pistola nos dois espaços, além dos punhos.
func _arm(pid: String) -> void:
	for slot in 2:
		_mod("combat").loadout(pid).weapons[slot] = _forge().add_weapon(pid, ["espada", "pistola"][slot], "compra").instance_id


## Arma do jogador que não são os punhos.
func _base(pid: String, i := 0) -> Dictionary:
	return _forge().weapons(pid).filter(func(w: Dictionary) -> bool: return w.def_id != "punhos")[i]


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


## Dá tudo que a fusão pede.
func _fund(pid: String, element: String, skills: Array) -> Dictionary:
	var rarity: Dictionary = _forge().best_rarity(pid)
	var cost: Dictionary = _forge().fusion.cost(pid, rarity, element, skills)
	for item: String in cost:
		_mod("alchemy").add_item(pid, item, int(cost[item]))
	_mod("character").add_coins(pid, int(rarity.coins))
	return cost


## Joga como alguém muito bom: segue a faixa e bate no meio.
func _play(forge_seed: int, strikes := true) -> ForgeGame:
	var game := ForgeGame.new(forge_seed)
	while not game.over():
		var cold := game.heat < game.zone()
		if cold != game.blowing and game.tick % 6 == 0:
			game.press(ForgeGame.PRESS if cold else ForgeGame.RELEASE)
		var at := game.round_index()
		if strikes and at >= 0 and game.strikes[at] < 0.0 and absf(game.marker() - 0.5) < 0.03:
			game.press(ForgeGame.STRIKE)
		game.advance()
	return game


func _finish(pid: String, trace: Array) -> Dictionary:
	_forge().fusion._started.erase(pid)
	return _send(pid, "forge.finish", {"trace": trace})


func test_minigame_replays_the_same_on_the_host() -> void:
	for s: int in [1, 77, 512, 999999]:
		var game := _play(s)
		check(game.trace.size() < ForgeGame.MAX_EVENTS, "toques demais: %d" % game.trace.size())
		check(absf(ForgeGame.replay(s, game.trace) - game.score()) < 0.001, "o host deu outra nota")
		check(absf(ForgeGame.replay(s, JSON.parse_string(JSON.stringify(game.trace))) - game.score()) < 0.001, "mudou na rede")
		check(game.score() >= 92.0, "jogando bem deu %.1f" % game.score())
	var idle := ForgeGame.replay(5, [])
	check(idle >= 0.0 and idle < 45.0, "parado deu %.1f" % idle)
	check(_play(9, false).score() <= 50.0, "sem martelar")
	for bad: Variant in [null, "x", ["a"], [30, 10], [-1], [ForgeGame.TICKS * 3], range(400)]:
		check_eq(ForgeGame.replay(1, bad), -1.0, str(bad).left(30))


func test_ranks_change_only_damage_and_durability() -> void:
	check_eq([0.0, 45.0, 65.0, 80.0, 92.0, 100.0].map(func(s: float) -> Array:
		var g := Fusion.grade(s)
		return [g.rank, g.quality]), [["D", -5.0], ["C", 5.0], ["B", 10.0], ["A", 15.0], ["S", 20.0], ["S", 25.0]])
	var base := DataRegistry.get_def("weapons", "espada")
	var rare := DataRegistry.get_def("forge_rarities", "rara")
	var good := Fusion.forged(base, rare, 25.0)
	check(is_equal_approx(good.damage, 2.0 * 1.1 * 1.25) and good.durability == 500, str(good))


func test_skill_rules() -> void:
	var rarity := func(id: String) -> Dictionary: return DataRegistry.get_def("forge_rarities", id)
	check_eq(Fusion.skills_error(rarity.call("comum"), ["execucao_arcana"]), "skill_too_rare")
	check_eq(Fusion.skills_error(rarity.call("rara"), ["execucao_arcana"]), "")
	check_eq(Fusion.skills_error(rarity.call("rara"), ["execucao_arcana", "absorcao"]), "no_slots")
	check_eq(Fusion.skills_error(rarity.call("rara"), ["magma"]), "skill_too_rare")
	check_eq(Fusion.skills_error(rarity.call("epica"), ["magma"]), "")
	check_eq(Fusion.skills_error(rarity.call("epica"), ["corte_fantasma", "prisao_glacial"]), "two_actives")
	check_eq(Fusion.skills_error(rarity.call("epica"), ["absorcao", "absorcao"]), "bad_skills")
	check_eq(Fusion.skills_error(rarity.call("lendaria"), ["magma", "absorcao"]), "")
	check_eq(Fusion.skills_error(rarity.call("lendaria"), ["magma", "corte_fantasma"]), "two_actives")
	check_eq(Fusion.elements_of("fogo", ["magma"]), ["fogo", "terra"])


func test_fusion_takes_the_base_and_its_place() -> void:
	var pid := _enter("rara")
	var base: Dictionary = _base(pid)
	var ask := {"weapon": base.instance_id, "element": "fogo", "skills": ["marca_flamejante"], "name": "Queima-Bigode"}
	check_eq(_send(pid, "forge.fuse", ask).get("error"), "not_enough_items")
	var cost := _fund(pid, "fogo", ["marca_flamejante"])
	var before := {}
	for item: String in cost:
		before[item] = _mod("alchemy").count(pid, item)
	check_eq(_send(pid, "forge.fuse", ask.merged({"name": "x"}, true)).get("error"), "bad_name")
	check_eq(_send(pid, "forge.fuse", ask.merged({"element": "som"}, true)).get("error"), "bad_element")
	check_eq(_send(pid, "forge.fuse", ask.merged({"weapon": "rifle"}, true)).get("error"), "not_owned")
	var r := _send(pid, "forge.fuse", ask)
	check(r.ok, str(r))
	for item: String in cost:
		check_eq(_mod("alchemy").count(pid, item), before[item] - int(cost[item]), item)
	check_eq(_mod("shops").coins(pid), 0)
	check_eq(_send(pid, "forge.fuse", ask).get("error"), "already_forging")
	check_eq(_send(pid, "forge.finish", {"trace": []}).get("error"), "too_soon")
	check_eq(_finish(pid, [5, 1]).get("error"), "bad_trace")
	var f := _finish(pid, _play(int(r.changes.forging.seed)).trace)
	check(f.ok, str(f))
	var w: Dictionary = _base(pid)
	check_eq([w.name, w.rarity, w.rank, w.maker, w.element, w.skills, w.origin, int(w.mastery)],
		["Queima-Bigode", "rara", "S", "Zefa", "fogo", ["marca_flamejante"], "fusao", 0])
	check_eq(_forge().weapons(pid).size(), 3, "a base sobrou")
	check(_forge().find(pid, base.instance_id).is_empty(), "a base continua existindo")
	check_eq(_mod("combat").loadout(pid).weapons[0], w.instance_id)
	var stats: Dictionary = _mod("combat").weapon(pid)
	check_eq([stats.id, stats.element, stats.name], [base.def_id, "fogo", "Queima-Bigode"])
	check(stats.damage > float(DataRegistry.get_def("weapons", base.def_id).damage) * 1.3, "dano da fusão")
	check_eq(DataRegistry.get_def("weapons", base.def_id).name != "Queima-Bigode", true, "mexeu no catálogo")
	check_eq(_finish(pid, []).get("error"), "not_forging", "a mesma forja valeu duas vezes")
	check_eq(int(_forge().smith(pid).xp) + 30 * int(_forge().smith_level(pid) > 1), 45, "experiência do ofício")
	_fund(pid, "fogo", [])
	check_eq(_send(pid, "forge.fuse", {"weapon": w.instance_id, "element": "fogo", "skills": [], "name": "De novo"}).get("error"), "already_fused")
	_leave()


func test_common_fusion_has_no_element() -> void:
	var pid := _enter()
	_fund(pid, "", [])
	var ask := {"weapon": _base(pid, 1).instance_id, "element": "fogo", "skills": [], "name": "Simples"}
	check(_send(pid, "forge.fuse", ask).ok, "não começou")
	var f := _finish(pid, [])
	check_eq([f.changes.weapon.element, f.changes.weapon.rank, f.changes.weapon.durability], ["", "D", 285])
	_leave()


func test_legendary_needs_a_boss_material() -> void:
	var pid := _enter("lendaria")
	var rarity: Dictionary = _forge().best_rarity(pid)
	_mod("character").add_coins(pid, 3000)
	_mod("alchemy").add_item(pid, "aco_da_vila", 9)
	for i in DataRegistry.list_ids("ingredients"):
		_mod("alchemy").add_item(pid, i, 9)
	var ask := {"weapon": _base(pid).instance_id, "element": "fogo", "skills": ["magma", "absorcao"], "name": "Vulcão"}
	check_eq(_send(pid, "forge.fuse", ask).get("error"), "not_enough_items")
	_mod("alchemy").add_item(pid, "coroa_macaca", 1)
	check_eq(_forge().fusion.boss_material(pid), "coroa_macaca")
	_mod("alchemy").add_item(pid, "gosma_real", 1)
	var cost: Dictionary = _forge().fusion.cost(pid, rarity, "fogo", ["magma", "absorcao"])
	check_eq([cost.get("gosma_real"), cost.raiz_carmim, cost.cogumelo_ambar], [1, 4, 1], "gasta o material mais simples")
	check(_send(pid, "forge.fuse", ask).ok, "não começou")
	check_eq([_mod("alchemy").count(pid, "gosma_real"), _mod("alchemy").count(pid, "coroa_macaca"), _mod("shops").coins(pid)], [0, 1, 0])
	_leave()


func test_pending_forge_survives_the_save() -> void:
	var pid := _enter()
	_fund(pid, "", [])
	_send(pid, "forge.fuse", {"weapon": _base(pid).instance_id, "element": "", "skills": [], "name": "Pausada"})
	SaveManager.write("user://_selftest/forja.json", Schema.KIND_PLAYER, _mod("character").sheet(pid))
	_mod("character").load_sheet(SaveManager.read("user://_selftest/forja.json", Schema.KIND_PLAYER).data)
	check_eq(_forge().fusion.pending(pid).name, "Pausada")
	check(_finish(pid, []).ok, "não terminou depois de reabrir")
	SaveManager.write("user://_selftest/forja.json", Schema.KIND_PLAYER, _mod("character").sheet(pid))
	_mod("character").load_sheet(SaveManager.read("user://_selftest/forja.json", Schema.KIND_PLAYER).data)
	check_eq(_mod("combat").weapon(pid).name, "Pausada", "a arma não voltou do save")
	_leave()


func test_best_smith_of_the_group_forges_for_both() -> void:
	var pid := _enter()
	var master := _enter("rara", "Mestra")
	_forge().smith(master).level = 7
	check_eq([_forge().master_for(pid), _forge().master_for(master)], [master, master])
	for item: String in {"ferro_bruto": 9, "aco_da_vila": 2, "raiz_carmim": 9}:
		_mod("alchemy").add_item(pid, item, 9)
	_mod("character").add_coins(pid, 500)
	check(_send(pid, "forge.fuse", {"weapon": _base(pid).instance_id, "element": "fogo", "skills": [], "name": "Emprestada"}).ok, "não começou")
	var f := _finish(pid, [])
	check_eq([f.changes.weapon.rarity, f.changes.weapon.maker, f.changes.weapon.maker_id], ["rara", "Mestra", master])
	check_eq([int(_forge().smith(master).xp), int(_forge().smith(pid).xp)], [45, 22])
	_leave()


func test_panels_draw_and_play() -> void:
	var pid: String = GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	_forge().smith(pid).rarities.append("epica")
	_arm(pid)
	_fund(pid, "fogo", ["magma"])
	var panel := ForgePanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	panel.show_tab("Fundir")
	panel.press(panel._fuse_pieces()[0])
	panel.pick_skill("magma")
	check_eq([panel.plan.skills, panel.plan.element], [["magma"], "fogo"])
	panel.pick_skill("absorcao")
	check_eq(panel.plan.skills, ["magma"], "passou dos espaços")
	panel.turn_skills(1)
	panel.fuse()
	check(_forge().fusion.pending(pid).is_empty(), "fundiu sem confirmar")
	panel.fuse()
	var game: ForgeGamePanel = panel.get_child(-1)
	check(game.game != null, "o minigame não abriu: " + panel.message)
	_forge().fusion._started.erase(pid)
	for i in 80:
		game._process(0.25)
	check_eq(game.result.get("weapon", {}).get("rarity", ""), "epica")
	game.close()
	panel.free()
	_leave()
	_mod("character").unload_all()
