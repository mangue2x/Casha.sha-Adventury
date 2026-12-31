extends TestCase
## Módulo 06: sinergias entre perks (data/synergies.json).

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _gifts() -> Blessings:
	return _combat().blessings


func _perks() -> PerkEffects:
	return _combat().perks


func _hero(lineage := "clt", pid := Ids.new_id(Ids.PREFIX_PLAYER)) -> String:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	var ritual := {"name": "Zefa", "lineage": lineage}
	if pid == GameSession.local_player_id:
		GameSession.submit_intent("character.perform_ritual", ritual)
	else:
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, ritual), pid)
	var attributes: Dictionary = _mod("character").sheet(pid).progression.attributes
	for a: String in attributes:
		attributes[a] = 0
	return pid


## Herói na masmorra clássica, com criaturas só quando o teste pede.
func _enter(lineage := "clt") -> String:
	var pid := _hero(lineage)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("masmorra")
	var quiet: Dictionary = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "descanso")[0]
	_mod("world").place(pid, VillageMap.center_of(quiet.rect.position + Vector2i(5, 3)))
	_combat().tick(0.0)
	return pid


func _join(lineage := "clt") -> String:
	var pid := _hero(lineage)
	_mod("world").add_actor(pid)
	_mod("world").place(pid, _mod("world").actor(_mod("world").player_ids()[0]).position)
	_combat().tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _take(ids: Array) -> void:
	for id: String in ids:
		_gifts()._grant([id, _def(id).rarity])


func _def(id: String) -> Dictionary:
	return DataRegistry.get_def("perks", id)


func _p(pid: String) -> Dictionary:
	return _combat().player(pid)


func _foe(pid: String, away := Vector2(-20, 0), type := "golem") -> Dictionary:
	return _combat().enemies[_combat().spawn_enemy(type, _mod("world").actor(pid).position + away)]


func _pair(id: String) -> void:
	_take(DataRegistry.get_def("synergies", id).perks)


func _syn() -> Synergies:
	return _perks().synergies


func test_synergies_catalog() -> void:
	var defs := DataRegistry.list_defs("synergies")
	check_eq(defs.size(), 10)
	var used := {}
	for d: Dictionary in defs:
		check_eq(d.perks.size(), 2, d.id)
		check(d.name != "" and d.gain != "", d.id)
		for perk: String in d.perks:
			check(DataRegistry.has_def("perks", perk), "%s pede %s" % [d.id, perk])
			check(not _def(perk).has("waits"), "%s nunca aparece, então %s não acontece" % [perk, d.id])
			check(not used.has(perk), "%s em duas sinergias" % perk)
			used[perk] = true
			check(Synergies.other(d, perk) not in _def(perk).get("excludes", []), "%s: as duas não convivem" % d.id)


func test_synergy_needs_both_perks() -> void:
	var pid := _enter()
	_take(["furia_crescente"])
	check(not _syn().has(pid, "oxente_lascou"), "só metade")
	check_eq(Synergies.completed_by("frenesi", _gifts().picks).size(), 1)
	check_eq(Synergies.found(pid), [])
	_take(["frenesi"])
	check(_syn().has(pid, "oxente_lascou"), "as duas")
	check_eq(Synergies.found(pid), ["oxente_lascou"])
	_combat().tick(0.05)
	var told: Array = _combat().events.filter(func(f: Dictionary) -> bool: return f.type == "synergy")
	check_eq(told.size(), 1, "um aviso")
	check(told.size() == 1 and told[0].fresh and told[0].player == pid, "descoberta nova")
	_leave()
	check(not _syn().has(pid, "oxente_lascou"), "acaba com a expedição")
	check_eq(Synergies.found(pid), ["oxente_lascou"], "a descoberta fica")
	_mod("world").travel_to("masmorra") if _mod("world").map != null else _mod("world").enter_village(pid, "ardor", 5)
	_combat().tick(0.0)
	_pair("oxente_lascou")
	_combat().tick(0.05)
	told = _combat().events.filter(func(f: Dictionary) -> bool: return f.type == "synergy")
	check(told.size() == 1 and not told[0].fresh, "já conhecida")
	check_eq(Synergies.found(pid), ["oxente_lascou"], "sem repetir")
	_leave()


func test_offers_call_the_other_half() -> void:
	_enter()
	var seen := 0
	for turn in 60:
		_gifts().reset()
		_take(["furia_crescente"])
		_gifts()._open()
		var options: Array = _gifts().offer.options.map(func(o: Array) -> String: return o[0])
		seen += int("frenesi" in options)
		check_eq(options.size(), 3)
		check(options[0] != options[1] and options[1] != options[2] and options[0] != options[2], "opção repetida")
	check(seen > 45, "a outra metade veio %d de 60" % seen)
	_leave()


func test_elite_room_gives_a_seal() -> void:
	_enter()
	_gifts().found_seal("combate")
	check_eq(_gifts()._due, 0)
	_gifts().found_seal("elite")
	check_eq(_gifts()._due, 1)
	_gifts().tick(0.0)
	check_eq(_gifts().offer.get("options", []).size(), 3, "selo do elite")
	check_eq(_gifts()._done, 0, "não mexe na conta dos andares")
	_leave()


func test_fury_speeds_up() -> void:
	var pid := _enter()
	_pair("oxente_lascou")
	check_eq(_perks().haste_pct(pid), 0.0, "sem fúria")
	_perks().state(pid).fury = 1
	check_eq(_perks().haste_pct(pid), 20.0)
	_combat()._attack(pid, {})
	var fast: float = _p(pid).cooldown
	_perks().state(pid).fury = 0
	_p(pid).merge({"cooldown": 0.0, "step": 0, "combo": 0, "since_attack": 9.0}, true)
	_combat()._attack(pid, {})
	check(fast < _p(pid).cooldown, "ataque mais rápido: %s e %s" % [fast, _p(pid).cooldown])
	_leave()


func test_brick_wall_and_breakfast() -> void:
	var pid := _enter()
	_pair("parede_tijolo")
	var before := _perks().taken_mult(pid)
	_perks().hurt(pid, 2.0)
	_p(pid).shield = 0.0
	_perks().hurt(pid, 2.0)
	check(is_equal_approx(_perks().taken_mult(pid), before * 0.7), "parede: %s" % _perks().taken_mult(pid))
	_perks().state(pid).wall = 0.0
	_pair("cafe_campeoes")
	var foe := _foe(pid)
	for i in 20:
		_perks().won(pid, foe)
	check(is_equal_approx(_perks().taken_mult(pid), before * 0.75), "café: %s" % _perks().taken_mult(pid))
	for i in 130:
		_perks().tick_player(pid, _p(pid), 0.05)
	check(is_equal_approx(_perks().taken_mult(pid), before), "a proteção acaba")
	_leave()


func test_dodge_leaves_an_image() -> void:
	var pid := _enter()
	_pair("ninguem_me_pega")
	var s := _perks().state(pid)
	_p(pid).grace = 0.0
	s.dodging = true
	_perks()._track_dodge(pid, s)
	check(is_equal_approx(_p(pid).grace, 0.4), "Passo Fantasma protege depois da esquiva")
	_mod("world").actor(pid).dodge_left = 0.2
	_perks()._track_dodge(pid, s)
	check_eq(_perks().things.filter(func(t: Dictionary) -> bool: return t.kind == "copia").size(), 1, "imagem")
	_leave()


func test_noon_sun_spreads() -> void:
	var pid := _enter()
	var near := _foe(pid, Vector2(-20, 0))
	var beside := _foe(pid, Vector2(-20, 14))
	_take(["combustao"])
	_perks().burn(pid, near, true)
	check(near.wounds.has("queimadura") and not beside.wounds.has("queimadura"), "sozinha não passa")
	_take(["inferno"])
	_perks().burn(pid, near, true)
	check(beside.wounds.has("queimadura"), "passa para o vizinho")
	_leave()


func test_polar_storm() -> void:
	var pid := _enter()
	var ice := _foe(pid, Vector2(-20, 0))
	var beside := _foe(pid, Vector2(-20, 14))
	_perks().froze(pid, ice)
	check_eq(beside.hp, beside.max_hp)
	_pair("tempestade_polar")
	_perks().froze(pid, ice)
	check(beside.hp < beside.max_hp, "o raio acerta quem está perto")
	check_eq(ice.hp, ice.max_hp, "e não quem congelou")
	_leave()


func test_low_life_recovery() -> void:
	var pid := _enter()
	_pair("cabra_da_peste")
	var foe := _foe(pid)
	_p(pid).hp = 1.0
	for i in 3:
		_perks().won(pid, foe)
	check_eq(_p(pid).hp, 2.0)
	_p(pid).hp = 4.0
	for i in 3:
		_perks().won(pid, foe)
	check_eq(_p(pid).hp, 4.0, "só no aperto")
	_leave()


func test_stray_bullet_and_shadows() -> void:
	var pid := _enter()
	_take(["ricochete"])
	check_eq(_perks().bounces(pid), 1)
	_take(["tiro_duplo"])
	check_eq(_perks().bounces(pid), 2)
	_take(["exercito_sombras"])
	_perks()._call("sombra", pid, Vector2.ZERO, "exercito_sombras")
	_take(["reino_sombras"])
	_perks()._call("sombra", pid, Vector2.ZERO, "exercito_sombras")
	var shades: Array = _perks().things.filter(func(t: Dictionary) -> bool: return t.kind == "sombra")
	check_eq([shades[0].left, shades[0].points], [8.0, 2.0])
	check_eq([shades[1].left, shades[1].points], [12.0, 3.0])
	_leave()


func test_guardian_angel() -> void:
	var pid := _enter()
	var friend := _join("mendigo")
	_pair("anjo_da_guarda")
	var before := _perks().taken_mult(friend)
	_p(friend).max_shield = 4
	_p(friend).shield = 0.0
	_perks().helped(pid, friend)
	check_eq(_p(friend).shield, 2.0)
	check(is_equal_approx(_perks().taken_mult(friend), before * 0.75), "protegido")
	_mod("world").remove_actor(friend)
	_leave()


func test_popup_and_pages() -> void:
	var pid := _enter()
	_pair("bala_perdida")
	var font: Font = PerksPage.FONT
	for d: Dictionary in DataRegistry.list_defs("synergies"):
		var popup := SynergyPopup.create(d.id, true)
		var wide := SynergyPopup.SIZE.x - SynergyPopup.TEXT_X - 8.0
		check(font.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, popup._texts[1].get_theme_font_size("font_size")).x <= wide, "%s não cabe" % d.id)
		check(font.get_multiline_string_size(d.gain, HORIZONTAL_ALIGNMENT_CENTER, wide, 8).y <= 21.0, "%s: efeito longo" % d.id)
		popup._process(SynergyPopup.TIME + 0.1)
		check(popup.is_queued_for_deletion(), "o aviso some")
	check_eq(Synergies.active(_gifts().picks, pid).size(), 1)
	check(PerksPage.pair_text("frenesi", [["furia_crescente", "pendente"]], pid).begins_with("Sinergia com Fúria Crescente"), "cartão avisa")
	check_eq(PerksPage.pair_text("ricochete", [], pid), "Combina com Tiro Duplo.", "já descoberta")
	check_eq(PerksPage.pair_text("inferno", [], pid), "", "ainda é segredo")
	check(Blessings.preview(["coracao_divino", "pendente"], {"max_hp": 10, "max_shield": 4}).begins_with("Vida: 5 para 10"), "antes e depois")
	var page := PerksPage.create(Rect2(0, 0, 608, 304))
	check(page.get_child(0).get_child_count() >= 5, "a sinergia, as duas perks e a coleção")
	page.free()
	_leave()
