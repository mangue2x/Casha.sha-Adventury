extends TestCase
## Todo morador tem o tamanho e o formato do personagem do jogador.

const CELL := 16  # quadro do personagem


func _pixels(texture: Texture2D) -> Image:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	return image


func _first(sheet: Texture2D) -> Texture2D:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(0, 0, CELL, CELL)
	return frame


## Parado, ele cabe no quadro do personagem e não é menor que a Criança.
func _check_size(id: String, frame: Texture2D) -> void:
	var size := _pixels(frame).get_used_rect().size
	check(size.x >= 10 and size.x <= CELL and size.y >= 13 and size.y <= CELL, "%s mede %s" % [id, size])


func test_players_set_the_standard() -> void:
	for def in DataRegistry.list_defs("lineages"):
		var path := CharacterComposer.OWN_DIR + str(def.id) + ".png"
		if ResourceLoader.exists(path):
			_check_size(def.id, _first(load(path)))


func test_every_npc_has_the_size_of_the_player() -> void:
	for npc in DataRegistry.list_defs("npcs"):
		if DataRegistry.has_def("patrons", npc.id) or npc.id == "outro_jailson":
			_check_size(npc.id, Patrons.frames(npc.id).get_frame_texture("parado", 0))
		elif npc.id == "silvestre":
			_check_size(npc.id, DriverArt.frames().get_frame_texture("idle_down", 0))
		else:
			_check_size(npc.id, CharacterComposer.npc_frames(npc.id).get_frame_texture("idle_down", 0))


## Quem vende no balcão usa a mesma folha dos outros moradores.
func test_sellers_use_the_common_sheet() -> void:
	for item: Dictionary in DataRegistry.get_def("rooms", BarSite.PLACE).items:
		if item.kind == "vendedor":
			check(not item.has("art"), item.seller + " com desenho fora do padrão")
			check(ResourceLoader.exists(CharacterComposer.OWN_DIR + "npcs/%s.png" % item.seller), item.seller + " sem folha")
			_check_size(item.seller, CharacterComposer.npc_frames(item.seller).get_frame_texture("idle_down", 0))
