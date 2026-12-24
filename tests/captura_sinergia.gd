extends Node
## Fotos das sinergias: o cartão que fecha a dupla, o aviso e a página de perks.
##   godot --path . --rendering-driver opengl3 res://tests/captura_sinergia.tscn -- --pasta=/caminho

var _folder := "user://sinergias"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "ratao"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var gifts: Blessings = ModuleRegistry.get_module("combat").blessings
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	world.start_expedition("ruinas_fumaca", 5, "cerveja")
	await get_tree().create_timer(2.5).timeout
	gifts._grant(["chuva_cuscuz", "pendente"])
	gifts.offer = {"options": [["coracao_divino", "pendente"], ["arretado", "pendente"], ["pacto_abismo", "pendente"]], "votes": {}, "left": 30.0, "looks": [11, 22, 33]}
	await _shot("cartao", OfferGate.SHOW)
	get_child(-1).choose_blessing(1)
	await _shot("aviso_1", 0.45)
	await _shot("aviso_2", 0.35)
	await _shot("aviso_3", 1.0)
	gifts._grant(["vampirismo", "pendente"])
	get_child(-1).add_child(_page())
	await _shot("pagina", 0.6)
	get_tree().quit()


func _page() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 9
	layer.add_child(ActivePerksPanel.new())
	return layer


func _shot(title: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
