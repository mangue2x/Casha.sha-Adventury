extends TestCase
## Módulos 06 e 09: os feitos do personagem e a carteira da guilda.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _log() -> AdventurerLog:
	return _mod("combat").chronicle


func _hero(name := "Zefa", lineage := "crianca") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": name, "lineage": lineage}), pid)
	return pid


func _start(pids: Array, mode := "cerveja") -> void:
	_mod("world").enter_village(pids[0], "ardor", 5)
	for pid: String in pids.slice(1):
		_mod("world").add_actor(pid)
	_mod("world").start_expedition("ruinas_fumaca", 7, mode)
	_mod("combat").tick(0.0)


func _leave() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()
	_log().clear()


## Uma criatura com um ponto de vida, pronta para cair.
func _foe(pid: String, type := "slime") -> Dictionary:
	var combat := _mod("combat")
	var e: Dictionary = combat.enemies[combat.spawn_enemy(type, _mod("world").actor(pid).position)]
	e.hp = 1
	return e


func _blow(arm := "") -> Dictionary:
	var out := {"raw": 3.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espadas"}
	if arm != "":
		out["arm"] = arm
	return out


func test_kills_hits_and_favorite_weapon() -> void:
	var pid := _hero()
	_start([pid])
	var combat := _mod("combat")
	for arm: String in ["espada", "espada", "arco"]:
		combat.strike(_foe(pid), pid, _blow(arm))
	combat.strike(_foe(pid), pid, _blow())  # sem arma: conta a vitória, não o golpe
	var kept := _log().of(pid)
	check_eq(kept.feats.foes, 4)
	check_eq(kept.feats.max_combo, 3)
	check(kept.feats.max_hit >= 3, "maior dano %s" % kept.feats.max_hit)
	check_eq(kept.arms, {"espada": 2, "arco": 1})
	check_eq(AdventurerLog.favorite(kept), "espada")
	check(not kept.feats.has("bosses"), "chefe sem chefe")
	_leave()


func test_combo_ends_with_time_or_pain() -> void:
	var pid := _hero()
	_start([pid])
	var foe := _foe(pid)
	foe.hp = 999
	var chronicle := _log()
	chronicle.hit(pid, foe, _blow("espada"), 1)
	chronicle.hit(pid, foe, _blow("espada"), 1)
	chronicle.tick(AdventurerLog.COMBO_S + 0.1)
	chronicle.hit(pid, foe, _blow("espada"), 1)
	check_eq(chronicle.of(pid).feats.max_combo, 2)
	chronicle.hit(pid, foe, _blow("espada"), 1)
	chronicle.break_combo(pid)
	chronicle.hit(pid, foe, _blow("espada"), 1)
	check_eq(chronicle.of(pid).feats.max_combo, 2, "o dano não quebrou o combo")
	_leave()


func test_healing_counts_what_came_back() -> void:
	var pid := _hero()
	var other := _hero("Tonho")
	_start([pid, other])
	var combat := _mod("combat")
	var p: Dictionary = combat.player(other)
	p.hp = p.max_hp - 1.0
	combat.heal(other, 50.0, pid)
	combat.heal(other, 50.0, pid)  # já estava cheio
	check_eq(_log().of(pid).feats.healed, 1)
	check(not _log().of(other).feats.has("healed"), "a cura ficou com quem recebeu")
	_leave()


func test_reviving_counts_for_who_helped() -> void:
	var pid := _hero()
	var other := _hero("Tonho")
	_start([pid, other])
	var downed: DownedSystem = _mod("combat").downed
	downed.fall(other)
	check(downed.rise(other, pid), "não levantou")
	check(not downed.rise(other, pid), "levantou de novo")
	downed.fall(other)
	check(downed.rise(other), "o altar não levantou")  # sem ninguém ajudando
	check_eq(_log().of(pid).feats.revived, 1)
	check(not _log().of(other).feats.has("revived"), "contou para quem caiu")
	_leave()


func test_a_fraction_waits_for_a_whole() -> void:
	var pid := _hero()
	for i in 5:
		_log().add(pid, "healed", 0.5)
		_log().flush()
	check_eq(_log().of(pid).feats.healed, 2)
	_leave()


func test_coins_from_a_friend_are_not_earned() -> void:
	var pid := _hero()
	_mod("character").add_coins(pid, 30)
	_mod("character").add_coins(pid, 500, false)
	check_eq(int(_mod("character").sheet(pid).progression.coins), 530)
	check_eq(_log().of(pid).feats.coins, 30)
	_leave()


func test_won_and_abandoned_trips() -> void:
	var pid := _hero()
	_start([pid])
	_mod("combat").run.finish(pid, "ruinas_fumaca")
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_start([pid], "destilado")
	_mod("world").travel_to("vila")
	_mod("combat").tick(0.0)
	var kept := _log().of(pid)
	check_eq(kept.trips.size(), 2)
	check_eq([kept.trips[0].done, kept.trips[0].mode], [false, "destilado"])
	check(kept.trips[1].done and kept.trips[1].rank in DifficultyManager.RANKS, str(kept.trips[1]))
	check_eq([kept.feats.trips, kept.feats.trips_done], [2, 1])
	check(not kept.feats.has("coop_wins"), "dupla de um")
	_leave()


func test_history_keeps_the_last_twenty() -> void:
	var pid := _hero()
	for i in AdventurerLog.TRIPS + 3:
		_start([pid])
		_mod("world").travel_to("vila")
		_mod("combat").tick(0.0)
	check_eq(_log().of(pid).trips.size(), AdventurerLog.TRIPS)
	_leave()


func test_both_players_get_a_win_together() -> void:
	var pid := _hero()
	var other := _hero("Tonho")
	_start([pid, other])
	for who: String in [pid, other]:
		_mod("combat").run.finish(who, "ruinas_fumaca")
	for who: String in [pid, other]:
		var kept := _log().of(who)
		check_eq(kept.feats.coop_wins, 1)
		check_eq([kept.trips.size(), kept.trips[0].party], [1, 2])
	_leave()


## Fichas de antes do perfil começam com o que já sabiam, e lixo não derruba nada.
func test_old_and_broken_sheets() -> void:
	var pid := _hero()
	var sheet: Dictionary = _mod("character").sheet(pid)
	sheet.erase("chronicle")
	sheet.journal["expeditions"] = {"ruinas_antigas": 2.0, "ruinas_fumaca": 1.0}
	_log().clear()
	check_eq(_log().of(pid).feats, {"trips": 3, "trips_done": 3})
	_log().add(pid, "trips_done")
	check_eq(_log().of(pid).feats.trips_done, 4)
	sheet["chronicle"] = {"feats": {"foes": "muitos", "bosses": 2.0}, "arms": [], "trips": [1, {}]}
	check_eq(AdventurerLog.read(sheet), {"feats": {"bosses": 2}, "arms": {}, "trips": [{}]})
	_leave()


## O que passa pelo disco volta igual.
func test_save_round_trip() -> void:
	var pid := _hero()
	_start([pid])
	_mod("combat").strike(_foe(pid), pid, _blow("espada"))
	_mod("combat").run.finish(pid, "ruinas_fumaca")
	var before := _log().of(pid)
	var path := "user://_teste/perfil.json"
	check_eq(SaveManager.write(path, Schema.KIND_PLAYER, _mod("character").sheet(pid)), OK)
	var back := SaveManager.read(path, Schema.KIND_PLAYER)
	check_eq(AdventurerLog.read(back.data).feats, before.feats)
	check_eq(AdventurerLog.read(back.data).trips.size(), 1)
	DirAccess.remove_absolute(path)
	_leave()


## Bronze, prata e ouro pelos feitos; a escolha fica na ficha e só vale com a insígnia.
func test_insignias() -> void:
	var pid := _hero()
	var sheet: Dictionary = _mod("character").sheet(pid)
	var feats := func() -> Dictionary: return _log().of(pid).feats
	check_eq(Insignias.worn(sheet, feats.call()), "")
	check_eq(Insignias.wear(pid, "veterano"), "locked")
	_log().add(pid, "trips_done", 5)
	check_eq(Insignias.owned(feats.call()), {"veterano": 1})
	check_eq(Insignias.worn(sheet, feats.call()), "veterano", "sem escolha, mostra a melhor")
	_log().add(pid, "foes", 1000)
	check_eq(Insignias.worn(sheet, feats.call()), "cacador")
	check_eq(Insignias.title("cacador", 2), "Caçador de prata")
	for bad: Variant in ["forja", "nada", 3, null]:
		check_eq(Insignias.wear(pid, bad), "locked", str(bad))
	var out := GameSession.receive_remote_intent(Intent.make("world.insignia", pid, 2, {"id": "veterano"}), pid)
	check(out.get("ok") == true, str(out))
	check_eq(Insignias.worn(sheet, feats.call()), "veterano")
	check_eq(Insignias.wear(pid, ""), "")
	check_eq(Insignias.worn(sheet, feats.call()), "", "não deu para tirar")
	sheet.journal["honor"] = "lixo"
	check_eq(Insignias.worn(sheet, feats.call()), "cacador")
	_leave()


func test_every_insignia_has_art_and_rising_goals() -> void:
	var defs := DataRegistry.list_defs("insignias")
	var art: Texture2D = load(Insignias.SHEET)
	check_eq(art.get_size(), Vector2(3, defs.size()) * Insignias.SIZE)
	for def in defs:
		check(DataRegistry.has_def("feats", def.feat), def.feat)
		check(def.goals.size() == 3 and def.goals[0] < def.goals[1] and def.goals[1] < def.goals[2], def.id)


## No iPhone a imagem ocupa a tela até um toque.
func test_full_screen_picture_closes_with_a_tap() -> void:
	var host := Control.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(host)
	var layer := ImageSaver.show_full(host, Image.create(8, 4, false, Image.FORMAT_RGBA8))
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	(layer.get_child(0) as Control).gui_input.emit(tap)
	check(layer.is_queued_for_deletion(), "o toque não fechou")
	host.free()


func test_every_tab_opens() -> void:
	var pid := _hero("Maria das Dores")
	var mine := GameSession.local_player_id
	GameSession.local_player_id = pid
	_start([pid])
	_mod("combat").run.finish(pid, "ruinas_fumaca")
	var panel := ProfilePanel.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(panel)
	for tab: String in ProfilePanel.TABS:
		panel.show_tab(tab)
		check(panel._page.get_child_count() > 4, "%s vazia" % tab)
	_log().add(pid, "trips_done", 5)
	panel.show_tab("Insígnias")
	GameSession._local_seq += 10  # _hero já usou os primeiros números
	(panel._page.find_child("veterano", false, false) as Button).pressed.emit()
	check_eq(Insignias.worn(_mod("character").sheet(pid), _log().of(pid).feats), "", "tocar na que está em uso tira")
	panel._process(0.5)
	panel.turn_card()  # sozinho, continua no próprio perfil
	check_eq(panel._pid, pid)
	for def in DataRegistry.list_defs("feats"):
		check(ProfilePanel.feat_text(def.id, 7205) != "", def.id)
	check_eq(ProfilePanel.feat_text("play_s", 7260), "2 h 01 min")
	check_eq(ProfilePanel.feat_text("play_s", 360000), "100 h")
	check_eq(ProfilePanel.feat_text("healed", 5), "2,5 cor.")
	panel.close()
	GameSession.local_player_id = mine
	_leave()
