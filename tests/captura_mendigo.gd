extends Node
## Fotos das missões do Mendigo, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_mendigo.tscn -- --pasta=/caminho

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _folder := "user://mendigo"
var _pid: String
var _world: GameModule
var _combat: GameModule
var _scene: Node


func _ready() -> void:
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	_combat = ModuleRegistry.get_module("combat")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "look": LOOK}, func(_r: Dictionary) -> void: pass)
	ModuleRegistry.get_module("character").sheet(_pid).identity.lineage = "clt"
	_world.enter_village(_pid, "ardor", 5)
	_combat.classes.choose(_pid, "")
	ModuleRegistry.get_module("character").sheet(_pid).journal.get_or_add("expeditions", {})["ruinas_fumaca"] = 1
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	_scene = get_child(-1)
	_scene._asked_class = true
	Shortcuts.touch = true
	_scene._touch.show()
	await _wait(2.0)
	_world.start_expedition("ruinas_fumaca")
	_world.descend("")
	_world.descend("")
	await _wait(2.5)
	for cell: Vector2i in _world.map.features:
		if _world.map.features[cell].kind == "cativo":
			_world.actor(_pid).position = VillageMap.center_of(cell) + Vector2(0, 18)
	await _wait(1.0)
	await _shot("1_preso")
	_scene.interact()
	await _wait(1.0)
	await _shot("2_resgate")
	if _scene.inventory != null:
		_scene.inventory.close()
	_world.travel_to("vila")
	await _wait(2.5)
	await _talk("mendigo", 0, "3_vila")
	await _talk("mendigo", 2)
	await _talk("ferreiro", 1, "4_ferreiro")
	_scene.choose(0)
	await _wait(2.4)
	await _shot("5_curva")
	var panel: CurvePanel = _scene.inventory
	for s in 5:
		panel.game.strikes[s] = 0.9
	await _shot("6_curva_torta")
	panel.result = {"score": 80, "bent": true}
	panel._sent = true
	panel.refresh()
	await _shot("7_resultado")
	panel.close()
	ModuleRegistry.get_module("quests")._advance(_pid, "robo_de_re")
	await _talk("mendigo", 0, "8_cambio")
	_scene.choose(0)
	_scene.choose(0)
	await _wait(0.5)
	await _talk("mendigo", 1)
	_scene.choose(0)
	await _stage("baliza")
	await _talk("mendigo", 1)
	await _talk("mendigo", 1)
	_scene.choose(0)
	await _stage("marmita")
	await _talk("mendigo", 1)
	await _talk("mendigo", 5, "z_feijao")
	print("recompensas ", Unlocks.count(ModuleRegistry.get_module("character").sheet(_pid), "mendigo"))
	get_tree().quit()


## Anda até a pessoa, puxa conversa e escolhe `picks` vezes a primeira resposta.
func _talk(npc: String, picks: int, title := "") -> void:
	_world.actor(_pid).position = VillageMap.center_of(_world.map.npcs[npc]) + Vector2(0, 16)
	await _wait(0.5)
	if title != "":
		await _shot(title + "_antes")
	_scene._talk_to(npc)
	await _wait(0.4)
	for i in picks:
		_scene.choose(0)
		await _wait(0.2)
	await _wait(1.5 if title != "" else 0.1)
	if title != "":
		await _shot(title)


func _stage(title: String) -> void:
	await _wait(2.0)
	var stage: StoryStage = _combat.training.stage
	var last := -1
	var ready_at := 0.0
	var clock := 0.0
	while stage.on() and clock < 150.0:
		clock += get_process_delta_time()
		if stage.at != last:
			last = stage.at
			ready_at = clock + 1.4
		elif ready_at > 0.0 and clock >= ready_at:
			ready_at = 0.0
			await _shot("9_%s_%d" % [title, last])
		var now := stage.beat()
		var actor: Dictionary = _world.actor(_pid)
		match now.get("until", "fala"):
			"poder":
				if ready_at == 0.0:
					GameSession.submit_intent("combat.power", {})
			"dominio":
				if ready_at == 0.0:
					GameSession.submit_intent("combat.domain", {})
					if _combat.domain.intro > 0.0 and _combat.domain.intro < 0.9:
						await _shot("9_%s_abertura" % title)
			"vaga":
				actor.position = actor.position.move_toward(stage.zone_of(now).get_center(), 1.5)
			"vencer", "vida":
				if now.has("power") and ready_at == 0.0 and _combat.player(_pid).power == "":
					GameSession.submit_intent("combat.power", {})
				if not _combat.missiles.flying.is_empty() and _combat.missiles.flying[0].left < 0.3:
					await _shot("9_%s_missil" % title)
				for e: Dictionary in _combat.enemies.values():
					if now.has("power"):
						e.hp = maxi(e.hp, 20) if clock < 60.0 and _combat.missiles.burns.is_empty() else e.hp
					elif e.hp > 0:
						actor.position = actor.position.move_toward(e.pos + Vector2(0, 14), 2.0)
				GameSession.submit_intent("combat.attack", {"hold": not now.has("power")})
		await get_tree().process_frame
	print(title, " terminou em ", clock, " no momento ", last)
	await _wait(2.5)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
