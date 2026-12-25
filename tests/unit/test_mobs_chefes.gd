extends TestCase
## Módulo 06 — mobs que anunciam os chefes (BossHeralds): fichas, golpes, lugares
## nas masmorras e o elemento que o da fraqueza deixa no chão.

const DT := 0.05
const RUINS := ["ruinas_fumaca", "masmorra_fios", "templo_gosma", "masmorra_mago"]

var _seq := 0
var _pid := ""
var _room := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _hazards() -> Array:
	return _combat().brain.combat.hazards


func _enter(expedition: String, mode := "chicletinho", floor_number := 2) -> void:
	_pid = Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", _pid, _seq, {"name": "Zefa", "lineage": "crianca"}), _pid)
	_mod("world").enter_village(_pid, "ardor", 5)
	if DataRegistry.get_def("expeditions", expedition).get("classic", false):
		_mod("world").travel_to("masmorra", mode)
	else:
		_mod("world").start_expedition(expedition, 5, mode)
	if floor_number > 1:
		_mod("world")._open_floor(expedition, floor_number)
	_combat().rng.seed = 4
	_combat().tick(0.0)
	_room = _map().rooms.filter(func(r: Dictionary) -> bool: return r.kind in DungeonMap.FIGHTS)[0]
	_room.goal = ""


func _map() -> DungeonMap:
	return _mod("world").map


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


func _step(times := 1) -> void:
	for i in times:
		_combat().player(_pid).hp = 1.0e6
		_combat().tick(DT)


func _kill(e: Dictionary) -> void:
	_combat()._apply_enemy_hit(e, _pid, {"category": "punhos", "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0}, 9999)


## Uma criatura só, à direita do jogador, com o caminho entre os dois livre.
func _duel(type: String, away := 60.0) -> Dictionary:
	_room.closed = true
	_combat().challenge.reset()
	var from := VillageMap.center_of(_room.rect.get_center())
	for y in range(_room.rect.position.y + 2, _room.rect.end.y - 3):
		for x in range(_room.rect.position.x + 1, _room.rect.end.x - 8):
			var clear := true
			for dx in 7:
				for dy in 3:
					clear = clear and _map().is_free(Vector2i(x + dx, y + dy - 1))
			if clear:
				from = VillageMap.center_of(Vector2i(x, y))
	_mod("world").actor(_pid).position = from
	var e: Dictionary = _combat().arrive(_room, type, from + Vector2(away, 0), 3)
	e.state = _combat().State.CHASE
	return e


## Anda até a criatura soltar o golpe. O jogador não apanha antes da hora.
func _until_attack(e: Dictionary) -> bool:
	for i in 200:
		_combat().player(_pid).grace = 9.0
		_step()
		if e.state == _combat().State.ATTACK:
			return true
	return false


func _names() -> Array:
	var out: Array = []
	for def in DataRegistry.list_defs("expeditions"):
		if def.has("heralds"):
			out.append_array(def.heralds + [def.omen])
	return out + ["zero", "um"]


func test_every_boss_is_announced() -> void:
	check_eq(BossHeralds.problems(), PackedStringArray())
	check_eq(_names().size(), 26)
	for id: String in _names():
		check(DataRegistry.has_def("enemies", id), id)
		check_eq(load("res://assets/creatures/%s.png" % id).get_size(), Vector2(112, 16), id)
	for def in DataRegistry.list_defs("expeditions"):
		if def.has("heralds"):
			var boss := DataRegistry.get_def("enemies", def.boss)
			check_eq(DataRegistry.get_def("enemies", def.omen).leaves, boss.weakness, def.id)
	var mago := DataRegistry.get_def("expeditions", "masmorra_mago")
	check("zero" in mago.enemies and "um" in mago.enemies and "zerildo" not in mago.enemies and "umbelino" not in mago.enemies, "os números do Mago")


func test_where_they_show_up() -> void:
	for id: String in RUINS:
		var def := DataRegistry.get_def("expeditions", id)
		for number: int in [1, 2, 3]:
			_enter(id, "chicletinho", number)
			var types := BossHeralds.types(_map(), _room)
			check_eq(types.has(def.omen), number == 3, "%s, andar %d: o da fraqueza" % [id, number])
			check(types.has(def.heralds[0]), "%s, andar %d" % [id, number])
			check(number > 1 or types.size() <= 2, "variedade completa já no primeiro andar")
			_leave()
	_enter("ruinas_antigas", "chicletinho", 1)
	var with := _map().rooms.filter(func(r: Dictionary) -> bool: return "gelo_baiano" in BossHeralds.types(_map(), r))
	check(with.size() > 0 and with.size() < _map().rooms.size(), "Gelo Baiano só perto do fim")
	check_eq(_map().expedition, "", "a masmorra da campanha")
	check(_map().rooms.all(func(r: Dictionary) -> bool: return "despertaldo" in BossHeralds.types(_map(), r)), "Despertaldo em toda sala")
	_leave()


func test_arena_opens_with_them() -> void:
	_enter("cofre_rachado", "", 1)
	_mod("world").actor(_pid).position = VillageMap.center_of(_room.rect.get_center())
	_step()
	var foes: Array = _combat().enemies.values()
	check_eq(foes.map(func(e: Dictionary) -> String: return e.type), ["chifrinho", "mao_boba", "cadeado_zangado", "porquinho_rachado", "extintor_vencido"])
	for e: Dictionary in foes:
		_kill(e)
	_step()
	check(not _room.cleared, "a sala abriu sem o chefe")
	var boss: Dictionary = _combat().enemies[_room.enemies[-1]]
	check_eq([boss.type, boss.rank], ["guardiao", "chefe"])
	_kill(boss)
	_step()
	check(_room.cleared, "a sala não abriu depois do chefe")
	_leave()


## Todos soltam o golpe próprio, sem erro e sem prender ninguém no meio dele.
func test_all_of_them_fight() -> void:
	_enter("ruinas_fumaca")
	for id: String in _names():
		var e := _duel(id, 20.0 if DataRegistry.get_def("enemies", id).behavior == "perseguidor" else 50.0)
		check(_until_attack(e), "%s não atacou" % id)
		if e.def.has("herald"):
			check_eq(e.attack, "zero_um" if e.def.herald.kind == "feixe" else BossHeralds.CAST, id)
		_step(60)
		check(e.mood != "some" or e.state == _combat().State.ATTACK, id + " sumiu e não voltou")
		for other: Dictionary in _combat().enemies.values():
			if other.state != _combat().State.DEFEATED:
				_kill(other)
		_hazards().clear()
		_combat().shots.clear()
	_leave()


func test_moves_are_small_versions_of_the_boss() -> void:
	_enter("ruinas_fumaca")
	_until_attack(_duel("cigarrito"))
	check_eq(_hazards().map(func(h: Dictionary) -> String: return h.kind), ["nuvem"])
	_hazards().clear()
	var lazy := _duel("beque_lerdo")
	_until_attack(lazy)
	var copies: Array = _combat().enemies.values().filter(func(o: Dictionary) -> bool: return o.type == "beque_lerdo" and o.fades > 0.0)
	check_eq(copies.map(func(o: Dictionary) -> int: return o.hp), [1, 1], "clones que caem num golpe")
	_kill(lazy)
	check(copies.all(func(o: Dictionary) -> bool: return o.state == _combat().State.DEFEATED), "os clones ficaram")
	_until_attack(_duel("narguilson"))
	var spots := _hazards().filter(func(h: Dictionary) -> bool: return h.kind == "nuvem")
	check(spots.size() >= 3 and spots.size() <= 5, "%d fumaças" % spots.size())
	_hazards().clear()
	for type: String in ["zero", "paredaozinho"]:
		_combat().shots.clear()
		_until_attack(_duel(type))
		check(_combat().shots.filter(func(s: Dictionary) -> bool: return s.owner == "").size() >= 3, type)
	check_eq(_combat().beam_lines(_duel("um")).size(), 1)
	check_eq(_combat().beam_lines(_duel("zero_um")).size(), 4)
	_leave()


func test_hidden_one_lands_on_the_mark() -> void:
	_enter("ruinas_fumaca")
	var e := _duel("mao_boba")
	_until_attack(e)
	var at: Vector2 = _mod("world").actor(_pid).position
	check_eq([e.mood, e.spot], ["some", at], "embaixo de quem estava parado")
	check(at.distance_to(e.pos) > 20.0, "apareceu antes da hora")
	_mod("world").actor(_pid).position = at + Vector2(0, 40)
	_step(24)
	check(e.mood == "" and e.pos.distance_to(at) < 12.0, "não saiu na marca")
	# Atordoado no meio, perde o golpe e a marca.
	e.cooldown = 0.0
	e.state = _combat().State.CHASE
	_until_attack(e)
	_combat().daze(e, 1.0)
	_step()
	check_eq(e.mood, "")
	check(not _hazards().any(func(h: Dictionary) -> bool: return h.kind == "garra"), "a marca ficou")
	_leave()


func test_runner_gets_dizzy_on_the_wall() -> void:
	_enter("ruinas_fumaca")
	var e := _duel("chifrinho")
	e.dir = Vector2.DOWN
	e.pos = VillageMap.center_of(Vector2i(_room.rect.position.x + 1, _room.rect.end.y - 2))
	_combat()._set_state(e, _combat().State.ATTACK, 0.8)
	_step(8)
	check_eq(e.state, _combat().State.STUNNED)
	_leave()


func test_crate_lets_out_only_two() -> void:
	_enter("templo_gosma")
	var e := _duel("caixote_suspeito")
	for i in 4:
		e.cooldown = 0.0
		_combat()._set_state(e, _combat().State.CHASE)
		_until_attack(e)
	var small := _combat().enemies.values().filter(func(o: Dictionary) -> bool: return o.get("from", "") == e.id) as Array
	check_eq(small.size(), 2)
	check(small.all(func(o: Dictionary) -> bool: return o.type == "mucacao" and int(o.def.xp) == 0 and o.id in _room.enemies), "macaco com prêmio ou fora da sala")
	_leave()


func test_ring_has_a_way_out() -> void:
	_enter("ruinas_fumaca")
	var e := _duel("cadeado_zangado")
	_until_attack(e)
	check_eq(_combat().guardian.rings.size(), 1)
	_step(60)
	check(_combat().guardian.rings.size() <= 1, "os anéis não acabam")
	_combat().guardian.rings.clear()
	_until_attack(e)
	_kill(e)
	_step()
	check(_combat().guardian.rings.is_empty(), "o fogo some com ele")
	_leave()


func test_weakness_stays_on_the_floor() -> void:
	_enter("ruinas_fumaca")
	var w: Dictionary = _combat().weapon(_pid)
	var own: String = _combat()._weapon_element(_pid, w)
	var e := _duel("isqueirinho")
	_kill(e)
	var left: Array = _hazards().filter(func(h: Dictionary) -> bool: return h.kind == BossHeralds.LEAVES_KIND)
	check_eq(left.map(func(h: Dictionary) -> String: return h.element), ["fogo"])
	_step()
	check_eq(_combat()._weapon_element(_pid, w), own, "pegou de longe")
	var life: float = _combat().player(_pid).shield
	_mod("world").actor(_pid).position = left[0].pos
	_step()
	check_eq(_combat()._weapon_element(_pid, w), "fogo")
	check_eq(_combat().player(_pid).shield, life, "o elemento machucou quem pisou")
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	check_eq(state.players[_pid][34], "fogo", "o amigo não vê")
	_mod("world").actor(_pid).position += Vector2(-40, 0)
	_step(ceili(BossHeralds.LENT_S / DT) + 2)
	check_eq(_combat()._weapon_element(_pid, w), own, "não acabou")
	check(not _hazards().any(func(h: Dictionary) -> bool: return h.kind == BossHeralds.LEAVES_KIND), "ficou no chão para sempre")
	_leave()
