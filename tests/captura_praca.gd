extends Node
## Pinta o chão dos palcos na praça (assets/missoes/praca_<região>.png) a partir da
## vila de verdade, sem gente, árvores sorteadas nem caixas, e mostra onde se pisa.
## Rode de novo quando a praça mudar e copie as linhas para `plan`, em data/stages.json.
##   xvfb-run godot --path . --rendering-driver opengl3 res://tests/captura_praca.tscn

const CUT := Rect2i(14, 9, 33, 23)  # células da vila que viram o palco
const FIXED: Array[Vector2i] = [Vector2i(18, 15), Vector2i(45, 15), Vector2i(39, 21), Vector2i(41, 21), Vector2i(36, 31)]
## O desenho é uma pintura só, então ninguém passa por trás de casa, muro ou placa.
const TALL: Array[Rect2i] = [Rect2i(32, 9, 7, 7), Rect2i(14, 12, 5, 4), Rect2i(39, 12, 7, 4), Rect2i(14, 19, 9, 6), Rect2i(38, 19, 9, 6),
	Rect2i(29, 18, 3, 4), Rect2i(26, 11, 2, 3), Rect2i(25, 16, 1, 4), Rect2i(35, 16, 1, 2), Rect2i(25, 22, 1, 2), Rect2i(35, 22, 1, 2),
	Rect2i(14, 28, 33, 4)]


func _ready() -> void:
	var world := ModuleRegistry.get_module("world")
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		ModuleRegistry.get_module("save").new_campaign()
		GameSession.request("character.perform_ritual", {"name": "Zefa", "look": {"skin": "feral", "hair": "tranca", "hair_color": "rosa",
			"eye": "azul", "hat": "chapeu", "outfit": "manto", "cloth": "teal", "accessory": "capa", "gear": "palha"}}, func(_r: Dictionary) -> void: pass)
		ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).identity.region = region
		var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
		scene._asked_class = true
		add_child(scene)
		await get_tree().create_timer(1.0).timeout
		var map: VillageMap = world.map
		map.features.clear()
		map.trees = map.trees.filter(func(t: Vector2i) -> bool: return not CUT.grow(2).has_point(t))
		map.props = map.props.filter(func(p: Dictionary) -> bool: return p.art != "detalhes" or p.cell in FIXED)
		scene.set_process(false)
		scene._build_stage()
		for node in scene._objects.get_children():
			if node is AnimatedSprite2D:
				node.hide()
		scene._marker.hide()
		scene._hud.hide()
		var view := SubViewport.new()
		view.size = CUT.size * VillageMap.TILE
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(view)
		scene._stage.reparent(view, false)
		scene._stage.position = -CUT.position * VillageMap.TILE
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://assets/missoes/praca_%s.png" % region)
		view.queue_free()
		scene.queue_free()
		await get_tree().process_frame
	print("PLANO ", JSON.stringify(_plan()))
	get_tree().quit()


func _plan() -> Array:
	var free := func(cell: Vector2i) -> bool:
		return CUT.grow(-1).has_point(cell) and not TALL.any(func(r: Rect2i) -> bool: return r.has_point(cell))
	var rows := []
	for y in range(CUT.position.y, CUT.end.y):
		var row := ""
		for x in range(CUT.position.x, CUT.end.x):
			row += "." if free.call(Vector2i(x, y)) else "#"
		rows.append(row)
	return rows
