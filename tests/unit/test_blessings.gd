extends TestCase
## Módulo 06: bênçãos da masmorra e votação do grupo.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	if pid == GameSession.local_player_id:
		return GameSession.submit_intent(type, payload)  # a contagem dele é a do jogo
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _gifts() -> Blessings:
	return _mod("combat").blessings


func _hero(pid := Ids.new_id(Ids.PREFIX_PLAYER)) -> String:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"})
	var attributes: Dictionary = _mod("character").sheet(pid).progression.attributes
	for a: String in attributes:
		attributes[a] = 0
	return pid


func _enter() -> String:
	var pid := _hero()
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("masmorra")
	_mod("combat").tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)


func _offer(options: Array) -> void:
	_gifts().offer = {"options": options, "votes": {}, "left": 30.0}


func _take(pid: String, id: String, rarity: String) -> void:
	_offer([[id, rarity]])
	check(_send(pid, "combat.choose", {"option": 0}).ok, id)
	_mod("combat").tick(0.05)


func test_rarity_chances_and_luck() -> void:
	check_eq([0.0, 0.39, 0.41, 0.74, 0.76, 0.94, 0.96].map(func(r: float) -> String: return Blessings.roll_rarity(r, 0.0)),
		["comum", "comum", "raro", "raro", "epico", "epico", "lendario"])
	check_eq(Blessings.roll_rarity(0.9, 10.0), "lendario", "sorte ajuda")
	check_eq(Blessings.roll_rarity(1.0, 20.0), "lendario")


func test_every_two_floors_open_three_different_options() -> void:
	var pid := _enter()
	for expedition in 30:
		_gifts().reset()
		var seen: Array = []
		for step in 6:
			_gifts().cleared("andar")
			_gifts().cleared("sala")
			_gifts().cleared("sala")
			_mod("combat").tick(0.05)
			check(_gifts().offer.is_empty(), "abriu com um andar só")
			_gifts().cleared("andar")
			_mod("combat").tick(0.05)
			var options: Array = _gifts().offer.options
			check_eq(options.size(), 3)
			check(options[0][0] != options[1][0] and options[1][0] != options[2][0] and options[0][0] != options[2][0], "tipo repetido")
			for option: Array in options:
				check(option not in seen, "bênção já escolhida voltou")
			seen.append(options[step % 3])
			_send(pid, "combat.choose", {"option": step % 3})
			_mod("combat").tick(0.05)
		check_eq(_gifts().picks, seen)
	_leave()


func test_gifts_change_the_hero_until_the_expedition_ends() -> void:
	var pid := _enter()
	var p: Dictionary = _mod("combat").player(pid)
	var before: Dictionary = _mod("character").stats(pid)
	p.hp = 1.0
	p.shield = 0.0
	p.alcoholism = 10.0
	_take(pid, "vida", "raro")
	_take(pid, "escudo", "comum")
	_take(pid, "alcoolismo", "comum")
	check_eq([p.hp, p.max_hp, p.shield, p.max_shield], [5.0, before.max_hp + 4, 2.0, before.max_shield + 2], "vida e escudo chegam cheios")
	check_eq([p.alcoholism, p.max_alcoholism], [10.0, before.max_alcoholism + 100], "Alcoolismo chega vazio")
	_take(pid, "dano", "raro")
	_take(pid, "movimento", "lendario")
	var now: Dictionary = _mod("character").stats(pid)
	check_eq([now.damage_bonus, now.crit_pct], [2, 10.0])
	check(is_equal_approx(_mod("world").actor(pid).speed_factor, before.speed + 0.5), "movimento")
	_take(pid, "atributos", "lendario")
	check_eq(_mod("character").stats(pid).damage_bonus, 4, "+5 de Força")
	check_eq(int(_mod("character").sheet(pid).progression.attributes["for"]), 0, "não pode ficar na ficha")
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.05)
	check_eq(_mod("character").stats(pid), before, "bênção continuou fora da masmorra")
	_leave()


func test_special_gifts() -> void:
	var pid := _enter()
	_take(pid, "sede", "epico")
	_take(pid, "brasa", "raro")
	var p: Dictionary = _mod("combat").player(pid)
	p.cooldown = 1.0e6
	p.hp = 1.0
	var spot: Vector2 = _mod("world").actor(pid).position + Vector2(-20, 0)
	_mod("combat").companion_hit(pid, _mod("combat").spawn_enemy("morcego", spot), 1.0e6, "")
	check_eq(p.hp, 2.0, "meio coração por vitória")
	var e: Dictionary = _mod("combat").enemies[_mod("combat").spawn_enemy("golem", spot)]
	_mod("combat").wound(e, pid, "queimadura", "fogo")
	for i in 70:
		p.grace = 1.0
		_mod("combat").tick(0.05)
	check(e.hp <= e.max_hp - 2 and e.wounds.is_empty(), "queimadura: %d de %d" % [e.hp, e.max_hp])
	_leave()


func test_group_votes_and_host_breaks_ties() -> void:
	var host := _hero(GameSession.local_player_id)
	var friend := _hero()
	_mod("world").enter_village(host, "ardor", 5)
	_mod("world").add_actor(friend)
	_mod("world").travel_to("masmorra")
	_mod("combat").tick(0.0)
	_offer([["vida", "comum"], ["dano", "comum"]])
	check_eq(_send(friend, "combat.choose", {"option": 5}).get("error"), "bad_option")
	check(_send(friend, "combat.choose", {"option": 0}).ok, "voto")
	_mod("combat").tick(0.05)
	check(not _gifts().offer.is_empty(), "decidiu sem o anfitrião")
	GameSession.submit_intent("combat.choose", {"option": 1})
	_mod("combat").tick(0.05)
	check_eq(_gifts().picks, [["dano", "comum"]], "o anfitrião desempata")
	check_eq(_mod("character").stats(friend).damage_bonus, 2, "vale para o grupo")
	_offer([["vida", "comum"], ["escudo", "comum"]])
	_send(friend, "combat.choose", {"option": 0})
	for i in 310:
		_mod("combat").tick(0.1)
	check_eq(_gifts().picks.size(), 2, "o prazo não encerrou a votação")
	check_eq(_send(friend, "combat.choose", {"option": 0}).get("error"), "no_offer")
	_mod("world").remove_actor(friend)
	_leave()
	_mod("character").unload_all()


func test_extra_speed_becomes_crit() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).progression.attributes.agi = 100
	check_eq(_mod("combat")._stats(pid).crit_pct, 10.0, "200% de movimento: 50% a mais viram 5% de crítico")
	_leave()
