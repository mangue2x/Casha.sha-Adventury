extends TestCase
## Avisos e textos que já saíram tortos na tela: tamanho das caixas, sinais da
## fonte e o "SALA LIMPA!".

const VIEW := Vector2(640, 360)


func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


func _show(node: Node) -> void:
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(node)  # a raiz ainda está montando o primeiro teste


func test_font_has_the_signs() -> void:
	for sign: String in ["×", "·", "•", "−", "º"]:
		check(MenuKit.FONT.has_char(sign.unicode_at(0)), "a fonte não tem " + sign)


## O primeiro cartão da sessão media o texto antes de ter largura e tomava a tela.
func test_first_reward_card_is_small() -> void:
	var card := QuestRewardCard.new()
	_show(card)
	card.enqueue({"quest": "ultimo_cuscuz", "done": true, "items": DataRegistry.get_def("quests", "ultimo_cuscuz").rewards.items, "unlocks": []})
	for i in 4:
		card.tick(0.05, VIEW, false)
		await _frame()
	check_eq(card.size.x, QuestRewardCard.WIDTH)
	check(card.size.y < 130.0, "cartão com %d de altura" % card.size.y)
	card.free()


## A dica da briga saía com uma letra por linha.
func test_brawl_tip_is_one_line() -> void:
	var brawl := BrawlView.new()
	_show(brawl)
	for i in BrawlView.STEPS.size():
		brawl.step = i
		for turn in 2:
			brawl.refresh(0.016, false)
			await _frame()
		check(brawl._tip.size.x > 100.0 and brawl._tip.size.y < 40.0, "dica %d com %s" % [i, brawl._tip.size])
	brawl.free()


## Com o objetivo por fazer a porta segue trancada, e o aviso espera.
func test_room_clear_waits_for_the_goal() -> void:
	var hud := WaveHud.new()
	_show(hud)
	var wave := {"step": WaveManager.Step.WAVE_ACTIVE, "wave": 1, "total": 1, "left": 1, "timer": 0.0}
	hud.refresh(wave, "Ruínas", "Andar 1/3", true, 0.016)
	hud.refresh({}, "Ruínas", "Andar 1/3", true, 0.016)
	check(not hud.visible, "disse que a sala estava limpa com o objetivo por fazer")
	hud.refresh({}, "Ruínas", "Andar 1/3", false, 0.016)
	check(hud.visible and hud._top.text == "SALA LIMPA!", "não avisou depois do objetivo")
	hud.refresh({}, "Ruínas", "Andar 1/3", false, WaveHud.LINGER)
	check(not hud.visible, "ficou na tela")
	hud.refresh(wave, "Ruínas", "Andar 1/3", false, 0.016)
	hud.refresh({}, "Ruínas", "Andar 1/3", false, 0.016)
	check(hud.visible, "sala sem objetivo não avisou")
	hud.free()


## O lugar que a peça ocupa de verdade: um texto pode ter sobra embaixo.
func _box(part: Control) -> Rect2:
	return Rect2(part.position, Vector2(part.size.x, part.get_minimum_size().y if part is Label else part.size.y))


## O texto de cada conquista fica à esquerda e o botão, à direita.
func test_prizes_do_not_overlap() -> void:
	var board := ArcadeBoard.create("Conquistas")
	_show(board)
	await _frame()
	var cards: Array[Node] = board._page.get_node("Lista").get_child(0).get_children()
	check_eq(cards.size(), DataRegistry.list_ids("arcade_prizes").size())
	for card: Control in cards:
		var parts := card.get_children()
		for i in parts.size():
			var one := _box(parts[i])
			check(Rect2(Vector2.ZERO, ArcadeBoard.CARD).encloses(one), "%s sai do cartão: %s" % [parts[0].text, one])
			for other in parts.slice(i + 1):
				check(not one.intersects(_box(other)), "texto por cima em " + parts[0].text)
	board.free()


## "Sair: Sair para a rua" dizia a ação duas vezes.
func test_hint_says_the_action_once() -> void:
	check_eq(RoomPanel.hint_of("Sair", "Sair para a rua"), "Sair para a rua")
	check_eq(RoomPanel.hint_of("Abrir", "Voltar ao balcão"), "Voltar ao balcão")
	check_eq(RoomPanel.hint_of("Conversar", "Falar com Cleitinho"), "Falar com Cleitinho")
	check_eq(RoomPanel.hint_of("Ler", "Cartaz"), "Ler: Cartaz")


## Nomes antigos que ainda apareciam em algum texto.
func test_old_names_are_gone() -> void:
	for file: String in DirAccess.get_files_at("res://data"):
		if not file.ends_with(".json"):
			continue
		var text := FileAccess.get_file_as_string("res://data/" + file)
		for old: String in ["Fusão Arcana", "Obelisco", "Poder de Raça", "naveganças", "Sementes Faísca"]:
			check(old not in text, "%s ainda diz %s" % [file, old])
