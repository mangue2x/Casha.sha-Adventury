extends Node
## Anda pelo mapa ampliado de Igarasselva com o jogo de verdade: fotografa cada
## marco, vê a aula dos macacos, entra no portal 01 e confere os acessos. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/passeio.tscn -- --pasta=/caminho
## Sem --pasta só confere (serve com --headless). Sai com 0 se tudo deu certo.

const ISLAND := "igarasselva"

var _folder := ""
var _errors := 0
var _world: GameModule
var _pid := ""
var _scene: Node


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
			DirAccess.make_dir_recursive_absolute(_folder)
	_world = ModuleRegistry.get_module("world")
	_pid = GameSession.local_player_id
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit.bind(2))
	_check(ModuleRegistry.get_module("save").new_campaign().ok, "campanha")
	_check(GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"}).ok, "ritual")
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	sheet.progression["combat_class"] = "lutador"
	sheet.location.region_id = ISLAND
	sheet.journal.get_or_add("stops", []).append(ISLAND)
	var pets := ModuleRegistry.get_module("pets")
	pets.adopt(_pid, "caramelo")
	for id: String in DataRegistry.get_def("routes", ISLAND).needs:
		ModuleRegistry.get_module("quests")._on_expedition_completed(_pid, id)
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	await _frames(20)
	for cell: Vector2i in _world.map.landmarks:
		await _go(VillageMap.center_of(cell))
		await _shot(str(_world.map.landmarks[cell]).to_snake_case().replace(" ", "_"))
	for id: String in _world.map.places:
		await _go(VillageMap.center_of(_world.map.places[id]))
		_check(_world.near_place(_pid) == id, "porta errada: " + id)
	await _go(Vector2(1120, 646))
	await _shot("clareira_da_igreja")
	await _go(MonkeyLesson.PLANKS.get_center())
	await _until(func() -> bool: return _scene._lesson.phase == MonkeyLesson.WARN, "os macacos não avisaram")
	await _frames(30)
	await _shot("macacos_aviso")
	await _until(func() -> bool: return _scene._lesson.phase == MonkeyLesson.STAY, "o macaco não pulou")
	await _shot("macacos_queda")
	_scene.open_map()
	await _frames(20)
	await _shot("mapa")
	_scene._close_map()
	# Portal 01: fechado para quem não venceu, aberto para quem já venceu.
	await _go(VillageMap.center_of(_world.map.places.portal_01))
	_scene.enter_place("portal_01")
	await _frames(4)
	_check(_scene.dialogue != null and _world.map.area == "vila", "o portal abriu cedo")
	await _shot("portal_fechado")
	_scene._close_dialogue()
	ModuleRegistry.get_module("quests")._on_expedition_completed(_pid, "masmorra_mago")
	_scene.enter_place("portal_01")
	_scene._take_access("masmorra_mago")
	await _until(func() -> bool: return _scene.dialogue is ExpeditionPanel, "a escolha da expedição não abriu")
	_check(_scene.dialogue != null and _scene.dialogue.get("selected") == "masmorra_mago", "abriu em outra expedição")
	await _shot("portal_aberto")
	# As três passagens da Vila Inicial, no lugar das torres.
	_scene._close_dialogue()
	_world.travel_region("vila_inicial" if DataRegistry.has_def("regions", "vila_inicial") else "ardor")
	await _until(func() -> bool: return not Transitions.busy and not _world.waiting() and _scene._drawn_map == _world.map, "a volta para a Vila Inicial")
	for id: String in ["torre_ludgreen", "torre_nobre", "torre_piratobas"]:
		await _go(VillageMap.center_of(_world.map.places[id]))
		_scene.enter_place(id)
		await _frames(6)
		_check(_scene.dialogue != null, "a passagem não respondeu: " + id)
		await _shot("passagem_" + id)
		_scene._close_dialogue()
	print("RESULTADO: %d erros" % _errors)
	get_tree().quit(0 if _errors == 0 else 1)


func _go(at: Vector2) -> void:
	_world.actor(_pid).position = at
	await _frames(8)


func _until(done: Callable, what: String) -> void:
	var limit := Time.get_ticks_msec() + 20000
	while not done.call():
		if Time.get_ticks_msec() > limit:
			_check(false, what)
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(title: String) -> void:
	if _folder == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
		print("FALHA ", what)
