extends TestCase
## Módulo 06: apertar o tiro prende a mira numa criatura, e a mira a segue. O tiro
## sai na direção dela naquele instante e voa reto.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Jogador nos arredores, sem as criaturas do mapa e com a arma pedida.
func _enter(weapon := "besta") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("character").sheet(pid).progression.level = 10
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("world").travel_to("arredores")
	_combat().rng.seed = 7
	_combat().tick(0.0)
	_combat().enemies.clear()
	_mod("forge").add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	return pid


func _pos(pid: String) -> Vector2:
	return _mod("world").actor(pid).position


func _foe(pid: String, away: Vector2) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy("golem", _pos(pid) + away)]
	e.merge({"hp": 100000, "max_hp": 100000}, true)
	return e


func _tap(pid: String) -> void:
	_combat().player(pid).cooldown = 0.0
	check(_send(pid, "combat.attack", {"hold": false, "tap": true}).ok, "não atacou")
	_combat().tick(0.01)


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func test_aim_follows_and_shot_does_not() -> void:
	var pid := _enter()
	var e := _foe(pid, Vector2(-60, 0))
	_combat().tick(0.01)
	check_eq(_combat().player(pid).aim, "", "mirou sem apertar")
	_tap(pid)
	check_eq(_combat().player(pid).aim, e.id, "não mirou ao apertar")
	check_eq(_combat().shots.size(), 1)
	var flying: Vector2 = _combat().shots[0].vel
	e.pos = _pos(pid) + Vector2(-40, 40)
	_combat().tick(0.01)
	check(_combat().aim_dir(pid).is_equal_approx(_pos(pid).direction_to(e.pos)), "a mira não seguiu")
	check_eq(_combat().shots[0].vel, flying, "o tiro seguiu a criatura")
	_leave()


func test_aim_stays_on_the_same_enemy() -> void:
	var pid := _enter()
	var e := _foe(pid, Vector2(-60, 0))
	_tap(pid)
	var near := _foe(pid, Vector2(-30, 10))
	_tap(pid)
	check_eq(_combat().player(pid).aim, e.id, "pulou para a mais próxima")
	check(_send(pid, "combat.target", {"id": near.id}).ok, "não escolheu o alvo")
	_combat().tick(0.01)
	check_eq(_combat().player(pid).aim, near.id, "tocar na criatura não trouxe a mira")
	_leave()


func test_aim_lets_go() -> void:
	var pid := _enter()
	var p: Dictionary = _combat().player(pid)
	var e := _foe(pid, Vector2(-60, 0))
	_tap(pid)
	p.cooldown = 0.0
	p.since_attack = 5.0
	_combat().tick(0.01)
	check_eq(p.aim, "", "a mira ficou depois de parar de atirar")
	_tap(pid)
	e.pos = _pos(pid) + Vector2(-900, 0)
	_combat().tick(0.01)
	check_eq(p.aim, "", "a mira ficou em quem fugiu")
	e.pos = _pos(pid) + Vector2(-60, 0)
	_tap(pid)
	check_eq(p.aim, e.id)
	e.state = _combat().State.DEFEATED
	check_eq(_combat().aim_dir(pid), Vector2.ZERO, "mirou em quem caiu")
	_combat().tick(0.01)
	check_eq(p.aim, "")
	_leave()


func test_charge_aims_and_melee_does_not() -> void:
	var pid := _enter()
	var e := _foe(pid, Vector2(-60, 0))
	_combat().player(pid).charge = 0.0
	_combat().tick(0.01)
	check_eq(_combat().player(pid).aim, e.id, "carregar não mirou")
	_leave()
	pid = _enter("espada")
	_foe(pid, Vector2(-16, 0))
	_tap(pid)
	check_eq(_combat().player(pid).aim, "", "a espada mirou")
	_leave()


func test_friend_sees_the_aim() -> void:
	var pid := _enter()
	var e := _foe(pid, Vector2(-60, 0))
	_tap(pid)
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	_combat().player(pid).aim = ""
	_combat().net_apply(state)
	check_eq(_combat().player(pid).aim, e.id)
	_leave()
