extends TestCase
## A cerimônia do ritual e a ficha: só mostram o resultado já gravado.


func _host() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_child(-1)


func _ceremony(identity: Dictionary, mode: int) -> RitualCeremony:
	var c := RitualCeremony.create(identity, mode)
	_host().add_child(c)
	return c


func _identity_of(family: String) -> Dictionary:
	var identity: Dictionary = Ritual.perform("Zefinha", 7).identity
	identity.family = family
	identity.rarity = DataRegistry.get_def("families", family).rarity
	return identity


func _run(c: RitualCeremony, seconds: float) -> void:
	for i in int(seconds * 30.0):
		c._process(1.0 / 30.0)


func test_full_ceremony_takes_six_seconds() -> void:
	var c := _ceremony(_identity_of("julius"), RitualCeremony.FULL)
	_run(c, 5.1)
	check(not c.at_result() and c._skip.visible and not c._next.visible, "o resultado saiu cedo demais")
	_run(c, 0.4)
	check(c.at_result() and c._next.visible and not c._skip.visible, "não liberou Continuar")
	c.free()


func test_reduced_is_shorter_and_instant_is_already_there() -> void:
	var c := _ceremony(_identity_of("liras"), RitualCeremony.REDUCED)
	_run(c, 2.9)
	check(c.at_result(), "a reduzida demorou")
	c.free()
	c = _ceremony(_identity_of("liras"), RitualCeremony.INSTANT)
	c._process(0.01)
	check(c.at_result(), "a instantânea esperou")
	c.free()


## Pular no meio de qualquer etapa mostra a mesma família; Continuar vale uma vez.
func test_skip_and_double_taps() -> void:
	for at: float in [0.0, 1.0, 3.0, 4.6]:
		var identity := _identity_of("romulus")
		var before := identity.duplicate(true)
		var c := _ceremony(identity, RitualCeremony.FULL)
		var ends := [0]
		c.finished.connect(func() -> void: ends[0] += 1)
		_run(c, at)
		c.skip()
		c.skip()
		c._process(0.01)
		check(c.at_result() and c._next.visible, "pular em %.1f não chegou ao resultado" % at)
		check_eq(c._family.id, "romulus")
		check_eq(identity, before, "a cerimônia mudou a identidade")
		c._finish()
		c._finish()
		check_eq(ends[0], 1, "terminou mais de uma vez")
		c.free()


## Minimizado, o relógio para; na volta, um quadro enorme não engole a cerimônia.
func test_long_pause_does_not_skip_the_ceremony() -> void:
	var c := _ceremony(_identity_of("sousas"), RitualCeremony.FULL)
	_run(c, 1.0)
	c._process(600.0)
	check(c.clock < 1.3, "a volta pulou a cerimônia: %.1f" % c.clock)
	c.free()


## Os nomes são só enfeite: não repetem, não sabem o resultado, desaceleram, e as
## lendárias aparecem na proporção de 2 em 20, inclusive no último lugar.
func test_visual_names_do_not_fake_a_near_miss() -> void:
	var last := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 4000:
		var names := RitualCeremony.visual_names(rng)
		check_eq(names.size(), RitualCeremony.NAME_COUNT)
		if DataRegistry.get_def("families", names[-1]).rarity == "lendaria":
			last += 1
	check(absi(last - 400) < 80, "lendárias no fim: %d de 4000" % last)
	var wait := 0.0
	for i in RitualCeremony.NAME_COUNT:
		var next := RitualCeremony.name_start(i + 1) - RitualCeremony.name_start(i)
		check(next >= wait and next >= 0.1, "a troca %d acelerou ou piscou: %.2f" % [i, next])
		wait = next
	check(is_equal_approx(RitualCeremony.name_start(RitualCeremony.NAME_COUNT), RitualCeremony.REVEAL - RitualCeremony.NAMES), "sobrou tempo")


## O sorteio não muda porque a cerimônia aconteceu no meio.
func test_ceremony_does_not_touch_the_draw() -> void:
	seed(99)
	var expected := [randi(), randi()]
	seed(99)
	var got := [randi()]
	var before := Ritual.perform("Zefinha", 42)
	var c := _ceremony(before.identity, RitualCeremony.FULL)
	_run(c, 6.0)
	c.free()
	got.append(randi())
	check_eq(got, expected, "usou o gerador do jogo")
	check_eq(Ritual.perform("Zefinha", 42), before)


func test_every_family_and_look_has_ceremony_and_record() -> void:
	var look := {}
	for part: String in Ritual.LOOK:
		look[part] = Ritual.LOOK[part][-1]
	for id in DataRegistry.list_ids("families"):
		var identity := _identity_of(id)
		var c := _ceremony(identity, RitualCeremony.FULL)
		check(ResourceLoader.exists(RitualCeremony.SOUNDS + str(c._rarity.id) + ".wav"), "sem som: " + id)
		c.skip()
		c.free()
	for i in 60:  # todas as linhagens, talentos e elementos passam pela ficha
		var r := Ritual.perform("Zefinha", i, "", look if i % 2 == 0 else {})
		for row: Array in RecordCard.rows(r.identity):
			# O Personalizável nasce sem passiva e sem poder, e essas duas linhas ficam sem ícone.
			var empty: bool = r.identity.has("custom") and row[0] in ["Poder racial", "Passiva"]
			check(str(row[1]) != "" and (row[3] != null or empty), "%s vazio ou sem desenho em %s" % [row[0], r.identity.affinity])
		var card := RecordCard.create({"identity": r.identity, "progression": {"attributes": r.attributes}})
		_host().add_child(card)
		card.play()
		card.show_all()
		check(card._groups.all(func(g: Control) -> bool: return g.modulate.a == 1.0), "a ficha não apareceu inteira")
		card.free()


func test_chance_text() -> void:
	check_eq([350, 600, 4500, 10000, 25].map(RitualCeremony.chance_text), ["3,5%", "6%", "45%", "100%", "0,25%"])


func test_png_is_written_where_asked() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	var path := "user://_tests_ficha.png"
	check(ImageSaver.store(image.save_png_to_buffer(), path), "não gravou")
	check_eq(Image.load_from_file(ProjectSettings.globalize_path(path)).get_size(), Vector2i(4, 4))
	DirAccess.remove_absolute(path)
	check(not ImageSaver.store(PackedByteArray([1]), "user://pasta_que_nao_existe/x.png"), "disse que gravou")


## Da escolha até o salão, passando pela cerimônia, com o jogo fechado no meio.
func test_opening_goes_through_the_ceremony() -> void:
	var save := ModuleRegistry.get_module("save")
	var character := ModuleRegistry.get_module("character")
	var pid := GameSession.local_player_id
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	_host().add_child(scene)
	scene.create_campaign()
	var cid: String = save.campaign.campaign_id
	scene.show_odds(scene.show_ritual)
	check(scene.panel is RitualOdds, "as chances não abriram")
	(scene.panel as PagePanel).close()
	scene._perform_ritual({"name": "Zefinha", "lineage": "clt"})
	check(scene.ceremony != null, "sem cerimônia")
	var family: String = character.sheet(pid).identity.family
	scene.free()
	save.campaign = {}
	save.close_campaign()
	scene = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	_host().add_child(scene)
	scene._open_campaign(cid)
	check(scene.record != null and not scene.lobby, "não voltou para a ficha")
	check_eq(character.sheet(pid).identity.family, family)
	scene.record.show_details()
	check(scene.record.close_window(), "os detalhes não abriram")
	scene.record._start()
	check(scene.lobby and not character.ritual_pending(pid), "Começar aventura não entrou no salão")
	scene._open_campaign(cid)
	check(scene.lobby, "a ficha voltou depois de terminada")
	scene.free()
	save.close_campaign()
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)
