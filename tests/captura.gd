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
	for i in 2:
		combat.blessings.room_cleared()
	combat.blessings.tick(0.0)
	await _shot("bencao")
	combat.blessings.offer = {}
	combat.blessings._grant(["vida", "comum"])
	for i in 3:
		await get_tree().process_frame  # a oferta fecha
	(get_child(0) as Node).open_skills()
	((get_child(0) as Node).inventory as SkillsPanel).show_tab("bonus")
	await _shot("habilidades_expedicao")
	get_tree().quit()


func _shot(title: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
