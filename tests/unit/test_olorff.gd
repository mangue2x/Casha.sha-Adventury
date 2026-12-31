extends TestCase
## Módulo 06: o Salão do Comandante, os golpes do Olorff e a segunda fase, o Orlof.

const DT := 0.05

var _seq := 0
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "mendigo"})
	_character.sheet(pid).progression.level = 20
	_world.enter_village(pid, "igarasselva", 5)
	_world.start_expedition(Olorff.HALL, 5)
	_combat.rng.seed = 4
	_combat.tick(0.0)
	return pid


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)
	_character.unload_all()


func _tick(pid: String, seconds: float, safe := true) -> void:
	for i in roundi(seconds / DT):
		if safe:
			_combat.player(pid).grace = 1.0
		_combat.tick(DT)


func _boss() -> Dictionary:
	for e: Dictionary in _combat.enemies.values():
		if Olorff.is_one(e):
			return e
	return {}


## Já acordado, parado no meio, com o jogador ao lado e vida de sobra.
func _awake(pid: String) -> Dictionary:
	_combat.wake_statue(pid)
	var e := _boss()
	_tick(pid, 4.4)
	_combat.brain.combat.hazards.clear()
	_combat.commander._rest(e)
	e.max_hp = 1000
	e.hp = 1000
	_world.actor(pid).position = e.pos + Vector2(60, 10)
	return e


func _begin(e: Dictionary, act: String) -> void:
	e.open_left = 0.0
	_combat.commander._begin(e, _combat._nearest_player(e.pos), act)


func _shot(pid: String, e: Dictionary, element := "fogo") -> void:
	_combat.shots.append({"pos": e.pos + Vector2(-20, 0), "vel": Vector2(200, 0), "left": 120.0, "flown": 0.0, "owner": pid, "level": 5,
		"damage": 3.0, "weapon": _combat.weapon(pid), "element": element, "strength": 1.0})


func test_the_hall_sleeps_until_someone_touches_it() -> void:
	var pid := _enter()
	var map: DungeonMap = _world.map
	_tick(pid, 1.0)
	check(map.asleep() and _combat.enemies.is_empty(), "a luta começou sozinha")
	check(map.exits.has("retorno"), "sem saída à vista")
	check(map.reachable_from(map.spawn).size() >= map.plaza.size() - 24, "o salão ficou partido")
	_world.actor(pid).position = VillageMap.center_of(map.exits.retorno)
	check(not _send(pid, "world.travel", {"to": "retorno"}).ok, "saiu sem luta")
	check_eq(_boss().get("type", ""), Olorff.TYPE, "tentar sair não acordou a estátua")
	check(map.exits.is_empty() and map.rooms[0].closed, "a saída continuou aberta")
	_leave()
	pid = _enter()
	map = _world.map
	_world.actor(pid).position = VillageMap.center_of(map.rooms[0].rect.position + DungeonMap.HALL_STATUE) + Vector2(0, 16)
	check(_send(pid, "combat.use").ok, "não deu para examinar a estátua")
	var e := _boss()
	check(not e.is_empty(), "mexer na estátua não acordou")
	var life: int = e.hp
	_combat.domain_hit(e, pid, 50, "teste")
	check_eq(e.hp, life, "apanhou antes de acordar")
	_leave()


func test_every_attack_ends() -> void:
	var pid := _enter()
	var e := _awake(pid)
	for act: String in Olorff.FIRST:
		_begin(e, act)
		var poses := {}
		for i in 200:
			_tick(pid, DT)
			poses[e.pose] = true
			if e.ol.act == "":
				break
		check_eq(e.ol.act, "", act + " não acabou")
		check(poses.has({"bote": "voa", "saideira": "giro", "rolha": "jato"}[act]), act + " pulou um passo")
	check(e.pos.is_finite() and _world.map.is_free(VillageMap.cell_of(e.pos)), "parou fora do salão")
	_leave()


func test_cuts_and_spin_hurt_who_stays() -> void:
	var pid := _enter()
	var e := _awake(pid)
	for act: String in ["bote", "saideira", "rolha"]:
		_combat.player(pid).hp = _combat.player(pid).max_hp
		_combat.player(pid).grace = 0.0
		var before: float = _combat.player(pid).hp + _combat.player(pid).shield
		_begin(e, act)
		_tick(pid, 4.5, false)
		check(_combat.player(pid).hp + _combat.player(pid).shield < before, act + " não acertou quem ficou parado")
		_combat.commander._rest(e)
		_combat.brain.combat.hazards.clear()
		_combat.player(pid).merge({"down": false, "hp": _combat.player(pid).max_hp}, true)
		_world.actor(pid).frozen = false
	_leave()


func test_statues_shield_him_until_the_last_falls() -> void:
	var pid := _enter()
	var e := _awake(pid)
	_begin(e, "guarda")
	_tick(pid, 2.5)
	var guards: Array = _combat.commander._statues(e)
	check_eq(guards.size(), 4)
	check_eq(guards.map(func(g: Dictionary) -> String: return g.pose).filter(func(p: String) -> bool: return p == "sobe_terra").size(), 0)
	var life: int = e.hp
	_combat.domain_hit(e, pid, 50, "teste")
	check_eq(e.hp, life, "a guarda não segurou")
	for g: Dictionary in guards:
		check(e.open_left <= 0.0, "abriu antes da hora")
		_combat.domain_hit(g, pid, 9999, "teste")
	_tick(pid, 0.2)
	check(e.open_left > 0.0, "não abriu depois da última")
	_combat.domain_hit(e, pid, 50, "teste")
	check(e.hp < life, "aberto e imune")
	_leave()


func test_the_last_drink_brings_orlof() -> void:
	var pid := _enter()
	var e := _awake(pid)
	_combat.domain_hit(e, pid, 99999, "teste")
	check_eq(e.state == _combat.State.DEFEATED, false, "morreu sem a segunda fase")
	check_eq([e.hp, e.pose], [1, "fala"])
	_combat.domain_hit(e, pid, 99999, "teste")
	_tick(pid, 12.0)
	check(e.raged and e.hp == e.max_hp, "a barra não voltou")
	e.cooldown = 99.0
	_tick(pid, 0.1)
	# O tiro atravessa; de perto acerta; denso, o tiro também pega.
	var life: int = e.hp
	_shot(pid, e, "gelo")
	var seen: Array = []
	for i in 10:
		_tick(pid, DT)
		seen += _combat.events.map(func(f: Dictionary) -> String: return f.get("fx", ""))
	check_eq(e.hp, life, "o tiro não atravessou")
	check("ol_furo" in seen and "ol_gelo" in seen, "sem furo ou sem a fala do gelo")
	_combat.strike(e, pid, {"raw": 9.0, "crit": false, "element": "", "category": "espadas", "push": Vector2.ZERO, "stun": 0.0})
	check(e.hp < life, "de perto não pegou")
	for act: String in Olorff.SECOND:
		_begin(e, act)
		for i in 240:
			_tick(pid, DT)
			if e.ol.act == "":
				break
		check(Olorff.dense(e) and e.open_left > 0.0, act + " não deixou o corpo denso")
	life = e.hp
	_combat.shots.clear()
	_shot(pid, e)
	_tick(pid, 0.4)
	check(e.hp < life, "denso, o tiro não pegou")
	_combat.domain_hit(e, pid, 99999, "teste")
	_tick(pid, 0.2)
	check_eq(e.state, _combat.State.DEFEATED)
	check(_world.map.exits.has("retorno"), "a saída não voltou")
	check_eq(ModuleRegistry.get_module("quests").expeditions_done(pid, Olorff.HALL), 1)
	_leave()


func test_spin_spares_who_hugs_him() -> void:
	var pid := _enter()
	var e := _awake(pid)
	e.raged = true
	for near: bool in [true, false]:
		_combat.player(pid).hp = _combat.player(pid).max_hp
		_combat.player(pid).grace = 0.0
		var before: float = _combat.player(pid).hp + _combat.player(pid).shield
		_begin(e, "rodada")
		for i in 90:
			_world.actor(pid).position = e.pos + Vector2(0, 12) if near else e.pos + Vector2(70, 0)
			_combat.tick(DT)
			if e.ol.act == "":
				break
		check_eq(_combat.player(pid).hp + _combat.player(pid).shield < before, not near, "colado: %s" % near)
	_leave()


func test_first_of_igarasselva_and_no_one_loses_the_mage() -> void:
	var pid := _enter()
	_world.enter_village(pid, "igarasselva", 5)
	var ids: Array = _world.expeditions_here().map(func(d: Dictionary) -> String: return d.id)
	check_eq(ids, [Olorff.HALL, "masmorra_mago", "festa_entrosa", "corte_jokenpo"])
	check(ids.all(func(id: String) -> bool: return DataRegistry.get_def("expeditions", id).has("needs") == (id == "festa_entrosa")), "só a do Entrosa tranca")
	_leave()


## A fala do cavaleiro some quando o líquido toma o lugar dele.
func test_his_line_goes_away_with_him() -> void:
	var speech := BossSpeech.new()
	var e := {"id": "x", "type": Olorff.TYPE, "hp": 100, "max_hp": 100, "raged": false}
	speech.refresh(e, 0.1)
	check(speech.visible, "não falou")
	e.raged = true
	speech.refresh(e, 0.1)
	check(not speech.visible, "a fala ficou na tela")
	e.hp = 1
	speech.refresh(e, 0.1)
	check(speech.visible, "não disse a última")
	check_eq(speech._name.text, "Orlof")
	speech.free()
