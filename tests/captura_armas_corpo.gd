extends Node
## Prancha das armas em jogo: uma linha por arma, parada nas quatro direções e em cada golpe da sequência, carregando
## e soltando a carga. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura_armas_corpo.tscn -- --pasta=/caminho [--armas=espada,lanca]

const HALF := Vector2i(130, 130)  # recorte em volta do jogador, em pixels da janela

var _folder := "user://capturas"
var _ids: Array = ["espada", "espadao_artur", "adaga", "machado", "foice_sombria", "martelo_de_guerra", "lanca", "manopla"]


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--armas="):
			_ids = Array(arg.trim_prefix("--armas=").split(","))
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(scene)
	scene.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "mendigo"}, func(_r: Dictionary) -> void: pass)
	scene.free()
	var progression: Dictionary = ModuleRegistry.get_module("character").sheet(pid).progression
	progression.level = 30
	progression["combat_class"] = ""
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var combat := ModuleRegistry.get_module("combat")
	var world := ModuleRegistry.get_module("world")
	world.travel_to("arredores")
	world.actor(pid).position += Vector2(-170, 40)  # longe da entrada da vila
	await get_tree().create_timer(3.0).timeout
	var sheet := Image.create(HALF.x * 2 * 12, HALF.y * 2 * _ids.size(), false, Image.FORMAT_RGBA8)
	for row in _ids.size():
		ModuleRegistry.get_module("forge").add_weapon(pid, _ids[row], "compra")
		GameSession._last_seq.erase(pid)
		GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": _ids[row], "slot": 0}), pid)
		combat.enemies.clear()
		var p: Dictionary = combat.player(pid)
		p.cooldown = 1.0e6
		Engine.time_scale = 0.0
		var column := 0
		for facing: String in ["down", "right", "up", "left"]:
			world.actor(pid).facing = facing
			p.attack_left = 0.0
			p.since_attack = 10.0
			await _cut(sheet, column, row, world.actor(pid).position)
			column += 1
		# Cada golpe da sequência em dois momentos; depois, a carga cheia e o golpe carregado.
		for i in 6:
			var steps: int = WeaponMoves.family(combat.weapon(pid)).get("steps", []).size()
			p.attack_dir = Vector2(1, 0.2).normalized()
			p.attack_left = 0.2
			p.step = mini(int(i / 2.0) + 1, steps)
			p.since_attack = [0.05, 0.12][i % 2]
			await _cut(sheet, column, row, world.actor(pid).position)
			column += 1
		world.actor(pid).facing = "right"
		p.attack_left = 0.0
		p.step = 0
		p.since_attack = 10.0
		p.charge = 1.6
		await _cut(sheet, column, row, world.actor(pid).position)
		p.charge = -1.0
		p.attack_left = 0.2
		p.since_attack = 0.1
		await _cut(sheet, column + 1, row, world.actor(pid).position)
		p.since_attack = 10.0
		await _cut(sheet, 0, row, world.actor(pid).position)
		world.actor(pid).facing = "down"
		p.attack_left = 0.0
		await _cut(sheet, 0, row, world.actor(pid).position)
		Engine.time_scale = 1.0
	sheet.save_png(_folder.path_join("golpes.png"))
	print("GOLPES OK")
	get_tree().quit()


func _cut(sheet: Image, column: int, row: int, at: Vector2) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var center := Vector2i(get_viewport().get_screen_transform() * get_viewport().get_canvas_transform() * (at + Vector2(0, -6)))
	sheet.blit_rect(image, Rect2i(center - HALF, HALF * 2), Vector2i(column, row) * HALF * 2)
