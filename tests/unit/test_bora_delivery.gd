extends TestCase
## José Delivery: quando chega, onde para, o que traz e quando fecha a caixa.

const FLOORS := 3
const SEEDS := 30

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem num andar da expedição, sem criaturas.
func _enter(number := 1, from_seed := 7, mode := "cerveja") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_00000000000000b1", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 99)
	_floor(number, from_seed, mode)
	_mod("character").sheet(pid).progression["coins"] = 2000
	_mod("alchemy").potions(pid)
	return pid


func _floor(number: int, from_seed: int, mode := "cerveja") -> void:
	var world := _mod("world")
	world.difficulty.choose(mode)
	world.expedition_seed = from_seed
	world.map_seed = world.floor_seed(from_seed, number)
	world.map = DungeonMap.generate_floor("ardor", _expedition(), number, world.map_seed)
	for pid: String in world.player_ids():
		world.actor(pid).position = VillageMap.center_of(world.map.spawn)
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()


func _expedition() -> String:
	return "ruinas_fumaca"


func _win(kind := "combate") -> Dictionary:
	var map: DungeonMap = _mod("world").map
	for room in map.rooms:
		if room.kind == kind and not room.cleared:
			map.open_room(room)
			_mod("bora").tick(0.0)
			return room
	return {}


func _go(pid: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("bora").stop_of(_mod("world").map))


func _finish() -> void:
	_mod("world").difficulty.choose("")
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("bora").visits.clear()
	_mod("bora")._loose = {"day": 0, "shelves": {}}
	_mod("character").unload_all()


func test_he_arrives_after_the_first_fight() -> void:
	var pid := _enter()
	var bora := _mod("bora")
	bora.tick(0.0)
	check_eq(bora.stop_of(_mod("world").map), bora.NOWHERE, "chegou antes da luta")
	check_eq(bora.refusal(pid, "jose_delivery"), "too_far")
	var room := _win()
	var stop: Vector2i = bora.stop_of(_mod("world").map)
	check(room.rect.has_point(stop), "não parou na sala vencida")
	_win()
	var stops: Array = _mod("world").map.features.values().filter(func(f: Dictionary) -> bool: return f.kind == "moto")
	check_eq(stops.size(), 1, "duas motos no mesmo andar")
	_finish()


## Todas as expedições, andares e 30 sementes: vaga livre, com caminho até ela.
func test_there_is_a_safe_stop_on_every_floor() -> void:
	var bora := _mod("bora")
	for s in SEEDS:
		for id: String in DataRegistry.list_ids("expeditions"):
			for number in range(1, FLOORS + 1):
				var map := DungeonMap.generate_floor("ardor", id, number, s)
				var where := "%s andar %d seed %d" % [id, number, s]
				for room in map.rooms:
					if room.kind in DungeonMap.FIGHTS and not room.last or room.kind == "descanso" or room == map.rooms[0]:
						var cell: Vector2i = bora._parking(map, room)
						check(cell != bora.NOWHERE, where + ": sem vaga em " + room.kind)
						check(room.rect.has_point(cell) and cell not in room.doors and not map.features.has(cell), where + ": vaga ruim")
						check(map.crates.keys().all(func(c: Vector2i) -> bool: return c.distance_to(cell) > 1.9), where + ": encostou numa caixa")
						check(map.reachable_from(map.spawn).has(cell), where + ": vaga sem caminho")


func test_when_only_the_last_room_is_won_he_waits_somewhere_safe() -> void:
	for number in [2, 3]:
		_enter(number)
		var map: DungeonMap = _mod("world").map
		_win("subchefe" if number == 2 else "chefe")
		var stop: Vector2i = _mod("bora").stop_of(map)
		var here := map.rooms.filter(func(r: Dictionary) -> bool: return r.rect.has_point(stop))
		check(here.size() == 1 and here[0].kind in ["descanso", "entrada"], "parou na sala do chefe")
		_finish()


func test_the_load_follows_the_difficulty() -> void:
	for want: Array in [["cerveja", 3, 1, 0], ["chicletinho", 2, 2, 1], ["destilado", 1, 2, 3]]:
		_enter(1, 7, want[0])
		_win()
		var goods: Array = _mod("bora").goods("jose_delivery")
		var amount := {"Comum": 0, "Incomum": 0, "Raro": 0}
		for g: Array in goods:
			amount[Seals.def(g[0]).rarity] += 1
			check_eq(g[1], 1, "mais de uma unidade")
		check_eq([amount.Comum, amount.Incomum, amount.Raro], want.slice(1), want[0])
		_finish()


func test_floors_bring_other_seals_and_a_new_trip_starts_over() -> void:
	var pid := _enter()
	var bora := _mod("bora")
	_win()
	var first: Array = bora.goods("jose_delivery")
	_go(pid)
	var visit: Dictionary = _send(pid, "bora.visit", {"seller": "jose_delivery"}).changes
	check(_send(pid, "bora.buy", {"visit": visit.id, "seal": first[0][0], "amount": 1, "request": "a"}).ok, "não vendeu")
	check_eq(_mod("alchemy").count(pid, first[0][0]) % 100 >= 3, true)
	check_eq(bora.goods("jose_delivery")[0], [first[0][0], 0])
	_floor(2, 7)
	bora.tick(0.0)
	check(not bora.visits.has(pid), "a caixa ficou aberta no outro andar")
	_win()
	var ids := first.map(func(g: Array) -> String: return g[0])
	for g: Array in bora.goods("jose_delivery"):
		check(g[0] not in ids, "%s repetiu no andar seguinte" % g[0])
	_floor(1, 7)
	_win()
	check_eq(bora.goods("jose_delivery")[0], [first[0][0], 0], "voltar ao andar repôs a caixa")
	_floor(1, 8)
	_win()
	check(bora.goods("jose_delivery").all(func(g: Array) -> bool: return g[1] == 1), "expedição nova com caixa velha")
	check(bora.store().shelves.keys().all(func(k: String) -> bool: return "|7|" not in k), "guardou a expedição passada")
	_finish()


func test_the_box_stays_closed_during_a_fight() -> void:
	var pid := _enter()
	var bora := _mod("bora")
	_win()
	_go(pid)
	check(_send(pid, "bora.visit", {"seller": "jose_delivery"}).ok, "não atendeu")
	var e: String = _mod("combat").spawn_enemy("golem", _mod("world").actor(pid).position + Vector2(60, 0))
	bora.tick(0.0)
	check(not bora.visits.has(pid), "vendeu no meio da luta")
	check_eq(bora.refusal(pid, "jose_delivery"), "busy")
	_mod("combat").enemies.erase(e)
	check_eq(bora.refusal(pid, "jose_delivery"), "")
	var map: DungeonMap = _mod("world").map
	map.close_room(map.rooms[-2])
	check_eq(bora.refusal(pid, "jose_delivery"), "busy", "vendeu com uma sala fechada")
	_finish()


func test_ruins_without_expedition_also_get_a_visit() -> void:
	var pid := _enter()
	var world := _mod("world")
	world.map_seed = 41
	world.map = DungeonMap.generate("ardor", 41)
	world.actor(pid).position = VillageMap.center_of(world.map.spawn)
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()
	_win()
	_go(pid)
	check(_send(pid, "bora.visit", {"seller": "jose_delivery"}).ok, "não atendeu nas ruínas")
	check("|41|" in _mod("bora").key_of("jose_delivery"), "a caixa não é desta masmorra")
	_finish()
