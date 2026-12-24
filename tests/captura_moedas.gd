extends Node
## Fotos do dinheiro na tela: saldo, ganho, gasto, reforço, oferta e resultado.
##   godot --path . --rendering-driver opengl3 res://tests/captura_moedas.tscn -- --pasta=/caminho

var _folder := "user://moedas"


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
	var pid := GameSession.local_player_id
	var character := ModuleRegistry.get_module("character")
	character.sheet(pid).progression["coins"] = 1240
	character.sheet(pid).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().create_timer(2.5).timeout
	await _shot("saldo")
	character.add_coins(pid, 85)
	await _shot("ganho")
	character.spend_coins(pid, 300)
	await _shot("gasto")
	var alchemy := ModuleRegistry.get_module("alchemy")
	alchemy.add_item(pid, "ferro_bruto", 9)
	var forge := ModuleRegistry.get_module("forge")
	forge.add_weapon(pid, "espada", "compra", {"plus": 1})
	var panel := ForgePanel.new()
	panel.tab = "Reforçar"
	scene._open_page(panel)
	await _shot("reforco")
	scene.inventory.close()
	scene._open_page(StorePanel.market("mercado", "Ofertas"))
	await _shot("ofertas")
	scene.inventory.close()
	await get_tree().process_frame
	scene._open_page(RoomPanel.create("mercado"))
	await _shot("mercado")
	scene.inventory.close()
	await get_tree().process_frame
	ModuleRegistry.get_module("world").start_expedition("ruinas_fumaca", 7, "cerveja")
	await get_tree().create_timer(3.0).timeout
	ModuleRegistry.get_module("combat").blessings._open()
	await _shot("elixires")
	ModuleRegistry.get_module("combat").blessings.reset()
	await get_tree().process_frame
	scene._touch.hide()
	scene._hud.add_child(ResultPanel.create({"name": "Ruínas da Fumaça", "difficulty": "cerveja", "rank": "A", "time": 412.0, "rooms": 14,
		"falls": 0, "coins": 150, "earned": 437, "record": true, "trophies": []}))
	await get_tree().create_timer(1.0).timeout
	await _shot("resultado")
	get_tree().quit()


func _shot(name: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
