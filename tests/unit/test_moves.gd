extends TestCase
## Módulo 06: sequência por arma, golpe carregado, espera do comando e esquiva perfeita.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _world() -> GameModule:
	return _mod("world")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(weapon := "espada") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("character").sheet(pid).progression.level = 30
	_world().enter_village(pid, "ardor", 99)
	_world().travel_to("arredores")
	_combat().rng.seed = 7
	_combat().tick(0.0)
	_combat().enemies.clear()
	if weapon != "punhos":
		_mod("forge").add_weapon(pid, weapon, "compra")
		check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	return pid


func _foe(pid: String, gap: Vector2, type := "slime") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, _pos(pid) + gap)]
	e.merge({"hp": 100000, "max_hp": 100000, "held": 1000.0, "blind": 1000.0}, true)
	return e


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _tick(dt := 0.05) -> void:
	_world().tick(dt)
	_combat().tick(dt)


func _leave() -> void:
	_world().leave()
	_combat().tick(0.0)


## Golpes de uma sequência inteira, pelo nome que a tabela dá.
func _names(pid: String, foe: Dictionary, amount: int) -> Array:
	var out: Array = []
	for i in amount:
		_combat()._attack(pid, foe)
		var p: Dictionary = _combat().player(pid)
		out.append(p.step)
		p.since_attack = 0.3
	return out


func test_tables_are_sound() -> void:
	check_eq(WeaponMoves.problems(), PackedStringArray())
	for w in DataRegistry.list_defs("weapons"):
		if w.category in ["espadas", "adagas", "martelos", "lancas", "machados", "cajados", "manoplas", "punhos"] and not w.has("summon"):
			check(WeaponMoves.family(w).steps.size() >= 3, w.id + " sem sequência")
	check_eq(WeaponMoves.family(DataRegistry.get_def("weapons", "foice_de_ferro")).id, "foices", "o id vence a categoria")
	check_eq(WeaponMoves.family(DataRegistry.get_def("weapons", "espadao_artur")).id, "espadoes")


## A sequência muda o jeito de bater, não a força da arma: a média por segundo
## fica perto da de antes.
func test_chains_keep_the_damage_per_second() -> void:
	for f in DataRegistry.list_defs("weapon_moves"):
		if f.steps.is_empty():
			continue
		var damage := 0.0
		var time := 0.0
		for step: Dictionary in f.steps:
			damage += float(step.damage) * (2.0 if step.get("twice", false) else 1.0 + int(step.get("shots", 0)))
			time += float(step.get("pace", 1.0))
		check(absf(damage / time - 1.0) < 0.06, "%s rende %.2f" % [f.id, damage / time])


func test_chain_advances_wraps_and_expires() -> void:
	var pid := _enter()
	var foe := _foe(pid, Vector2(-16, 0))
	check_eq(_names(pid, foe, 4), [1, 2, 3, 1])
	_combat().player(pid).since_attack = 5.0
	check_eq(_names(pid, foe, 1), [1], "parou de bater, recomeça")
	_leave()


func test_steps_change_the_hit() -> void:
	var pid := _enter("lanca")
	# A varredura da lança pega quem está de lado; a estocada, não.
	var ahead := _foe(pid, Vector2(-16, 0))
	var side := _foe(pid, Vector2(-14, 14))
	_combat()._attack(pid, ahead)
	check_eq(side.hp, side.max_hp, "a estocada pegou de lado")
	_combat().player(pid).merge({"step": 2, "since_attack": 0.3}, true)
	_combat()._attack(pid, ahead)
	check(side.hp < side.max_hp, "a varredura não pegou de lado")
	_leave()


func test_dagger_passes_through_but_not_through_walls() -> void:
	var pid := _enter("adaga")
	var foe := _foe(pid, Vector2(-14, 0))
	var from := _pos(pid)
	_combat().player(pid).merge({"step": 2, "since_attack": 0.1}, true)
	_combat()._attack(pid, foe)
	check(_pos(pid).x < from.x, "não atravessou")
	check(_world().map.is_free(VillageMap.cell_of(_pos(pid))), "parou dentro da parede")
	_world().place(pid, from)
	var wall := VillageMap.cell_of(from) + Vector2i(1, 0)
	_world().map.blocked[wall] = true
	_world().map.blocked[wall + Vector2i.RIGHT] = true
	_world().shove(pid, Vector2(200, 0))
	check(VillageMap.cell_of(_pos(pid)).x < wall.x, "passou pela parede")
	_leave()


func test_staff_doubles_and_explodes() -> void:
	var pid := _enter("cajado")
	_combat().player(pid).merge({"alcoholism": 1000.0, "max_alcoholism": 1000}, true)
	var foe := _foe(pid, Vector2(-60, 0))
	_combat()._attack(pid, foe)
	check_eq(_combat().shots.size(), 1)
	_combat().player(pid).since_attack = 0.3
	_combat()._attack(pid, foe)
	check_eq(_combat().shots.size(), 3, "o segundo golpe sai em dobro")
	_combat().player(pid).since_attack = 0.3
	_combat()._attack(pid, foe)
	check(float(_combat().shots[-1].weapon.area) >= 26.0, "o terceiro não explode")
	_leave()


func test_nobody_attacks_without_a_command() -> void:
	var pid := _enter()
	var foe := _foe(pid, Vector2(-16, 0))
	for i in 40:
		_tick()
	check_eq(foe.hp, foe.max_hp, "atacou sozinho")
	_leave()


func test_hold_repeats_and_stops_and_tap_hits_once() -> void:
	var pid := _enter()
	_foe(pid, Vector2(-16, 0))
	var p: Dictionary = _combat().player(pid)
	var count := func(ticks: int) -> int:
		var hits := 0
		for i in ticks:
			_tick()
			hits += _combat().events.filter(func(f: Dictionary) -> bool: return f.type == "move").size()
		return hits
	_send(pid, "combat.attack", {"hold": true})
	check(count.call(40) >= 3, "segurar não repetiu")
	_send(pid, "combat.attack", {"hold": false})
	_tick(0.1)
	_tick(0.1)
	check_eq(count.call(40), 0, "soltou e continuou batendo")
	_send(pid, "combat.attack", {"hold": false, "tap": true})
	check_eq(count.call(40), 1, "um toque é um golpe")
	# Comando adiantado: vale dentro da espera e se perde fora dela.
	p.cooldown = 0.1
	_send(pid, "combat.attack", {"hold": false, "tap": true})
	check_eq(count.call(10), 1, "o comando adiantado se perdeu")
	p.cooldown = 0.5
	_send(pid, "combat.attack", {"hold": false, "tap": true})
	check_eq(count.call(20), 0, "o comando valeu tempo demais")
	check(_combat().TAP_TIME >= 0.1 and _combat().TAP_TIME <= 0.15, "espera fora de 100 a 150 ms")
	_leave()


func test_dodge_cancels_the_recovery_but_not_the_wait() -> void:
	var pid := _enter()
	_combat()._attack(pid, _foe(pid, Vector2(-16, 0)))
	var p: Dictionary = _combat().player(pid)
	var wait: float = p.cooldown
	check(_send(pid, "world.dodge").ok, "não esquivou")
	_tick()
	check_eq(p.attack_left, 0.0, "a animação do golpe continuou")
	check(p.cooldown >= wait - 0.051, "a esquiva encurtou a espera do ataque")
	_leave()


func test_charge_levels_and_damage() -> void:
	check_eq([0.0, 0.44, 0.45, 1.0, 1.1, 9.0].map(func(s: float) -> int: return WeaponMoves.charge_level(s)), [0, 0, 1, 1, 2, 2])
	var dealt: Array = []
	for time: float in [0.0, 0.6, 1.2]:
		var pid := _enter("martelo")
		var foe := _foe(pid, Vector2(-16, 0))
		var p: Dictionary = _combat().player(pid)
		check(_send(pid, "combat.charge", {"hold": true}).ok, "não carregou")
		check(_combat().moves.speed_pct(pid) < 0.0, "a carga não segura o passo")
		for i in roundi(time / 0.05):
			_tick()
		check_eq(foe.hp, foe.max_hp, "bateu antes de soltar")
		p.sure_crit = false
		check(_send(pid, "combat.charge", {"hold": false}).ok, "não soltou")
		check_eq(p.charge, -1.0)
		# O Ritual sorteia força e especialidade, então o dano se mede contra a força de cada um.
		dealt.append((foe.max_hp - foe.hp) / _combat().raw_damage(pid, _combat().weapon(pid)))
		_leave()
	check(dealt[0] > 0 and dealt[1] > dealt[0] and dealt[2] > dealt[1], "dano por nível: %s" % [dealt])


func test_charge_can_be_dropped() -> void:
	var pid := _enter("martelo")
	var foe := _foe(pid, Vector2(-16, 0))
	_send(pid, "combat.charge", {"hold": true})
	_send(pid, "combat.charge", {"hold": false, "cancel": true})
	check_eq(foe.hp, foe.max_hp, "desistir também atacou")
	_send(pid, "combat.charge", {"hold": true})
	_send(pid, "world.dodge")
	_tick()
	check_eq(_combat().player(pid).charge, -1.0, "a esquiva não cancelou a carga")
	_send(pid, "combat.charge", {"hold": false})
	check_eq(foe.hp, foe.max_hp)
	_leave()
	pid = _enter("pistola")
	check_eq(_send(pid, "combat.charge", {"hold": true}).get("error"), "no_charge")
	_world().travel_to("vila")
	_combat().tick(0.0)
	check_eq(_send(pid, "combat.charge", {"hold": true}).get("error"), "not_here")
	_leave()


## `late` é quanto da esquiva já passou quando o golpe chega.
func _dodge_a_hit(pid: String, late: float) -> void:
	_world().actor(pid).dodge_cooldown = 0.0
	check(_send(pid, "world.dodge").ok, "não esquivou")
	_world().actor(pid).dodge_left -= late
	_combat()._hurt_player(pid, 1, 4.0, "")


func test_perfect_dodge_gives_one_stronger_hit() -> void:
	var pid := _enter()
	var p: Dictionary = _combat().player(pid)
	var hp: float = p.hp + p.shield
	_dodge_a_hit(pid, 0.18)
	check_eq(p.focus_left, 0.0, "esquiva tardia não é perfeita")
	_dodge_a_hit(pid, 0.05)
	check(p.focus_left > 0.0, "a esquiva perfeita não contou")
	check_eq(p.hp + p.shield, hp, "tomou dano esquivando")
	check_eq(_combat().events.filter(func(f: Dictionary) -> bool: return f.type == "perfect").size(), 1)
	var before: float = p.focus_left
	_combat()._hurt_player(pid, 1, 4.0, "")
	check_eq(_combat().events.filter(func(f: Dictionary) -> bool: return f.type == "perfect").size(), 1, "contou duas vezes")
	check(p.focus_left <= before and p.focus_pct == 25.0, "o bônus acumulou")
	var w: Dictionary = _combat().weapon(pid)
	check_eq(_combat().moves.spend_focus(p, w)[1], 1.25)
	check_eq(_combat().moves.spend_focus(p, w)[1], 1.0, "o bônus valeu para dois golpes")
	p.perfect_rest = 0.0
	_dodge_a_hit(pid, 0.0)
	for i in 42:
		_tick()
	check_eq(p.focus_left, 0.0, "o bônus dura no máximo dois segundos")
	_leave()


func test_every_class_answers_the_perfect_dodge() -> void:
	for c in DataRegistry.list_defs("combat_classes"):
		var pid := _enter()
		_mod("character").sheet(pid).progression["combat_class"] = c.id
		var foe := _foe(pid, Vector2(-16, 0))
		var p: Dictionary = _combat().player(pid)
		p.merge({"cooldown": 0.4, "shield": 0.0, "max_shield": 4, "tech_rest": 5.0}, true)
		_dodge_a_hit(pid, 0.0)
		var worked: bool = {"rapido": p.cooldown == 0.0, "forca": p.focus_pct > 25.0, "precisao": p.focus_crit > 0.0,
			"escudo": p.shield > 0.0, "recarga": p.tech_rest < 5.0, "corte": foe.hp < foe.max_hp, "pulso": foe.hp < foe.max_hp}[c.dodge.kind]
		check(worked, "%s não respondeu à esquiva" % c.id)
		_leave()


func test_friend_sees_the_charge() -> void:
	var pid := _enter("martelo")
	_send(pid, "combat.charge", {"hold": true})
	_tick()
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	var charge: float = _combat().player(pid).charge
	_combat().net_apply(state)
	check_eq(_combat().player(pid).charge, charge)
	_leave()


func test_hits_sound_like_what_they_are() -> void:
	check_eq(CombatSounds.hit_sound({"crit": true, "arm": "panela"}), "crit")
	check_eq(CombatSounds.hit_sound({"arm": "pato_de_borracha", "surface": "pedra"}), "pato")
	check_eq(CombatSounds.hit_sound({"arm": "espada", "surface": "pedra"}), "pedra")
	check_eq(CombatSounds.hit_sound({"arm": "espada", "weight": 2}), "heavy")
	for f in DataRegistry.list_defs("weapon_feels"):
		check(CombatSounds.SOUNDS.has(f.sound), "som inexistente: " + f.sound)
	for e in DataRegistry.list_defs("enemies"):
		check(e.get("surface", "pedra") in CombatSounds.SOUNDS, "superfície sem som: " + e.id)
