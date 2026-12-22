extends TestCase
## Módulo 06: custo em Alcoolismo e efeitos próprios das armas do arsenal.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem nos arredores com a arma na mão, sem criaturas nem atributos.
func _enter(weapon: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.progression.level = 30
	for a: String in sheet.progression.attributes:
		sheet.progression.attributes[a] = 0
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("forge").add_weapon(pid, weapon, "compra")
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _foe(pid: String, offset: Vector2, kind := "golem") -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(kind, _mod("world").actor(pid).position + offset)]
	e.hp = 1000
	return e


## Anda só os tiros e as invocações: as criaturas ficam paradas.
func _fly(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		_combat().tricks.tick(0.05)
		_combat()._tick_shots(0.05)


func test_every_weapon_has_its_four_stats() -> void:
	for w in DataRegistry.list_defs("weapons"):
		check(float(w.cost) >= 0.0 and float(w.cost) <= 10.0, "%s gasta %s" % [w.id, w.cost])
		check(float(w.crit_pct) > 0.0 and float(w.crit_pct) <= 100.0, "%s sem crítico" % w.id)
		check(float(w.interval) > 0.0 and float(w.damage) > 0.0, "%s sem velocidade ou dano" % w.id)
		var text := ForgePanel.weapon_text(w)
		for stat: String in ["Dano ", "Velocidade ", "Crítico %d%%" % int(w.crit_pct), "Alcoolismo gasto %d" % int(w.cost)]:
			check(stat in text, "a ficha de %s não mostra %s" % [w.id, stat])


func test_attacks_spend_alcoholism_that_does_not_come_back_alone() -> void:
	var pid := _enter("pistola_pesada")
	var p: Dictionary = _combat().player(pid)
	_combat()._attack(pid, {})
	check_eq(p.alcoholism, p.max_alcoholism - 3.0)
	check(not p.has("energy"), "sobrou a energia separada")
	for i in 20:
		_combat().tick(0.05)
	check_eq(p.alcoholism, p.max_alcoholism - 3.0)
	_leave()


func test_one_attack_charges_once() -> void:
	for entry: Array in [["escopeta_de_energia", 6, 4.0], ["disparador_de_rajada", 3, 3.0], ["pistola_dupla", 2, 2.0]]:
		var pid := _enter(entry[0])
		_combat()._attack(pid, {})
		check_eq([_combat().shots.size(), _combat().player(pid).max_alcoholism - _combat().player(pid).alcoholism], [entry[1], entry[2]], entry[0])
		_leave()


func test_boomerang_hits_going_and_coming_back() -> void:
	var pid := _enter("bumerangue_de_madeira")
	var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(-70, 0))]
	_combat()._attack(pid, foes[0])
	_fly(0.6)
	var once: Array = foes.map(func(e: Dictionary) -> int: return int(e.hp))
	check(once.all(func(hp: int) -> bool: return hp < 1000), "não atravessou: " + str(once))
	_fly(3.0)
	check(foes[0].hp < once[0] and foes[1].hp < once[1], "não acertou na volta")
	check(_combat().shots.is_empty(), "não voltou para a mão")
	_leave()


func test_bouncing_and_chained_shots_find_others() -> void:
	for id: String in ["disco_arremessavel", "coco_voador", "disco_eletrico"]:
		var pid := _enter(id)
		var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(-70, 24)), _foe(pid, Vector2(-70, -24))]
		_combat()._attack(pid, foes[0])
		_fly(3.0)
		check_eq(foes.filter(func(e: Dictionary) -> bool: return e.hp < 1000).size(), 3, id)
		check(_combat().shots.is_empty(), id + " não parou")
		_leave()


func test_homing_shots_turn() -> void:
	var pid := _enter("joaninha_mecanica")
	var e := _foe(pid, Vector2(-60, 40))
	_mod("world").actor(pid).facing = "left"
	_combat()._attack(pid, {})
	_fly(1.5)
	check(e.hp < 1000, "não perseguiu")
	_leave()


func test_slow_hold_and_pull() -> void:
	var pid := _enter("travesseiro_encantado")
	var e := _foe(pid, Vector2(-14, 0))
	_combat()._attack(pid, e)
	check_eq(e.slow, 2.5)
	_leave()
	pid = _enter("carretel_encantado")
	e = _foe(pid, Vector2(-40, 0))
	_combat()._attack(pid, e)
	_fly(0.6)
	check(e.held > 0.0 and _combat()._speed(e) == 0.0, "não prendeu")
	_leave()
	pid = _enter("bussola_gravitacional")
	e = _foe(pid, Vector2(-40, 0))
	var other := _foe(pid, Vector2(-40, 44), "slime")
	_combat()._attack(pid, e)
	_fly(0.8)
	check(other.pos.distance_to(e.pos) < 30.0, "não puxou: %s" % other.pos.distance_to(e.pos))
	_leave()


func test_waves_reach_everyone_around() -> void:
	var pid := _enter("zabumba_de_guerra")
	var foes: Array = [_foe(pid, Vector2(-40, 0)), _foe(pid, Vector2(0, 30)), _foe(pid, Vector2(-30, 30))]
	_combat()._attack(pid, foes[0])
	check(foes.all(func(e: Dictionary) -> bool: return e.hp < 1000), "a onda não pegou todos")
	check(_combat().events.any(func(f: Dictionary) -> bool: return f.get("radius", 0.0) == 58.0), "sem anel na tela")
	_leave()


func test_summons_fight_alone_and_end() -> void:
	for id: String in ["torreta_de_bolso", "totem_da_floresta", "ovo_de_dragao_encantado", "marionete_arcana"]:
		var pid := _enter(id)
		var e := _foe(pid, Vector2(-50, 0))
		_combat()._attack(pid, e)
		check_eq([_combat().tricks.allies.size(), _combat().shots.size()], [1, 0], id)
		_fly(2.0)
		check(e.hp < 1000, id + " não atacou")
		_combat().player(pid).alcoholism = 100.0
		_combat()._attack(pid, e)
		check_eq(_combat().tricks.allies.size(), 1, id + " juntou duas")
		_fly(15.0)
		check(_combat().tricks.allies.is_empty(), id + " não acabou")
		_leave()


func test_shields_guard_and_reflect() -> void:
	var pid := _enter("tampa_de_panela")
	var guarded: float = _combat()._stats(pid).defense
	_send(pid, "combat.swap")
	check_eq(guarded - _combat()._stats(pid).defense, 10.0)
	_leave()
	pid = _enter("raquete_encantada")
	var e := _foe(pid, Vector2(-60, 0))
	var p: Dictionary = _combat().player(pid)
	var full: float = p.hp + p.shield
	_combat().shots.append({"pos": e.pos + Vector2(20, 0), "vel": Vector2(150, 0), "left": 170.0, "flown": 0.0, "owner": "",
		"weapon": {}, "damage": 4.0, "element": "fogo", "level": 1})
	_fly(1.5)
	check_eq(p.hp + p.shield, full, "o tiro acertou")
	check(e.hp < 1000, "não devolveu")
	_leave()


func test_quest_weapons_come_with_the_quest() -> void:
	var pid := _enter("adaga")
	var recipe := DataRegistry.get_def("recipes", "receita_pexera_de_seu_toin")
	check(not _mod("forge").knows(pid, recipe), "já sabia")
	_mod("character").sheet(pid).journal["quests"] = {recipe.quest: {"step": 3, "done": true}}
	check(_mod("forge").knows(pid, recipe), "quem já fez a missão também recebe")
	check(not _mod("forge").knows(pid, DataRegistry.get_def("recipes", "receita_adaga_do_beco")), "região fechada")
	_leave()


func test_chests_can_hold_a_usable_weapon() -> void:
	var pid := _enter("adaga")
	_mod("character").sheet(pid).progression.level = 3
	for i in 60:
		_combat()._find_weapon(pid, Vector2.ZERO)
	var found: Array = _mod("forge").weapons(pid).filter(func(w: Dictionary) -> bool: return w.origin == "achada")
	check(found.size() > 5, "poucas: %d" % found.size())
	var ids := {}
	for w: Dictionary in found:
		ids[w.def_id] = true
		check(int(DataRegistry.get_def("weapons", w.def_id).min_level) <= 3, w.def_id)
	check_eq(ids.size(), found.size(), "repetiu")
	_leave()


func test_allies_travel_to_the_friend() -> void:
	var pid := _enter("torreta_de_bolso")
	_combat()._attack(pid, {})
	var state: Dictionary = _combat().net_state()
	_combat().tricks.reset()
	_combat().tricks.net_apply(state.allies)
	check_eq([_combat().tricks.allies.size(), _combat().tricks.allies[0].weapon.id], [1, "torreta_de_bolso"])
	_combat().tricks.reset()
	_leave()
