extends Node
## Fotos das histórias do Bora Bora: missões, gruta, títulos e diário. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_sofrencia.tscn -- --pasta=/caminho

var _folder := "user://capturas_sofrencia"
var _pid := ""
var _scene: Node
var _world: GameModule
var _quests: GameModule


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	_quests = ModuleRegistry.get_module("quests")
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	opening.free()
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	_stage("ardor", "vila")
	await _wait(0.3)
	if is_instance_valid(_scene.inventory):
		_scene.inventory.close()  # o convite do Mestre de Lutas
	_start("muie_me_deixou", 1)
	_start("gaia_interdimensional", 0)
	_stand(ModuleRegistry.get_module("scenery").base_of(DataRegistry.get_def("spots", "fotografia")) + Vector2(-18, 6))
	await _wait(0.5)
	await _shot("pista")
	GameSession.submit_intent("scenery.use", {"spot": "fotografia"})
	_scene._open_panel("Pista", DataRegistry.get_def("spots", "fotografia").text, [["Fechar", _scene._close_dialogue]])
	await _wait(0.3)
	await _shot("fotografia")
	_scene._close_dialogue()

	if is_instance_valid(_scene.inventory):
		_scene.inventory.close()
	_stand(VillageMap.center_of(_world.map.places[BarSite.PLACE]))
	_scene.enter_place(BarSite.PLACE)
	var room: RoomPanel = _scene.inventory
	await _wait(0.2)
	room.go("salao_bora", [36, 124])
	await _wait(0.6)
	var patrons := ModuleRegistry.get_module("patrons")
	ModuleRegistry.get_module("character").sheet(_pid).journal.decisions.append({"id": "seu_ednaldo/inicio", "option": 0})
	room.me = patrons.place_of("seu_ednaldo") + Vector2(0, 10)
	await _wait(0.3)
	room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "seu_ednaldo")[0])
	await _wait(0.3)
	for i in 3:
		await _shot("entrega_%d" % i)
		room.child._choose(0)
		await _wait(0.3)
	await _shot("entrega_3")
	room.leave()
	await _wait(0.2)
	if is_instance_valid(_scene.inventory):
		_scene.inventory.leave()  # do salão se volta ao balcão

	_stage("igarasselva", "arredores")
	_stand(VillageMap.center_of(_world.map.places.gruta_espelho) + Vector2(14, 8))
	await _wait(0.5)
	await _shot("fenda")
	_stand(VillageMap.center_of(_world.map.places.gruta_espelho))
	_scene.enter_place("gruta_espelho")
	room = _scene.inventory
	await _wait(0.4)
	room.me = Vector2(166, 112)
	await _wait(0.4)
	await _shot("gruta")
	room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "outro_jailson")[0])
	await _wait(0.3)
	await _shot("clone")
	room.leave()
	await _wait(0.2)
	if is_instance_valid(_scene.inventory):
		_scene.inventory.leave()  # do salão se volta ao balcão

	_start("gaia_interdimensional", 0, true)
	Trophies.award(_pid, Trophies.of_quest("gaia_interdimensional"))
	for r in DataRegistry.list_defs("rumors").slice(0, 9):
		ModuleRegistry.get_module("rumors").tell(_pid, r.npc)
	ModuleRegistry.get_module("rumors").check(_pid, "ponto", "botija")
	ModuleRegistry.get_module("rumors").check(_pid, "expedicao", "templo_gosma")
	for panel: PagePanel in [QuestsPanel.new(), TrophyPanel.new(), SheetPanel.new()]:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		layer.add_child(panel)
		await _wait(0.2)
		await _shot("painel_" + panel.get_script().get_global_name().to_lower())
		if panel is QuestsPanel:
			panel._show(true)
			await _shot("rumores")
		if panel is TrophyPanel:
			(panel._list.get_parent() as ScrollContainer).scroll_vertical = 9999
			await _shot("trofeus_fim")
		layer.free()
	get_tree().quit()


func _start(quest: String, step: int, done := false) -> void:
	_quests._quests_of(_pid)[quest] = {"step": step, "done": done, "seen": [], "count": 0}


func _stand(at: Vector2) -> void:
	_world.actor(_pid).position = at


func _stage(region: String, area: String) -> void:
	_world.map = _world._generate(region, area, 5)
	_world.add_actor(_pid)
	_world.tick(0.01)
	_scene._drawn_map = _world.map
	_scene._build_stage()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
