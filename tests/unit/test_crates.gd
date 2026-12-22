extends TestCase
## Caixas das masmorras e o tamanho novo das salas.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _map() -> DungeonMap:
	return _mod("world").map as DungeonMap


func _arrive(lineage := "ratao") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	check(GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zé", "lineage": lineage}), pid).ok, "ritual")
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func _all_maps() -> Array:
	var out: Array = []
	for s in 40:
		out.append(DungeonMap.generate("ardor", s))
		for id: String in ["ruinas_fumaca", "masmorra_mago"]:
			for number: int in [1, 2, 3]:
				out.append(DungeonMap.generate_floor("ardor", id, number, s))
	return out


## Uma caixa sozinha: sem outra a menos de três células.
func _lone_crate() -> Vector2i:
	for cell: Vector2i in _map().crates:
		if not _map().crates.keys().any(func(o: Vector2i) -> bool: return o != cell and cell.distance_to(o) < 3.0):
			return cell
	return Vector2i.ZERO


## Entra num andar que tenha uma caixa sozinha e deixa só ela por perto.
func _by_crate(pid: String) -> Vector2i:
	for s in 60:
		_mod("world").start_expedition("ruinas_fumaca", s)
		_mod("combat").tick(0.0)
		var cell := _lone_crate()
		if cell != Vector2i.ZERO:
			for room in _map().rooms:
				room.cleared = true  # só as caixas interessam aqui
			_mod("world").actor(pid).position = VillageMap.center_of(cell + Vector2i.LEFT)
			_mod("world").actor(pid).facing = "right"
			return cell
	check(false, "nenhuma caixa sozinha")
	return Vector2i.ZERO


## As salas antigas tinham em média 63 células.
func test_rooms_have_twice_the_area() -> void:
	var total := 0
	var amount := 0
	for m: DungeonMap in _all_maps():
		for room in m.rooms:
			total += room.rect.get_area()
			amount += 1
	check(total / float(amount) >= 122.0, "média de %.1f células" % (total / float(amount)))


func test_crates_never_block_the_way() -> void:
	for m: DungeonMap in _all_maps():
		check(not m.crates.is_empty(), "andar sem caixas")
		var seen := m.reachable_from(m.spawn)
		for cell: Vector2i in m.plaza:
			check(m.crates.has(cell) or seen.has(cell), "célula presa em %s" % cell)
		for room in m.rooms:
			for cell: Vector2i in m.crates:
				if room.rect.has_point(cell):
					check(room.rect.grow(-DungeonMap.CRATE_EDGE).has_point(cell), "caixa na passagem")
					check(room.kind not in ["entrada", "descanso"], "caixa na sala %s" % room.kind)
		for cell: Vector2i in m.features.keys() + m.exits.values() + [m.spawn]:
			check(m.is_free(cell), "caixa em cima de algo")
	check_eq((DungeonMap.generate("ardor", 9) as DungeonMap).crates, (DungeonMap.generate("ardor", 9) as DungeonMap).crates)


func test_crate_blocks_and_breaks() -> void:
	var pid := _arrive()
	var cell := _by_crate(pid)
	var world := _mod("world")
	var combat := _mod("combat")
	var from: Vector2 = world.actor(pid).position
	check(world.slide(from, Vector2(40, 0)).x < cell.x * VillageMap.TILE, "atravessou a caixa")
	check(not _map().has_sight(from, VillageMap.center_of(cell + Vector2i.RIGHT)), "viu através da caixa")
	for i in DungeonMap.CRATE_HITS:
		check(_map().crates.has(cell), "quebrou cedo")
		combat._attack(pid, {})
	check(not _map().crates.has(cell) and _map().is_free(cell), "não quebrou")
	check(world.slide(from, Vector2(40, 0)).x > cell.x * VillageMap.TILE, "continua bloqueando")
	_leave()


## Golpe para o outro lado não conta, e o tiro para na caixa.
func test_only_aimed_hits_count() -> void:
	var pid := _arrive()
	var cell := _by_crate(pid)
	var combat := _mod("combat")
	var from: Vector2 = _mod("world").actor(pid).position
	combat.crates.swing(from, Vector2.LEFT, 26.0, 90.0)
	check_eq(_map().crates[cell], DungeonMap.CRATE_HITS)
	combat.shoot(pid, DataRegistry.get_def("weapons", "besta"), from, Vector2.RIGHT, "", 1.0)
	for i in 40:
		combat._tick_shots(0.02)
	check(combat.shots.is_empty(), "o tiro passou")
	check_eq(int(_map().crates.get(cell, 0)), DungeonMap.CRATE_HITS - 1, "um tiro, um golpe")
	_leave()


## Tiro de criatura para na caixa sem quebrar.
func test_enemy_shots_stop() -> void:
	var pid := _arrive()
	var cell := _by_crate(pid)
	var combat := _mod("combat")
	combat._enemy_shot({"pos": VillageMap.center_of(cell + Vector2i.RIGHT), "def": {"shot_speed": 200, "damage": 1, "element": ""},
		"level": 1, "weak": 0.0}, Vector2.LEFT)
	var hp: float = combat.player(pid).hp
	for i in 40:
		combat._tick_shots(0.02)
	check(combat.shots.is_empty(), "o tiro passou")
	check_eq(combat.player(pid).hp, hp)
	check_eq(_map().crates[cell], DungeonMap.CRATE_HITS)
	_leave()


## Quem persegue contorna a caixa em vez de travar atrás dela.
func test_enemies_walk_around() -> void:
	var pid := _arrive()
	for s in 25:
		_mod("world").start_expedition("ruinas_fumaca", s)
		var combat := _mod("combat")
		combat.tick(0.0)
		for room in _map().rooms:
			room.cleared = true
		combat.player(pid).grace = 1.0e6
		for cell: Vector2i in _map().crates.keys().slice(0, 4):
			var right := cell
			while _map().crates.has(right):
				right += Vector2i.RIGHT
			var left := cell
			while _map().crates.has(left):
				left += Vector2i.LEFT
			_mod("world").actor(pid).position = VillageMap.center_of(left)
			var e: Dictionary = combat.enemies[combat.spawn_enemy("slime", VillageMap.center_of(right))]
			combat._set_state(e, combat.State.CHASE)
			e.target = pid
			var near := false
			for i in 200:
				combat._walk(e, e.pos.direction_to(_mod("world").actor(pid).position), 0.05)
				near = near or (_map().has_sight(e.pos, _mod("world").actor(pid).position) and e.pos.distance_to(_mod("world").actor(pid).position) < 24.0)
			check(near, "seed %d: preso atrás da caixa %s" % [s, cell])
			combat.enemies.clear()
	_leave()


## Todas as criaturas de uma sala nascem no chão livre.
func test_enemies_do_not_spawn_inside() -> void:
	var pid := _arrive()
	for s in 20:
		_mod("world").start_expedition("templo_gosma", s)
		_mod("combat").tick(0.0)
		for room in _map().rooms:
			if room.kind in DungeonMap.FIGHTS:
				_mod("world").actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
				_mod("combat")._start_room(_map(), room, pid)
				for eid: String in room.enemies:
					check(_map().is_free(VillageMap.cell_of(_mod("combat").enemies[eid].pos)), "nasceu numa caixa")
	_leave()


## Uma caixa entre o chefe e o jogador não deixa a luta parada.
func test_bosses_wake_up_behind_crates() -> void:
	var pid := _arrive()
	var world := _mod("world")
	var combat := _mod("combat")
	for id: String in ["ruinas_fumaca", "templo_gosma", "masmorra_mago"]:
		for s in 25:
			world.start_expedition(id, s)
			world._open_floor(id, 3)
			combat.tick(0.0)
			var room: Dictionary = _map().rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
			world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
			combat._start_room(_map(), room, pid)
			var boss: Dictionary = combat.enemies[room.enemies[0]]
			var fought := false
			for i in 240:
				combat.player(pid).hp = 1.0e6
				combat.tick(0.05)
				if boss.state in [combat.State.PREPARE, combat.State.ATTACK]:
					fought = true
					break
			check(fought, "%s seed %d: o chefe não atacou em 12 s" % [id, s])
	_leave()


## O amigo refaz o andar com todas as caixas e tira as que já quebraram.
func test_friend_sees_the_same_crates() -> void:
	var pid := _arrive()
	var cell := _by_crate(pid)
	var world := _mod("world")
	var whole: Dictionary = world.net_area()
	_map().hit_crate(cell)
	check(world.net_area() != whole, "o golpe não vai para a rede")
	_map().hit_crate(cell)
	var broken: Dictionary = world.net_area()
	world.map = null
	world.apply_area(broken)
	check(not _map().crates.has(cell) and _map().is_free(cell), "caixa quebrada voltou")
	check_eq(_map().crates, broken.crates)
	for other: Vector2i in _map().crates:
		check(not _map().is_free(other), "caixa sem bloqueio")
	_leave()


## O domínio do Mendigo cobre a sala maior inteira, e os robôs passam das caixas.
func test_domain_fights_among_crates() -> void:
	var pid := _arrive("mendigo")
	var world := _mod("world")
	var combat := _mod("combat")
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.progression.level = 10
	_mod("quests")._quests_of(pid)["feijao_farinha"] = {"done": true}
	check(_mod("quests").has_domain(pid), "domínio não liberado")
	world.start_expedition("ruinas_fumaca", 4)
	combat.tick(0.0)
	var room: Dictionary = _map().rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	combat.tick(0.0)
	check(room.closed, "a luta não começou")
	var domain: RefCounted = combat.domain
	domain.register(pid, 10, true)
	domain.owner = pid
	domain.left = 60.0
	domain.room = room.rect
	domain._deploy(pid)
	combat.player(pid).grace = 1.0e6
	var before := 0.0
	for foe: Dictionary in domain.targets(room.rect):
		before += foe.hp
	check_eq(domain.targets(room.rect).size(), room.enemies.size(), "criatura fora do domínio")
	for i in 60:
		domain.simulate(0.1)
	var after := 0.0
	for eid: String in room.enemies:
		after += maxf(0.0, combat.enemies[eid].hp)
	check(after < before, "robôs parados")
	for bot: Dictionary in domain.bots:
		check(room.rect.has_point(VillageMap.cell_of(bot.pos)), "robô fora da sala")
	domain.stop()
	_leave()
