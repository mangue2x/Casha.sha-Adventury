extends TestCase
## Módulos 03 e 06: vantagens, fraquezas e passivas dos sete personagens.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem nos arredores, sem criaturas e sem atacar sozinho.
func _enter(lineage: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.identity.bonus = {"resistance_pct": 0, "learning_pct": 0, "affinity_pct": 0}
	for a: String in sheet.progression.attributes:
		sheet.progression.attributes[a] = 0
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").rng.seed = 3
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()
	_mod("combat").player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _kill(pid: String, type := "slime") -> void:
	var eid: String = _mod("combat").spawn_enemy(type, _mod("world").actor(pid).position + Vector2(-40, 0))
	_mod("combat").strike(_mod("combat").enemies[eid], pid, {"raw": 1.0e6, "crit": false, "element": "",
		"push": Vector2.ZERO, "stun": 0.0, "category": "espadas"})


## Dano médio de um golpe repetido, sem escudo nem espera entre golpes.
func _average_hurt(pid: String, damage: float, element: String) -> float:
	var p: Dictionary = _mod("combat").player(pid)
	var total := 0.0
	for i in 1000:
		p.shield = 0.0
		p.hp = 100.0
		p.grace = 0.0
		_mod("combat")._hurt_player(pid, 1, damage, element)
		total += 100.0 - p.hp
	return total / 1000.0


func test_child() -> void:
	var pid := _enter("crianca")
	_mod("character").grant_xp(pid, 50)
	check_eq(int(_mod("character").sheet(pid).progression.xp), 60, "20% mais experiência")
	check(is_equal_approx(_mod("character").stats(pid).elixir_power, 0.7), "elixir mais fraco")
	check(is_equal_approx(_mod("character").stats(pid).elixir_duration, 0.7), "elixir mais curto")
	var hits := 0
	var p: Dictionary = _mod("combat").player(pid)
	for i in 1000:
		p.grace = 0.0
		p.shield = 10.0
		_mod("combat")._shot_landed({"owner": "", "pos": _mod("world").actor(pid).position, "level": 1, "damage": 4.0, "element": "fogo"})
		hits += int(p.shield == 7.0)  # 3,6 vira 3 em 40% das vezes
	check(hits > 340 and hits < 460, "projéteis com 10%% menos dano: %d" % hits)
	_leave()


func test_beggar() -> void:
	var pid := _enter("mendigo")
	check(is_equal_approx(_mod("character").stats(pid).elixir_power, 1.3), "elixir mais forte")
	check(absf(_average_hurt(pid, 2.0, "agua") - 3.0) < 0.01, "água dói mais")
	check(absf(_average_hurt(pid, 2.0, "fogo") - 2.0) < 0.01, "fogo normal")
	_mod("combat").player(pid).alcoholism = 0.0
	_kill(pid)
	check_eq(_mod("combat").player(pid).alcoholism, 15.0 * 1.25)
	_leave()


func test_worker() -> void:
	var pid := _enter("clt")
	check(is_equal_approx(_mod("character").stats(pid).dodge_wait, 1.5), "esquiva mais lenta")
	var p: Dictionary = _mod("combat").player(pid)
	p.shield = 0.0
	p.calm = 3.0
	_mod("combat").tick(0.05)
	check(p.shield > 0.0, "escudo volta depois de 3 s")
	_mod("character").sheet(pid).progression.level = 20  # subir de nível também cura
	p.hp = 1.0
	for i in 4:
		_kill(pid)
	check_eq(p.hp, 1.0)
	_kill(pid)
	check_eq(p.hp, 3.0, "1 coração na quinta vitória")
	_leave()


func test_taroba() -> void:
	var pid := _enter("taroba")
	check(is_equal_approx(_mod("character").stats(pid).speed, 1.2), "20% mais rápido")
	var p: Dictionary = _mod("combat").player(pid)
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 1.0), "vida cheia")
	p.hp = p.max_hp / 2.0
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 1.125), "metade da vida")
	p.hp = 1.0
	_mod("combat").heal(pid, 2.0)
	check(is_equal_approx(p.hp, 2.5), "cura 25% menor")
	_leave()


func test_furry() -> void:
	var pid := _enter("peludinho")
	check(is_equal_approx(_mod("character").stats(pid).speed, 1.15), "movimento")
	check(is_equal_approx(_mod("combat").damage_mult(pid, true), 0.75), "arma mágica")
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 1.0), "arma comum")
	for i in 4:
		_kill(pid)
	check_eq(_mod("combat").speed_pct(pid), 15.0, "até 3 acúmulos")
	for i in 90:
		_mod("combat").tick(0.05)
	check_eq(_mod("combat").speed_pct(pid), 0.0, "instinto não acabou")
	_leave()


func test_mariapolus() -> void:
	var pid := _enter("mariapolus")
	check(is_equal_approx(_mod("combat").damage_mult(pid, false), 0.85), "dano menor")
	var potion := {"primary": "concha_azul", "secondary": "folha_lunar", "catalyst": "ambar"}
	_mod("character").sheet(pid).identity.affinity = "caos"
	var hers: float = _mod("alchemy").recipe_info(pid, potion).heal_pct
	_mod("character").sheet(pid).identity.lineage = "clt"
	check(is_equal_approx(hers, _mod("alchemy").recipe_info(pid, potion).heal_pct * 1.25), "elixir de cura")
	_leave()


func test_rat() -> void:
	var pid := _enter("ratao")
	var purse := DataRegistry.get_def("balance", "moedas")
	var usual: float = purse.per_xp
	purse.per_xp = 0.0  # só as moedas da Malandragem
	for i in 200:
		_kill(pid)
	purse.per_xp = usual
	var coins := int(_mod("character").sheet(pid).progression.coins)
	check(coins > 20 and coins < 60, "%d moedas em 200" % coins)
	var friend := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", friend))
	_send(friend, "character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	_mod("world").add_actor(friend)
	_mod("combat").tick(0.0)
	var pos: Vector2 = _mod("world").actor(pid).position
	_mod("combat").enemies.clear()
	for pair in [["golem", pid], ["slime", friend]]:
		var eid: String = _mod("combat").spawn_enemy(pair[0], pos + Vector2(-40, 0))
		_mod("world").actor(friend).position = pos + Vector2(-20, 0)
		check_eq(_mod("combat")._foe_of(_mod("combat").enemies[eid]).id, pair[1], pair[0])
	_mod("world").remove_actor(friend)
	_leave()


func test_every_lineage_has_a_valid_passive() -> void:
	var used := {}
	for l in DataRegistry.list_defs("lineages"):
		used[l.passive] = true
	check_eq(used.size(), DataRegistry.list_ids("passives").size(), "cada passiva tem dono")
