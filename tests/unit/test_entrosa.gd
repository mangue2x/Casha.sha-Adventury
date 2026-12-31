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
