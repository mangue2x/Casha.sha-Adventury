extends TestCase
## Módulo 03: Ritual da Casha, atributos e experiência.


func _module() -> GameModule:
	return ModuleRegistry.get_module("character")


func _new_player() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_module().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	return pid


func _send(pid: String, seq: int, type: String, payload: Dictionary) -> Dictionary:
	return GameSession.receive_remote_intent(Intent.make(type, pid, seq, payload), pid)


func test_ritual_is_deterministic() -> void:
	check_eq(Ritual.perform("Zefinha", 42), Ritual.perform("Zefinha", 42))


func test_ritual_references_valid_data() -> void:
	for i in 300:
		var r := Ritual.perform("Teste", i)
		var d: Dictionary = r.identity
		for pair in [["lineages", d.lineage], ["families", d.family], ["family_rarities", d.rarity],
				["regions", d.region], ["talents", d.talent], ["quirks", d.quirk],
				["elements", d.affinity], ["classes", d["class"]]]:
			check(DataRegistry.has_def(pair[0], pair[1]), "%s inexistente: %s" % pair)
		check_eq(DataRegistry.get_def("families", d.family).rarity, d.rarity)
		check(DataRegistry.get_def("regions", d.region).is_origin, "região não é de origem")
		var total := 0
		for a: String in r.attributes:
			total += int(r.attributes[a])
		check_eq(total, 47, "todos começam com a mesma soma de atributos")


func test_chosen_lineage_is_kept() -> void:
	for l in DataRegistry.list_defs("lineages"):
		var pid := _new_player()
		check(_send(pid, 1, "character.perform_ritual", {"name": "Tonho", "lineage": l.id}).ok, l.id)
		var identity: Dictionary = _module().sheet(pid).identity
		check_eq([identity.lineage, identity.race], [l.id, l.body])
		check_eq(identity.appearance, l.appearance)
	for bad in ["dragao", 7]:
		check_eq(_send(_new_player(), 1, "character.perform_ritual", {"name": "Tonho", "lineage": bad}).get("error"),
			"bad_lineage", str(bad))


func test_rarity_distribution() -> void:
	var count := {"lendaria": 0, "epica": 0, "rara": 0, "comum": 0}
	for i in 10000:
		count[Ritual.perform("Teste", i).identity.rarity] += 1
	check(absi(count.lendaria - 100) < 50, "lendária %d" % count.lendaria)
	check(absi(count.epica - 900) < 150, "épica %d" % count.epica)
	check(absi(count.rara - 2000) < 200, "rara %d" % count.rara)
	check(absi(count.comum - 7000) < 230, "comum %d" % count.comum)


func test_ritual_happens_only_once() -> void:
	var pid := _new_player()
	var first := _send(pid, 1, "character.perform_ritual", {"name": "  Tonho "})
	check(first.ok, str(first))
	check_eq(_module().sheet(pid).identity.name, "Tonho")
	var before: Dictionary = _module().sheet(pid).identity.duplicate(true)
	check_eq(_send(pid, 2, "character.perform_ritual", {"name": "Outro"}).get("error"), "ritual_already_done")
	check_eq(_module().sheet(pid).identity, before)


func test_ritual_rejects_bad_names() -> void:
	var pid := _new_player()
	var seq := 0
	for bad in ["", " ", "A", "NomeGrandeDemaisParaCaber", 7]:
		seq += 1
		check_eq(_send(pid, seq, "character.perform_ritual", {"name": bad}).get("error"), "bad_name", str(bad))


func test_formulas() -> void:
	var clt := DataRegistry.get_def("lineages", "clt")
	var d := CharacterRules.derived({"vit": 14, "int": 10, "for": 9, "des": 10, "sor": 5, "agi": 20, "esp": 10}, clt)
	check_eq([d.max_hp, d.max_shield, d.max_alcoholism], [10, 10, 140], "3 corações + 2 de VIT")
	check_eq([d.damage_bonus, d.luck_pct], [2, 1])
	check(is_equal_approx(d.crit_pct, 15.0), str(d.crit_pct))
	check(is_equal_approx(d.speed, 1.4) and is_equal_approx(d.dodge_wait, 0.8), "agilidade")
	check(is_equal_approx(d.elixir_power, 1.2) and is_equal_approx(d.elixir_duration, 1.1), "inteligência")
	check(is_equal_approx(d.heal_mult, 1.2), "espírito")
	check_eq(float(CharacterRules.derived({"des": 100}, clt).crit_pct), 50.0)
	check_eq([CharacterRules.round_damage(2.3, 0.2), CharacterRules.round_damage(2.3, 0.4), CharacterRules.round_damage(0.2, 0.9)], [3, 2, 1])
	check_eq([CharacterRules.hearts_text(3), CharacterRules.hearts_text(4), CharacterRules.hearts_text(1)], ["1,5", "2", "0,5"])
	check_eq(CharacterRules.xp_to_next(1), 100)
	check_eq(CharacterRules.xp_to_next(4), 800)


func test_attributes_grow_with_the_lineage() -> void:
	var p := {"level": 1, "xp": 0, "attributes": {}}
	for level in range(1, 10):
		CharacterRules.grant_xp(p, CharacterRules.xp_to_next(level), 0, "peludinho")
	check_eq(int(p.level), 10)
	check_eq([p.attributes["for"], p.attributes.agi, p.attributes.vit, p.attributes.sor], [9, 5, 2, 2])


func test_max_level_turns_experience_into_coins() -> void:
	var p := {"level": 49, "xp": 0, "attributes": {}}
	check_eq(CharacterRules.grant_xp(p, CharacterRules.xp_to_next(49) + 250, 0, "ratao"), 1)
	check_eq([p.level, p.xp, p.coins], [50, 50, 2])
	check_eq(CharacterRules.grant_xp(p, 60, 0, "ratao"), 0)
	check_eq([p.level, p.xp, p.coins], [50, 10, 3])
	check_eq(CharacterRules.xp_goal(50), 100)


func test_experience_and_old_points() -> void:
	var p := {"level": 1, "xp": 0, "points": 3, "attributes": {"for": 5}}
	check_eq(CharacterRules.grant_xp(p, 99), 0)
	check_eq(CharacterRules.grant_xp(p, 1), 1)
	check_eq([p.level, p.xp, p.points], [2, 0, 3])
	check_eq(CharacterRules.grant_xp(p, 100, 15), 0)
	check_eq(p.xp, 115, "bônus de aprendizado")
	check_eq(CharacterRules.spend_points(p, "for", 2), "")
	check_eq([p.attributes["for"], p.points], [7, 1])
	check_eq(CharacterRules.spend_points(p, "for", 2), "not_enough_points")
	check_eq(CharacterRules.spend_points(p, "for", -1), "not_enough_points")


func _look() -> Dictionary:
	return {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
		"cloth": "teal", "accessory": "capa", "gear": "palha"}


func test_custom_character_mixes_gods_only_in_the_city() -> void:
	var pid := _new_player()
	var seq := 0
	for bad: Variant in ["x", {"skin": "feral"}, _look().merged({"hat": "coroa"}, true), _look().merged({"x": "y"})]:
		seq += 1
		check_eq(_send(pid, seq, "character.perform_ritual", {"name": "Zefa", "look": bad}).get("error"), "bad_look", str(bad))
	check(_send(pid, 20, "character.perform_ritual", {"name": "Zefa", "look": _look()}).ok, "não criou")
	var identity: Dictionary = _module().sheet(pid).identity
	check_eq([identity.appearance, identity.race], [_look(), "feral"])
	var lineage := DataRegistry.get_def("lineages", identity.lineage)
	check_eq([_module().power(pid), _module().passive(pid).id], [lineage.power, lineage.passive])
	var full: int = _module().stats(pid).max_hp
	var shield: int = _module().stats(pid).max_shield
	var passive := "malandragem" if lineage.passive != "malandragem" else "furia_interior"
	check(_send(pid, 21, "character.set_build", {"passive": passive, "power": lineage.power}).ok, "passiva")
	check_eq(_module().stats(pid).max_hp, full, "misturar passivas não custa nada")
	var power := "hexu" if lineage.power != "hexu" else "choro"
	check(_send(pid, 22, "character.set_build", {"passive": passive, "power": power}).ok, "poder")
	check_eq([_module().stats(pid).max_hp, _module().stats(pid).max_shield], [2, shield], "1 coração, escudo normal")
	check_eq(_send(pid, 23, "character.set_build", {"passive": "x", "power": power}).get("error"), "unknown_build")
	var world := ModuleRegistry.get_module("world")
	world.enter_village(pid, "ardor", 5)
	world.travel_to("arredores")
	check_eq(_send(pid, 24, "character.set_build", {"passive": passive, "power": lineage.power}).get("error"), "not_in_city")
	world.travel_to("vila")
	check(_send(pid, 25, "character.set_build", {"passive": passive, "power": lineage.power}).ok, "na vila pode desfazer")
	check_eq(_module().stats(pid).max_hp, full, "penalidade desfeita")
	world.leave()


func test_fixed_characters_change_only_the_cloth() -> void:
	var pid := _new_player()
	check(_send(pid, 1, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"}).ok, "ritual")
	check_eq(_send(pid, 2, "character.set_build", {"passive": "malandragem", "power": "hexu"}).get("error"), "not_custom")
	check_eq(_send(pid, 3, "character.set_cloth", {"cloth": "dourado"}).get("error"), "unknown_cloth")
	check(_send(pid, 4, "character.set_cloth", {"cloth": "roxo"}).ok, "cor")
	check_eq(_module().sheet(pid).identity.appearance.cloth, "roxo")
