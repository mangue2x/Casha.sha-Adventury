extends TestCase
## Módulo 06: o que a missão de melhoria acrescenta ao especial (PowerUpgrades).

const QUESTS := {"mendigo": "revisao_dez_mil", "crianca": "choro_profissional", "taroba": "caixa_postal",
	"peludinho": "sapo_respeito", "mariapolus": "visita_domicilio", "ratao": "bolso_furado"}

var _seq := 0
var _borrowed: Array[String] = []
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")
var _ups: PowerUpgrades = _combat._powers.upgrades


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(lineage: String, better := true) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	var sheet: Dictionary = _character.sheet(pid)
	sheet.progression.level = 20
	if better:
		if not DataRegistry.has_def("quests", QUESTS[lineage]):  # quatro ainda esperam em tools/missoes
			DataRegistry._defs["quests"][QUESTS[lineage]] = {"id": QUESTS[lineage], "giver": "", "steps": []}
			_borrowed.append(QUESTS[lineage])
		sheet.journal["quests"] = {QUESTS[lineage]: {"step": 2, "done": true}}
	return pid


func _enter(lineage: String, better := true) -> String:
	var pid := _hero(lineage, better)
	_world.enter_village(pid, "ardor", 5)
	_world.travel_to("arredores")
	_combat.rng.seed = 3
	_combat.tick(0.0)
	_combat.enemies.clear()
	_combat.player(pid).cooldown = 1.0e6
	return pid


func _join(lineage: String, near: String) -> String:
	var pid := _hero(lineage, false)
	_world.add_actor(pid)
	_world.actor(pid).position = _pos(near)
	_combat.tick(0.0)
	_combat.player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	for id in _borrowed:
		DataRegistry._defs["quests"].erase(id)
	_borrowed.clear()
	_world.leave()
	_combat.tick(0.0)


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_world.tick(0.05)
		_combat.tick(0.05)


func _p(pid: String) -> Dictionary:
	return _combat.player(pid)


func _pos(pid: String) -> Vector2:
	return _world.actor(pid).position


## Inimigo parado, que não bate.
func _foe(pid: String, at: Vector2, hp := 100000, type := "slime") -> Dictionary:
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy(type, _pos(pid) + at)]
	e.max_hp = hp
	e.hp = hp
	e.cooldown = 1.0e6
	e.stun = 1.0e6
	return e


func _kill(pid: String, e: Dictionary, crit := false) -> void:
	_combat.strike(e, pid, {"raw": 1.0e6, "crit": crit, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espada"})


func test_every_upgrade_has_text_and_quest() -> void:
	for lineage: String in QUESTS:
		var power: String = DataRegistry.get_def("lineages", lineage).power
		var up := PowerUpgrades.rules(power)
		check_eq(up.get("quest", ""), QUESTS[lineage], power)
		check(up.name != "" and up.text != "", power)
		var pid := _hero(lineage, false)
		check(not _ups.has(pid, power), "%s sem a missão" % power)
		check(_ups.has(_hero(lineage), power), "%s depois da missão" % power)
	_leave()


func test_junk_robot_collects_and_throws() -> void:
	var pid := _enter("mendigo")
	_send(pid, "combat.power")
	_run(1.5)
	for i in 7:
		_kill(pid, _foe(pid, Vector2(-14, 0), 10))
	check_eq(_p(pid).scraps, 5, "no máximo cinco peças")
	check(is_equal_approx(_ups.damage_mult(_p(pid)), 1.5), "10% por peça")
	_combat.enemies.clear()
	var foe := _foe(pid, Vector2(-40, 0))
	_combat._powers.finish(pid)
	check_eq([_ups.scrap.size(), _p(pid).scraps], [5, 0], "voam todas")
	var before: int = foe.hp
	_run(1.2)
	check(foe.hp < before, "a peça bate")
	check(_ups.scrap.is_empty(), "sobrou peça no ar")
	_leave()
	pid = _enter("mendigo", false)
	_send(pid, "combat.power")
	_run(1.5)
	_kill(pid, _foe(pid, Vector2(-14, 0), 10))
	check_eq(_p(pid).scraps, 0, "sem a missão, nada gruda")
	_leave()


func test_crying_again_and_wave_breaks_shots() -> void:
	var pid := _enter("crianca")
	_send(pid, "combat.power")
	var left: float = _p(pid).power_left
	for i in 5:
		if _p(pid).cry != "pronto":
			check_eq(i, 4, "chora de novo três vezes")
			break
		_p(pid).cry = "agora"  # o golpe crítico deste quadro
		_kill(pid, _foe(pid, Vector2(-14, 0), 10), true)
		_run(0.05)
	check(_p(pid).power_left < left, "dentro dos mesmos 5 s")
	_leave()
	for better: bool in [true, false]:
		pid = _enter("crianca", better)
		_combat.shots.clear()
		var foe := _foe(pid, Vector2(-60, 0))
		_combat.shots.append(_shot(foe, _pos(pid) + Vector2(-20, 0)))
		_send(pid, "combat.power")
		_run(0.35)
		check_eq(_combat.shots.is_empty(), better, "a onda %s o tiro" % ("quebra" if better else "não quebra"))
		_combat.shots.clear()
		_leave()


## Um tiro parado de inimigo, copiado de um de verdade.
func _shot(foe: Dictionary, at: Vector2) -> Dictionary:
	_combat._enemy_shot(foe.merged({"def": DataRegistry.get_def("enemies", "morcego")}, true), Vector2.LEFT)
	return _combat.shots.pop_back().merged({"pos": at, "vel": Vector2.ZERO}, true)


func test_hexu_leaves_the_body() -> void:
	var pid := _enter("taroba")
	_send(pid, "combat.power")
	check(is_equal_approx(_p(pid).power_left, 10.0), "volta a durar 10 s")
	_run(10.1)
	check(_ups.helpless(pid), "o Hexu sai do corpo")
	check_eq(_combat.speed_pct(pid), -70.0, "bem mais lento")
	_p(pid).cooldown = 0.0
	var foe := _foe(pid, Vector2(40, 0))
	check_eq(_combat._foe_of(foe).get("decoy", false), true, "o inimigo vai no Hexu")
	check(not _send(pid, "world.dodge").ok, "não esquiva")
	var before: int = foe.hp
	_run(3.0)
	check(foe.hp < before, "o Hexu luta sozinho")
	_run(3.2)
	check(not _ups.helpless(pid), "a ressaca acaba")
	_p(pid).merge({"echo": Vector2(9, 9), "scraps": 3, "pick": ["choro", "hexu"], "better": true}, true)
	var data: Dictionary = bytes_to_var(var_to_bytes(_combat.net_state()))
	_combat.net_apply(data)
	check_eq([_p(pid).echo, _p(pid).scraps, _p(pid).pick, _p(pid).better], [Vector2(9, 9), 3, ["choro", "hexu"], true], "o amigo também vê")
	_leave()


func test_toggle_hexu_controls_next_use_and_keeps_the_unlock() -> void:
	var pid := _enter("taroba", false)
	check_eq(_send(pid, "quests.set_upgrade", {"power": "hexu", "enabled": true}).error, "locked")
	_leave()
	pid = _enter("taroba")
	check(_send(pid, "combat.power").ok, "ativou o Hexu melhorado")
	check(_send(pid, "quests.set_upgrade", {"power": "hexu", "enabled": false}).ok, "desligou a melhoria")
	check(_p(pid).better, "uma transformação em andamento não muda")
	_combat._powers.finish(pid)
	_p(pid).power_rest = 0.0
	_character.load_sheet(_character.sheet(pid).duplicate(true))
	check(ModuleRegistry.get_module("quests").improved(pid, "hexu"), "a missão continua cumprida")
	check(_send(pid, "combat.power").ok, "ativou o Hexu normal")
	check_eq(_p(pid).power_time, 5.0, "desligada, usa o Hexu normal")
	_combat._powers.finish(pid)
	_p(pid).power_rest = 0.0
	check(_send(pid, "quests.set_upgrade", {"power": "hexu", "enabled": true}).ok, "religou a melhoria")
	check(_send(pid, "combat.power").ok, "ativou novamente")
	check_eq(_p(pid).power_time, 10.0, "religada, usa Hexu na Linha")
	_leave()


func test_beasts_reroll_and_strike() -> void:
	var pid := _enter("peludinho")
	_send(pid, "combat.power")
	var first: String = _p(pid).shape
	check(_send(pid, "combat.power").ok, "segunda chance")
	check(_p(pid).shape != first, "nunca o mesmo bicho")
	check(not _send(pid, "combat.power").ok, "uma vez só")
	_run(1.5)
	_p(pid).shape = "lobisomem"
	_p(pid).hp = 1.0
	_kill(pid, _foe(pid, Vector2(-14, 0), 10))
	check_eq(_p(pid).hp, 2.0, "meio coração por queda")
	_combat.enemies.clear()
	_p(pid).merge({"shape": "sapo", "form_time": 0.0, "power_left": 9.0}, true)
	var foe := _foe(pid, Vector2(-70, 0))
	_run(2.1)
	check(foe.pos.distance_to(_pos(pid)) < 45.0 and foe.hp < foe.max_hp, "a língua puxa e bate")
	_p(pid).merge({"shape": "gorila", "form_time": 0.0, "power_left": 9.0}, true)
	var near: float = foe.pos.distance_to(_pos(pid))
	_run(3.1)
	check(foe.pos.distance_to(_pos(pid)) > near + 8.0, "o murro no chão afasta")
	_leave()
	pid = _enter("peludinho", false)
	_send(pid, "combat.power")
	check(not _send(pid, "combat.power").ok, "sem a missão não troca")
	_leave()


func test_procession_follows_and_strikes() -> void:
	var pid := _enter("mariapolus")
	var foe := _foe(pid, Vector2(-20, 0), 1000)
	_send(pid, "combat.power")
	_run(0.2)
	check_eq(foe.hp, 960, "4% de um comum")
	_run(1.5)
	check_eq(foe.hp, 960, "só de 2 em 2 segundos")
	_run(0.6)
	check_eq(foe.hp, 920, "outro raio")
	_world.actor(pid).position += Vector2(0, 6)
	_run(0.1)
	check_eq(_p(pid).zone, _pos(pid), "as runas andam junto")
	_leave()
	pid = _enter("mariapolus")
	foe = _foe(pid, Vector2(-20, 0), 1000)
	foe.def = DataRegistry.get_def("enemies", DataRegistry.list_defs("expeditions")[0].boss)
	_send(pid, "combat.power")
	_run(0.2)
	check_eq(foe.hp, 990, "1% de um chefe")
	_leave()


func test_two_pockets() -> void:
	var pid := _enter("ratao")
	var r := _send(pid, "combat.power")
	check_eq(r.changes.get("pick", []).size(), 2, "mostra dois")
	check(_p(pid).pick[0] != _p(pid).pick[1] and "mao_leve" not in _p(pid).pick, "dois diferentes")
	check_eq(_p(pid).power, "", "ainda não ligou")
	for bad: Variant in [2, -1, "x", null]:
		check(not _send(pid, "combat.pick_power", {"option": bad}).ok, "opção %s" % bad)
	var want: String = _p(pid).pick[1]
	check(_send(pid, "combat.pick_power", {"option": 1}).ok, "escolheu")
	check_eq(_p(pid).power, want)
	check(is_equal_approx(_p(pid).power_scale, _character.stats(pid).power_mult * _p(pid).gift_scale), "força inteira")
	check(not _p(pid).better, "leva o poder sem a melhoria do dono")
	_leave()
	pid = _enter("ratao")
	var friend := _join("clt", pid)
	_send(pid, "combat.power")
	_send(friend, "combat.power")
	check_eq([_p(pid).power, _p(pid).pick], ["hora_extra", []], "o aliado ao mesmo tempo fecha a escolha")
	_p(pid).merge({"power": "", "power_rest": 0.0, "after": ""}, true)
	_run(1.2)
	_send(pid, "combat.power")
	var first: String = _p(pid).pick[0]
	var mode: int = GameSession.mode
	GameSession.mode = GameSession.Mode.HOST
	_run(3.1)
	GameSession.mode = mode
	check_eq(_p(pid).power, first, "em grupo, depois de 3 s vai o primeiro")
	_world.remove_actor(friend)
	_leave()
