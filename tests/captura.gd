extends Node
## Tira fotos das telas para conferir o visual. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura.tscn -- --pasta=/caminho

var _folder := "user://capturas"


func _ready() -> void:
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
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	await _shot("vila")
	var combat := ModuleRegistry.get_module("combat")
	var world := ModuleRegistry.get_module("world")
	var pid := GameSession.local_player_id
	world.travel_to("arredores")
	await _shot("arredores")
	combat.spawn_enemy("slime", world.actor(pid).position + Vector2(-24, 0))
	combat._hurt_player(pid, 1, combat.player(pid).max_shield + 1.0, "")
	await _shot("combate")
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
	await _shoot_expeditions(world, combat, pid)
	get_tree().quit()


func _shoot_expeditions(world: GameModule, combat: GameModule, pid: String) -> void:
	world.travel_to("arredores")
	await _shot("volta")
	world.place(pid, VillageMap.center_of(world.map.exits.masmorra))
	var scene: Node = get_child(-1)
	scene.interact()
	scene.dialogue.select("ruinas_fumaca")
	await _shot("expedicoes")
	scene.dialogue.chosen.emit("ruinas_fumaca")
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
		await _shot("perks_%d" % seed_value)
		combat.blessings.offer = {}
		await get_tree().create_timer(0.1).timeout
	combat.blessings.offer = {"options": [["imortalidade_imperfeita", "pendente"], ["galinha", "pendente"], ["pacto_abismo", "pendente"]],
		"votes": {}, "left": 30.0, "looks": [11, 12, 13]}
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
