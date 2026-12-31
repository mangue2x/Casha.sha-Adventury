extends TestCase
## Módulo 06: o Entrosa — os seis golpes, com as duas respostas de cada um.

const DT := 0.05

var _seq := 0
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(lineage := "mendigo") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	_character.sheet(pid).progression.level = 20
	_world.enter_village(pid, "ardor", 5)
	_world.start_expedition("corte_jokenpo", 5)
	_world._open_floor("corte_jokenpo", 3)
	_combat.rng.seed = 4
	_combat.tick(0.0)
	return pid


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)


## O Entrosa no meio da sala do chefe, com o jogador ao lado.
func _boss(pid: String) -> Dictionary:
	var room: Dictionary = (_world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	_world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	_tick(pid, 0.1)  # o chefe da casa entra e sai de cena
	_combat.enemies.clear()
	for one: Dictionary in (_world.map as DungeonMap).rooms:
		one.enemies = []
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy(Entrosa.TYPE, VillageMap.center_of(room.rect.get_center()), 5)]
	room.enemies = [e.id]
	_world.actor(pid).position = e.pos + Vector2(40, 0)
	e.max_hp = 100000
	e.hp = 100000
	e.state = _combat.State.CHASE
	_combat.brain.combat.hazards.clear()
	_combat.shots.clear()
	_tick(pid, 0.2)
	return e


func _begin(e: Dictionary, act: String) -> void:
	e.open_left = 0.0
	_combat.friend._begin(e, _combat._nearest_player(e.pos), act)


func _tick(pid: String, seconds: float, safe := true) -> void:
	for i in roundi(seconds / DT):
		if safe:
			_combat.player(pid).grace = 1.0
		_combat.tick(DT)


func _hazard(kind: String) -> Dictionary:
	for h: Dictionary in _combat.brain.combat.hazards:
		if h.kind == kind:
			return h
	return {}


func test_the_six_attacks_end_and_tire_him() -> void:
	var pid := _enter()
	var seen := {"pedido": ["aceitar", "recusar", "abraco"], "time": ["garrafada"], "toca": ["maozona"], "junto": ["jato", "vomito"], "empresta": ["giro"], "rodinha": ["roda", "flash"]}
	for act: String in Entrosa.ACTS:
		var e := _boss(pid)
		_arm(pid)
		_begin(e, act)
		check_eq(e.attack, act)
		check(EntrosaArt.line(e) != "", act + " não avisou")
		var kinds := {}
		var waited := 0.0
		while e.bro.act == act and waited < 16.0:
			_tick(pid, DT)
			waited += DT
			for h: Dictionary in _combat.brain.combat.hazards:
				kinds[h.kind] = true
		check(waited < 16.0, act + " não acabou")
		check(e.open_left > 0.0, act + " não cansou")
		check_eq(e.hand, "", act + " não largou o amigo")
		check(kinds.has_all(seen[act]), "%s: %s" % [act, kinds.keys()])
	_leave()


## Uma arma comum na mão, para ter o que emprestar.
func _arm(pid: String) -> void:
	var l: Dictionary = _combat.loadout(pid)
	if _combat.held(pid).get("def_id", "punhos") != "punhos":
		return
	var forge: GameModule = ModuleRegistry.get_module("forge")
	var item: Dictionary = forge.add_weapon(pid, "espada", "teste")
	check(not item.is_empty(), "sem arma para emprestar")
	l.weapons[int(l.active)] = item.instance_id


func test_bag_uses_all_before_repeating() -> void:
	var pid := _enter()
	_arm(pid)
	var e := _boss(pid)
	var last := ""
	for lap in 3:
		var got := {}
		for i in Entrosa.ACTS.size() - (0 if lap == 0 else 1):
			var act: String = _combat.friend._pick(e, pid)
			check(act != last, "repetiu " + act)
			got[act] = true
			last = act
		check_eq(got.size(), Entrosa.ACTS.size() - (0 if lap == 0 else 1))
	_leave()


func test_request_accept_refuse_or_ignore() -> void:
	var pid := _enter()
	var p: Dictionary = _combat.player(pid)
	for answer: String in ["aceitar", "recusar", ""]:
		var e := _boss(pid)
		_begin(e, "pedido")
		_tick(pid, 0.5)
		if answer != "":
			_world.actor(pid).position = _hazard(answer).pos
		p.hp = p.max_hp * 0.5
		var before: float = p.hp
		_tick(pid, 3.2)
		match answer:
			"aceitar":
				check_eq([e.pose, e.hand], ["grude", pid])
				check(p.hp > before, "não curou")
				_tick(pid, 1.0)
				check(e.pos.distance_to(_world.actor(pid).position) < 20.0, "não grudou")
			"recusar":
				check(e.pose == "chora" and e.open_left > 0.0 and _combat.shots.size() >= 8, "não chorou")
			"":
				check_eq(e.pose, "vacuo")
	_leave()


## Aliado não leva dano do jogador; a garrafada, sim, e nunca derruba.
func test_ally_only_falls_to_the_bottle() -> void:
	var pid := _enter()
	var e := _boss(pid)
	_begin(e, "time")
	_tick(pid, 0.9)
	var hp: int = e.hp
	_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.RIGHT, 5.0)
	check_eq(e.hp, hp, "amigo apanhou")
	_tick(pid, 1.0)
	_world.actor(pid).position = e.pos + Vector2(12, 0)
	_tick(pid, 1.0)
	check(e.hp < hp and e.open_left > 2.0 and e.pose == "traido", "a garrafada não pegou nele")
	hp = e.hp
	_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.RIGHT, 5.0)
	check(e.hp < hp, "continuou intocável")
	e.hp = 1
	_combat.friend._betrayed(e)
	check_eq(e.hp, 1)
	_leave()


func test_high_five_needs_timing() -> void:
	var pid := _enter()
	var p: Dictionary = _combat.player(pid)
	for early in [false, true]:
		var e := _boss(pid)
		_begin(e, "toca")
		_tick(pid, 0.35)
		var h := _hazard("maozona")
		while h.get("delay", 0.0) > 0.7:
			_tick(pid, DT)
		if early:
			p.since_attack = 0.0
		while h.get("delay", 0.0) > 0.3:
			_tick(pid, DT)
		p.since_attack = 0.0
		_tick(pid, 0.1)
		check_eq(e.pose == "caido", not early, "cedo demais" if early else "na hora certa")
	_leave()


## Preso, o jogador não foge; depois do jato é ele quem é puxado, e escorrega na poça.
func test_bracelet_pulls_both_ways() -> void:
	var pid := _enter()
	var e := _boss(pid)
	_begin(e, "junto")
	_world.actor(pid).position = _world.slide(e.pos, Vector2(100, 0))  # sem cair dentro da parede
	_tick(pid, 0.4)
	check(e.pos.distance_to(_world.actor(pid).position) <= 80.0, "a pulseira esticou")
	for i in 200:
		if e.pose == "zerado":
			break
		_tick(pid, DT)
	check_eq(e.pose, "zerado")
	var puddle := {}
	for h: Dictionary in _combat.brain.combat.hazards:
		if h.kind == Entrosa.PUDDLE:
			puddle = h
	check(not puddle.is_empty(), "sem poça")
	var from: Vector2 = e.pos
	_world.actor(pid).position = _world.slide(from, from.direction_to(puddle.pos) * 118.0)
	_tick(pid, 0.6)
	check(e.pose == "caido" and e.open_left > 0.0, "não escorregou: %s, andou %d" % [e.pose, from.distance_to(e.pos)])
	_leave()


## Com a arma emprestada sobra o soco; ela volta no quarto acerto, e nada muda na ficha.
func test_borrowed_weapon_always_comes_back() -> void:
	var pid := _enter()
	_arm(pid)
	var own: String = _combat.weapon(pid).id
	var loadout: Dictionary = _combat.loadout(pid).duplicate(true)
	for way in ["socos", "tempo", "queda"]:
		var e := _boss(pid)
		_begin(e, "empresta")
		_tick(pid, 1.0)
		check_eq(_combat.weapon(pid).id, "punhos", "a arma ficou")
		match way:
			"socos":
				for i in 4:
					_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.RIGHT, 1.0)
				check_eq(e.pose, "devolve")
			"tempo": _tick(pid, 7.8)
			"queda": e.state = _combat.State.DEFEATED
		check_eq(_combat.weapon(pid).id, own, way)
		check_eq(_combat.loadout(pid), loadout)
	_leave()


## A roda leva quem encosta, a brecha deixa passar, e só quem ficou sai na foto.
func test_selfie_ring() -> void:
	var pid := _enter()
	for out in [false, true]:
		var e := _boss(pid)
		_begin(e, "rodinha")
		_tick(pid, 0.35)
		var h := _hazard("roda")
		var wide: float = h.way.length()
		if out:
			_tick(pid, 1.0)
			var side: Vector2 = (h.way as Vector2).normalized()
			_world.actor(pid).position = _world.slide(e.pos, side * Vector2(1, Entrosa.FLAT) * (h.way.length() + 24.0))
		else:
			_world.actor(pid).position = e.pos + (h.way as Vector2).rotated(PI) * Vector2(1, Entrosa.FLAT) * 0.9
		while h.get("delay", 0.0) > 0.1:
			_tick(pid, DT)
		check(h.way.length() < wide, "a roda não fechou")
		var far: float = Entrosa._reach(_world.actor(pid).position - e.pos)
		check_eq(far > h.way.length(), out, "distância %d, roda %d" % [far, h.way.length()])
		_tick(pid, 0.3)
		check_eq(e.pose == "cade", out)
		check_eq(_combat.player(pid).snare > 0.5, not out, "o flash")
	_leave()


func test_travels_over_the_network() -> void:
	var pid := _enter()
	var e := _boss(pid)
	_begin(e, "time")
	_tick(pid, 1.0)
	var data: Dictionary = bytes_to_var(var_to_bytes(_combat.net_state()))
	_combat.net_apply(data)
	var copy: Dictionary = _combat.enemies[e.id]
	check_eq([copy.attack, copy.pose, copy.hand], ["time", "aliado", pid])
	check_eq(EntrosaArt.line(copy), EntrosaArt.LINES["time:aliado"])
	_leave()


## A festa: mesas bloqueiam, a pista fica livre, e os botões caem nela.
func test_the_party_floor() -> void:
	var defs: Dictionary = DataRegistry._defs.expeditions
	defs["festa_teste"] = DataRegistry.get_def("expeditions", Olorff.HALL).merged({"id": "festa_teste", "hall": "festa", "region": ""}, true)
	var map := DungeonMap.generate_floor("igarasselva", "festa_teste", 1, 7)
	defs.erase("festa_teste")
	var middle := VillageMap.cell_of(Entrosa.party_middle())
	check(map.features.is_empty(), "a estátua do Olorff veio junto")
	for x in range(-4, 5):
		check(not map.blocked.has(middle + Vector2i(x, 0)), "pista tapada em %d" % x)
	for table: Vector2 in DungeonMap.PARTY_TABLES:
		check(map.blocked.has(VillageMap.cell_of(Entrosa.party_middle() + table + Vector2(10, 2))), "mesa sem corpo")
	check_eq(map.reachable_from(map.spawn).size(), map.plaza.size() - map.blocked.keys().filter(func(c: Vector2i) -> bool: return map.plaza.has(c)).size(), "canto preso")


# --- A masmorra: trancada, a volta do Olorff e o roubo da luta


## Entra na revanche e deixa o Olorff pronto para lutar.
func _rematch(pid: String, seen := true) -> Dictionary:
	_combat.seen_theft = seen
	_world.enter_village(pid, "igarasselva", 5)
	_world.start_expedition("festa_entrosa", 5)
	_combat.tick(0.0)
	return _knight()


func _knight() -> Dictionary:
	for e: Dictionary in _combat.enemies.values():
		if Olorff.is_one(e) and e.state != _combat.State.DEFEATED:
			return e
	return {}


func _guest() -> Dictionary:
	return _combat.commander._thief()


func _until(pid: String, done: Callable, limit := 40.0) -> bool:
	while limit > 0.0 and not done.call():
		_tick(pid, DT)
		limit -= DT
	return done.call()


func test_locked_until_the_knight_and_the_mage_fall() -> void:
	var pid := _enter()
	var quests: GameModule = ModuleRegistry.get_module("quests")
	_world.enter_village(pid, "igarasselva", 5)
	_world.travel_to("arredores")
	_world.actor(pid).position = VillageMap.center_of(_world.map.exits.masmorra)
	var ask := {"id": "festa_entrosa", "difficulty": "cerveja"}
	var def: Dictionary = DataRegistry.get_def("expeditions", "festa_entrosa")
	check_eq(_send(pid, "world.expedition", ask).get("error"), "locked")
	quests._on_expedition_completed(pid, Olorff.HALL)
	check_eq(_world.missing_wins(pid, def), [DataRegistry.get_def("expeditions", "masmorra_mago").name])
	check_eq(_send(pid, "world.expedition", ask).get("error"), "locked")
	quests._on_expedition_completed(pid, "masmorra_mago")
	check(_send(pid, "world.expedition", ask).ok, "continuou trancada")
	check_eq((_world.map as DungeonMap).expedition, "festa_entrosa")
	_leave()


func test_he_comes_back_and_the_friend_steals_the_fight() -> void:
	var pid := _enter()
	var e := _rematch(pid)
	check(not e.is_empty() and Olorff.twin(e), "o Olorff não voltou")
	check(_combat.commander.untouchable(e), "apanhou antes de nascer")
	var poses := {}
	check(_until(pid, func() -> bool:
		poses[e.pose] = true
		return e.ol.act == "" if e.has("ol") else false), "não acabou de nascer")
	check(poses.has_all(Olorff.COMEBACK), str(poses.keys()))
	check(_guest().is_empty(), "o Entrosa chegou cedo")
	e.hp = int(e.max_hp * 0.69)
	_combat.domain_hit(e, pid, 1, "teste")
	poses.clear()
	var room: Dictionary = _combat.room_of(e.id)
	check(_until(pid, func() -> bool:
		poses[e.pose] = true
		check(_guest().is_empty() or not _guest().has("guest") or _combat.friend.untouchable(_guest()), "apanhou no meio da cena")
		return e.state == _combat.State.DEFEATED), "o roubo não acabou")
	check(poses.has_all(Olorff.THEFT), str(poses.keys()))
	var friend := _guest()
	check(not friend.is_empty() and not friend.has("guest"), "a luta não passou para ele")
	check(friend.id in room.enemies, "ele está fora da sala")
	check_eq(friend.hp, friend.max_hp, "não começou com a barra cheia")
	_tick(pid, 3.0)
	check(not room.cleared, "a sala abriu com a saída do Olorff")
	check(friend.bro.act != "", "o Entrosa não ataca")
	var won := []
	var hear := func(_who: String, id: String) -> void: won.append(id)
	EventBus.expedition_completed.connect(hear)
	friend.open_left = 0.0
	friend.hp = 0
	_combat._defeat_enemy(friend, pid, "corte")
	_tick(pid, 1.0)
	EventBus.expedition_completed.disconnect(hear)
	check_eq(won, ["festa_entrosa"])
	_leave()


## A cena inteira é de uma vez só; depois vem a curta.
func test_the_theft_is_short_after_the_first_time() -> void:
	var pid := _enter()
	var spans := []
	for seen: bool in [false, true]:
		var e := _rematch(pid, seen)
		_until(pid, func() -> bool: return e.has("ol") and e.ol.act == "")
		e.hp = int(e.max_hp * 0.5)
		_combat.domain_hit(e, pid, 1, "teste")
		var left := 40.0
		_until(pid, func() -> bool: return e.ol.act == "roubo")
		while left > 0.0 and e.state != _combat.State.DEFEATED:
			_tick(pid, DT)
			left -= DT
		spans.append(40.0 - left)
		check(_combat.seen_theft, "não guardou que já viu")
	check(spans[0] > 18.0 and spans[1] < spans[0] * 0.5, str(spans))
	_leave()


## Nem um golpe enorme mata o Olorff antes do roubo.
func test_a_huge_hit_does_not_skip_the_theft() -> void:
	var pid := _enter()
	var e := _rematch(pid)
	_until(pid, func() -> bool: return e.has("ol") and e.ol.act == "")
	_tick(pid, 0.1)
	e.open_left = 5.0
	_combat.domain_hit(e, pid, 99999, "teste")
	check(_until(pid, func() -> bool: return not _guest().is_empty() and not _guest().has("guest")), "a luta acabou sem o Entrosa")
	_leave()
