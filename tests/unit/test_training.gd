extends TestCase
## Campo de treino: alvos, números ao vivo e a ficha intacta na saída.

var _seq := 0
var _world := ModuleRegistry.get_module("world")
var _combat := ModuleRegistry.get_module("combat")
var _character := ModuleRegistry.get_module("character")


func _t() -> Training:
	return _combat.training


func _send(pid: String, action: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, _seq, payload), pid)


func _hero() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	return pid


func _dummy() -> Vector2:
	for prop: Dictionary in _world.map.props:
		if prop.art == "boneco_treino":
			return Vector2(prop.cell.x * VillageMap.TILE + 8, (prop.cell.y + prop.size.y) * VillageMap.TILE - 8)
	return Vector2.INF


func _village() -> String:
	var pid := _hero()
	_world.enter_village(pid, "ardor", 5)
	_combat.tick(0.0)
	_world.actor(pid).position = _dummy()
	return pid


func _enter(target := "boneco_comum") -> String:
	var pid := _village()
	check(_send(pid, "combat.train", {"target": target}).ok, "não abriu o treino")
	_combat.tick(0.0)
	return pid


func _foe() -> Dictionary:
	return _combat.enemies.get(_t()._foe, {})


## Fica ao lado do alvo e segura o ataque.
func _fight(pid: String, seconds: float) -> void:
	_send(pid, "combat.attack", {"hold": true})
	for i in roundi(seconds / 0.05):
		if not _foe().is_empty():
			_world.actor(pid).position = _foe().pos + Vector2(0, 16)
		_combat.tick(0.05)
	_send(pid, "combat.attack", {"hold": false})


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)
	_character.unload_all()


func _blow(more := {}) -> Dictionary:
	return {"raw": 6.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espadas", "arm": "espada"}.merged(more, true)


func test_only_a_dummy_opens_the_field() -> void:
	var pid := _village()
	_world.actor(pid).position = VillageMap.center_of(_world.map.spawn)
	check_eq(_send(pid, "combat.train", {"target": "boneco_comum"}).get("error"), "too_far")
	_world.actor(pid).position = _dummy()
	check_eq(_send(pid, "combat.train", {"target": "slime"}).get("error"), "unknown_target")
	check_eq(_send(pid, "combat.train", {"target": "renato"}).get("error"), "not_conquered", "chefe nunca vencido")
	check_eq(_send(pid, "combat.train_reset").get("error"), "not_training")
	check_eq(_send(pid, "combat.train_leave").get("error"), "not_training")
	check(_send(pid, "combat.train", {"target": "boneco_movel"}).ok, "boneco")
	check(_t().on(), "não chegou ao campo")
	_combat.tick(0.0)
	check_eq(_foe().type, "boneco_movel")
	check(_world.map.crates.is_empty() and _world.map.exits.has("retorno"), "campo com caixa ou sem saída")
	_leave()
	check(not _t().on(), "treino sem mapa")


func test_every_target_enters_and_restarts() -> void:
	var pid := _village()
	for trip in DataRegistry.list_defs("expeditions"):
		if trip.id != Training.FIELD:
			_character.sheet(pid).journal.get_or_add("expeditions", {})[trip.id] = 1
	var all := Training.targets(pid)
	check_eq(all.size(), 5 + DataRegistry.list_ids("expeditions").size() - 1)
	for t: Dictionary in all:
		check(t.open, t.id + " fechado")
		check(_send(pid, "combat.train", {"target": t.id}).ok, t.id)
		_combat.tick(0.0)
		check_eq(_foe().get("type"), t.id)
		_fight(pid, 3.0)
		check(not _combat.player(pid).down, "caiu com " + t.id)
		check(_t().row(pid).damage > 0, "sem dano em " + t.id)
		check(_send(pid, "combat.train_reset").ok, "reiniciar")
		check_eq(_t().row(pid).damage, 0, "não zerou")
		check(_foe().hp == _foe().max_hp and _combat.enemies.size() == 1, "alvo não voltou inteiro")
	_leave()


func test_numbers_add_up() -> void:
	var pid := _enter()
	var e := _foe()
	_t().attacked(pid, true)
	_combat.strike(e, pid, _blow())
	_t()._clock += 1.0
	_t().attacked(pid, true)  # erra
	_t()._clock += 0.5
	_t().attacked(pid, true)
	_combat.strike(e, pid, _blow({"crit": true, "raw": 10.0, "element": "fogo"}))
	_t()._clock += 60.0  # descanso: não conta como combate
	_combat.strike(e, pid, _blow({"raw": 4.0}))
	var r := Training.report(_t().view(pid))
	check_eq(r.damage, 20)
	check_eq(r.best_hit, 10)
	check_eq(r.crits, 1)
	check_eq(roundi(r.crit_pct), 33)
	check_eq(r.best_combo, 2)
	check_eq(r.elemental, 10)
	check(absf(r.time - 1.5) < 0.01, "tempo %s" % r.time)
	check(absf(r.dps - 20 / 1.5) < 0.01, "dano por segundo %s" % r.dps)
	check(absf(r.pace - 2.0) < 0.01, "ritmo %s" % r.pace)
	check_eq(roundi(r.aim_pct), 67)
	_combat.heal(pid, 2.0)
	check(_t().row(pid).healed > 0.0, "cura com a vida cheia não contou")
	_leave()


func test_shots_in_the_air_are_not_misses() -> void:
	var pid := _enter()
	_t().attacked(pid, true)
	_combat.shoot(pid, _combat.weapon(pid).merged({"speed": 100, "range": 200, "area": 0}, true), Vector2.ZERO, Vector2.RIGHT, "", 1.0)
	_t().attack_done()
	check_eq(_t().view(pid).aimed, 0, "tiro no ar contou")
	_combat.shots.clear()
	check_eq(_t().view(pid).aimed, 1, "tiro perdido não contou")
	_leave()


func test_dummies_never_fall_and_armor_holds() -> void:
	var pid := _enter()
	var amounts := {}
	for id: String in Training.DUMMIES:
		_send(pid, "combat.train", {"target": id})
		var e := _foe()
		_combat.strike(e, pid, _blow({"raw": 100.0}))
		amounts[id] = _t().row(pid).damage
		_combat.strike(e, pid, _blow({"raw": 99999.0}))
		check(e.hp >= 1 and e.state != _combat.State.DEFEATED, id + " caiu")
		_combat.tick(0.05)
		check_eq(e.hp, e.max_hp, id + " não se consertou")
	check_eq(amounts.boneco_comum, 100)
	check_eq(amounts.boneco_blindado, 60)
	var e := _foe()
	var seen := {}
	for i in 200:
		_combat.tick(0.05)
		seen[signf(e.dir.x)] = true
		check(absf(e.pos.x - e.home.x) < Training.WALK + 8.0, "fugiu do lugar")
	check_eq(seen.size(), 2, "o móvel não voltou")
	_leave()


func test_nothing_is_spent_or_won() -> void:
	var pid := _village()
	var sheet: Dictionary = _character.sheet(pid)
	_combat.loadout(pid)
	ModuleRegistry.get_module("alchemy").potions(pid)
	_world.store_locations()
	var before := JSON.stringify(sheet)
	_send(pid, "combat.train", {"target": "espadachim_da_bruma"})
	_combat.tick(0.0)
	var wear := JSON.stringify(_combat.held(pid))
	_fight(pid, 4.0)
	check_eq(JSON.stringify(_combat.held(pid)), wear, "a arma gastou")
	_combat.strike(_foe(), pid, _blow({"raw": 99999.0}))
	check_eq(_foe().state, _combat.State.DEFEATED)
	var live: Dictionary = _character.sheet(pid)
	check_eq(int(live.progression.xp), int(JSON.parse_string(before).progression.xp), "experiência")
	for i in 50:
		_combat.tick(0.05)
	check_eq(_foe().state == _combat.State.DEFEATED, false, "o alvo não voltou")
	# Mudanças de propósito: a ficha antiga volta e é ela que vai para o disco.
	live.progression.xp = 9999
	live["marca"] = true
	check(not _t().saved(pid).has("marca"), "salvaria a ficha do treino")
	_combat.chronicle.flush()
	check(_send(pid, "combat.train_leave").ok, "sair")
	_combat.tick(0.0)
	check_eq(_world.map.area, "vila")
	check(_world.interrupted.is_empty(), "virou expedição interrompida")
	check_eq(JSON.stringify(_character.sheet(pid)), before, "a ficha mudou")
	check(_combat.chronicle.of(pid).feats.get("max_hit", 0) == 0, "o treino virou feito")
	_leave()


func test_falling_gets_back_up() -> void:
	var pid := _enter("espadachim_da_bruma")
	_combat.player(pid).merge({"hp": 1.0, "shield": 0.0, "grace": 0.0}, true)
	for i in 40:
		_combat.player(pid).grace = 0.0
		_combat._hurt_player(pid, 1, 50.0, "")
	check(not _combat.player(pid).down and _combat.player(pid).hp > 0.0, "caiu no treino")
	_leave()


func test_every_way_out_restores() -> void:
	for way: String in ["portal", "abandonar", "sair do mundo", "sair da sala"]:
		var pid := _enter()
		_character.sheet(pid)["marca"] = true
		match way:
			"portal":
				_world.actor(pid).position = VillageMap.center_of(_world.map.exits.retorno)
				check(_send(pid, "world.travel", {"to": "retorno"}).ok, way)
			"abandonar":
				check(_send(pid, "world.abandon", {"seed": _world.map_seed}).ok, way)
			"sair do mundo":
				_world.leave()
			"sair da sala":
				_world.remove_actor(pid)
		check(not _character.sheet(pid).has("marca"), "ficou com a ficha do treino: " + way)
		_leave()


func test_pair_trains_together() -> void:
	var host := _village()
	var friend := _hero()
	_world.add_actor(friend)
	_combat.tick(0.0)
	_world.actor(friend).position = _dummy()
	var me := GameSession.local_player_id
	GameSession.local_player_id = host
	check_eq(_send(friend, "combat.train", {"target": "boneco_comum"}).get("error"), "host_only")
	check(_send(host, "combat.train", {"target": "boneco_comum"}).ok, "anfitrião")
	_combat.tick(0.0)
	check(_t().holds(host) and _t().holds(friend), "ficha sem cópia")
	check(_send(friend, "combat.train", {"target": "boneco_blindado"}).ok, "o amigo troca o alvo")
	_combat.strike(_foe(), friend, _blow())
	var state: Dictionary = bytes_to_var(var_to_bytes(_combat.net_state()))
	var asked := Training.report(_t().view(friend))
	_t().net_apply(state.training)
	check_eq(_t().target, "boneco_blindado")
	check_eq(Training.report(_t().view(friend)), asked, "números pela rede")
	GameSession.local_player_id = me
	_leave()


func test_scene_shows_the_field() -> void:
	var me := GameSession.local_player_id
	var pid := _village()
	GameSession.local_player_id = pid
	GameSession._last_seq.clear()
	var save := ModuleRegistry.get_module("save")
	save.campaign = {"seed": 5, "participants": []}
	_character.sheet(pid).progression["combat_class"] = ""  # sem a primeira escolha de classe
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	scene._process(0.016)
	_seq = 1000000  # acima do que o jogador local já gastou na suíte
	_world.actor(pid).position = _dummy()
	check_eq(scene._target().get("id"), "treino")
	var touch := Shortcuts.touch
	Shortcuts.touch = true
	for id: String in ["treino", "alvo"]:
		scene._quick.hide()
		scene._refresh_action({"id": id, "label": "Trocar"}, 1.0)
		check(scene._quick.visible and scene._action.action == "attack", "no celular falta o botão: " + id)
	Shortcuts.touch = touch
	scene.interact()
	check(scene.inventory is TrainingPanel, "o boneco não abriu o treino")
	for tab: String in scene.inventory.tabs:
		scene.inventory.show_tab(tab)
	scene.inventory.close()
	var hud := TrainingHud.new()
	check_eq(_send(pid, "combat.train", {"target": "boneco_comum"}).get("error", ""), "")
	_combat.tick(0.0)
	hud.refresh(_t(), pid, false)
	check(hud.visible, "painel escondido")
	for l: Label in hud._values + [hud._title]:
		check(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x <= l.size.x, "não cabe: " + l.text)
	hud.refresh(_t(), pid, true)
	check(not hud.visible, "painel por cima da janela")
	hud.free()
	var panel := TrainingPanel.open()
	check_eq(panel.tabs.keys()[0], "Treino")
	check_eq(panel._session_rows().size(), 3)
	panel.free()
	check_eq(TrainingHud.hearts(25.0), "12,5")
	check_eq(TrainingHud.hearts(24.0), "12")
	scene.free()
	GameSession.local_player_id = me
	_leave()
