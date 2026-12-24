extends Node
## Tira fotos das telas para conferir o visual. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura.tscn -- --pasta=/caminho

var _folder := "user://capturas"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(scene)
	scene.create_campaign()
	await _shot("ritual")
	scene._mark_lineage(scene.CUSTOM, {}, Label.new(), Label.new())
	scene.show_ritual()
	await _shot("ritual_criar")
	scene._name = "Tonho"
	scene.show_look()
	await _shot("aparencia")
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	scene.show_origin()
	await _shot("origem")
	scene.enter_lobby()
	scene.player_pos = scene.STATIONS[0].pos + Vector2(0, 24)
	scene.interact()
	await _shot("ficha")
	var progression: Dictionary = ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression
	progression.level = 27
	Evolution.sync(progression)
	for id: String in ["poder", "abre_alas", "abre_alas"]:
		GameSession.request("character.evolve", {"upgrade": id, "level": Evolution.level(progression, id) + 1})
	scene.show_skills()
	await _shot("habilidades_raciais")
	for tab: String in ["combate", "primordial", "bonus"]:
		scene.popup.get_child(-1).show_tab(tab)
		if tab == "combate":
			scene.popup.get_child(-1).select("olho_clinico")
		await _shot("habilidades_" + tab)
	scene.show_build("malandragem", "hexu")
	await _shot("poderes")
	scene.close_popup()
	scene.player_pos = scene.STATIONS[3].pos + Vector2(0, 24)
	scene.interact()
	await _shot("forja")
	var specs: Specs = ModuleRegistry.get_module("combat").specs
	scene.show_specs()
	await _shot("especializacoes")
	for id: String in ["ferreiro", "tecnomante"]:
		specs._store(GameSession.local_player_id).wins[id] = 15
		specs.equip(GameSession.local_player_id, id, 0)
	scene.show_specs()
	await _shot("especializacoes_ok")
	scene.free()
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	if "--so-expedicoes" in OS.get_cmdline_user_args():
		var hero: String = GameSession.local_player_id
		await _shoot_finds(ModuleRegistry.get_module("world"), ModuleRegistry.get_module("combat"), hero)
		get_tree().quit()
		return
	await _shot("vila")
	await _map_shot("mapa_vila")
	scene._camera.zoom = Vector2.ONE * 360.0 / (VillageMap.VILLAGE_SIZE.y * VillageMap.TILE)
	scene._hud.hide()
	await _shot("vila_inteira")
	scene._camera.zoom = Vector2(2, 2)
	scene._hud.show()
	var combat := ModuleRegistry.get_module("combat")
	var world := ModuleRegistry.get_module("world")
	var pid := GameSession.local_player_id
	for id: String in world.map.places:
		world.actor(pid).position = VillageMap.center_of(world.map.places[id])
		await _shot("vila_" + id)
	world.actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.seu_tonho + Vector2i.DOWN)
	for i in 2:  # na segunda conversa, as perguntas sobre a vila
		scene.interact()
		scene.choose(1 if i == 1 else 0)
		if i == 0:
			scene.choose(1)
			scene.choose(0)
	await _shot("vila_toin")
	scene._close_dialogue()
	world.actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS.mestre_lutas + Vector2i.DOWN)
	await _shot("vila_treino")
	scene.interact()
	for tab: String in ["Classe", "Punhos", "Maestria"]:
		scene.inventory.show_tab(tab)
		await _shot("mestre_" + tab.to_lower())
	scene.inventory.close()
	world.actor(pid).position = VillageMap.center_of(VillageMap.PIER.end - Vector2i.ONE)
	await _shot("vila_pier")
	var fishing := ModuleRegistry.get_module("fishing")
	ModuleRegistry.get_module("alchemy").add_item(pid, "vara_de_pesca", 1)
	fishing.casts[pid] = {"phase": "esperar", "left": 9.0, "spot": 0, "fish": "", "fresh": true, "kept": true, "tease": false,
		"from": world.actor(pid).position}
	await _shot("pesca_esperar")
	fishing.casts[pid].merge({"phase": "fisgar", "left": 9.0}, true)
	await _shot("pesca_fisgar")
	for fish in DataRegistry.list_ids("fish"):
		ModuleRegistry.get_module("alchemy").add_item(pid, fish, 2)
	ModuleRegistry.get_module("character").sheet(pid).journal["fish"] = {"piabinha": 4, "tilapia": 2, "peixe_luminoso": 1}
	fishing.casts[pid].merge({"phase": "mostrar", "left": 1.5, "fish": "peixe_luminoso"}, true)
	await _shot("pesca_captura")
	fishing.casts.clear()
	scene.open_inventory()
	for tab: String in ["peixes", "comidas"]:
		scene.inventory.show_tab(tab)
		await _shot("bolsa_" + tab)
	scene.inventory.close()
	scene._open_page(RoomServices.counter("", {"Vender": RoomServices.sell_rows.bind("cabana_pesca"), "Cozinhar": RoomServices.cook_rows}))
	await _shot("balcao_vender")
	scene.inventory.show_tab("Cozinhar")
	await _shot("balcao_cozinhar")
	scene.inventory.close()
	scene._open_page(ForgePanel.new())
	await _shot("ferraria_comprar")
	scene.inventory.close()
	scene.open_menu()
	await get_tree().create_timer(0.4).timeout
	await _shot("menu_vila")
	scene.menu.close()
	scene._touch.show()
	scene._skill.show()
	scene._tech.show()
	await _shot("botoes_toque")
	scene._refresh_touch()
	world.travel_to("arredores")
	await _shot("arredores")
	await _map_shot("mapa_arredores")
	for dir: String in ["down", "up", "left", "right"]:
		world.actor(pid).facing = dir
		combat.player(pid).cooldown = 0.0
		combat._attack(pid, {})
		await _shot("soco_" + dir)
	combat.spawn_enemy("slime", world.actor(pid).position + Vector2(-24, 0))
	combat._hurt_player(pid, 1, combat.player(pid).max_shield + 1.0, "")
	await _shot("combate")
	await _shoot_arsenal(world, combat, pid)
	GameSession.submit_intent("combat.power")
	await _shot("poder")
	combat.enemies.clear()
	combat.player(pid).attack_left = 0.0
	combat.player(pid).power = "invocacao"
	combat.player(pid).power_left = 9.6
	await _shot("invocacao_runas")
	combat.player(pid).power_left = 5.0
	await _shot("poder_invocacao")
	combat.player(pid).power = "hora_extra"
	combat.enemies.clear()
	combat.player(pid).attack_left = 0.0
	combat.player(pid).power_left = 6.0
	await _shot("clt_ligacao")
	combat.player(pid).power_left = 4.0
	await _shot("clt_hora_extra")
	for node in get_tree().root.find_children("*", "AnimatedSprite2D", true, false):
		if node is PlayerView:
			node.own_skins = false
	await _shot("clt_aura")
	for node in get_tree().root.find_children("*", "AnimatedSprite2D", true, false):
		if node is PlayerView:
			node.own_skins = true
	combat.player(pid).copied = true
	combat.player(pid).power_left = 9.6
	await _shot("mao_leve")
	combat.player(pid).power = "hexu"
	combat.player(pid).power_left = 5.0
	await _shot("hexu_copiado")
	combat.player(pid).copied = false
	combat.player(pid).power = "estouro"
	for shape: String in ["lobisomem", "gorila", "sapo"]:
		combat.player(pid).shape = shape
		combat.player(pid).power_left = 5.0
		await _shot(shape)
	combat.player(pid).power_left = 9.9
	await _shot("estouro")
	combat.player(pid).shape = ""
	combat.player(pid).power = "hexu"
	combat.player(pid).power_left = 9.6
	await _shot("hexu_montagem")
	combat.player(pid).power_left = 5.0
	await _shot("hexu")
	combat.player(pid).power = ""
	combat.player(pid).after = "hexu"
	combat.player(pid).after_left = 5.8
	await _shot("hexu_volta")
	combat.player(pid).after_left = 4.0
	await _shot("hexu_ressaca")
	combat.player(pid).after = "hora_extra"
	combat.player(pid).after_left = 9.0
	await _shot("clt_fadiga")
	combat.player(pid).power = "robo_lixo"
	combat.player(pid).power_left = 5.0
	combat.player(pid).copied = true
	await _shot("poder_robo")
	combat.player(pid).power = ""
	GameSession.submit_intent("combat.technique")
	combat.specs._deploy("ferreiro", pid, Specs.def("ferreiro").technique)
	combat.specs.turrets[-1].pos += Vector2(40, 10)
	await _shot("tecnica")
	world.travel_to("masmorra")
	combat.tick(0.0)
	await _shoot_perks(world, combat, pid)
	combat.blessings._grant(["vida", "comum"])
	for i in 3:
		await get_tree().process_frame  # a oferta fecha
	(get_child(0) as Node).open_skills()
	((get_child(0) as Node).inventory as SkillsPanel).show_tab("bonus")
	await _shot("habilidades_expedicao")
	(get_child(0) as Node).inventory.close()
	var rooms: Array = (world.map as DungeonMap).rooms
	for i in rooms.size() - 2:
		world.actor(pid).position = VillageMap.center_of(rooms[i].rect.position)  # no canto, a luta não começa
		world.tick(0.0)
		if i % 2 == 1:
			world.map.open_room(rooms[i])
	await _shot("masmorra")
	await _map_shot("mapa_masmorra")
	for room in rooms:
		if room.kind == "chefe":
			world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(2, 5))
	await _shot("minimapa_combate")
	combat.blessings.reset()
	await _shoot_expeditions(world, combat, pid)
	get_tree().quit()


func _map_shot(title: String) -> void:
	var scene: Node = get_child(-1)
	scene.open_map()
	await _shot(title)
	scene._close_map()


func _shoot_expeditions(world: GameModule, combat: GameModule, pid: String) -> void:
	world.travel_to("arredores")
	await _shot("volta")
	world.place(pid, VillageMap.center_of(world.map.exits.masmorra))
	var scene: Node = get_child(-1)
	scene.interact()
	scene.dialogue.select("ruinas_fumaca")
	await _shot("expedicoes")
	scene.dialogue.chosen.emit("ruinas_fumaca")
	await _shot("dificuldade")
	scene.dialogue.select("destilado")
	scene.dialogue._toggle()
	await _shot("dificuldade_modificadores")
	scene.dialogue.confirm()
	await _shot("expedicao_entrada")
	scene.interact()
	for id: String in ["ruinas_fumaca", "masmorra_fios", "templo_gosma"]:
		for number: int in [1, 2, 3]:
			world.start_expedition(id, 7)
			if number > 1:
				world._open_floor(id, number)
			combat.tick(0.0)
			var last: Dictionary = (world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
			world.actor(pid).position = VillageMap.center_of(last.rect.get_center() + Vector2i(0, 1))
			combat.tick(0.0)
			combat.player(pid).grace = 1.0e6
			await _shot("%s_%d" % [id, number])
			for eid: String in last.enemies:
				combat.companion_hit(pid, eid, 1.0e6, "")
			combat.tick(0.0)
			combat.blessings.reset()
			world.actor(pid).position += Vector2(28, 0)
			await _shot("%s_%d_vencido" % [id, number])


## Salas secretas, baú trancado, recursos e a barra do chefe.
func _shoot_finds(world: GameModule, combat: GameModule, pid: String) -> void:
	for id: String in ["ruinas_fumaca", "masmorra_fios", "templo_gosma", "masmorra_mago"]:
		world.start_expedition(id, 7)
		await get_tree().create_timer(2.5).timeout
		var map: DungeonMap = world.map
		var at := func(kind: String) -> Vector2i:
			return map.features.keys().filter(func(c: Vector2i) -> bool: return map.features[c].kind == kind)[0]
		var secret: Dictionary = map.rooms[-1]
		map.rooms[secret.links[0]].cleared = true
		combat.player(pid).grace = 1.0e6
		for spot: String in ["recurso", "bau_trancado", "rachadura"]:
			world.actor(pid).position = VillageMap.center_of(at.call(spot))
			await _shot("%s_%s" % [id, spot])
		get_child(-1).interact()
		await _shot(id + "_secreta")
		world.actor(pid).position = VillageMap.center_of(secret.rect.get_center() + Vector2i(0, 2))
		await _shot(id + "_secreta_dentro")
		await _map_shot(id + "_mapa")
	world._open_floor("masmorra_mago", 3)
	await get_tree().create_timer(2.5).timeout
	var last: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	world.actor(pid).position = VillageMap.center_of(last.rect.get_center() + Vector2i(0, 2))
	await get_tree().create_timer(0.3).timeout
	combat.player(pid).grace = 1.0e6
	for eid: String in last.enemies:
		combat.companion_hit(pid, eid, 60.0, "")
	await _shot("barra_do_chefe")


## Uma arma de cada efeito novo, com três criaturas em volta.
func _shoot_arsenal(world: GameModule, combat: GameModule, pid: String) -> void:
	var progression: Dictionary = ModuleRegistry.get_module("character").sheet(pid).progression
	var before := int(progression.level)
	progression.level = 30
	for id in ["bumerangue_de_madeira", "escopeta_de_energia", "zabumba_de_guerra", "disco_eletrico", "torreta_de_bolso",
			"totem_da_floresta", "ovo_de_dragao_encantado", "pexera_de_seu_toin", "raquete_encantada", "pato_de_borracha"]:
		ModuleRegistry.get_module("forge").add_weapon(pid, id, "compra")
		GameSession._last_seq.erase(pid)
		GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": id, "slot": 0}), pid)
		combat.enemies.clear()
		var foe := {}
		for offset: Vector2 in [Vector2(-46, 0), Vector2(-62, 30), Vector2(-62, -30)]:
			foe = combat.enemies[combat.spawn_enemy("golem", world.actor(pid).position + offset)]
		combat.tricks.reset()
		world.actor(pid).facing = "left"
		combat.player(pid).alcoholism = 100.0
		combat.player(pid).cooldown = 0.0
		combat._attack(pid, foe)
		await get_tree().create_timer(0.9 if DataRegistry.get_def("weapons", id).has("summon") else 0.2).timeout
		await _shot("arma_" + id)
	combat.enemies.clear()
	combat.tricks.reset()
	progression.level = before


func _shot(title: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])


func _shoot_perks(world: GameModule, combat: GameModule, pid: String) -> void:
	var scene: Node = get_child(-1)
	for seed_value in 3:
		combat.rng.seed = seed_value
		for i in 2:
			combat.blessings.cleared("andar")
		combat.blessings.tick(0.0)
		await get_tree().create_timer(OfferGate.SHOW).timeout
		await _shot("perks_%d" % seed_value)
		combat.blessings.offer = {}
		await get_tree().create_timer(0.1).timeout
	combat.blessings.offer = {"options": [["imortalidade_imperfeita", "pendente"], ["galinha", "pendente"], ["pacto_abismo", "pendente"]],
		"votes": {}, "left": 30.0, "looks": [11, 12, 13]}
	await get_tree().create_timer(OfferGate.SHOW).timeout
	await _shot("perks_textos")
	combat.blessings.offer = {}
	for id: String in ["pacto_abismo", "cabecao", "alma_blindada", "imortalidade_imperfeita", "galinha"]:
		combat.blessings._grant([id, "pendente"])
	var here: Vector2 = world.actor(pid).position
	var kinds := ["sombra", "caranguejo", "esfera", "sabao", "copia", "banana", "cuscuz"]
	combat.enemies.clear()
	combat.enemies[combat.spawn_enemy("slime", here + Vector2(-40, -20))].hen = 9.0
	for i in kinds.size():
		combat.perks.things.append({"kind": kinds[i], "owner": pid, "pos": here + Vector2(-72 + 24 * i, 28), "from": here,
			"to": here + Vector2(60, 0), "left": 0.3 if i > 4 else 9.0, "beat": 9.0, "points": 0.0, "hit": {}})
	combat.perks.things[5].from = here + Vector2(20, 0)
	await _shot("perks_campo")
	scene.open_inventory()
	scene.inventory.show_tab("perks")
	await _shot("perks_aba")
	scene.inventory.close()
	combat.enemies.clear()
	combat.blessings.reset()
	combat.perks.reset()
