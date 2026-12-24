extends Node
## Pranchas das armaduras em cada personagem e fotos das telas. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura_armaduras.tscn -- --pasta=/caminho
## Com --headless saem só as pranchas. Rode com outro APPDATA: cria campanha.

var _folder := "user://capturas"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	for set_id in DataRegistry.list_ids("armors"):
		_board(set_id)
	if DisplayServer.get_name() != "headless":
		await _screens()
	print("ARMADURAS OK")
	get_tree().quit()


## Uma linha por personagem e direção: parado e andando, ações e esquiva.
func _board(set_id: String) -> void:
	var look := {}
	for slot: String in Armor.SLOTS:
		look[slot] = set_id
	var people: Array = DataRegistry.list_defs("lineages").map(func(l: Dictionary) -> Dictionary:
		return {"race": l.body, "lineage": l.id, "appearance": l.appearance})
	for hat: String in ["nenhum", "chapeu_mago"]:  # montados por camadas
		people.append({"race": "humano", "lineage": "", "appearance": {"skin": "humano_medio", "hair": "longo", "hair_color": "loiro",
			"cloth": "verde", "outfit": "manto", "hat": hat, "accessory": "capa"}})
	people.append(people[0].merged({"casual": Casual.FIRST}, true))
	var out := Image.create(18 * 16, people.size() * 64, false, Image.FORMAT_RGBA8)
	out.fill(Color("5a7a50"))
	for i in people.size():
		var x := 0
		var parts: Array = [CharacterComposer.base_sheet(people[i], look), CharacterComposer.action_sheet(people[i], look)]
		if CharacterComposer.own_sheet(people[i]) != null:
			parts.append(CharacterComposer.dodge_sheet(people[i], look))
		for part: Texture2D in parts:
			out.blend_rect(part.get_image(), Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, i * 64))
			x += int(part.get_width())
	out.resize(out.get_width() * 4, out.get_height() * 4, Image.INTERPOLATE_NEAREST)
	out.save_png(_folder.path_join("prancha_%s.png" % set_id))


func _screens() -> void:
	var pid := GameSession.local_player_id
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(scene)
	scene.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "clt"}, func(_r: Dictionary) -> void: pass)
	scene.free()
	var armor := ModuleRegistry.get_module("armor")
	var village: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(village)
	await get_tree().create_timer(3.0).timeout
	for id: String in ["couro_capacete", "ferro_capacete", "couro_peitoral", "couro_luvas", "couro_calca", "couro_sapatos"]:
		var piece: Dictionary = armor.add_piece(pid, id, "compra")
		if id != "ferro_capacete":
			GameSession.request("armor.equip", {"armor": piece.instance_id}, func(_r: Dictionary) -> void: pass)
	if village.inventory != null:
		village.inventory.close()
	await _photo("vila")
	if village.inventory != null:
		village.inventory.close()
	village._open_page(SheetPanel.new())
	await _photo("ficha")
	if village.inventory != null:
		village.inventory.close()
	village._open_page(ArmorPanel.new())
	await _photo("armaduras")
	village.inventory.select(Armor.owned(ModuleRegistry.get_module("character").sheet(pid))[1].instance_id)
	await _photo("comparar")
	if village.inventory != null:
		village.inventory.close()
	village._open_page(ArmorPanel.trying("zero"))
	await _photo("prova")
	if village.inventory != null:
		village.inventory.close()
	village._open_page(ForgePanel.new())
	village.inventory.select("couro_peitoral")
	await _photo("loja")
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	ModuleRegistry.get_module("character").add_coins(pid, 900)
	for item: String in ["sucata", "retalho_curtido"]:
		ModuleRegistry.get_module("alchemy").add_item(pid, item, 12)
	var pieces := Armor.owned(sheet)
	pieces[0].integrity = 12
	pieces[2].integrity = 0
	pieces[2].refine = 2
	pieces[1].favorite = true
	village.inventory.open_armor()
	var forge: ArmorForge = village.inventory.get_child(-1)
	forge.select("couro_peitoral")
	await _photo("forja_fabricar")
	forge.select("ferro_luvas")
	await _photo("forja_sem_molde")
	for id: String in ["Reforçar", "Reparar", "Desmontar", "Aparência"]:
		forge.show_tab(id)
		await _photo("forja_" + id.to_lower().replace("ç", "c").replace("ê", "e"))
	ModuleRegistry.get_module("world").actor(pid).position = VillageMap.center_of(ModuleRegistry.get_module("world").map.places.ferraria)
	GameSession.request("armor.craft", {"id": "couro_calca"}, func(_r: Dictionary) -> void: pass)
	forge.show_tab("Fabricar")
	forge.play()
	var game := forge.get_children().filter(func(n: Node) -> bool: return n is ArmorGamePanel)[0] as ArmorGamePanel
	await get_tree().create_timer(3.0).timeout
	await _photo("forja_minigame")
	game.result = {"piece": Armor.create("couro_calca", pid, "fabrica").merged({"quality": "A", "max_integrity": 115, "maker": "Tonho", "maker_id": pid}, true), "score": 84, "levels": 0}
	game._board.hide()
	game.refresh()
	await _photo("forja_resultado")
	village.inventory.close()
	village._open_page(ArmorPanel.new())
	village.inventory.select_slot("peitoral")
	await _photo("ficha_quebrada")
	ModuleRegistry.get_module("armor").sources.earned(pid, "nevoa")
	ModuleRegistry.get_module("armor").sources.earned(pid, "cacto")
	village.inventory.select_slot("peitoral")
	await _photo("ficha")
	village.inventory.open_guide()
	await _photo("diario_armaduras")


func _photo(file: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(file + ".png"))
