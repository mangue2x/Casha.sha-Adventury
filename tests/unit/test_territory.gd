extends TestCase


## Aqui vale o nível 10; o empréstimo tem a suíte dele, test_lending.gd.
func _init() -> void:
	Unlocks.lending = false


const Territory := preload("res://scripts/combat/territory.gd")


func _duo() -> Territory:
	var d := Territory.new()
	d.register("a", 10, true)
	d.register("b", 50, true)
	for pid in ["a", "b"]:
		d.damage(pid, 250, 0.5)
	return d


func test_unlock_and_charge() -> void:
	var d := Territory.new()
	d.register("low", 9, true)
	d.register("locked", 10, false)
	for pid in ["low", "locked"]:
		d.damage(pid, 200, 1)
		check_eq(d.players[pid].charge, 0.0)
		check(not d.activate(pid, true), "ativação indevida")
	d.register("ok", 30, true)
	d.damage("ok", 80, 0.5)
	d.clear_room()
	check_eq(d.players.ok.charge, 40.0)
	d.damage("ok", 120, 0.5)
	check(not d.activate("ok", false), "sala vazia")
	check(d.activate("ok", true), "não iniciou")
	d.tick(2)
	d.clear_room()
	check_eq(d.players.ok.cool, 90.0)
	d.damage("ok", 100, 1)
	d.finish_trip()
	check_eq(d.players.ok.charge, 0.0)


func test_defender_draw_and_pause() -> void:
	var d: Territory = _duo()
	d.activate("a", true)
	d.tick(2)
	d.tick(17)
	d.activate("b", true)
	d.tap("a", 1)
	d.tick(4.9)
	check_eq(d.defender_percent(), 100.0)
	check_eq(d.left, 43.0)
	d.tap("b", 1)
	d.tap("b", 0)
	d.tap("observer", 1)
	d.tick(0.11)
	check_eq(d.owner, "a")
	check_eq(d.left, 43.0)
	check_eq(d.players.b.cool, 60.0)
	check_eq(d.modifiers("b").attributes_pct, -30)


func test_takeover_and_recovery() -> void:
	var d: Territory = _duo()
	d.activate("a", true)
	d.tick(2)
	d.tick(30)
	d.activate("b", true)
	d.tap("b", 1)
	d.tick(5)
	check_eq(d.owner, "b")
	check_eq(d.left, 60.0)
	check_eq(d.modifiers("b").attributes_pct, 50)
	check_eq(d.players.a.cool, 120.0)
	check(d.modifiers("a").locked, "sem bloqueio")
	d.damage("a", 100, 1)
	check_eq(d.players.a.charge, 100.0)
	check(not d.activate("a", true), "ignorou recarga")
	d.tick(10)
	check(not d.modifiers("a").locked, "bloqueio longo")
	check_eq(d.modifiers("a").attributes_pct, -30)
	d.tick(10)
	check_eq(d.modifiers("a").attributes_pct, 0)
	check_eq(Territory.alcohol_after(80, true), 30.0)
	check_eq(Territory.alcohol_after(30, true), 0.0)
	check_eq(Territory.alcohol_after(80, false), 10.0)


func test_full_duration() -> void:
	var d: Territory = _duo()
	var pulses := []
	d.pulse.connect(func(_pid, second): pulses.append(second))
	d.activate("a", true)
	d.tick(2)
	d.tick(60)
	check_eq(pulses, range(1, 61))
	check_eq(d.owner, "")
	check_eq(d.players.a.cool, 120.0)
	check_eq(d.players.b.charge, 100.0)


func test_effect_schedule() -> void:
	var effects := preload("res://scripts/combat/territory_effects.gd")
	var counts := {}
	var relics := []
	for t in range(61):
		for lineage in ["crianca", "mendigo", "clt", "taroba", "peludinho", "mariapolus", "ratao"]:
			var events := effects.events(lineage, t)
			for key in events:
				counts[key] = counts.get(key, 0) + 1
			if events.has("relic"):
				relics.append(events.relic)
	check_eq(relics, effects.RELICS)
	check_eq(counts.trumpet, 7)
	check_eq(counts.revive_hearts, 6)
	check_eq(counts.radial, 30)
	check_eq(counts.swords, 4)
	check_eq(counts.form, 6)
	check_eq(effects.events("peludinho", 20).form, "sapo")
	check_eq(effects.events("peludinho", 20).bonus_form, "lobisomem")
	check_eq(effects.infernal_damage(0.1, 30, 100, false), 3.0)
	check_eq(effects.infernal_damage(0.1, 30, 100, true), 10.0)
	check(not effects.execute(20, 100, true), "limite de execução")
	check(not effects.execute(10, 100, false), "executou chefe")
	check(effects.execute(19, 100, true), "falha na execução")


func test_registration_refreshes_rules_without_reset() -> void:
	var d := _duo()
	d.register("a", 9, true)
	check(not d.activate("a", true), "nível antigo")
	d.register("a", 25, false)
	check(not d.activate("a", true), "desbloqueio antigo")
	d.register("a", 25, true)
	check(d.activate("a", true), "carga perdida")
	d.clear_room()
	d.damage("a", 35, 1)
	d.register("a", 50, true)
	check_eq(d.players.a.charge, 35.0)
	check_eq(d.players.a.cool, 97.5)
	check_eq(d.players.a.fatigue, 20.0)


func _dispute() -> Territory:
	var d := _duo()
	d.activate("a", true)
	d.tick(2)
	d.tick(17)
	d.activate("b", true)
	return d


func test_room_refunds_only_the_challenger() -> void:
	var d := _dispute()
	var signals := []
	d.penalty.connect(func(pid, lost): signals.append([pid, lost]))
	d.clear_room()
	d.clear_room()
	check_eq(signals, [["a", false]])
	check_eq(d.players.b.charge, 100.0)
	check_eq(d.players.b.cool, 0.0)
	check_eq(d.players.b.fatigue, 0.0)
	check(d.activate("b", true), "desafiante punido")


func test_owner_leaves_intro_or_active_room() -> void:
	for seconds in [1.0, 2.0]:
		var d := _duo()
		d.activate("a", true)
		d.tick(seconds)
		d.player_left("a")
		d.tick(3)
		d.player_left("a")
		d.damage("a", 50, 1)
		d.register("a", 10, true)
		check_eq(d.owner, "")
		check(not d.frozen(), "introdução pendente")
		check_eq(d.players.a.charge, 0.0)
		check_eq(d.players.a.fatigue, 17.0)
		check_eq(d.players.a.cool, 117.0)


func test_owner_leaves_clash() -> void:
	var d := _dispute()
	d.player_left("a")
	check_eq(d.owner, "b")
	check_eq(d.left, 60.0)
	check(not d.frozen(), "disputa pendente")
	d.register("a", 10, true)
	check_eq(d.players.a.cool, 120.0)
	check_eq(d.players.a.fatigue, 20.0)
	check_eq(d.players.a.charge, 0.0)


func test_challenger_leaves_clash() -> void:
	var d := _dispute()
	d.player_left("b")
	check_eq(d.owner, "a")
	check_eq(d.left, 43.0)
	check_eq(d.challenger, "")
	d.register("b", 50, true)
	check_eq(d.players.b.cool, 60.0)
	check_eq(d.players.b.fatigue, 20.0)
	check_eq(d.players.b.charge, 0.0)
	d.tick(1)
	check_eq(d.left, 42.0)


func test_taps_use_independent_sliding_windows() -> void:
	var d := _dispute()
	d.tick(0.95)
	for i in 30:
		d.tap("a", d.round_id)
	d.tick(0.10)
	d.tap("a", d.round_id)
	d.tap("b", d.round_id)
	check_eq(d.taps.a, 15)
	check_eq(d.taps.b, 1)
	d.tick(0.90)
	d.tap("a", d.round_id)
	check_eq(d.taps.a, 16)
	d.clear_room()
	d.register("c", 10, true)
	d.damage("c", 100, 1)
	d.activate("c", true)
	d.tick(2)
	d.activate("b", true)
	d.tap("b", d.round_id - 1)
	d.tap("b", d.round_id)
	check_eq(d.taps.b, 1)


func test_boss_threshold_and_defeat() -> void:
	var d := _duo()
	check(d.register_boss("boss", 20), "chefe")
	check(not d.boss_health(26, 100), "cedo demais")
	check(d.boss_health(25, 100), "limiar")
	d.tick(2)
	check_eq(d.owner, "boss")
	d.activate("a", true)
	d.tap("a", d.round_id)
	d.tick(5)
	check_eq(d.owner, "a")
	check_eq(d.boss_stun, 5.0)
	check_eq(d.players.boss.fatigue, 20.0)
	d.tick(5)
	check_eq(d.boss_stun, 0.0)
	check_eq(d.players.boss.fatigue, 15.0)
	d.clear_room()
	d.tick(150)
	check(not d.register_boss("boss", 20), "cadastro repetido")
	check(not d.boss_health(20, 100), "segunda tentativa")
	d.end_battle()
	check(d.register_boss("boss", 20), "nova batalha")
	check(d.boss_health(10, 100), "queda abaixo do limiar")


func test_boss_answers_first_activation_once() -> void:
	var d := _duo()
	d.register_boss("boss", 20)
	d.activate("a", true)
	d.tick(2)
	check_eq(d.challenger, "boss")
	check_eq(d.clash, 5.0)
	d.tick(5)
	check_eq(d.owner, "a")
	check_eq(d.boss_stun, 5.0)
	d.clear_room()
	d.activate("b", true)
	d.tick(2)
	check_eq(d.challenger, "")
	check(not d.boss_health(5, 100), "chefe repetiu")
