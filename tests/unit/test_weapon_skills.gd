extends TestCase
## Módulo 06: ataque manual e habilidades das armas fundidas.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _fused(pid: String, skills: Array, element := "fogo", def_id := "espada") -> Dictionary:
	return _mod("forge").add_weapon(pid, def_id, "fusao", {"fused": true, "name": "Teste", "rarity": "lendaria", "element": element,
		"skills": skills, "rank": "S", "quality": 20.0, "damage": 2.0, "durability": 500, "max_durability": 500, "mastery": 0,
		"look": {}, "maker": "Zefa", "maker_id": pid, "made_at": 0})


## Jogador nos arredores vazios, com uma arma fundida na mão.
func _enter(skills: Array, element := "fogo") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("world").travel_to("arredores")
	_combat().rng.seed = 7
	_combat().tick(0.0)
	_combat().enemies.clear()
	check(_send(pid, "combat.equip", {"weapon": _fused(pid, skills, element).instance_id, "slot": 0}).ok, "não equipou")
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _pos(pid: String) -> Vector2:
	return _mod("world").actor(pid).position


## Criatura quase imortal e parada perto do jogador.
func _foe(pid: String, offset := Vector2(-20, 0), type := "slime") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, _pos(pid) + offset)]
	e.hp = 100000
	e.max_hp = 100000
	return e


func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		_combat().tick(0.05)


func test_attack_only_when_the_button_is_pressed() -> void:
	var pid := _enter([])
	var e := _foe(pid)
	_run(1.0)
	check_eq(e.hp, 100000, "atacou sozinho")
	check(_send(pid, "combat.attack", {"hold": true}).ok, "recusou o ataque")
	_send(pid, "combat.attack", {"hold": false})
	_run(0.05)
	var after: int = e.hp
	check(after < 100000, "um toque rápido se perdeu")
	_run(1.5)
	check_eq(e.hp, after, "um toque valeu mais de um golpe")
	_send(pid, "combat.attack", {"hold": true})
	_run(2.0)
	check(_combat().player(pid).swings >= 3, "segurar não repete")
	_combat().enemies.clear()
	var before: int = _combat().player(pid).swings
	_run(1.0)
	check(_combat().player(pid).swings > before, "sem alvo, o golpe não sai")
	_send(pid, "combat.attack", {"hold": false})
	_leave()


func test_every_active_skill_hits_and_recharges() -> void:
	for s in DataRegistry.list_defs("weapon_skills"):
		if not s.active:
			continue
		var pid := _enter([s.id])
		var e := _foe(pid)
		check(_send(pid, "combat.weapon_skill").ok, s.id)
		_combat().tick(0.05)
		var shapes := {"linha": "beam", "cadeia": "chain", "explosao": "burst"}
		check(not shapes.has(s.params.shape) or _combat().events.any(func(f: Dictionary) -> bool:
			return f.type == shapes[s.params.shape]), s.id + " não aparece na tela")
		_run(1.55)
		check(e.hp < 100000, s.id + " não acertou")
		check_eq(_send(pid, "combat.weapon_skill").get("error"), "cooldown", s.id)
		check(absf(_combat().player(pid).skill_rest - (float(s.recharge) - 1.6)) < 0.1, s.id + " com recarga errada")
		_run(float(s.params.get("duration", 0.0)) + 0.1)
		check(_combat().skills.zones.is_empty(), s.id + " não acabou")
		_leave()


func test_recharge_pauses_while_the_weapon_is_put_away() -> void:
	var pid := _enter(["corte_fantasma"])
	_send(pid, "combat.weapon_skill")
	_run(1.0)
	var left: float = _combat().held(pid).rest
	_send(pid, "combat.swap")
	check_eq(_send(pid, "combat.weapon_skill").get("error"), "no_skill")
	_run(5.0)
	check_eq(_combat().player(pid).skill_rest, 0.0)
	_send(pid, "combat.swap")
	check_eq(_combat().held(pid).rest, left, "a recarga andou fora da mão")
	_run(left + 0.1)
	check(_send(pid, "combat.weapon_skill").ok, "não recarregou")
	_leave()


func test_control_effects() -> void:
	var pid := _enter(["raizes_vivas"], "natureza")
	var e := _foe(pid, Vector2(-40, 0))
	_send(pid, "combat.weapon_skill")
	_run(0.4)
	check(e.held > 0.0 and _combat()._speed(e) == 0.0, "não prendeu")
	_leave()
	pid = _enter(["eclipse_total"])
	e = _foe(pid)
	_send(pid, "combat.weapon_skill")
	_run(0.4)
	var usual: float = _combat().damage_mult(pid, false)
	check(is_equal_approx(_combat()._enemy_damage(e), float(e.def.damage) * 0.75), "não enfraqueceu")
	_combat().skills.reset()
	check(is_equal_approx(usual, _combat().damage_mult(pid, false) * 1.25), "não fortaleceu")
	_leave()


func test_offensive_passives() -> void:
	var pid := _enter(["execucao_arcana"])
	var e := _foe(pid)
	var w: Dictionary = _combat().weapon(pid)
	check_eq(_combat().skills.hit_mult(w, e), 1.0)
	e.hp = 19999
	check_eq(_combat().skills.hit_mult(w, e), 1.25)
	_leave()
	pid = _enter(["impacto_brutal"])
	_foe(pid)
	var bursts := 0
	_send(pid, "combat.attack", {"hold": true})
	while _combat().player(pid).swings < 10:
		_combat().player(pid).cooldown = 0.0
		_combat().tick(0.01)
		bursts += _combat().events.filter(func(f: Dictionary) -> bool: return f.type == "burst").size()
	check_eq(bursts, 2, "uma onda a cada cinco ataques")
	_leave()
	pid = _enter(["marca_flamejante"])
	e = _foe(pid)
	w = _combat().weapon(pid)
	for i in 2:
		_combat().skills.on_hit(pid, w, e)
	check_eq(e.hp, 100000)
	_combat().skills.on_hit(pid, w, e)
	check(e.hp < 100000 and not e.marks.has(pid), "a marca não explodiu")
	_leave()


func test_defensive_passives() -> void:
	var pid := _enter(["barreira_espiritual"])
	var p: Dictionary = _combat().player(pid)
	var total: float = p.hp + p.shield
	_combat()._hurt_player(pid, 1, 4.0, "")
	check_eq(p.hp + p.shield, total, "a barreira não segurou")
	check_eq(p.barrier_left, 30.0)
	check(not _combat().skills.absorbs(pid), "a barreira valeu duas vezes")
	_leave()
	pid = _enter(["absorcao"])
	p = _combat().player(pid)
	p.shield = 0.0
	var id: String = _combat().held(pid).instance_id
	for i in 10:
		_combat().skills.on_defeat(pid, id)
	check_eq([p.shield, int(_combat().held(pid).mastery)], [minf(2.0, p.max_shield), 10])
	_leave()


func test_weapon_mastery_powers_skills_and_never_the_recharge() -> void:
	var pid := _enter(["corte_fantasma"])
	var skills: WeaponSkills = _combat().skills
	check_eq(skills.potency(_combat().weapon(pid)), 1.0)
	_combat().held(pid).mastery = 300
	check(is_equal_approx(skills.potency(_combat().weapon(pid)), 1.4), "potência")
	_send(pid, "combat.weapon_skill")
	check_eq(_combat().player(pid).skill_rest, 14.0)
	var e := _foe(pid)
	e.hp = 1
	_combat().strike(e, pid, {"raw": 9.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espadas",
		"instance": _combat().held(pid).instance_id})
	check_eq(int(_combat().held(pid).mastery), 301)
	_leave()


func test_restyle_changes_only_the_look() -> void:
	var pid := _enter(["execucao_arcana"])
	_mod("world").travel_to("vila")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	var w: Dictionary = _combat().held(pid)
	var before: Dictionary = _combat().weapon(pid)
	var look := {"modelo": "espadao_artur", "cor": "cor_rosa", "cabo": "cabo_azul", "enfeite": "enfeite_joia", "efeito": "efeito_mestre"}
	var ask := {"weapon": w.instance_id, "name": "Rosinha", "look": look}
	check(_send(pid, "forge.restyle", ask).ok, "a primeira é de graça")
	var after: Dictionary = _combat().weapon(pid)
	check_eq([after.name, after.look, after.damage, after.skills, after.id], ["Rosinha", look, before.damage, before.skills, before.id])
	check_eq(_send(pid, "forge.restyle", ask).get("error"), "no_change")
	check_eq(_send(pid, "forge.restyle", ask.merged({"name": "Outra"}, true)).get("error"), "not_enough_coins")
	_mod("character").add_coins(pid, 100)
	check(_send(pid, "forge.restyle", ask.merged({"name": "Outra"}, true)).ok, "pagando")
	check_eq(_mod("shops").coins(pid), 0)
	check_eq(_send(pid, "forge.restyle", ask.merged({"look": {"efeito": "efeito_geada"}}, true)).get("error"), "bad_look", "efeito de outro elemento")
	w.rank = "A"
	check("efeito_mestre" not in Fusion.choices(w, "efeito"), "selo de mestre fora do rank S")
	check_eq(_send(pid, "forge.restyle", {"weapon": _mod("forge").weapons(pid)[0].instance_id, "name": "Comum", "look": {}}).get("error"), "not_fused")
	for folder: String in ["mao", "ataque"]:
		var art := WeaponArt.texture(folder, after)
		check_eq(art.get_size(), WeaponArt.texture(folder, DataRegistry.get_def("weapons", "espada")).get_size())
	_leave()


func test_skills_reach_the_friend_over_the_network() -> void:
	var pid := _enter(["nevasca"], "gelo")
	_foe(pid)
	_send(pid, "combat.weapon_skill")
	_run(0.1)
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	_combat().net_apply(state)
	check_eq([_combat().skills.zones.size(), _combat().skills.zones[0].skill], [1, "nevasca"])
	check(_combat().player(pid).skill_rest > 23.0, "a recarga não chegou")
	_combat().net_advance(0.05)
	_combat().net_clear()
	check(_combat().skills.zones.is_empty(), "a zona ficou")
	_leave()
