extends Node
## Fotos e passeio por Jangamarelo.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_jangamarelo.tscn -- --pasta=/caminho [--hora=12]
## Com `--passeio` e `--write-movie arquivo.avi --fixed-fps 30`, anda pela cidade em vez de fotografar.

const PLACES := {"terminal": Vector2i(41, 61), "matheus": Vector2i(22, 62), "altar": Vector2i(31, 52), "praca": Vector2i(35, 42),
	"igreja": Vector2i(32, 31), "calcadao": Vector2i(53, 30), "praia": Vector2i(62, 41), "jangada": Vector2i(67, 41),
	"forte": Vector2i(66, 13), "cachoeira": Vector2i(14, 12), "peixaria": Vector2i(8, 37), "bar": Vector2i(6, 45), "casario": Vector2i(20, 24)}
const TOUR := [["olha", 0.6], ["anda", Vector2i(24, 62)], ["fala", "seu_matheus"], ["anda", Vector2i(21, 60)], ["entra", "matheus"],
	["anda", Vector2i(31, 51)], ["olha", 1.0], ["anda", Vector2i(34, 42)], ["olha", 1.2], ["anda", Vector2i(34, 30)], ["fala", "frei_damasio"],
	["anda", Vector2i(53, 31)], ["anda", Vector2i(61, 41)], ["fala", "cida_coco"], ["anda", Vector2i(68, 41)], ["olha", 1.2],
	["anda", Vector2i(66, 14)], ["olha", 1.0]]
const PACE := 96.0
const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _args := {}
var _pid: String
var _world: GameModule
var _scene: Node


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else ""
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "look": LOOK}, func(_r: Dictionary) -> void: pass)
	ModuleRegistry.get_module("character").sheet(_pid).progression["coins"] = 240
	ModuleRegistry.get_module("combat").classes.choose(_pid, "")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	_scene = get_child(-1)
	_scene._asked_class = true
	await _pause(0.5)
	_world.travel_region("jangamarelo")
	await _pause(2.5)
	_scene._end_tour()
	if _args.has("passeio"):
		await _walk()
	else:
		DirAccess.make_dir_recursive_absolute(_args.pasta)
		for id: String in PLACES:
			if _args.has("so") and id not in _args.so.split(","):
				continue
			_world.actor(_pid).position = VillageMap.center_of(PLACES[id])
			await _pause(1.2)
			_shot(id)
	get_tree().quit()


func _walk() -> void:
	for step: Array in TOUR:
		_scene._hud.visible = step[0] in ["fala", "entra"]  # andando, só o cenário
		match step[0]:
			"olha":
				await _pause(step[1])
			"anda":
				await _go(step[1])
			"fala":
				_scene._talk_to(step[1])
				await _pause(3.6)
				_scene._close_dialogue()
			"entra":
				_scene.enter_place(step[1])
				await _pause(3.0)
				_scene.inventory._open(StorePanel.market(step[1], "Comprar"))
				await _pause(2.0)
				_scene.inventory.child.close()
				await _pause(0.6)
				_scene.inventory.close()


func _go(goal: Vector2i) -> void:
	var a: Dictionary = _world.actor(_pid)
	var size: Vector2i = _world.map.size
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in size.y:
		for x in size.x:
			grid.set_point_solid(Vector2i(x, y), not _world.map.is_free(Vector2i(x, y)))
	var way := grid.get_id_path(VillageMap.cell_of(a.position), goal)
	assert(not way.is_empty(), "sem caminho até %s" % goal)
	for cell in way:
		var to := VillageMap.center_of(cell)
		while a.position.distance_to(to) > 1.0:
			await get_tree().process_frame
			a.dir = (to - a.position).normalized()
			a.position = a.position.move_toward(to, PACE * get_process_delta_time())
	a.dir = Vector2.ZERO


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args.pasta, title])


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
