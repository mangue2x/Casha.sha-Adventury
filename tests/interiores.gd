extends Node
## Entra em cada casa pela porta da rua, passa pelas portas internas, abre cada
## serviço e volta, com o jogo de verdade na tela. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/interiores.tscn -- --pasta=/caminho [--regiao=igarasselva] [--servicos] [--solidos]
## Sem --pasta só confere (serve com --headless). Sai com 0 se tudo deu certo.

var _folder := ""
var _region := ""
var _services := false
var _solids := false  # marca na foto o chão por onde dá para andar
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
		elif arg.begins_with("--regiao="):
			_region = arg.trim_prefix("--regiao=")
		elif arg == "--servicos":
			_services = true
		elif arg == "--solidos":
			_solids = true
	# O jogo termina de carregar os módulos depois de criar esta cena.
	_world = ModuleRegistry.get_module("world")
	_pid = GameSession.local_player_id
	_prepare()
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit.bind(2))
	await _frames(20)
	for id: String in _world.map.places:
		if DataRegistry.has_def("rooms", id):
			await _visit(id)
	print("RESULTADO: %d erros" % _errors)
	get_tree().quit(0 if _errors == 0 else 1)


## Personagem com pets, medalhas e itens, para as salas aparecerem cheias.
func _prepare() -> void:
	var save: Dictionary = ModuleRegistry.get_module("save").new_campaign()
	_check(save.ok, "campanha")
	var born := GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_check(born.ok, "ritual: %s" % str(born))
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	sheet.progression["combat_class"] = "lutador"
	sheet.progression.coins = 500
	for species: String in ["caramelo", "frajola", "carijo", "macaco"]:
		ModuleRegistry.get_module("pets").adopt(_pid, species)
	for id: String in DataRegistry.get_def("routes", "igarasselva").needs:
		ModuleRegistry.get_module("quests")._on_expedition_completed(_pid, id)
	var medal := 0
	sheet["arcade"] = {"records": {}, "medals": {}, "title": "", "hidden": []}
	for g in DataRegistry.list_defs("arcade_games"):
		medal = medal % 3 + 1
		sheet.arcade.medals[g.id] = medal
		sheet.arcade.records[g.id] = int(g.medals[medal - 1])
	for kind: String in ["fish", "ingredients", "materials"]:
		for d in DataRegistry.list_defs(kind):
			ModuleRegistry.get_module("alchemy").add_item(_pid, d.id, 5)
	sheet["home"] = {"trophy": "expedicao:ruinas_fumaca", "chest": {"tilapia": 12}, "notes": ["ultimo_cuscuz"]}
	sheet["bell"] = {"found": ["pulsos"]}  # a passagem da cripta aberta
	if _region != "":
		sheet.journal.get_or_add("stops", []).append(_region)
		sheet.location.region_id = _region


func _visit(place: String) -> void:
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places[place])
	await _frames(3)
	_scene.enter_place(place)
	var room := _scene.inventory as RoomPanel
	_check(room != null, "não abriu: " + place)
	if room == null:
		return
	await _look(room, place)
	for item: Dictionary in ModuleRegistry.get_module("scenery").pieces(place, _pid):
		if item.kind == "porta":
			_use(room, item)
			_check(room.place_id == item.to, "a porta de %s não levou a %s" % [place, item.to])
			await _look(room, item.to)
			_use(room, room.room.items.filter(func(i: Dictionary) -> bool: return i.get("to", "") == place)[0])
			_check(room.place_id == place, "não voltou de " + item.to)
			await _frames(12)
	_use(room, {"kind": "saida"})
	await _frames(2)
	_check(_scene.inventory == null and _world.near_place(_pid) == place, "não saiu de " + place)
	_check(ModuleRegistry.get_module("scenery").inside.is_empty(), "continua dentro de " + place)


func _look(room: RoomPanel, id: String) -> void:
	await _frames(24)
	_check(ModuleRegistry.get_module("scenery").inside.get(_pid, {}).get("room", "") == id, "o anfitrião não sabe da sala " + id)
	if _solids:
		_paint(room, id)
	await _shot(id)
	if not _services:
		return
	for item: Dictionary in ModuleRegistry.get_module("scenery").pieces(id, _pid):
		if item.kind == "servico":
			_use(room, item)
			await _frames(4)
			_check(room.child != null or room._told > 0.0, "sem resposta: " + item.service)
			if room.child != null:
				await _shot("%s_%s" % [id, str(item.service).replace(":", "_")])
				room.close()
			room._told = 0.0
			await _frames(2)


func _paint(room: RoomPanel, id: String) -> void:
	for x in range(0, 304, 3):
		for y in range(0, 140, 3):
			if ModuleRegistry.get_module("scenery").is_free(id, Vector2(x, y)):
				var dot := ColorRect.new()
				dot.position = Vector2(x, y)
				dot.color = Color(0, 1, 0.3, 0.8)
				dot.size = Vector2.ONE
				dot.z_index = 5
				room._stage.add_child(dot)


## Usa a peça que está desenhada agora: depois de fechar um serviço a sala é
## montada de novo.
func _use(room: RoomPanel, item: Dictionary) -> void:
	for p in room._pieces:
		if p.item == item or (item == {"kind": "saida"} and p.item.kind == "saida"):
			room.use(p)
			return
	_check(false, "peça sumiu: %s" % item)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(title: String) -> void:
	if _folder == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])


func _check(ok: bool, text: String) -> void:
	if not ok:
		_errors += 1
		printerr("FALHOU ", text)
