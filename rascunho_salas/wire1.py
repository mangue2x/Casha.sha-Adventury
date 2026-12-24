import re, json, io
def sub(path, pairs):
    s = open(path, encoding='utf8', newline='').read()
    crlf = '\r\n' in s
    s = s.replace('\r\n', '\n')
    for a, b in pairs:
        assert s.count(a) == 1, (path, s.count(a), a[:80])
        s = s.replace(a, b)
    open(path, 'w', encoding='utf8', newline='').write(s.replace('\n', '\r\n') if crlf else s)

C = 'scripts/combat/combat_module.gd'
sub(C, [
("var goals := RoomGoals.new(self)\n", "var goals := RoomGoals.new(self)\nvar waves := WaveManager.new(self)\n"),
("const ROOM_SIGHT := 440.0 ", "const ROOM_SIGHT := 660.0 "),
("""			domain.player_left(pid)  # a ficha fica, para a volta não apagar a fadiga
			_players.erase(pid)  # saiu da sala
""", """			domain.player_left(pid)  # a ficha fica, para a volta não apagar a fadiga
			_away[pid] = _players[pid]
			_players.erase(pid)  # saiu da sala
"""),
("""			_players[pid] = _new_player(pid)
			domain.bind_player(pid)
""", """			_players[pid] = _new_player(pid)
			domain.bind_player(pid)
			_come_back(pid)
"""),
("	challenge.tick(dt)\n	goals.tick(dt)\n", "	waves.tick(dt)\n	challenge.tick(dt)\n	goals.tick(dt)\n"),
("	challenge.reset()\n	goals.reset()\n	_impacts.clear()\n", "	challenge.reset()\n	goals.reset()\n	waves.reset()\n	_impacts.clear()\n"),
("""		_players.clear()
		_powers.reset()
""", """		_players.clear()
		_away.clear()
		_powers.reset()
"""),
("var _players: Dictionary = {}\n", "var _players: Dictionary = {}\nvar _away: Dictionary = {}  # quem caiu da conexão nesta expedição: o estado espera a volta\n"),
("""func spawn_enemy(type: String, pos: Vector2, level := 1) -> String:
	var mode := difficulty()
	var def := mode.tune(DataRegistry.get_def("enemies", type))
""", """## Quem volta para a mesma expedição volta como saiu, sem vida nem escudo novos, e
## ao lado do grupo quando a luta já fechou a sala.
func _come_back(pid: String) -> void:
	if not _away.has(pid):
		return
	var before: Dictionary = _away[pid]
	_away.erase(pid)
	if not _map is DungeonMap:
		return
	var p: Dictionary = _players[pid]
	for key: String in ["down", "down_time", "alcoholism", "power_rest", "tech_rest", "skill_rest", "kills", "robbed"]:
		if before.has(key):
			p[key] = before[key]
	p.hp = minf(before.hp, p.max_hp)
	p.shield = minf(before.shield, p.max_shield)
	if p.down:
		_world().set_frozen(pid, true)
	for room in (_map as DungeonMap).rooms:
		if room.closed:
			for other: String in _players:
				var at: Vector2 = _world().actor(other).position
				if other != pid and room.rect.has_point(VillageMap.cell_of(at)):
					_world().place(pid, at)
					return


func spawn_enemy(type: String, pos: Vector2, level := 1, rank := "") -> String:
	var mode := difficulty()
	var def := mode.tune(DataRegistry.get_def("enemies", type))
	var party := waves.party() if mode.id != "" else 1
	rank = DungeonScaling.rank_of(def, rank)
	if mode.id != "" and (party > 1 or not waves.now.is_empty()):
		def = def.duplicate(true)
		def.damage = float(def.damage) * DungeonScaling.damage(rank, party)
		if int(def.xp) > 0:
			def.xp = maxi(1, roundi(int(def.xp) * waves.share(rank)))
"""),
("""		* mode.hp_mult(def) * party_mult("party_boss_hp_pct" if def.behavior == "chefe" else "party_hp_pct"))
""", """		* mode.hp_mult(def) * DungeonScaling.hp(rank, party))
"""),
("""## Aumento por jogador a mais, à parte da dificuldade e com teto, para os dois
## não se multiplicarem sem limite. Só vale numa expedição com dificuldade.
func party_mult(key: String) -> float:
	var rules := DataRegistry.get_def("balance", "inimigos")
	if difficulty().id == "":
		return 1.0
	return minf(float(rules.party_max), 1.0 + float(rules[key]) / 100.0 * maxi(0, _players.size() - 1))


## Quantas criaturas comuns entram numa sala que normalmente teria `amount`.
func room_amount(amount: int) -> int:
	var many := amount * difficulty().enemy_count * party_mult("party_count_pct")
	return mini(int(DataRegistry.get_def("balance", "inimigos").room_max), CharacterRules.round_damage(many, rng.randf()))
""", """## Quantas criaturas comuns entram numa sala sem ondas que normalmente teria
## `amount`. O aumento por jogador só vale numa expedição com dificuldade.
func room_amount(amount: int) -> int:
	var party := waves.party() if difficulty().id != "" else 1
	var many := amount * difficulty().enemy_count * DungeonScaling.mult("enemies", party)
	return mini(DungeonScaling.limit("active_enemies", party), CharacterRules.round_damage(many, rng.randf()))
"""),
("elif not challenge.holds(room) and not goals.holds(room) and room.enemies", "elif not challenge.holds(room) and not goals.holds(room) and not waves.holds(room) and room.enemies"),
("""			dungeon.open_room(room)
			_room_won(dungeon, room)
""", """			waves.now["step"] = WaveManager.Step.REWARD
			_room_won(dungeon, room)
			waves.now["step"] = WaveManager.Step.EXIT_UNLOCKED
			dungeon.open_room(room)
			waves.ended(room)
"""),
("""	dungeon.close_room(room)
	var level := 1""", """	dungeon.close_room(room)
	waves.enter(room)
	var level := 1"""),
("""		"elite":
			room.enemies.append(spawn_enemy(elite, _spot_in(room), elite_level))
			enemies[room.enemies[-1]].rank = "elite"
			if difficulty().id != "":
				elites.crown(enemies[room.enemies[-1]], elites.roll(), false)
			_fill_room(room, room_amount(1), level, types)
""", """		"elite" when waves.fits(room):
			waves.start(level, types, {"type": elite, "level": elite_level})
		"elite":
			room.enemies.append(spawn_enemy(elite, _spot_in(room), elite_level))
			enemies[room.enemies[-1]].rank = "elite"
			_fill_room(room, room_amount(1), level, types)
"""),
("""				_fill_room(room, room_amount(1), level, types)
			else:
""", """				_fill_room(room, room_amount(1), level, types)
			elif waves.fits(room):
				waves.start(level, types)
			else:
"""),
("""	challenge.start(room, level, types)
	goals.start(room, level, types, entry)


func _fill_room(room: Dictionary, amount: int, level: int, types: Array) -> void:
	for i in amount:
		room.enemies.append(spawn_enemy(_pick_type(room, types), _spot_in(room), level))
		var e: Dictionary = enemies[room.enemies[-1]]
""", """	challenge.start(room, level, types)
	if challenge.holds(room):
		waves.stop()
	goals.start(room, level, types, entry)


## Uma criatura entra na conta da sala.
func arrive(room: Dictionary, type: String, pos: Vector2, level: int, rank := "") -> Dictionary:
	room.enemies.append(spawn_enemy(type, pos, level, rank))
	return enemies[room.enemies[-1]]


func _fill_room(room: Dictionary, amount: int, level: int, types: Array) -> void:
	for i in amount:
		var e := arrive(room, _pick_type(room, types), _spot_in(room), level)
"""),
("""func _spot_in(room: Dictionary) -> Vector2:
""", """func _spot_in(room: Dictionary, taken: Array = []) -> Vector2:
"""),
("""			score = minf(score, (point.distance_to(enemies[eid].pos) - _radius(enemies[eid]) - ENEMY_RADIUS) * 3.0)
""", """			score = minf(score, (point.distance_to(enemies[eid].pos) - _radius(enemies[eid]) - ENEMY_RADIUS) * 3.0)
		for other: Vector2 in taken:
			score = minf(score, (point.distance_to(other) - ENEMY_RADIUS * 2.0) * 3.0)
"""),
("""		return  # cópias não valem prêmio
""", """		return  # cópias não valem prêmio
	if _map is DungeonMap and difficulty().id != "":
		for ally: String in _players:  # quem cura ou defende também luta
			e.hitters[ally] = true
"""),
("		State.DETECT, State.STUNNED, State.RECOVERY:\n			if e.timer <= 0.0:\n				_set_state(e, State.CHASE)\n		State.CHASE:\n			if foe.is_empty() or distance",
 "		State.SPAWN, State.DETECT, State.STUNNED, State.RECOVERY:\n			if e.timer <= 0.0:\n				_set_state(e, State.CHASE)\n		State.CHASE:\n			if foe.is_empty() or distance"),
('"goal": goals.snapshot(), ', '"goal": goals.snapshot(), "wave": waves.snapshot(), '),
("	goals.apply(data.goal)\n", "	goals.apply(data.goal)\n	waves.apply(data.wave)\n"),
("	guardian.advance(delta)\n	if not goals", "	guardian.advance(delta)\n	waves.advance(delta)\n	if not goals"),
("	guardian.reset()\n	goals.reset()\n	enemies.clear()\n", "	guardian.reset()\n	goals.reset()\n	waves.reset()\n	enemies.clear()\n"),
])

sub('scripts/combat/room_goals.gd', [
("""			view.count = 1
			view.total = int(p.waves)
""", """			view.count = 1
			view.total = int(_module.waves.now.total)
"""),
("""			if _alive().is_empty():
				if view.count >= view.total:
					_finish()
				else:
					view.count += 1
					_module.notice(_center(), "Onda %d de %d!" % [view.count, view.total])
					_module._fill_room(now.room, now.crowd, now.level, now.types)
""", """			view.count = int(_module.waves.now.wave) + 1  # as ondas são de WaveManager
			if _spent():
				_finish()
"""),
("""			if view.marks[0].on and _alive().is_empty():
""", """			if view.marks[0].on and _spent():
"""),
("""				if _alive().is_empty():
					_finish()
		"memoria":""", """				if _spent():
					_finish()
		"memoria":"""),
("""			_crack_floor(float(p.every_s), float(p.warn_s), dt)
			if _alive().is_empty():
""", """			_crack_floor(float(p.every_s), float(p.warn_s), dt)
			if _spent():
"""),
("""func _standing() -> Array:
""", """## Ninguém de pé e nenhuma onda por vir.
func _spent() -> bool:
	return _alive().is_empty() and not _module.waves.pending()


func _standing() -> Array:
"""),
])
# "crowd" só servia à invasão
s = open('scripts/combat/room_goals.gd', encoding='utf8', newline='').read()
s = s.replace('\t\t"crowd": maxi(1, room.enemies.size()), "prey"', '\t\t"prey"')
open('scripts/combat/room_goals.gd', 'w', encoding='utf8', newline='').write(s)

sub('scripts/enemies/elite_modifier.gd', [
("""		e.max_hp = roundi(e.max_hp * float(rules.elite_hp))
""", """		var party: int = _module.waves.party() if _module.difficulty().id != "" else 1
		e.max_hp = roundi(e.max_hp * float(rules.elite_hp) * DungeonScaling.hp("elite", party) / DungeonScaling.hp("enemy", party))
"""),
])

sub('scripts/core/data_registry.gd', [
("""	"room_rules": [""", """	"dungeon_scaling": ["name"],
	"wave_templates": ["name"],
	"room_rules": ["""),
])

M = 'scripts/procedural/dungeon_map.gd'
sub(M, [
("const LARGE_PCT := 35.0          # salas de luta comuns que saem do grupo grande\n",
 "const LARGE_PCT := 35.0          # salas de luta comuns que saem do grupo grande\nconst SMALL_PCT := 18.0          # e do pequeno, para nem toda luta ser longa\n"),
("const ROOMS_VERSION := 4\n", "const ROOMS_VERSION := 5\n"),
("var floor_number := 1\n", "var floor_number := 1\nvar party := 1  # tamanho do grupo quando o andar abriu: as salas de luta crescem com ele\n"),
("static func generate(region: String, world_seed: int) -> VillageMap:\n	var m := DungeonMap.new()\n",
 "static func generate(region: String, world_seed: int, players := 1) -> VillageMap:\n	var m := DungeonMap.new()\n	m.party = DungeonScaling.size_of(players)\n"),
("static func generate_floor(region: String, id: String, number: int, floor_seed: int) -> DungeonMap:\n	var m := DungeonMap.new()\n",
 "static func generate_floor(region: String, id: String, number: int, floor_seed: int, players := 1) -> DungeonMap:\n	var m := DungeonMap.new()\n	m.party = DungeonScaling.size_of(players)\n"),
("	var extent := VillageMap.to_cell(DataRegistry.get_def(\"room_shapes\", ARENA).size)\n",
 "	var extent := DungeonScaling.extent(VillageMap.to_cell(DataRegistry.get_def(\"room_shapes\", ARENA).size), party)\n"),
("		var extent := VillageMap.to_cell(shape.size)\n		var slack", "		var extent := _extent(room, shape)\n		var slack"),
("				_fill(room.holes, Rect2i(room.rect.position + Vector2i(int(cut[0]), int(cut[1])), Vector2i(int(cut[2]), int(cut[3]))))\n",
 "				var hole := DungeonScaling.cut(Rect2i(int(cut[0]), int(cut[1]), int(cut[2]), int(cut[3])), _party_of(room))\n				_fill(room.holes, Rect2i(room.rect.position + hole.position, hole.size))\n"),
("""		var group: String = SHAPE_GROUPS.get(room.kind, "grande" if rng.randf() * 100.0 < LARGE_PCT else "comum")
""", """		var draw := rng.randf() * 100.0
		var group: String = SHAPE_GROUPS.get(room.kind, "grande" if draw < LARGE_PCT else ("pequena" if draw >= 100.0 - SMALL_PCT else "comum"))
"""),
("""		wide[room.grid.x] = maxi(wide[room.grid.x], int(pick.size[0]) + GAP.x)
		tall[room.grid.y] = maxi(tall[room.grid.y], int(pick.size[1]) + GAP.y)
""", """		var extent := _extent(room, pick)
		wide[room.grid.x] = maxi(wide[room.grid.x], extent.x + GAP.x)
		tall[room.grid.y] = maxi(tall[room.grid.y], extent.y + GAP.y)
"""),
("static func _sum(numbers: Array) -> int:\n", """## Descanso, tesouro e segredo não crescem com o grupo.
func _party_of(room: Dictionary) -> int:
	return party if room.kind in FIGHTS else 1


func _extent(room: Dictionary, shape: Dictionary) -> Vector2i:
	return DungeonScaling.extent(VillageMap.to_cell(shape.size), _party_of(room))


static func _sum(numbers: Array) -> int:
"""),
])

W = 'scripts/procedural/world_module.gd'
s = open(W, encoding='utf8').read()
i = s.index('DungeonMap.generate(region, from_seed)')
print(s[i-700:i+80])
