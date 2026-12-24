extends Node
## Fotos da seleção bloqueada, do tutorial da bolsa e da aba Poderes, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_poderes.tscn -- --pasta=/caminho

var _folder := "user://poderes"


func _ready() -> void:
	Roster.pretend([])
	Unlocks.lending = false  # as fotos são das regras de verdade
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	menu.show_ritual()
	await get_tree().create_timer(1.0).timeout
	await _shot("selecao")
	for card in menu.root.get_children():
		if card is Button and card.size == Vector2(64, 78):
			card.pressed.emit()
			break
	await _shot("selecao_bloqueado")
	GameSession.request("character.perform_ritual", {"name": "Tonho", "look": {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul",
		"hat": "chapeu", "outfit": "manto", "cloth": "teal", "accessory": "capa", "gear": "palha"}}, func(r: Dictionary) -> void: print(r))
	menu.show_origin()
	await get_tree().create_timer(1.0).timeout
	await _shot("registro")
	menu.free()
	var character := ModuleRegistry.get_module("character")
	var pid := GameSession.local_player_id
	character.sheet(pid).identity.lineage = "mendigo"
	ModuleRegistry.get_module("combat").classes.choose(pid, "")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	var scene: Node = get_child(-1)
	scene._asked_class = true
	await get_tree().create_timer(3.0).timeout
	character.grant_unlock(pid, "mendigo", "passiva")
	await get_tree().create_timer(0.5).timeout
	scene._touch.show()
	await _shot("bolsa_pulsando")
	scene.open_inventory()
	await get_tree().create_timer(0.3).timeout
	await _shot("tutorial")
	scene.inventory.close()
	for step: String in ["especial", "dominio"]:
		character.grant_unlock(pid, "mendigo", step)
	for step: String in ["passiva", "especial"]:
		character.grant_unlock(pid, "clt", step)
	await get_tree().create_timer(1.0).timeout
	scene._touch.show()
	await _shot("aviso")
	scene.open_inventory()
	var bag: InventoryPanel = scene.inventory
	bag.show_tab("poderes")
	var page: PowersPage = bag.find_children("*", "PowersPage", true, false)[0]
	for slot: String in PowersPage.SLOTS:
		page.open(slot)
		page.pick("clt")
		await _shot("aba_" + slot)
	get_tree().quit()


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
