extends Node
## Quadros do Flash Negro, da carga ao impacto, para montar um GIF. Com --caso=comum
## ou --caso=chefe, o golpe final.
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/captura_flash.tscn -- --pasta=/caminho

const FRAMES := 105
const FRAME := Vector2i(800, 450)  # recorte em volta do herói

var _folder := "user://flash"
var _case := "golpe"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--caso="):
			_case = arg.trim_prefix("--caso=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	ModuleRegistry.get_module("character").sheet(pid).progression.level = 30
	ModuleRegistry.get_module("character").sheet(pid).journal["quests"] = {"tapa_mulesta": {"step": 1, "done": true}}
	world.travel_to("arredores")
	await get_tree().create_timer(3.0).timeout
	ModuleRegistry.get_module("forge").add_weapon(pid, "espada", "compra")
	GameSession._last_seq.erase(pid)
	GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": "espada", "slot": 0}), pid)
	combat.enemies.clear()
	world.actor(pid).facing = "right"
	var foe: Dictionary = combat.enemies[combat.spawn_enemy({"golpe": "golem", "comum": "espadachim_da_bruma", "chefe": "guardiao"}[_case], world.actor(pid).position + Vector2(20, 0))]
	foe.merge({"hp": {"golpe": 5000, "comum": 700, "chefe": 250}[_case], "max_hp": 5000, "blind": 3.0, "held": 3.0}, true)
	combat.player(pid).merge({"cooldown": 0.0, "alcoholism": 10.0, "max_hp": 999, "hp": 999.0}, true)
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await get_tree().create_timer(0.5).timeout
	world.actor(pid).position = _open_spot(world)
	combat.enemies[foe.id].dir = Vector2.LEFT
	await get_tree().create_timer(0.5).timeout
	foe.pos = world.actor(pid).position + Vector2(20, 0)
	print("herói na tela em ", get_viewport().get_canvas_transform() * world.actor(pid).position)
	Input.action_press("charge")
	for i in FRAMES:
		if Input.is_action_pressed("charge") and combat.player(pid).charge >= 1.18:
			print("solta no quadro ", i)
			Input.action_release("charge")
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var hero: Vector2 = get_viewport().get_canvas_transform() * world.actor(pid).position * 2.0
		var corner := (Vector2i(hero) - Vector2i(330, 270)).clamp(Vector2i.ZERO, image.get_size() - FRAME)
		image.get_region(Rect2i(corner, FRAME)).save_png("%s/%03d.png" % [_folder, i])
		await get_tree().process_frame
	print("flash ", foe.flash, " alcoolismo ", combat.player(pid).alcoholism, "/", combat.player(pid).max_alcoholism)
	get_tree().quit()


## Um lugar com chão livre em volta, para o empurrão aparecer.
func _open_spot(world: GameModule) -> Vector2:
	for y in range(14, world.map.size.y - 14):
		for x in range(14, world.map.size.x - 14):
			if range(-3, 7).all(func(i: int) -> bool: return range(-3, 4).all(func(j: int) -> bool: return world.map.is_free(Vector2i(x + i, y + j)))):
				return VillageMap.center_of(Vector2i(x, y))
	return world.actor(GameSession.local_player_id).position
