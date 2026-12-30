extends TestCase
## Ateliê: catálogo, perfis, roupa casual na ficha e a tela que veste.


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _hero(lineage := "clt") -> String:
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("world").leave()
	_character().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": lineage})
	return pid


func _wear(look: Variant) -> Dictionary:
	return GameSession.submit_intent("character.set_casual", {"look": look})


func _pedro() -> Dictionary:
	return CasualShelf.samples()[0].camadas


## Roda `body` com os perfis em um arquivo só do teste.
func _with_shelf(body: Callable) -> void:
	var before := CasualShelf.path
	CasualShelf.path = "user://atelie_teste.json"
	body.call()
	for ending: String in ["", ".tmp", ".ilegivel"]:
		if FileAccess.file_exists(CasualShelf.path + ending):
			DirAccess.remove_absolute(CasualShelf.path + ending)
	CasualShelf.path = before


func test_every_piece_has_both_sheets() -> void:
	var total := 0
	for cat in Casual.CATEGORIES:
		for piece: Dictionary in Casual.pieces(cat):
			total += 1
			for kind: Array in [["mov", 192], ["acao", 320]]:
				var art := load("res://vestuario/%s_%s.png" % [piece.id, kind[0]]) as Texture2D
				check(art != null and Vector2i(art.get_size()) == Vector2i(kind[1], 128), "%s %s" % [piece.id, kind[0]])
	check_eq(total, 319)
	check(Casual.is_look(Casual.FIRST), "a roupa inicial não vale")
	check_eq(CasualShelf.samples().map(func(p: Dictionary) -> String: return p.get("nome", "")), ["Pedro", "Nicolas Sousa"])


func test_search_ignores_accents_and_case() -> void:
	check_eq(Casual.pieces("Camisa", "GREMIO").size(), 2)
	check_eq(Casual.pieces("Camisa", "são paulo", "Times").size(), 2)
	check_eq(Casual.pieces("Camisa", "sao paulo", "Marcas").size(), 0)
	check_eq(Casual.pieces("Camisa", "", "Marcas").size(), 12)


func test_profiles_only_accept_the_catalogue() -> void:
	var good := {"nome": "Pedro", "camadas": _pedro()}
	check_eq(Casual.parse(Casual.to_text(good)), good, "ida e volta")
	check_eq(Casual.parse(Casual.to_text(good.merged({"script": "res://x.gd"}))), good, "campo a mais ficou no perfil")
	for bad: Variant in [null, [], "x", {"nome": "Pedro"}, {"nome": 3, "camadas": _pedro()}, {"nome": "", "camadas": _pedro()},
			{"nome": "[b]Pedro[/b]", "camadas": _pedro()}, {"nome": "a\nb", "camadas": _pedro()},
			{"nome": "P".repeat(Casual.NAME_MAX + 1), "camadas": _pedro()}, {"nome": "Pedro", "camadas": []}]:
		check(Casual.clean_profile(bad).is_empty(), "aceitou %s" % str(bad).left(60))
	for part: Array in [["Camisa", "look_000"], ["Camisa", "../../project"], ["Camisa", 8], ["Camisa", null], ["Camisa", "look_999"], ["Capa", "look_008"]]:
		check(Casual.clean_profile({"nome": "Pedro", "camadas": _pedro().merged({part[0]: part[1]}, true)}).is_empty(), "aceitou %s" % str(part))
	var missing := _pedro()
	missing.erase("Barba")
	check(not Casual.is_look(missing), "aceitou perfil sem barba")
	check(Casual.parse("{").is_empty() and Casual.parse(" ".repeat(Casual.TEXT_MAX + 1)).is_empty(), "aceitou texto ruim")


func test_dressing_changes_only_the_drawing() -> void:
	var pid := _hero()
	var identity: Dictionary = _character().sheet(pid).identity
	var before := identity.duplicate(true)
	var stats: Dictionary = _character().stats(pid)
	check(_wear(_pedro()).ok, "não vestiu")
	check_eq(identity.casual, _pedro())
	check_eq(_character().stats(pid), stats, "a roupa mudou os atributos")
	check(CharacterComposer.own_sheet(identity) == null, "a folha do CLT ainda vale")
	check_eq(CharacterComposer.base_sheet(identity, {}, false).get_image().get_data(), Casual.sheet(_pedro()).get_image().get_data())
	check_eq(CharacterComposer.base_sheet(identity).get_image().get_data(), PlayerProportions.apply(Casual.sheet(_pedro()), "").get_image().get_data())
	check(CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity)) != null, "movimento")
	check(CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity)) != null, "ações")
	check(CharacterComposer.portrait(identity) != null and CharacterComposer.detail(identity) != null, "retrato")
	for bad: Variant in [null, 1, "look_008", {"Camisa": "look_008"}, _pedro().merged({"Pele": "look_008"}, true)]:
		check_eq(_wear(bad).get("error", ""), "bad_look")
	check_eq(identity.casual, _pedro(), "um pedido ruim mexeu na roupa")
	check(_wear({}).ok, "não tirou")
	check_eq(identity, before, "a fantasia não voltou inteira")
	_wear(_pedro())
	GameSession.submit_intent("character.set_cloth", {"cloth": "azul"})
	check(not identity.has("casual"), "trocar a cor da fantasia deixou a roupa casual")


func test_unknown_piece_keeps_the_old_look() -> void:
	var pid := _hero()
	var identity: Dictionary = _character().sheet(pid).identity
	var plain := CharacterComposer.base_sheet(identity).get_image().get_data()
	for broken: Variant in [_pedro().merged({"Camisa": "look_999"}, true), "x", 3]:
		identity.casual = broken
		check_eq(CharacterComposer.base_sheet(identity).get_image().get_data(), plain, str(broken).left(20))


func test_clothes_survive_the_save_file() -> void:
	var pid := _hero()
	_wear(_pedro())
	var again: Dictionary = JSON.parse_string(JSON.stringify(_character().sheet(pid)))
	check_eq(Casual.worn(again.identity), _pedro())
	# E a rede manda a ficha em bytes, sem objetos.
	check_eq(Casual.worn(bytes_to_var(var_to_bytes(_character().sheet(pid))).identity), _pedro())


func test_sheets_are_built_once() -> void:
	check(Casual.sheet(_pedro()) == Casual.sheet(_pedro()), "montou de novo")
	var look := _pedro()
	for piece: Dictionary in Casual.pieces("Camisa"):
		Casual.sheet(look.merged({"Camisa": piece.id}, true))
	check(Casual._sheets.size() <= Casual.CACHE_MAX, "o cache cresceu sem limite")


func test_shelf_asks_before_overwriting() -> void:
	_with_shelf(func() -> void:
		var first := {"nome": "Domingo", "camadas": _pedro()}
		var other := {"nome": "domingo", "camadas": Casual.FIRST.duplicate()}
		check_eq(CasualShelf.save(first), "")
		check_eq(CasualShelf.save(other), "exists")
		check_eq(CasualShelf.list(), [first], "trocou sem confirmar")
		check_eq(CasualShelf.save(other, true), "")
		check_eq(CasualShelf.list(), [other])
		check_eq(CasualShelf.save({"nome": "", "camadas": _pedro()}), "bad_profile")
		check_eq(CasualShelf.remove("Domingo"), "")
		check_eq(CasualShelf.list(), [])
		var f := FileAccess.open(CasualShelf.path, FileAccess.WRITE)
		f.store_string("{ quebrado")
		f.close()
		check_eq(CasualShelf.list(), [])
		check_eq(CasualShelf.save(first), "")
		check(FileAccess.file_exists(CasualShelf.path + ".ilegivel"), "o arquivo ilegível foi perdido"))


func test_panel_previews_undoes_and_confirms() -> void:
	var pid := _hero()
	var panel := AtelierPanel.create({})
	ModuleRegistry.add_child(panel)
	check(not panel.is_dirty(), "abriu já com mudança")
	panel.show_tag("Times")
	check_eq(panel._items.size(), 48)
	check(panel._cells.size() < 30, "montou a lista inteira: %d" % panel._cells.size())
	panel.choose("look_012")
	panel.show_category("Pele")
	check_eq(panel._items.size(), 8)
	panel.choose("look_005")
	check(panel.is_dirty(), "sem aviso de mudança")
	panel.undo()
	check_eq(panel.look, Casual.FIRST.merged({"Camisa": "look_012"}, true))
	check(not _character().sheet(pid).identity.has("casual"), "a prévia mudou a ficha")
	panel.close()
	check(panel.get_child(-1) is ConfirmBox and not panel.is_queued_for_deletion(), "saiu sem avisar")
	(panel.get_child(-1) as ConfirmBox).cancel()
	panel.confirm()
	check_eq(Casual.worn(_character().sheet(pid).identity), panel.look)
	check(panel.is_queued_for_deletion(), "ficou aberto")
	var again := AtelierPanel.create(Casual.worn(_character().sheet(pid).identity))
	ModuleRegistry.add_child(again)
	again.take_off()
	check(not _character().sheet(pid).identity.has("casual"), "não voltou à fantasia")


func test_panel_saves_and_shelf_brings_back() -> void:
	_hero()
	_with_shelf(func() -> void:
		var panel := AtelierPanel.create({})
		ModuleRegistry.add_child(panel)
		panel.choose("look_012")
		panel.save_profile()
		check_eq(CasualShelf.list(), [], "salvou sem nome")
		panel._name.text = "Clássico"
		panel.save_profile()
		check_eq(CasualShelf.list().size(), 1)
		check(not panel.is_dirty(), "salvo, mas ainda avisa")
		panel.open_shelf()
		var shelf: AtelierShelf = panel.get_child(-1)
		shelf.import_text("lixo")
		check_eq(shelf.message, AtelierShelf.BAD)
		shelf.import_text(Casual.to_text({"nome": "Pedro", "camadas": _pedro()}))
		check_eq(CasualShelf.list().size(), 2)
		var file := "user://atelie_teste_export.json"
		shelf.export_file(CasualShelf.list()[0], file)
		CasualShelf.remove("Clássico")
		shelf.import_file(file)
		check(CasualShelf.has("Clássico"), "o arquivo exportado não voltou")
		DirAccess.remove_absolute(file)
		shelf.pick(CasualShelf.samples()[0])
		check_eq(panel.look, _pedro())
		panel.free())


func test_salon_friends_wear_a_profile_only_when_chosen() -> void:
	var pid := _hero()
	var hall := LobbyFriends.new()
	var original: Array = hall.all.map(func(f: Dictionary) -> Texture2D: return f.walk)
	check(hall.all.all(func(f: Dictionary) -> bool: return f.look.is_empty()), "alguém já veio trocado")
	var page := AtelierFriends.new()
	ModuleRegistry.add_child(page)
	page.choose("ze")
	page.dress("ze", _pedro())
	hall.tick(0.01, Vector2(-500, -500))
	for i in hall.all.size():
		check((hall.all[i].walk != original[i]) == (hall.all[i].def.id == "ze"), "folha errada: %s" % hall.all[i].def.id)
	var again: Dictionary = JSON.parse_string(JSON.stringify(_character().sheet(pid)))
	check_eq(again.friend_looks, {"ze": _pedro()}, "não sobrevive ao save")
	for bad: Array in [["ze", {"Camisa": "look_008"}], ["ninguem", _pedro()], [3, _pedro()], ["ze", null]]:
		check(not GameSession.submit_intent("character.dress_friend", {"friend": bad[0], "look": bad[1]}).ok, "aceitou %s" % str(bad).left(40))
	page.dress("ze", {})
	hall.tick(0.01, Vector2(-500, -500))
	check(hall.all.map(func(f: Dictionary) -> Texture2D: return f.walk) == original, "o desenho original não voltou")
	_character().sheet(pid)["friend_looks"] = {"ze": {"Camisa": "look_999"}}
	hall.tick(0.01, Vector2(-500, -500))
	check(hall.all.map(func(f: Dictionary) -> Texture2D: return f.walk) == original, "peça desconhecida apagou o amigo")
	page.free()


## Só com as setas, Enter e Voltar, como no teclado e no controle.
func test_panel_works_without_a_mouse() -> void:
	var pid := _hero()
	var panel := AtelierPanel.create({})
	ModuleRegistry.add_child(panel)
	var view := panel.get_viewport()
	await panel.get_tree().process_frame
	await panel.get_tree().process_frame
	check(view.gui_get_focus_owner() == panel._tabs["Camisa"], "abriu sem foco")
	for i in 14:
		_press(view, "ui_down")
		await panel.get_tree().process_frame
	var cell := view.gui_get_focus_owner()
	check(cell in panel._cells.values(), "o foco não chegou à grade")
	check(panel._scroll.scroll_vertical > 300, "a grade não acompanhou o foco: %d" % panel._scroll.scroll_vertical)
	check(panel._cells.size() < 40, "as linhas que saíram da vista ficaram montadas")
	_press(view, "ui_accept")
	check(panel.look.Camisa != Casual.FIRST.Camisa, "Enter não escolheu")
	check(view.gui_get_focus_owner() == cell, "escolher perdeu o foco")
	_press(view, "ui_cancel")
	check(panel.get_child(-1) is ConfirmBox, "Voltar saiu sem avisar")
	_press(view, "ui_cancel")
	check(not panel.is_queued_for_deletion(), "Voltar no aviso fechou o Ateliê")
	panel.confirm()
	check_eq(Casual.worn(_character().sheet(pid).identity), panel.look)


func _press(view: Viewport, action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		view.push_input(e)
