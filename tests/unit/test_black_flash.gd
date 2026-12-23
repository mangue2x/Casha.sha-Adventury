extends TestCase
## Módulo 06: Flash Negro, a carga solta na hora certa com arma corpo a corpo.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(weapon := "espada") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("character").sheet(pid).progression.level = 30
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("world").travel_to("arredores")
	_combat().rng.seed = 7
	_combat().tick(0.0)
	_combat().enemies.clear()
	_mod("forge").add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	return pid


func _foe(pid: String, type := "slime", gap := Vector2(16, 0)) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, _mod("world").actor(pid).position + gap)]
	e.merge({"hp": 100000, "max_hp": 100000}, true)
	return e


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


## Solta a carga depois de `held` segundos, sem deixar o tempo do mundo andar.
func _release(pid: String, held: float, payload := {}) -> Dictionary:
	_combat().player(pid).cooldown = 0.0
	check(_send(pid, "combat.charge", {"hold": true}).ok, "não carregou")
	_combat().player(pid).charge = held
	return _send(pid, "combat.charge", {"hold": false}.merged(payload))


func test_only_at_the_right_moment() -> void:
	var pid := _enter()
	_foe(pid)
	for try: Array in [[0.6, false], [1.0, false], [1.05, true], [1.2, true], [1.3, true], [1.4, false], [5.0, false]]:
		check_eq(WeaponMoves.in_flash(_combat().weapon(pid), try[0]), try[1], "%.2f s" % try[0])
	_leave()


func test_double_damage() -> void:
	var pid := _enter()
	var sum := {true: 0.0, false: 0.0}
	for flash: bool in [true, false]:
		for i in 60:
			_combat().enemies.clear()
			var e := _foe(pid)
			_combat().rng.seed = i
			_combat().player(pid).sure_crit = false
			_release(pid, 1.2 if flash else 2.0)
			sum[flash] += e.max_hp - e.hp
	var ratio: float = sum[true] / sum[false]
	check(absf(ratio - 2.0) < 0.1, "dano %.2f vezes o do golpe carregado" % ratio)
	_leave()


func test_weakens_slows_and_silences_for_two_seconds() -> void:
	var pid := _enter()
	var e := _foe(pid)
	e.home = e.pos
	_combat()._set_state(e, _combat().State.PREPARE, 0.4)
	_release(pid, 1.2)
	check(e.state != _combat().State.PREPARE, "o golpe armado continuou")
	check(e.flash > 0.0 and e.slow >= 2.0, "não enfraqueceu")
	# O mesmo golpe fere 30% a mais.
	var normal := _foe(pid, "slime", Vector2(0, 200))
	for foe: Dictionary in [e, normal]:
		foe.hp = foe.max_hp
		_combat().rng.seed = 3
		for i in 40:
			_combat().strike(foe, pid, {"raw": 100.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espadas"})
	var ratio := float(e.max_hp - e.hp) / float(normal.max_hp - normal.hp)
	check(absf(ratio - 1.3) < 0.03, "defesa: %.2f" % ratio)
	_combat().enemies.erase(normal.id)
	e.cooldown = 0.0
	var time := 0.0
	while time < 1.9:
		_combat().player(pid).hp = 1.0e6
		_combat().tick(0.05)
		time += 0.05
		check(e.state not in [_combat().State.PREPARE, _combat().State.ATTACK], "atacou em %.2f s" % time)
	var attacked := false
	for i in 80:
		_combat().player(pid).hp = 1.0e6
		_combat().tick(0.05)
		attacked = attacked or e.state in [_combat().State.PREPARE, _combat().State.ATTACK]
	check(e.flash == 0.0 and attacked, "não voltou a atacar")
	_leave()


## Nos chefes vale igual, com um tempo próprio na tabela.
func test_boss_is_silenced_too() -> void:
	var pid := _enter()
	var boss := _foe(pid, "obelisco")
	_release(pid, 1.2)
	check_eq(boss.flash, 2.0)
	check_eq(boss.blind, float(WeaponMoves.rules().flash_boss_s))
	check_eq(boss.blind, 2.0)
	_leave()


func test_gives_back_alcoholism_and_waits_once() -> void:
	var pid := _enter()
	var p: Dictionary = _combat().player(pid)
	_combat().domain.register(pid, 30, true)
	var d: Dictionary = _combat().domain.players[pid]
	# Sem acertar ninguém, nada volta.
	p.merge({"alcoholism": 20.0, "tech_rest": 9.0, "power_rest": 9.0}, true)
	d.merge({"cool": 50.0, "charge": 10.0}, true)
	_release(pid, 1.2)
	check(p.tech_rest == 9.0 and d.cool == 50.0 and p.alcoholism <= 20.0, "pagou sem acertar")
	_foe(pid)
	_foe(pid, "slime", Vector2(16, 6))
	_combat().held(pid)["rest"] = 12.0
	p.alcoholism = 20.0
	var cost := float(_combat().weapon(pid).cost)
	_release(pid, 1.2)
	check_eq(p.alcoholism, minf(p.max_alcoholism, 20.0 - cost + p.max_alcoholism * 0.5), "metade do máximo, uma vez só")
	check(p.tech_rest == 0.0 and p.power_rest == 0.0 and not _combat().held(pid).has("rest"), "a espera não acabou")
	check_eq(d.cool, 0.0)
	check(d.charge < 100.0, "a barra do domínio encheu sozinha")
	_leave()


func test_only_melee() -> void:
	var pid := _enter("cajado")
	check(not WeaponMoves.in_flash(_combat().weapon(pid), 1.2), "cajado deu Flash Negro")
	check_eq(WeaponMoves.in_flash(DataRegistry.get_def("weapons", "espada"), 1.2), true)
	_leave()


## A tela do amigo atrasa: vale o que ele viu, dentro de um limite.
func test_late_friend() -> void:
	var pid := _enter()
	var e := _foe(pid)
	_release(pid, 1.45, {"held": 1.25})
	check(e.flash > 0.0, "o atraso da rede tirou o Flash Negro")
	e.flash = 0.0
	_release(pid, 5.0, {"held": 1.25})
	check_eq(e.flash, 0.0, "aceitou um tempo inventado")
	for junk: Variant in ["1.2", null, [], NAN]:
		_release(pid, 5.0, {"held": junk})
	check_eq(e.flash, 0.0, "aceitou lixo")
	_leave()


func test_friend_sees_it() -> void:
	var pid := _enter()
	var e := _foe(pid)
	_combat().events.clear()
	_release(pid, 1.2)
	_combat().tick(0.0)
	check(_combat().events.any(func(f: Dictionary) -> bool: return f.type == "hit" and f.get("flash", false)), "sem o fato do impacto")
	var data: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	e.flash = 0.0
	_combat().net_apply(data)
	check_eq(_combat().enemies[e.id].flash, 2.0)
	_leave()
