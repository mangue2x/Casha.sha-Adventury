extends TestCase
## Módulo 06: especializações, desafios, passivas e técnicas.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _specs() -> Specs:
	return _combat().specs


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(specs: Array, wins := 15) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	var s: Dictionary = _mod("character").sheet(pid)
	for a: String in s.progression.attributes:
		s.progression.attributes[a] = 0
	for id: String in specs:
		_specs()._store(pid).wins[id] = wins
	s.equipment["specs"] = [specs[0] if specs.size() > 0 else "", specs[1] if specs.size() > 1 else ""]
	return pid


func _enter(specs: Array, wins := 15) -> String:
	var pid := _hero(specs, wins)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	_combat().player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _foe(pid: String, offset: Vector2, type := "golem") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, _mod("world").actor(pid).position + offset)]
	e.max_hp = 1000
	e.hp = 1000
	return e


func test_trial_unlocks_and_wins_bring_the_technique() -> void:
	var pid := _hero([])
	check_eq(_send(pid, "combat.learn_spec", {"id": "x"}).get("error"), "unknown_spec")
	check_eq(_send(pid, "combat.learn_spec", {"id": "mangue"}).get("error"), "trial_pending")
	check_eq(_send(pid, "combat.equip_spec", {"id": "mangue", "slot": 0}).get("error"), "unknown_spec")
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	for i in 10:
		check_eq(_specs().trial(pid, "mangue"), [i, 10])
		_combat().strike(_foe(pid, Vector2(-20, 0), "slime"), pid, {"raw": 1.0e6, "crit": false, "element": "", "push": Vector2.ZERO,
			"stun": 0.0, "category": "espadas"})
	check_eq(_specs().trial(pid, "mangue"), [10, 10])
	check_eq(_specs().trial(pid, "ceifador"), [0, 10], "contou a criatura errada")
	check_eq(_send(pid, "combat.learn_spec", {"id": "mangue"}).get("error"), "not_in_city")
	_mod("world").travel_to("vila")
	_combat().tick(0.0)
	var shield: int = _combat().player(pid).max_shield
	check(_send(pid, "combat.learn_spec", {"id": "mangue"}).ok, "não aprendeu")
	check_eq(_send(pid, "combat.learn_spec", {"id": "mangue"}).get("error"), "already_known")
	check_eq(_specs().equipped(pid), ["mangue", ""])
	check_eq(_combat().player(pid).max_shield, shield + 2, "+1 de escudo")
	check_eq(_send(pid, "combat.technique").get("error"), "no_technique")
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	for i in 15:
		check_eq(_specs().level(pid, "mangue"), 1)
		_combat().strike(_foe(pid, Vector2(-20, 0), "slime"), pid, {"raw": 1.0e6, "crit": false, "element": "", "push": Vector2.ZERO,
			"stun": 0.0, "category": "espadas"})
	check_eq(_specs().level(pid, "mangue"), 2)
	# Passa pelo save sem perder nada.
	_mod("character").load_sheet(JSON.parse_string(JSON.stringify(_mod("character").sheet(pid))))
	check_eq([_specs().level(pid, "mangue"), _specs().equipped(pid)], [2, ["mangue", ""]])
	_leave()


func test_equipping_swaps_places() -> void:
	var pid := _hero(["brasa", "frevo"])
	check_eq(_send(pid, "combat.equip_spec", {"id": "brasa", "slot": 3}).get("error"), "bad_slot")
	check(_send(pid, "combat.equip_spec", {"id": "frevo", "slot": 0}).ok, "não trocou")
	check_eq(_specs().equipped(pid), ["frevo", "brasa"])


func test_every_technique_costs_and_recharges() -> void:
	for d in DataRegistry.list_defs("specs"):
		var pid := _enter([d.id])
		if d.id == "domador":
			check_eq(_send(pid, "combat.technique").get("error"), "no_companion")
			_mod("character").sheet(pid).companions = {"active": "brask", "reserve": [], "sanctuary": [],
				"bonded": {"brask": {"instance_id": "cmn_0000000000000001", "level": 1, "xp": 0}}}
		var p: Dictionary = _combat().player(pid)
		var e := _foe(pid, Vector2(-30, 0))
		p.alcoholism = 10.0
		check_eq(_send(pid, "combat.technique").get("error"), "no_alcoholism", d.id)
		p.alcoholism = 100.0
		p.shield = 0.0
		check(_send(pid, "combat.technique").ok, d.id)
		check_eq([p.alcoholism, p.tech_rest], [100.0 - d.technique.cost, float(d.technique.recharge)], d.id)
		check_eq(_send(pid, "combat.technique").get("error"), "cooldown", d.id)
		_specs().tick_turrets(0.1)
		if d.technique.has("damage"):
			check(e.hp < 1000, d.id + " não acertou")
		if d.technique.has("shield"):
			check(p.shield > 0.0, d.id + " não deu escudo")
		_leave()


func test_turrets_end() -> void:
	var pid := _enter(["ferreiro"])
	_send(pid, "combat.technique")
	check_eq(_specs().turrets.size(), 1)
	for i in 85:
		_specs().tick_turrets(0.1)
	check(_specs().turrets.is_empty(), "a bigorna ficou")
	_leave()


func test_wave_hits_only_the_line() -> void:
	var pid := _enter(["navegante"])
	var ahead := _foe(pid, Vector2(-40, 0))
	var far := _foe(pid, Vector2(-100, 5))
	var behind := _foe(pid, Vector2(60, 0))
	var aside := _foe(pid, Vector2(-60, 50))
	_send(pid, "combat.technique")
	check(ahead.hp < 1000 and far.hp < 1000, "a onda não chegou")
	check(behind.hp == 1000 and aside.hp == 1000, "a onda saiu da linha")
	_leave()


func test_mist_hides_and_ambush_doubles_once() -> void:
	var pid := _enter(["ceifador"])
	var p: Dictionary = _combat().player(pid)
	check(_send(pid, "combat.technique").ok, "não usou")
	check(_combat()._nearest_player(_mod("world").actor(pid).position).is_empty(), "continua visível")
	var e := _foe(pid, Vector2(-16, 0))
	check_eq(_specs().hit_mult(pid, p, e), 2.0)
	check_eq(_specs().hit_mult(pid, p, e), 1.0, "a emboscada vale uma vez")
	e.hp = 200
	check(is_equal_approx(_specs().hit_mult(pid, p, e), 1.2), "20% a mais em quem está no fim")
	p.grace = 1.0e6
	for i in 41:
		_specs().tick(pid, p, 0.05)
	check(not _combat()._nearest_player(_mod("world").actor(pid).position).is_empty(), "não reapareceu")
	_leave()


func test_other_passives() -> void:
	var pid := _enter(["frevo", "tecnomante"])
	check_eq(_combat().speed_pct(pid), 10.0, "frevo")
	_combat().player(pid).frevo_left = 1.0
	check_eq(_combat().speed_pct(pid), 30.0, "sombrinha")
	_mod("character").sheet(pid).equipment["weapons"] = ["arco", "espada"].map(func(w: String) -> String:
		return _mod("forge").add_weapon(pid, w, "compra").instance_id)
	_mod("character").sheet(pid).equipment["active"] = 0
	check(is_equal_approx(_combat()._striking_weapon(pid).range, 180.0), "alcance da arma de distância")
	_mod("character").sheet(pid).equipment["active"] = 1
	check_eq(int(_combat()._striking_weapon(pid).range), 26, "a espada não alcança mais")
	_leave()
	pid = _enter(["capoeirista", "brasa"])
	var p: Dictionary = _combat().player(pid)
	var e := _foe(pid, Vector2(-16, 0))
	_mod("world").actor(pid).dodge_left = 0.2
	_specs().tick(pid, p, 0.05)
	check(p.sure_crit, "a esquiva não preparou o crítico")
	_combat()._hit_enemy(e, pid, _combat().weapon(pid), Vector2.LEFT)
	check(not p.sure_crit and e.wounds.has("queimadura"), "o crítico não queimou")
	for i in 3:
		_combat()._hurt_player(pid, 1, 1.0, "")
	check_eq(_specs().trial(pid, "navegante"), [0, 2])
	_leave()
