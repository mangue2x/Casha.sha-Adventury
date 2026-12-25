extends Node
## Fotos das katanas das bebidas: na mão, acordadas pela bebida, e na ferraria.
##   godot --path . --rendering-driver opengl3 res://tests/captura_katanas.tscn -- --pasta=/caminho

const HALF := Vector2i(110, 100)  # recorte em volta do jogador, em pixels da janela

var _folder := "user://katanas"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "mendigo"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var pid := GameSession.local_player_id
	var progression: Dictionary = ModuleRegistry.get_module("character").sheet(pid).progression
	progression.level = 30
	progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(scene)
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var forge := ModuleRegistry.get_module("forge")
	var alchemy := ModuleRegistry.get_module("alchemy")
	world.travel_to("arredores")
	world.actor(pid).position += Vector2(-170, 40)
	await get_tree().create_timer(3.0).timeout
	var katanas := DataRegistry.list_defs("weapons").filter(func(w: Dictionary) -> bool: return w.has("drink"))
	var sheet := Image.create(HALF.x * 2 * 4, HALF.y * 2 * katanas.size(), false, Image.FORMAT_RGBA8)
	for row in katanas.size():
		var id: String = katanas[row].id
		forge.add_weapon(pid, id, "fabrica")
		GameSession._last_seq.erase(pid)
		GameSession.receive_remote_intent(Intent.make("combat.equip", pid, 1, {"weapon": id, "slot": 0}), pid)
		combat.enemies.clear()
		var p: Dictionary = combat.player(pid)
		p.cooldown = 1.0e6
		world.actor(pid).facing = "right"
		Engine.time_scale = 0.0
		for column in 4:
			if column == 2:
				alchemy.effects(pid).append({"id": "teste", "slot": 0, "seal": katanas[row].drink, "name": "", "element": "", "mods": {}, "visual": "", "shield": 0.0, "left": 60.0})
			p.attack_dir = Vector2(1, 0.2).normalized()
			p.attack_left = 0.2 if column % 2 == 1 else 0.0
			p.step = 1
			p.since_attack = 0.1 if column % 2 == 1 else 10.0
			for i in 3:
				await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			var at := Vector2i(get_viewport().get_screen_transform() * get_viewport().get_canvas_transform() * (world.actor(pid).position as Vector2))
			sheet.blit_rect(shot, Rect2i(at - HALF - Vector2i(0, 16), HALF * 2), Vector2i(column * HALF.x * 2, row * HALF.y * 2))
		alchemy.effects(pid).clear()
		Engine.time_scale = 1.0
	sheet.save_png(_folder + "/mao.png")
	forge.smith(pid).level = 8
	alchemy.add_item(pid, "ferro_bruto", 9)
	alchemy.add_item(pid, "selo_01", 7)
	ModuleRegistry.get_module("character").add_coins(pid, 900)
	var panel := ForgePanel.new()
	scene._open_page(panel)
	for page: Array in [["Fabricar", "receita_katana_pitu"], ["Fabricar", "receita_katana_slova_tradicional"], ["Receitas", "receita_katana_itaipava"]]:
		panel.show_tab(page[0])
		for i in 9:
			var ids: Array = panel.tabs[page[0]].call().map(func(x: Dictionary) -> String: return x.id)
			if ids.find(page[1]) / (ForgePanel.COLUMNS * ForgePanel.ROWS) == panel.page:
				break
			panel.turn(1)
		panel.select(page[1])
		await _shot("%s_%s" % [page[0], page[1]])
	panel.close()
	var arms := WeaponsPanel.new()
	scene._open_page(arms)
	await _shot("armas")
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
