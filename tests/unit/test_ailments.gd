extends TestCase
## Módulo 06 — queimadura, veneno e asfixia.

const STEP := 0.05

var _seq := 0
var _pid := ""
var _foe := {}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _p() -> Dictionary:
	return _combat().player(_pid)


## Um herói e uma criatura parada a `away` pixels, na sala final.
func _enter(away := 200.0) -> void:
	_pid = Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", _pid, _seq, {"name": "Zefa", "lineage": "taroba"}), _pid)
	_mod("world").enter_village(_pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", 5, "cerveja")
	_combat().rng.seed = 3
	_combat().tick(0.0)
	_combat().enemies.clear()
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	var room: Dictionary = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	var mid := VillageMap.center_of(room.rect.get_center())
	_mod("world").actor(_pid).position = mid
	_foe = _combat().enemies[_combat().spawn_enemy("golem", mid + Vector2(away, 0))]


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


## Só o efeito anda: a criatura não ataca.
func _wait(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		_combat().ailments.tick(_pid, _p(), STEP)


func _give(id: String) -> void:
	_combat().ailments.struck(_pid, {"ailment": id, "pierce": 0.5})


func test_every_ailment_is_left_by_someone() -> void:
	check_eq(Ailments.problems().size(), 0)
	for id: String in DataRegistry.list_ids("ailments"):
		check(DataRegistry.list_defs("enemies").any(func(e: Dictionary) -> bool: return e.get("ailment", "") == id), id)
	check(not DataRegistry.get_def("enemies", "mendigo_da_roda").has("ailment"), "a briga da abertura deixa efeito")


func test_fire_burns_the_shield_first_and_rolling_puts_it_out() -> void:
	_enter()
	_p().shield = 2.0
	var hp: float = _p().hp
	_give("queimadura")
	check_eq(Ailments.active(_p()), ["queimadura"])
	_wait(3.5)
	check_eq([_p().shield, hp - _p().hp], [0.0, 1.0])
	check(_p().ails.is_empty(), "não apagou sozinho")
	_give("queimadura")
	_mod("world").actor(_pid).dodge_left = 0.2
	_wait(STEP)
	check(_p().ails.is_empty(), "a esquiva não apagou")
	_leave()


func test_poison_skips_the_shield_and_elixirs_cure_it() -> void:
	_enter()
	var shield: float = _p().shield
	var hp: float = _p().hp
	_give("veneno")
	_wait(2.2)
	check_eq([_p().shield, hp - _p().hp], [shield, 1.0])
	_combat().ailments.drank(_pid)
	check(_p().ails.is_empty(), "o elixir não curou")
	_leave()


func test_no_air_slows_and_holds_the_shield_until_far_away() -> void:
	_enter(30.0)
	_p().calm = 60.0
	var before: float = _combat().speed_pct(_pid)
	_give("asfixia")
	check_eq(_combat().speed_pct(_pid), before - 20.0)
	_wait(2.0)
	check_eq(_p().calm, 0.0)
	check(not _p().ails.is_empty(), "passou cedo, com a criatura do lado")
	_leave()
	_enter(200.0)
	_give("asfixia")
	_wait(2.0)
	check(_p().ails.is_empty(), "longe devia passar logo")
	_leave()


func test_ailments_never_knock_anyone_down() -> void:
	_enter()
	for id: String in DataRegistry.list_ids("ailments"):
		_p().hp = 1.0
		_p().shield = 0.0
		_give(id)
		_wait(5.0)
		check_eq(_p().hp, 1.0, id)
	_leave()


## O golpe comum deixa o efeito às vezes; o pesado, sempre.
func test_common_blows_only_sometimes() -> void:
	_enter()
	var got := 0
	for i in 400:
		_p().ails.clear()
		_combat().ailments.struck(_pid, {"ailment": "veneno"})
		got += int(not _p().ails.is_empty())
	check(got > 60 and got < 140, "%d de 400" % got)
	_p().ails.clear()
	_combat().ailments.struck(_pid, {"ailment": ""})
	check(_p().ails.is_empty(), "criatura sem efeito")
	_leave()


## O mesmo efeito não soma, e bater de novo não adia a próxima mordida.
func test_same_ailment_only_restarts() -> void:
	_enter()
	var hp: float = _p().hp
	_give("veneno")
	_wait(1.5)
	_give("veneno")
	_wait(0.7)
	check_eq(hp - _p().hp, 1.0)
	_leave()


func test_friends_see_the_ailments() -> void:
	for ids: Array in [[], ["veneno"], ["queimadura", "asfixia"]]:
		var p := {"ails": {}}
		for id: String in ids:
			p.ails[id] = {}
		check_eq(Ailments.unpack(Ailments.pack(p)).keys(), ids)


func test_weapons_tell_what_they_drain() -> void:
	check_eq([ForgePanel.drain_text(0.0), ForgePanel.drain_text(2.0), ForgePanel.drain_text(1.5)], ["0", "2", "1,5"])
	check_eq(WeaponSwap.title({"name": "Punhos", "cost": 0}), "Punhos")
	check_eq(WeaponSwap.title({"name": "Bacamarte", "cost": 3}), "Bacamarte  gasta 3")
