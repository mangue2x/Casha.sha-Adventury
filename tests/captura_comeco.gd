extends Node
## Fotos do começo da aventura, na tela de um celular: a luta da praça com a aula da
## bolsa, a latinha, a Gosmona e o Guia.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_comeco.tscn -- --pasta=/caminho

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _folder := "user://comeco"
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
	Shortcuts.touch = true
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "look": LOOK}, func(_r: Dictionary) -> void: pass)
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	sheet.journal["prologue"] = {"step": "done"}
	sheet.identity.region = "ludegreens"
	_combat.classes.choose(_pid, "lutador")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	_scene = get_child(-1)
	_scene._asked_class = true
	_scene._touch.show()
	await _wait(1.5)
	if "--portal" in OS.get_cmdline_user_args():
		_world.travel_to("arredores")
		await _wait(2.5)
		_world.actor(_pid).position = VillageMap.center_of(_world.map.exits.vila + Vector2i.LEFT)
		await _wait(0.5)
		await _shot("portal_volta")
		get_tree().quit(0 if _scene._target().get("id") == "vila" and not _scene.minimap.visible else 1)
		return
	await _signs()
	GameSession.request("quests.alarm")
	await _stage("praca")
	await _talk("seu_tonho", 1, "2_toin")
	await _talk("ze_latinha", 1, "3_ze")
	_scene.choose(0)
	await _stage("latinha")
	ModuleRegistry.get_module("quests")._quests_of(_pid)["pe_na_estrada"] = {"step": 2, "done": false}
	_world.travel_to("arredores")
	await _wait(2.5)
	_world.actor(_pid).position = VillageMap.center_of(_world.map.marks["gosmona"]) + Vector2(-50, 0)
	await _wait(1.0)
	await _shot("5_gosmona")
	for e: Dictionary in _combat.enemies.values():
		if e.type == "gosmona":
			_combat.strike(e, _pid, {"raw": 9999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espada"})
	await _wait(0.6)
	await _shot("6_virou_tres")
	_scene.open_menu()
	await _wait(0.4)
	await _shot("7_menu")
	_scene.menu.open("guia")
	await _wait(0.3)
	await _shot("8_guia_poderes")
	for id: String in DataRegistry.list_ids("guide"):
		(_scene.menu.page as GuidePanel).show_topic(id)
		await _wait(0.1)
		await _shot("8_guia_" + id)
	get_tree().quit()


## A exclamação, a interrogação, a seta e o minimapa. Mexe só no progresso desta ficha.
func _signs() -> void:
	var book: Dictionary = ModuleRegistry.get_module("quests")._quests_of(_pid)
	for pair: Array in [["ze_latinha", "primeira_latinha", 2], ["valdir", "ultimo_romantico", 1]]:
		book["boas_vindas"] = {"step": 0, "done": true}
		book["passagem"] = {"step": 0, "done": true}
		book["pe_na_estrada"] = {"step": 0, "done": true}
		book[pair[1]] = {"step": pair[2], "done": false}
		_world.actor(_pid).position = VillageMap.center_of(VillageMap.SPAWN_CELL)
		await _wait(1.0)
		await _shot("1_seta_" + pair[0])
		if _world.map.npcs.has(pair[0]):
			_world.actor(_pid).position = VillageMap.center_of(_world.map.npcs[pair[0]]) + Vector2(-60, 20)
			await _wait(1.0)
			await _shot("1_sinal_" + pair[0])
			book[pair[1]].done = true
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places[BarSite.PLACE]) + Vector2(0, 14)
	await _wait(1.0)
	await _shot("1_porta_bar")
	_scene.open_map()
	await _wait(0.5)
	await _shot("1_mapa")
	_scene.map_panel.close()
	_scene.open_room(BarSite.PLACE)
	await _wait(1.5)
	await _shot("1_bar")
	var room: RoomPanel = _scene.find_children("*", "RoomPanel", true, false)[0]
	room.go("salao_bora", [])
	await _wait(1.0)
	await _shot("1_salao")
	room.leave()
	await _wait(1.0)
	for id: String in ["boas_vindas", "passagem", "pe_na_estrada", "primeira_latinha", "ultimo_romantico"]:
		book.erase(id)


func _talk(npc: String, picks: int, title: String) -> void:
	_world.actor(_pid).position = VillageMap.center_of(_world.map.npcs[npc]) + Vector2(0, 16)
	await _wait(0.5)
	_scene._talk_to(npc)
	await _wait(1.8)
	await _shot(title)
	for i in picks:
		_scene.choose(0)
		await _wait(1.5)
		await _shot("%s_%d" % [title, i + 1])


func _stage(title: String) -> void:
	await _wait(2.0)
	var stage: StoryStage = _combat.training.stage
	var last := -1
	var ready_at := 0.0
	var clock := 0.0
	while stage.on() and clock < 90.0:
		clock += get_process_delta_time()
		var now := stage.beat()
		if stage.at != last:
			last = stage.at
			ready_at = clock + 1.2
		elif ready_at > 0.0 and clock >= ready_at:
			ready_at = 0.0
			await _shot("%s_%d" % [title, last])
		elif ready_at == 0.0:
			match now.get("until", "fala"):
				"equipar":
					_scene.open_inventory()
					await _wait(0.3)
					await _shot(title + "_bolsa")
					var page: PowersPage = _scene.inventory.find_children("*", "PowersPage", true, false)[0]
					page.pick("mendigo")
					page.equip()
					await _wait(0.3)
					await _shot(title + "_bolsa_pronto")
					_scene.inventory.close()
				"especial":
					GameSession.submit_intent("combat.power", {})
				"bebeu":
					_scene.drink(0)
				"vencer":
					var actor: Dictionary = _world.actor(_pid)
					for e: Dictionary in _combat.enemies.values():
						if e.hp > 0:
							actor.position = actor.position.move_toward(e.pos + Vector2(0, 14), 2.0)
							break
					GameSession.submit_intent("combat.attack", {"hold": true})
		await get_tree().process_frame
	print(title, " terminou em ", clock, " no momento ", last)
	await _wait(2.5)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
