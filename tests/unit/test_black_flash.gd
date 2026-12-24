extends TestCase
## Módulo 06: Tapa da Mulesta (Flash Negro), a carga solta na hora certa com arma corpo a corpo.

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
	_mod("character").sheet(pid).journal["quests"] = {"tapa_mulesta": {"step": 1, "done": true}}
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


func test_only_who_learned() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).journal.quests = {}
	_foe(pid)
	check(not _release(pid, 1.2).changes.flash, "sem a lição, é só o golpe carregado")
	check(not WeaponMoves.sees_moment(pid), "nem o anel aparece")
	_leave()


func test_granny_teaches_at_twenty() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.journal.quests = {}
	sheet.progression.level = 19
	_leave()
	_mod("world").enter_village(pid, "ardor", 99)
	_combat().tick(0.0)
	var here: Vector2i = VillageMap.NPC_CELLS.vo_mulesta
	check(_mod("world").map.reachable_from(VillageMap.SPAWN_CELL).has(here + Vector2i.DOWN), "sem caminho até ela")
	_mod("world").actor(pid).position = VillageMap.center_of(here + Vector2i.DOWN)
	check("nível 20" in _send(pid, "quests.talk", {"npc": "vo_mulesta"}).changes.text, "cedo demais")
	check(not quests.is_open(pid, DataRegistry.get_def("quests", "tapa_mulesta")), "fechada antes do 20")
	sheet.progression.level = 20
	_send(pid, "quests.talk", {"npc": "vo_mulesta"})
	check(_send(pid, "quests.choose", {"option": 0}).ok, "aceitar")
	check(WeaponMoves.in_lesson(pid) and not WeaponMoves.knows(pid), "em treino")
	_mod("world").actor(pid).position = VillageMap.center_of(Vector2i(30, 23))
	check_eq(_send(pid, "combat.charge", {"hold": true}).get("error"), "not_here", "longe do boneco")
	_mod("world").actor(pid).position = VillageMap.center_of(Vector2i(26, 19))
	var drink: float = _combat().player(pid).alcoholism
	for held: float in [0.1, 0.8, 1.2, 2.0, 1.2]:
		_release(pid, held)
	check_eq(int(sheet.journal.quests.tapa_mulesta.get("count", 0)), 2, "só os acertos contam")
	check_eq(_combat().player(pid).alcoholism, drink, "treino não gasta")
	_release(pid, 1.2)
	check(WeaponMoves.knows(pid), "aprendeu")
	check_eq(_send(pid, "combat.charge", {"hold": true}).get("error"), "not_here", "fim do treino")
	_mod("world").actor(pid).position = VillageMap.center_of(here + Vector2i.DOWN)
	check("tapa bonito" in _send(pid, "quests.talk", {"npc": "vo_mulesta"}).changes.text, "fala de quem aprendeu")
	_send(pid, "quests.leave")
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


## O golpe joga a criatura um quadrado para trás, até um chefe que ninguém empurra.
func test_throws_one_tile_back() -> void:
	var pid := _enter()
	for type: String in ["slime", "obelisco", "guardiao"]:
		_combat().enemies.clear()
		var e := _foe(pid, type)
		var from: Vector2 = e.pos
		var open: Vector2 = _mod("world").slide(from, _mod("world").actor(pid).position.direction_to(from) * 16.0)
		_release(pid, 1.2)
		check(from.distance_to(e.pos) >= from.distance_to(open) - 0.01, "%s andou %.1f" % [type, from.distance_to(e.pos)])
		check(from.distance_to(open) > 15.0, "o teste precisa de chão livre")
	_leave()


## Parede, caixa e água seguram a criatura: ela nunca para dentro delas.
func test_throw_stops_at_obstacles() -> void:
	var pid := _enter()
	var map: VillageMap = _mod("world").map
	var e := _foe(pid)
	var cell := VillageMap.cell_of(e.pos)
	for side: Vector2i in [Vector2i(1, 0), Vector2i(2, 0)]:
		map.blocked[cell + side] = true
	var from: Vector2 = e.pos
	_release(pid, 1.2)
	check(e.flash > 0.0, "não acertou")
	check(_mod("world")._fits(e.pos), "parou dentro da parede")
	check(from.distance_to(e.pos) < 16.0, "atravessou")
	_leave()


## Comum com até 15% da vida e chefe com até 5% caem de vez, com a animação.
func test_finisher() -> void:
	var pid := _enter()
	for try: Array in [["slime", 15000, true], ["slime", 15100, false], ["obelisco", 5000, true], ["obelisco", 5100, false]]:
		_combat().enemies.clear()
		var e := _foe(pid, try[0])
		e.hp = try[1]
		_combat().player(pid).grace = 0.0
		_release(pid, 1.2)
		_combat().tick(0.0)
		var shows: Array = _combat().events.filter(func(f: Dictionary) -> bool: return f.type == "finish")
		check_eq(e.state == _combat().State.DEFEATED, try[2], "%s com %d" % [try[0], try[1]])
		check_eq(shows.size(), 1 if try[2] else 0, "animação de %s" % try[0])
		if try[2] and not shows.is_empty():
			check_eq(shows[0].boss, try[0] == "obelisco")
			check(_combat().player(pid).grace >= float(shows[0].time) - 0.01, "o herói pode apanhar na animação")
	_leave()


## Sem o Flash Negro, pouca vida não derruba ninguém.
func test_common_charge_does_not_finish() -> void:
	var pid := _enter()
	var e := _foe(pid)
	e.hp = 15000
	_release(pid, 2.0)
	check(e.state != _combat().State.DEFEATED, "o golpe carregado comum deu o golpe final")
	_leave()


## A animação desenha as duas formas de criatura e some sozinha.
func test_finisher_is_drawn_and_goes_away() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var parent := Node2D.new()
	tree.root.add_child.call_deferred(parent)
	await tree.process_frame
	var view := CombatView.new()
	view.bodies = parent
	view.ground = Node2D.new()
	parent.add_child(view.ground)
	parent.add_child(view)
	var pid := _enter()
	for type: String in ["slime", "guardiao", "espadachim_da_bruma"]:
		if not DataRegistry.has_def("enemies", type):
			continue
		var e := _foe(pid, type)
		view._draw_enemy(e)
		var show := FlashFinish.show_on(parent, view._nodes[e.id], {"pos": e.pos, "dir": Vector2.RIGHT, "boss": false, "time": 0.05}, false)
		check(show._sheet != null and show._region.has_area(), type + " sem desenho")
	await tree.create_timer(0.3).timeout
	check(parent.get_children().all(func(n: Node) -> bool: return not n is FlashFinish), "a animação ficou na tela")
	parent.queue_free()
	await tree.process_frame
	_leave()
