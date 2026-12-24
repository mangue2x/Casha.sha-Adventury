extends TestCase
## Módulo 09: percorre as telas do menu, do título até a ficha no salão.


func test_title_to_character_sheet() -> void:
	var pid := GameSession.local_player_id
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var mode := GameSession.mode
	var root := (Engine.get_main_loop() as SceneTree).root
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	root.get_child(-1).add_child(scene)
	check(scene.is_node_ready(), "abertura não iniciou")
	check(not scene.lobby, "deveria abrir no título")
	scene._process(0.5)
	var resting: Vector2 = scene.crab.scale
	scene._process(0.5)
	check(scene.crab.visible and scene.crab.scale != resting, "o caranguejo não respira no título")
	scene.show_settings()
	scene.show_credits()
	scene.show_campaigns()
	scene.create_campaign()
	var cid: String = save.campaign.get("campaign_id", "")
	check(cid != "", "campanha não foi criada")
	for id: String in scene.CAST:  # Nova aventura mostra todos, na ordem do roteiro
		check(scene.root.has_node(NodePath(id)), "falta %s na escolha" % id)
	scene.show_ritual()  # o ritual completo, de quem entra na sala de um amigo
	var field: LineEdit = null
	for child in scene.root.get_children():
		if child is LineEdit:
			field = child
	check(field != null, "ritual sem campo de nome")
	if field != null:
		field.text = "A"
		field.text_submitted.emit(field.text)
		check(not character.has_character(pid), "aceitou nome curto")
		var cards: Array = scene.root.get_children().filter(func(c: Node) -> bool: return c is Button and c.text == "")
		check_eq(cards.size(), DataRegistry.list_ids("lineages").size() + 1, "cartões de personagem")
		(cards[6] as Button).pressed.emit()
		field.text = "Arnaldo"
		field.text_submitted.emit(field.text)
	check(character.has_character(pid), "ritual não criou o personagem")
	if character.has_character(pid):
		check_eq(character.sheet(pid).identity.lineage, "ratao", "não usou o personagem escolhido")
		check(scene.framed, "deveria mostrar a origem")
		scene._process(0.1)
		check(not scene.crab.visible, "o caranguejo ficou por cima da tela de texto")
		scene.enter_lobby()
		check(scene.hero != null, "salão sem o sprite do personagem")
		for f: Dictionary in scene.friends.all:
			check(f.walk.get_size() == Vector2(96, 64) and f.gesture.get_size() == Vector2(96, 20), "desenho de " + f.def.id)
			scene.player_pos = f.at + Vector2(0, 24)
			check(scene.friend_line() in f.def.lines, "%s não falou" % f.def.id)
			check(scene.nearby().is_empty(), "%s cobre uma estação" % f.def.id)
		scene.player_pos = scene.STATIONS[0].pos + Vector2(0, 24)
		character.sheet(pid).progression.points = 1
		scene.interact()
		check(scene.popup != null, "ficha não abriu")
		scene.next_cloth()
		check(character.sheet(pid).identity.appearance.cloth != DataRegistry.get_def("lineages", "ratao").appearance.cloth, "não trocou a cor")
		var before := int(character.sheet(pid).progression.attributes.vit)
		scene.spend_point("vit")
		check_eq(int(character.sheet(pid).progression.attributes.vit), before + 1)
		scene.close_popup()
		scene.player_pos = scene.STATIONS[3].pos + Vector2(0, 24)
		scene.interact()
		for w in DataRegistry.list_ids("weapons"):
			if w == "punhos":
				continue  # todo mundo já tem
			ModuleRegistry.get_module("forge").add_weapon(pid, w, "compra")
			scene.show_weapons(w)
		ModuleRegistry.get_module("forge").add_weapon(pid, "varinha", "compra")  # a primeira já foi para o baú
		scene.equip_weapon("varinha", 0)
		check_eq(ModuleRegistry.get_module("combat").weapon(pid).id, "varinha", "a forja não trocou a arma")
		scene.close_popup()
		for i: int in [1, 2, 4]:  # baú, alquimia e missões
			scene.player_pos = scene.STATIONS[i].pos + Vector2(0, 24)
			scene.interact()
			check(scene.popup != null and scene.popup.get_child_count() > 0, "estação vazia: " + scene.STATIONS[i].id)
			scene.close_popup()
		scene.show_title()
		check_eq(GameSession.campaign_id, "", "voltar ao título deveria fechar a campanha")
		check_eq(scene._last_campaign(), cid, "Continuar deveria achar a campanha")
	scene.free()
	save.close_campaign()
	GameSession.set_mode(mode)
	if cid != "":
		for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
			for f in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(dir + "/" + f)
			DirAccess.remove_absolute(dir)


func test_custom_character_from_look_to_build() -> void:
	var pid := GameSession.local_player_id
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	scene.create_campaign()
	var cid: String = save.campaign.get("campaign_id", "")
	scene.show_ritual()
	scene._name = "Tonho"
	scene.show_look()
	for part: String in Ritual.LOOK:
		for i in Ritual.LOOK[part].size():
			scene._turn_look(part, 1)
	var look: Dictionary = scene._look.duplicate()
	for child in scene.root.get_children():
		if child is Button and child.text == "Iniciar ritual":
			child.pressed.emit()
			break
	check(character.has_character(pid), "não criou")
	if character.has_character(pid):
		check_eq(character.sheet(pid).identity.appearance, look)
		scene.enter_lobby()
		scene.player_pos = scene.STATIONS[0].pos + Vector2(0, 24)
		scene.interact()
		var own: String = character.lineage(pid).id
		var other := "taroba" if own != "taroba" else "crianca"
		for l: String in [own, other]:
			for step: String in ["passiva", "especial"]:
				character.grant_unlock(pid, l, step)
		var full: int = character.stats(pid).max_hp
		scene.show_powers()
		var page: PowersPage = scene.popup.find_children("*", "PowersPage", true, false)[0]
		page.open("especial")
		page.pick(other)
		page.equip()
		check_eq(character.power(pid), DataRegistry.get_def("lineages", other).power)
		check_eq(character.stats(pid).max_hp, full, "o especial de outra linhagem tirou vida")
	scene.free()
	save.close_campaign()
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)


## No salão, o portal e as estações seguram quem anda, e o botão alcança todos.
func test_hall_portal_and_stations_are_solid() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var character := ModuleRegistry.get_module("character")
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", GameSession.local_player_id))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	if not scene.lobby:
		scene.enter_lobby()
	check(scene._is_blocked(scene.PORTAL_POS), "dá para atravessar o portal")
	check(not scene._is_blocked(scene.player_pos), "começa dentro de uma peça")
	var seen := {scene.player_pos: true}
	var line: Array[Vector2] = [scene.player_pos]
	var found := {}
	while not line.is_empty():
		var here: Vector2 = line.pop_back()
		scene.player_pos = here
		var target: Dictionary = scene.nearby()
		found[target.get("id", "")] = true
		for step: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			var next := here + step
			if not seen.has(next) and Rect2(40, 54, 561, 263).has_point(next) and not scene._is_blocked(next):
				seen[next] = true
				line.append(next)
	for s: Dictionary in scene.STATIONS:
		check(scene._is_blocked(s.pos), "dá para atravessar " + str(s.id))
		check(found.has(s.id), "não se alcança " + str(s.id))
	check(found.has("portal"), "não se alcança o portal")
	scene.free()
	character.unload_all()


## A partida do amigo caiu: a abertura oferece voltar, e a oferta continua se a
## tentativa falhar. Sair para o menu esquece a queda.
func test_dropped_game_offers_to_reconnect() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var network := ModuleRegistry.get_module("network")
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	var labels := func() -> Array:
		return scene.root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
			return not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.text)
	scene.last_address = "127.0.0.1"
	network.close("Conexão com a partida interrompida.", true)
	scene.show_network()
	check("Tentar reconectar" in labels.call() and "Voltar ao menu" in labels.call(), "sem oferta: %s" % [labels.call()])
	scene._again = true
	network.close("Nenhuma sala respondeu nesse endereço.")
	scene.show_network()
	check("Tentar reconectar" in labels.call(), "a oferta sumiu depois de uma tentativa")
	scene.show_title()
	scene.show_network()
	check("Criar sala" in labels.call() and "Tentar reconectar" not in labels.call(), "a queda não foi esquecida")
	scene.last_address = ""
	network.close()
	scene.free()
