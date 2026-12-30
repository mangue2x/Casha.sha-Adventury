extends TestCase
## Módulo 06: queda, reanimação, espectador e derrota coletiva no cooperativo.

const STEP := 0.05
const CALM := 320

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(lineage: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	return pid


## Dupla nos arredores, lado a lado e sem criaturas: [quem ajuda, quem cai].
func _pair(helper := "clt", other := "clt") -> Array:
	var a := _hero(helper)
	var b := _hero(other)
	_mod("world").enter_village(a, "ardor", 5)
	_mod("world").travel_to("arredores")
	_join(a, b)
	return [a, b]


func _join(near: String, pid: String) -> void:
	_mod("world").add_actor(pid)
	_mod("world").actor(pid).position = _pos(near)
	_mod("combat").tick(0.0)
	_mod("combat").enemies.clear()
	DownedSystem.rules().calm_px = 0  # sem criaturas no teste, a contagem corre assim mesmo


func _leave() -> void:
	DownedSystem.rules().calm_px = CALM
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		_mod("world").tick(STEP)
		_mod("combat").tick(STEP)
		_mod("pets").tick(STEP)


func _p(pid: String) -> Dictionary:
	return _mod("combat").player(pid)


func _pos(pid: String) -> Vector2:
	return _mod("world").actor(pid).position


func _drop(pid: String) -> void:
	_p(pid).grace = 0.0
	_mod("combat")._hurt_player(pid, 1, 1.0e6, "")
	check(_p(pid).down, "deveria ter caído")


func _hold(pid: String, held := true) -> Dictionary:
	return _send(pid, "combat.help", {"hold": held})


func _facts(type: String) -> Array:
	return _mod("combat").events.filter(func(e: Dictionary) -> bool: return e.type == type)


# --- Caído


func test_hearts_round_up_with_a_minimum() -> void:
	check_eq(DownedSystem.hp_after(20, 30), 6.0, "10 corações: 3")
	check_eq(DownedSystem.hp_after(14, 30), 6.0, "7 corações: 2,1 sobe para 3")
	check_eq(DownedSystem.hp_after(4, 30), 2.0, "nunca menos de um coração")
	check_eq(DownedSystem.hp_after(1, 30), 1.0, "nem mais do que o máximo")


func test_fallen_only_crawls() -> void:
	var ids := _pair()
	var pid: String = ids[1]
	_send(pid, "combat.attack", {"hold": true})
	_drop(pid)
	_run(0.1)
	check(not _p(pid).attacking, "continuou atacando")
	_send(pid, "combat.attack", {"hold": true})
	check(not _p(pid).attacking, "atacou caído")
	for type: String in ["combat.swap", "combat.power", "combat.weapon_skill", "world.dodge"]:
		check_eq(_send(pid, type).get("error"), "down", type)
	check_eq(_send(pid, "combat.equip", {"weapon": "espada", "slot": 0}).get("error"), "down")
	_mod("combat").heal(pid, 10.0)
	check_eq(_p(pid).hp, 0.0, "cura comum não levanta")
	# Rasteja a 15% do passo: compara com o aliado andando na mesma direção.
	var from := [_pos(ids[0]), _pos(pid)]
	for id: String in ids:
		_mod("world").actor(id).speed_factor = 1.0
		_mod("world").actor(id).boost = 1.0
		_send(id, "world.input", {"dir": [-1, 0], "run": id == pid})
	_run(0.5)
	var walked: float = from[0].distance_to(_pos(ids[0]))
	check(walked > 20.0, "caminho bloqueado no teste")
	check(absf(from[1].distance_to(_pos(pid)) - walked * 0.15) < 0.01, "rastejou %f de %f" % [from[1].distance_to(_pos(pid)), walked])
	check(_send(pid, "combat.signal", {"kind": "socorro"}).ok, "não pediu ajuda")
	check(_p(pid).call_left > 0.0, "sem animação de pedido")
	check_eq(_send(pid, "combat.signal", {"kind": "socorro"}).get("error"), "cooldown")
	check_eq(_send(ids[0], "combat.signal", {"kind": "xingar"}).get("error"), "unknown_signal")
	_leave()


# --- Reanimação


func test_common_revive_takes_eight_seconds() -> void:
	var ids := _pair()
	_drop(ids[1])
	check_eq(_mod("combat").downed.help_time(ids[0]), 8.0)
	check(_hold(ids[0]).ok, "não começou")
	_run(7.8)
	check(_p(ids[1]).down, "cedo demais")
	_run(0.3)
	var p := _p(ids[1])
	check(not p.down, "não levantou")
	check_eq([p.hp, p.shield], [DownedSystem.hp_after(p.max_hp, 40), 0.0])
	check(p.grace > 1.3 and p.grace <= 1.5, "1,5 s de invulnerabilidade: %f" % p.grace)
	check(not _p(ids[0]).helping, "continuou ajoelhado")
	check_eq(_mod("combat").downed.tally.of(ids[0]).revives, 1)
	_leave()


func test_healer_takes_four() -> void:
	var ids := _pair("mariapolus")
	_drop(ids[1])
	check_eq(_mod("combat").downed.help_time(ids[0]), 4.0)
	_hold(ids[0])
	_run(4.1)
	var p := _p(ids[1])
	check(not p.down, "não levantou em 4 s")
	check_eq([p.hp, p.shield], [DownedSystem.hp_after(p.max_hp, 40), 0.0])
	check(p.grace > 1.3 and p.grace <= 1.5, "1,5 s de invulnerabilidade")
	# Uma classe que cura vale o mesmo, e com a linhagem não soma.
	var guard: Dictionary = DataRegistry.get_def("combat_classes", "guardiao")
	if guard.is_empty():
		guard = DataRegistry.list_defs("combat_classes")[0]
	for id: String in ids:
		_mod("character").sheet(id).progression["combat_class"] = guard.id
	check_eq(_mod("combat").downed.help_time(ids[1]), 8.0)
	guard["healer"] = true
	check_eq([_mod("combat").downed.help_time(ids[0]), _mod("combat").downed.help_time(ids[1])], [4.0, 4.0])
	guard.erase("healer")
	_leave()


func test_interruptions_reset_progress() -> void:
	var ids := _pair()
	var a: String = ids[0]
	_drop(ids[1])
	var breaks := {
		"soltar": func() -> void: _hold(a, false),
		"dano": func() -> void:
			_p(a).grace = 0.0
			_p(a).hp = 1.0e6
			for i in 40:  # um golpe pode ser bloqueado
				_p(a).grace = 0.0
				_mod("combat")._hurt_player(a, 1, 4.0, ""),
		"esquiva": func() -> void:
			_mod("world").actor(a).dodge_cooldown = 0.0
			_send(a, "world.dodge"),
		"ataque": func() -> void: _send(a, "combat.attack", {"hold": true}),
		"distância": func() -> void: _mod("world").actor(a).position += Vector2(14, 0),
	}
	for cause: String in breaks:
		_send(a, "combat.attack", {"hold": false})
		_run(0.3)
		_mod("world").actor(a).position = _pos(ids[1])
		check(_hold(a).ok, "não começou: " + cause)
		_run(3.0)
		check(_p(a).help_time > 2.9, "sem progresso: " + cause)
		breaks[cause].call()
		_mod("combat").tick(0.0)
		check_eq([_p(a).helping, _p(a).help_time], [false, 0.0], cause)
	check(_p(ids[1]).down, "levantou com a reanimação interrompida")
	_mod("world").actor(a).position = _pos(ids[1])
	_run(0.3)
	_hold(a)
	_p(a).hp = 1.0
	_drop(a)
	check(not _p(a).helping, "caído continuou ajudando")
	_leave()


func test_revive_never_counts_twice() -> void:
	var ids := _pair()
	var third := _hero("mariapolus")
	_join(ids[0], third)
	_drop(ids[1])
	_hold(ids[0])
	check_eq(_hold(third).get("error"), "busy", "um por vez")
	_run(8.1)
	var hp: float = _p(ids[1]).hp
	check(not _mod("combat").downed.rise(ids[1], third), "levantou de novo quem já está de pé")
	check_eq([_p(ids[1]).hp, _mod("combat").downed.tally.of(third).revives], [hp, 0])
	check_eq(_hold(ids[0]).get("error"), "too_far", "não há ninguém caído")
	_leave()


# --- Resgate


func test_rescue_clock_pauses_then_becomes_spectator() -> void:
	var ids := _pair()
	_drop(ids[1])
	_run(10.0)
	check(absf(_p(ids[1]).rescue_left - 35.0) < 0.2, "contagem: %f" % _p(ids[1]).rescue_left)
	_hold(ids[0])
	_run(5.0)
	check(absf(_p(ids[1]).rescue_left - 35.0) < 0.2, "a contagem não parou")
	_hold(ids[0], false)
	_run(35.2)
	check(_p(ids[1]).out, "não virou espectador")
	check_eq(_hold(ids[0]).get("error"), "too_far", "espectador só volta num altar")
	_mod("world").actor(ids[0]).position += Vector2(-20, 0)
	_run(0.1)
	check_eq(_pos(ids[1]), _pos(ids[0]), "não acompanha o aliado")
	# Quem sai e volta continua fora de combate.
	_mod("world").remove_actor(ids[1])
	_run(0.1)
	_join(ids[0], ids[1])
	check(_p(ids[1]).down and _p(ids[1]).out, "reconectar levantou o espectador")
	# Na vila, todos voltam inteiros.
	_mod("world").travel_to("vila")
	_run(0.1)
	check(not _p(ids[1]).down and _p(ids[1]).hp == float(_p(ids[1]).max_hp), "a vila não curou")
	_leave()


func test_rescue_clock_waits_while_the_place_is_safe() -> void:
	var ids := _pair()
	DownedSystem.rules().calm_px = CALM
	_drop(ids[1])
	_run(20.0)
	check_eq(_p(ids[1]).rescue_left, 45.0, "a contagem correu sem perigo")
	var c := _mod("combat")
	var e: Dictionary = c.enemies[c.spawn_enemy(DataRegistry.list_ids("enemies")[0], _pos(ids[1]) + Vector2(CALM - 20, 0))]
	check(c.downed._in_danger(ids[1]), "criatura por perto é perigo")
	e.pos = _pos(ids[1]) + Vector2(CALM + 20, 0)
	check(not c.downed._in_danger(ids[1]), "criatura longe não conta")
	e.pos = _pos(ids[1])
	e.state = c.State.DEFEATED
	check(not c.downed._in_danger(ids[1]), "criatura vencida não conta")
	_leave()


func test_spectator_goes_down_the_stairs() -> void:
	var ids := _pair()
	_mod("world").start_expedition("masmorra_fios", 3)
	_mod("combat").tick(0.0)
	_drop(ids[1])
	check(not _mod("world").actor(ids[1]).carried, "caído não é carregado")
	_p(ids[1]).rescue_left = 0.01
	_run(0.1)
	check(_mod("world").actor(ids[1]).carried, "espectador deveria acompanhar")
	_mod("world")._open_floor("masmorra_fios", 2)
	_mod("combat").tick(0.05)
	check(_p(ids[1]).out and _mod("world").actor(ids[1]).frozen, "o andar novo levantou o espectador")
	_leave()


func test_summon_raises_with_healer_values() -> void:
	var ids := _pair("mariapolus")
	_drop(ids[1])
	check(_send(ids[0], "combat.power").ok, "sem poder")
	_run(0.1)
	var p := _p(ids[1])
	check(not p.down, "a Invocação não levantou")
	check(p.hp >= DownedSystem.hp_after(p.max_hp, 40) and p.grace > 1.3, "recuperação menor que a normal")
	_leave()


# --- Derrota coletiva


func test_everyone_down_ends_the_expedition() -> void:
	var ids := _pair()
	_mod("world").start_expedition("masmorra_fios", 3)
	_mod("combat").tick(0.0)
	_mod("combat").downed.tally.hit(ids[0], 40.0)
	_drop(ids[0])
	_run(1.0)
	_drop(ids[1])
	_run(1.0)
	check_eq(_mod("world").map.area, "masmorra", "não deu tempo de ver a queda")
	_run(1.2)
	check_eq(_mod("world").map.area, "vila")
	var defeat: Dictionary = _mod("world").interrupted.get("defeat", {})
	check_eq([defeat.get("total", {}).get("damage"), defeat.get("total", {}).get("falls")], [40.0, 2])
	check_eq(defeat.get("players", []).size(), 2)
	var panel := DefeatPanel.open(_mod("world").interrupted)
	var texts := panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	for wanted: String in ["O grupo caiu", "Tempo de sobrevivência", "Inimigos derrotados", "Dano causado", "40", "Cura em corações", "Reanimações"]:
		check(wanted in texts, "a tela de derrota não mostra " + wanted)
	check(texts.any(func(t: String) -> bool: return t.contains("andar 1 de 3")), "sem o andar alcançado")
	check_eq(panel.find_children("*", "TextureRect", true, false).size(), 3, "nota do grupo e de cada um")
	panel.free()
	check(not _p(ids[0]).down and not _p(ids[1]).down, "alguém ficou no chão")
	_leave()


func test_alone_keeps_the_old_defeat() -> void:
	var pid := _hero("clt")
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_mod("combat").tick(0.0)
	_drop(pid)
	_run(50.0)
	check(_p(pid).down and not _p(pid).out, "sozinho não há espectador")
	check(_send(pid, "combat.recover").ok, "não voltou")
	_leave()


# --- Rede


func test_client_receives_every_field() -> void:
	var ids := _pair()
	var combat := _mod("combat")
	_drop(ids[1])
	_send(ids[1], "combat.signal", {"kind": "socorro"})
	_hold(ids[0])
	_run(1.0)
	var before := {}
	for pid: String in ids:
		before[pid] = _p(pid).duplicate()
	combat.net_apply(bytes_to_var(var_to_bytes(combat.net_state())))
	for pid: String in ids:
		for key: String in ["down", "helping", "help_time"] + DownedSystem.NET_FIELDS:
			check_eq(_p(pid)[key], before[pid][key], key)
	check_eq(combat.downed.helper_of(ids[1]), ids[0])
	combat.net_advance(0.5)
	check(absf(_p(ids[0]).help_time - 1.5) < 0.01, "a barra não corre no cliente")
	check_eq(_p(ids[1]).rescue_left, before[ids[1]].rescue_left, "a contagem andou durante a ajuda")
	_leave()


# --- Tela


func test_every_look_has_the_seven_body_animations() -> void:
	for lineage: String in DataRegistry.list_ids("lineages"):
		var frames := SpriteFrames.new()
		DownedFrames.add(frames, CharacterComposer.base_sheet(_mod("character").sheet(_hero(lineage)).identity))
		for anim: String in {"queda": 10, "respira": 8, "rasteja": 8, "ajuda": 6, "ajoelha": 6, "reanima": 12, "levanta": 8}:
			var name := DownedFrames.PREFIX + anim
			check_eq(frames.get_frame_count(name), {"queda": 10, "respira": 8, "rasteja": 8, "ajuda": 6, "ajoelha": 6, "reanima": 12, "levanta": 8}[anim], name)
			var img: Image = Hd.cell(frames.get_frame_texture(name, 0))
			check(img.get_used_rect().end.y == DownedFrames.PX, "%s de %s não toca o chão" % [anim, lineage])
	_mod("character").unload_all()


func test_effect_sheets_have_the_asked_frames() -> void:
	for info: Array in [[DownedView.HEAL, 12, 32], [DownedView.RAISE, 16, 48], [DownedView.SHIELD, 8, 32]]:
		check_eq(info[0].get_width(), info[1] * info[2])


func test_card_and_minimap_follow_the_state() -> void:
	var ids := _pair("mariapolus", "ratao")
	var hud := DownedHud.new()
	hud._pid = ids[0]
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.refresh(0.1)
	check(not hud.visible, "cartão sem ninguém caído")
	_drop(ids[1])
	hud.refresh(0.1)
	check(hud.visible and hud._title.text == "ALIADO CAÍDO!" and hud._clock.text == "0:45", "cartão: %s %s" % [hud._title.text, hud._clock.text])
	check_eq(MapMarkers.people(ids[0])[0].kind, "caido")
	check(not MapMarkers.people(ids[0])[0].urgent, "destaque cedo demais")
	_hold(ids[0])
	_run(2.5)
	hud.refresh(0.1)
	check_eq(hud._amount.text, "2,5 / 4 s")
	check(hud._bar.visible and absf(hud._bar.size.x / hud._back.size.x - 0.625) < 0.02, "barra")
	_hold(ids[0], false)
	_p(ids[1]).rescue_left = 9.0
	check(MapMarkers.people(ids[0])[0].urgent, "sem destaque na reta final")
	hud._pid = ids[1]
	hud.refresh(0.1)
	check_eq(hud._title.text, "VOCÊ CAIU!")
	_p(ids[1]).rescue_left = 0.01
	_run(0.1)
	hud.refresh(0.1)
	check(not hud._card.visible, "espectador não tem contagem")
	check_eq(MapMarkers.people(ids[0]).size(), 1, "espectador no minimapa")
	hud.free()
	_leave()


# --- Altar, pets e sinais


func test_altar_brings_a_spectator_back_once() -> void:
	var ids := _pair()
	var world := _mod("world")
	for number: int in [1, 2, 3]:
		for s in 8:
			for id: String in DataRegistry.list_ids("expeditions"):
				if DataRegistry.get_def("expeditions", id).get("arena", false):
					continue  # arena de missão: uma sala só
				var floor_map := DungeonMap.generate_floor("ardor", id, number, s)
				check_eq(floor_map.features.values().filter(func(f: Dictionary) -> bool: return f.kind == "altar").size(), 1, "um altar por andar em " + id)
	world.start_expedition("masmorra_fios", 3)
	_mod("combat").tick(0.0)
	var cell: Vector2i = world.map.features.keys().filter(func(c: Vector2i) -> bool: return world.map.features[c].kind == "altar")[0]
	for other: Vector2i in world.map.features.keys():
		if other != cell:
			world.map.features.erase(other)  # o andar é sorteado: nada mais ao alcance do altar
	world.actor(ids[0]).position = VillageMap.center_of(cell)
	check(world.near_feature(ids[0]).get("kind", "") != "altar", "altar sem ninguém para salvar")
	_drop(ids[1])
	_p(ids[1]).rescue_left = 0.01
	_run(0.1)
	check(_p(ids[1]).out, "deveria ser espectador")
	check_eq(world.near_feature(ids[0]).get("kind", ""), "altar")
	check_eq(MapMarkers.FEATURES.has("altar"), true)
	check(_send(ids[0], "combat.use").ok, "altar não funcionou")
	_mod("combat").tick(0.02)
	check(_mod("combat").events.any(func(f: Dictionary) -> bool: return f.type == "revived"), "altar sem a animação da volta")
	var p := _p(ids[1])
	check_eq([p.down, p.out, p.hp], [false, false, DownedSystem.hp_after(p.max_hp, 40)])
	check(not world.actor(ids[1]).frozen, "voltou preso")
	_drop(ids[1])
	check_eq(_send(ids[0], "combat.use").get("error"), "too_far", "altar usado duas vezes")
	_leave()


func test_pet_guards_the_fallen_owner() -> void:
	var ids := _pair()
	var pets := _mod("pets")
	var pet_id: String = DataRegistry.list_ids("pets")[0]
	pets.adopt(ids[1], pet_id)
	_run(0.1)
	pets.out[ids[1]].mode = "ficar"
	_drop(ids[1])
	_run(1.0)
	check_eq(pets.out[ids[1]].state, "alertando")
	check(pets.out[ids[1]].pos.distance_to(_pos(ids[1])) <= 30.0, "o pet se afastou")
	var eid: String = _mod("combat").spawn_enemy("slime", _pos(ids[1]) + Vector2(24, 0))
	_mod("combat").enemies[eid].hp = 100000
	_p(ids[0]).grace = 100.0
	_run(1.5)
	check(_mod("combat").enemies[eid].hp < 100000, "o pet não protegeu o dono")
	_mod("combat").enemies.clear()
	_run(12.0)
	check(_p(ids[1]).down, "pet comum não reanima")
	# Uma habilidade futura, com `revive`, levanta o dono.
	var special: Dictionary = pets.def(pet_id).special
	special["revive"] = true
	pets.entry(ids[1], pet_id).level = 20
	_run(8.2)
	special.erase("revive")
	check(not _p(ids[1]).down, "a habilidade específica deveria reanimar")
	_leave()


func test_spectator_panel_and_signals() -> void:
	var ids := _pair()
	_drop(ids[1])
	_p(ids[1]).rescue_left = 0.01
	_run(0.1)
	var hud := DownedHud.new()
	hud._pid = ids[1]
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.refresh(0.1)
	check(hud.visible and hud._watch.visible and not hud._card.visible, "painel do espectador")
	check_eq(hud._life.maximum, int(_p(ids[0]).max_hp), "vida do aliado")
	for kind: String in DownedHud.SIGNALS:
		_run(1.6)
		check(_send(ids[1], "combat.signal", {"kind": kind}).ok, kind)
		_mod("combat").tick(0.02)
		check(_mod("combat").events.any(func(f: Dictionary) -> bool: return f.type == "signal" and f.kind == kind), "sinal perdido: " + kind)
	hud.free()
	_leave()


## Com cinco, o espectador escolhe quem acompanhar, e quem ajuda alcança o mais perto.
func test_spectator_chooses_whom_to_watch() -> void:
	var ids := _pair()
	for i in 3:
		ids.append(_hero("clt"))
		_join(ids[0], ids[-1])
	for i in ids.size():
		_mod("world").actor(ids[i]).position = _pos(ids[0]) + Vector2(i * 6, 0)
	_drop(ids[1])
	_drop(ids[3])
	check_eq(_mod("combat").downed.ally_near(ids[4]), ids[3], "não é o mais perto")
	check_eq(_send(ids[1], "combat.watch").get("error"), "not_watching")
	_p(ids[1]).out = true
	var seen: Array = [_mod("combat").downed.watched(ids[1])]
	for i in 3:
		check(_send(ids[1], "combat.watch").ok, "não trocou")
		seen.append(_mod("combat").downed.watched(ids[1]))
	check_eq(seen, [ids[0], ids[2], ids[4], ids[0]])
	_send(ids[1], "combat.watch")
	_run(STEP)
	check(_pos(ids[1]).distance_to(_pos(ids[2])) < 1.0, "não foi com quem escolheu")
	_drop(ids[2])
	_run(STEP)
	check_eq(_mod("combat").downed.watched(ids[1]), ids[0], "ficou com quem caiu")
	_leave()
