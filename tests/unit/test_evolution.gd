extends TestCase
## Módulo 03: aba Evoluir Habilidades. Pontos, limites, redistribuição,
## salvamento e o efeito de cada aprimoramento no jogo.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _buy(pid: String, id: String, level: int) -> String:
	var r := _send(pid, "character.evolve", {"upgrade": id, "level": level})
	return "" if r.ok else r.error


func _create(lineage := "crianca", level := 1) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	var p := _progression(pid)
	p.level = level
	Evolution.sync(p)
	return pid


func _progression(pid: String) -> Dictionary:
	return _mod("character").sheet(pid).progression


## Personagem nos arredores, sem criaturas e sem atacar sozinho.
func _enter(lineage := "crianca") -> String:
	var pid := _create(lineage)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()
	_mod("combat").player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _set_level(pid: String, id: String, level: int) -> void:
	_progression(pid).skills.levels = {id: level} if level > 0 else {}


func _enemy(pid: String, offset := Vector2(-20, 0)) -> Dictionary:
	var id: String = _mod("combat").spawn_enemy("slime", _mod("world").actor(pid).position + offset)
	return _mod("combat").enemies[id]


func test_points() -> void:
	var pid := _create()
	var p := _progression(pid)
	check_eq(Evolution.points(p), 0)
	for case: Array in [[4, 0], [5, 1], [9, 1], [10, 2], [50, 10]]:
		check_eq(Evolution.earned(case[0]), case[1], "nível %d" % case[0])
	check_eq(Evolution.next_point_at(4), 5)
	check_eq(Evolution.next_point_at(5), 10)
	check_eq(Evolution.next_point_at(50), 0)
	while int(p.level) < 10:
		_mod("character").grant_xp(pid, 100)
	check_eq(Evolution.points(p), Evolution.earned(int(p.level)), "pontos acumulados ao subir")


func test_limits() -> void:
	var pid := _create("crianca", 50)
	var p := _progression(pid)
	check_eq(_buy(pid, "abre_alas", 2), "stale_level", "pulou um nível")
	check_eq(_buy(pid, "nada", 1), "unknown_upgrade")
	check_eq(_buy(pid, "olho_clinico", 1), "requires_upgrade")
	check_eq(_buy(pid, "faro_fino", 1), "no_companion")
	check_eq(_send(pid, "character.evolve", {"upgrade": 3, "level": []}).error, "bad_payload")
	check_eq(_buy(pid, "abre_alas", 1), "")
	check_eq(_buy(pid, "abre_alas", 1), "stale_level", "pedido repetido comprou de novo")
	check_eq(Evolution.points(p), 9)
	for i in range(2, 6):
		check_eq(_buy(pid, "abre_alas", i), "")
	check_eq(_buy(pid, "abre_alas", 6), "max_level")
	check_eq(_buy(pid, "olho_clinico", 1), "")
	for i in range(1, 5):
		check_eq(_buy(pid, "couro_curtido", i), "")
	check_eq(Evolution.points(p), 0)
	check_eq(_buy(pid, "couro_curtido", 5), "not_enough_points")
	check_eq(Evolution.points(p), 0, "saldo negativo")
	_mod("character").sheet(pid).companions = {"active": "x", "bonded": []}
	check_eq(_buy(pid, "faro_fino", 1), "not_enough_points", "com Primordial, só faltam pontos")


func test_reset_only_in_city() -> void:
	var pid := _enter()
	_progression(pid).level = 10
	Evolution.sync(_progression(pid))
	check_eq(_buy(pid, "abre_alas", 1), "", "dá para evoluir fora da vila")
	check_eq(_send(pid, "character.reset_skills").error, "not_in_city")
	check_eq(Evolution.points(_progression(pid)), 1)
	_mod("world").travel_to("vila")
	check(_send(pid, "character.reset_skills").ok, "redistribuir na vila")
	check_eq(Evolution.points(_progression(pid)), 2)
	check(Evolution.levels(_progression(pid)).is_empty(), "sobrou aprimoramento")
	_leave()


## O save volta em JSON, com números quebrados, e pode ter sido mexido.
func test_saved_sheet() -> void:
	var pid := _create("crianca", 25)
	_buy(pid, "abre_alas", 1)
	_buy(pid, "abre_alas", 2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_mod("character").sheet(pid)))
	_mod("character").load_sheet(saved)
	check_eq(Evolution.points(_progression(pid)), 3)
	check_eq(Evolution.level(_progression(pid), "abre_alas"), 2)
	check_eq(_buy(pid, "abre_alas", 3), "")
	var p := {"level": 25, "skills": {"points": 99, "levels": {"abre_alas": 2, "sumiu": 3}}}
	Evolution.sync(p)
	check_eq(p.skills, {"points": 3, "levels": {"abre_alas": 2}}, "saldo refeito")
	p = {"level": 5, "skills": {"points": 0, "levels": {"abre_alas": 40}}}
	Evolution.sync(p)
	check_eq(p.skills, {"points": 1, "levels": {}}, "gastou mais do que ganhou")
	p = {"level": 30}
	Evolution.sync(p)
	check_eq(p.skills, {"points": 6, "levels": {}}, "personagem antigo recebe os pontos")


## O número na tela é o valor aprovado no nível 0 e o que o jogo aplica nos demais.
func test_text_matches_mods() -> void:
	var scale := {"scrap_shield": 0.5, "zone_shield": 0.5, "meal_points": 0.5, "drink_shield": 0.5,
		"shot_taken_pct": -1.0, "shield_speed_pct": 0.01}
	for d in DataRegistry.list_defs("upgrades"):
		for form: Dictionary in (d.variants.values() if d.has("by") else [d]):
			var key: String = form.mods.keys()[0]
			check(is_equal_approx(float(form.show), float(form.mods[key]) * float(scale.get(key, 1.0))), "%s: texto e efeito diferentes" % key)
	var rules := DataRegistry.get_def("balance", "combate")
	var companion := DataRegistry.get_def("balance", "primordiais")
	var forms: Dictionary = DataRegistry.get_def("upgrades", "passiva").variants
	for case: Array in [["pequena_demais", "shot_taken_pct", -1.0], ["nada_se_perde", "kill_alcoholism_pct", 1.0],
			["furia_interior", "fury_pct", 1.0], ["bencao_sagrada", "heal_echo_pct", 1.0], ["malandragem", "coin_pct", 1.0]]:
		check(is_equal_approx(float(forms[case[0]].base), float(DataRegistry.get_def("passives", case[0]).mods[case[1]]) * case[2]), case[0])
	check(is_equal_approx(DataRegistry.get_def("upgrades", "poder").variants.hexu.base, float(DataRegistry.get_def("powers", "hexu").after.duration)), "ressaca")
	check(is_equal_approx(DataRegistry.get_def("upgrades", "couro_curtido").base, float(rules.hurt_grace_s)), "proteção")
	check(is_equal_approx(DataRegistry.get_def("upgrades", "escudo_ligeiro").base, float(rules.shield_per_s)), "escudo")
	check(is_equal_approx(DataRegistry.get_def("upgrades", "olho_clinico").base, (float(rules.weakness_mult) - 1.0) * 100.0), "fraqueza")
	check(is_equal_approx(DataRegistry.get_def("upgrades", "mesma_essencia").base, (float(companion.synergy_mult) - 1.0) * 100.0), "sinergia")
	check_eq(Evolution.effect_text(forms.vale_refeicao, 3), "Cada refeição cura 1,3 de vida")
	check_eq(Evolution.effect_text(forms.malandragem, 5), "35% de chance de moeda")


## Os raciais acompanham o poder e a passiva; os demais valem para todos.
func test_racial_follows_character() -> void:
	var character := _mod("character")
	var clt := _create("clt", 25)
	_buy(clt, "poder", 1)
	_buy(clt, "passiva", 1)
	check(is_equal_approx(character.trait_of(clt, "after_ease_pct"), 10.0), "Hora Extra")
	check(is_equal_approx(character.trait_of(clt, "meal_points"), 0.2), "Vale-Refeição")
	check(is_equal_approx(character.trait_of(clt, "after_s"), 0.0), "efeito de outro poder")


func test_hits() -> void:
	var combat := _mod("combat")
	var pid := _enter()
	var weapon: Dictionary = combat.weapon(pid)
	var lost: Array = []
	var moved: Array = []
	for case: Array in [["abre_alas", 0, 1.0], ["abre_alas", 5, 1.0], ["abre_alas", 5, 0.5]]:
		_set_level(pid, case[0], case[1])
		var e := _enemy(pid)
		e.max_hp = 1.0e9
		e.hp = e.max_hp * case[2]
		var before: float = e.hp
		combat.rng.seed = 7
		combat._hit_enemy(e, pid, weapon, Vector2.LEFT, 1000.0)
		lost.append(before - e.hp)
	check(absf(lost[1] / lost[0] - 1.3) < 0.01, "Abre-Alas: %s" % [lost])
	check(absf(lost[2] / lost[0] - 1.0) < 0.01, "Abre-Alas fora da vida cheia: %s" % [lost])
	var weak: String = DataRegistry.get_def("enemies", "slime").weakness
	lost.clear()
	for case: Array in [[0, "espadas"], [5, "espadas"], [5, "vinculo"]]:
		_set_level(pid, "olho_clinico", case[0])
		var e := _enemy(pid)
		e.max_hp = 1.0e9
		e.hp = 1.0e9
		combat.strike(e, pid, {"raw": 1000.0, "crit": false, "element": weak, "push": Vector2.ZERO, "stun": 0.0, "category": case[1]})
		lost.append(1.0e9 - e.hp)
	check(absf(lost[1] / lost[0] - 1.8 / 1.5) < 0.01, "Olho Clínico: %s" % [lost])
	check(absf(lost[2] / lost[0] - 1.0) < 0.01, "Olho Clínico no Primordial: %s" % [lost])
	combat.enemies.clear()
	for level: int in [0, 5]:
		_set_level(pid, "sai_pra_la", level)
		var e := _enemy(pid)
		e.max_hp = 1.0e9
		e.hp = 1.0e9
		var from: Vector2 = e.pos
		combat.rng.seed = 7
		combat._hit_enemy(e, pid, weapon.merged({"knockback": 4.0}, true), Vector2.LEFT, 1.0)
		moved.append(from.distance_to(e.pos))
	check(moved[1] > moved[0] * 1.3, "Sai pra Lá: %s" % [moved])
	_leave()


func test_defense() -> void:
	var combat := _mod("combat")
	var pid := _enter()
	var p: Dictionary = combat.player(pid)
	_set_level(pid, "couro_curtido", 5)
	combat._hurt_player(pid, 1, 1.0, "")
	check(is_equal_approx(p.grace, 0.8), "Couro Curtido: %s" % p.grace)
	var filled: Array = []
	for level: int in [0, 5]:
		_set_level(pid, "escudo_ligeiro", level)
		p.max_shield = 100.0
		p.shield = 0.0
		p.calm = 100.0
		combat._tick_player(pid, 0.1)
		filled.append(p.shield)
	check(absf(filled[1] / filled[0] - 1.5) < 0.01, "Escudo Ligeiro: %s" % [filled])
	_set_level(pid, "gole_coragem", 5)
	p.shield = 0.0
	combat.potion_impact(pid, {"heal_pct": 0.0, "guard_pct": 0.0, "element": "fogo", "color": 0})
	check(is_equal_approx(p.shield, 2.0), "Gole de Coragem: %s" % p.shield)
	combat._impacts.clear()
	p.max_shield = 1.0
	combat.gain_shield(pid, 50.0)
	check(is_equal_approx(p.shield, 1.0), "escudo passou do máximo")
	_leave()


func test_powers() -> void:
	var combat := _mod("combat")
	var pid := _enter("crianca")
	_set_level(pid, "poder", 5)
	var e := _enemy(pid)
	check(_send(pid, "combat.power").ok, "Choro")
	check(e.state == combat.State.STUNNED and is_equal_approx(e.timer, 1.5 * float(e.def.get("stun_pct", 100)) / 100.0), "Choro atordoa: %s" % e.timer)
	_leave()

	pid = _enter("clt")
	_set_level(pid, "poder", 5)
	var p: Dictionary = combat.player(pid)
	p.power = "hora_extra"
	combat._powers.finish(pid)
	var fatigue: Dictionary = RacePowers.def("hora_extra").after.mods
	for key: String in fatigue:
		check(is_equal_approx(combat._powers.mod(p, key), float(fatigue[key]) * 0.5), "Fadiga %s" % key)
	_leave()

	pid = _enter("taroba")
	_set_level(pid, "poder", 5)
	p = combat.player(pid)
	p.power = "hexu"
	combat._powers.finish(pid)
	check(is_equal_approx(p.after_left, 3.0), "Ressaca: %s" % p.after_left)
	_leave()

	pid = _enter("mendigo")
	_set_level(pid, "poder", 2)
	p = combat.player(pid)
	p.power = "robo_lixo"
	p.saved_hp = 1.0
	p.shield = 0.0
	combat._powers.finish(pid)
	check(is_equal_approx(p.shield, 0.8), "Robô de Lixo: %s" % p.shield)
	_leave()

	pid = _enter("peludinho")
	_set_level(pid, "poder", 5)
	p = combat.player(pid)
	p.power = "estouro"
	p.power_left = 9.0
	e = _enemy(pid, Vector2(-10, 0))
	combat._powers.tick(pid, 0.01)
	check(is_equal_approx(e.slow, 2.0), "Estouro: %s" % e.slow)
	_leave()

	pid = _enter("mariapolus")
	_set_level(pid, "poder", 5)
	p = combat.player(pid)
	check(_send(pid, "combat.power").ok, "Invocação")
	p.shield = 0.0
	for i in 40:
		combat._powers.tick(pid, 0.1)
	check(p.shield >= 1.0, "Invocação: %s" % p.shield)
	_leave()

	pid = _enter("ratao")
	_set_level(pid, "poder", 5)
	p = combat.player(pid)
	p.alcoholism = 0.0
	p.max_alcoholism = 100.0
	check(_send(pid, "combat.power").ok, "Mão Leve")
	check(is_equal_approx(p.alcoholism, 30.0), "Mão Leve: %s" % p.alcoholism)
	_leave()


func test_kill_passives() -> void:
	var combat := _mod("combat")
	var pid := _enter("clt")
	var p: Dictionary = combat.player(pid)
	_set_level(pid, "passiva", 5)
	p.max_hp = 100.0
	p.hp = 1.0
	p.kills = int(_mod("character").trait_of(pid, "meal_kills")) - 1
	combat._reward_kill(pid, Vector2.ZERO)
	check(is_equal_approx(p.hp, 4.0), "Vale-Refeição: %s" % p.hp)
	_leave()
	pid = _enter("peludinho")
	p = combat.player(pid)
	_set_level(pid, "passiva", 5)
	combat._reward_kill(pid, Vector2.ZERO)
	check(is_equal_approx(p.instinct_left, combat.INSTINCT_TIME + 2.5), "Instinto: %s" % p.instinct_left)
	_leave()


func test_companion() -> void:
	var companions := _mod("companions")
	var combat := _mod("combat")
	var pid := _enter()
	var species: String = DataRegistry.list_ids("companions")[0]
	var rules := DataRegistry.get_def("balance", "primordiais")
	var origin: Vector2 = _mod("world").actor(pid).position
	var f := {"pos": origin, "cooldown": 0.0, "since_attack": 0.0, "facing_left": false}
	var e := _enemy(pid)
	e.pos = origin + Vector2(-float(rules.range) * 1.2, 0)
	companions._attack(pid, species, f)
	check(f.cooldown == 0.0, "atacou fora do alcance")
	_progression(pid).skills.levels = {"faro_fino": 5, "folego_bicho": 5, "patada_grudenta": 5}
	companions._attack(pid, species, f)
	check(is_equal_approx(f.cooldown, float(rules.interval) / 1.25), "Fôlego de Bicho: %s" % f.cooldown)
	check(is_equal_approx(e.slow, 1.0), "Patada Grudenta: %s" % e.slow)
	var element: String = DataRegistry.get_def("companions", species).element
	_mod("character").sheet(pid).active_effects = [{"id": "x", "slot": 0, "name": "x", "element": element, "mods": {}, "visual": "", "shield": 0.0, "left": 5.0}]
	var lost: Array = []
	for level: int in [0, 5]:
		_set_level(pid, "mesma_essencia", level)
		var total := 0.0
		combat.rng.seed = 11
		for i in 1000:
			combat.enemies.clear()
			e = _enemy(pid)
			e.max_hp = 1.0e6
			e.hp = 1.0e6
			f.pos = e.pos
			companions._attack(pid, species, f)
			total += 1.0e6 - e.hp
		lost.append(total)
	check(absf(lost[1] / lost[0] - 2.0 / 1.5) < 0.08, "Mesma Essência: %s" % [lost])
	_leave()


## O salvamento escuta este sinal, para gravar também a evolução do amigo.
func test_evolving_warns_save() -> void:
	check(EventBus.skills_changed.is_connected(_mod("save")._checkpoint_for), "o salvamento não escuta")
	var seen: Array = []
	var listen := func(pid: String) -> void: seen.append(pid)
	EventBus.skills_changed.connect(listen)
	var pid := _create("crianca", 5)
	_buy(pid, "abre_alas", 1)
	_buy(pid, "abre_alas", 2)
	_send(pid, "character.reset_skills")
	EventBus.skills_changed.disconnect(listen)
	check_eq(seen, [pid, pid], "só o que mudou a ficha avisa")


func test_panel() -> void:
	var pid: String = GameSession.local_player_id
	var mode := GameSession.mode
	GameSession.set_mode(GameSession.Mode.SOLO)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "clt"}).ok, "ritual")
	_progression(pid).level = 15
	Evolution.sync(_progression(pid))
	_mod("save").campaign = {"seed": 12, "participants": []}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_mod("save").campaign = {}
	scene.open_skills()
	var panel: SkillsPanel = scene.inventory
	check(panel != null, "aba não abriu")
	scene.open_inventory()
	check(scene.inventory == panel, "abriu um painel sobre o outro")
	panel.evolve()
	check_eq(Evolution.level(_progression(pid), "poder"), 1)
	for id: String in SkillsPanel.TABS:
		panel.show_tab(id)
	check_eq(panel._permanent().size(), 1)
	panel.show_tab("combate")
	panel.select("olho_clinico")
	panel.evolve()
	check_eq(panel.message, "Falta o pré-requisito.")
	panel.redistribute()
	check_eq(Evolution.points(_progression(pid)), 2, "redistribuiu sem confirmar")
	panel.redistribute()
	check_eq(Evolution.points(_progression(pid)), 3)
	for d in DataRegistry.list_defs("upgrades"):
		check(SkillsPanel.icon(pid, d.id) != null, "sem ícone: " + str(d.id))
	panel.close()
	check(scene.inventory == null, "aba não fechou")
	scene.free()
	GameSession.set_mode(mode)
