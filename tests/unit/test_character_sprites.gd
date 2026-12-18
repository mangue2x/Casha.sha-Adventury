extends TestCase
## Módulo 09 (Arte): folhas de sprite dos personagens e CharacterSpriteBuilder.

const SHEET_DIR := "res://assets/characters"


func _sheet_files() -> Array:
	return Array(DirAccess.get_files_at(SHEET_DIR)).filter(
		func(f: String) -> bool: return f.ends_with(".png"))


func test_sheets_exist_and_ids_are_valid() -> void:
	var files := _sheet_files()
	check(files.size() >= 1, "nenhuma folha em " + SHEET_DIR)
	for f in files:
		check(Ids.is_def_id(f.get_basename()), "ID de arquivo inválido: " + f)


func test_builder_creates_all_animations() -> void:
	for f in _sheet_files():
		var img := Image.load_from_file("%s/%s" % [SHEET_DIR, f])
		var frames := CharacterSpriteBuilder.build(ImageTexture.create_from_image(img))
		check(frames != null, "folha rejeitada: " + f)
		if frames == null:
			continue
		check_eq(frames.get_animation_names().size(), 8, f)
		for d in CharacterSpriteBuilder.DIRECTIONS:
			check_eq(frames.get_frame_count("idle_" + d), 2, "%s idle_%s" % [f, d])
			check_eq(frames.get_frame_count("walk_" + d), 4, "%s walk_%s" % [f, d])
			for a in ["idle_" + d, "walk_" + d]:
				for i in frames.get_frame_count(a):
					var r: Rect2 = (frames.get_frame_texture(a, i) as AtlasTexture).region
					check(not img.get_region(Rect2i(r)).is_invisible(), "quadro vazio %s %s %d" % [f, a, i])


func test_builder_rejects_wrong_size() -> void:
	var bad := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	check(CharacterSpriteBuilder.build(bad) == null, "aceitou folha de tamanho errado")


func test_direction_from_vector() -> void:
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(-1, 0.2)), "left")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(1, 0)), "right")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(0, -1)), "up")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(0.1, 1)), "down")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2.ZERO, "right"), "right")


func test_metadata_matches_game_races() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHEET_DIR + "/characters.json"))
	var races: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/races.json"))
	var ids: Array = races.entries.map(func(e: Dictionary) -> String: return e.id)
	for r in meta.options.race:
		check(r in ids, "raça de arte fora de data/races.json: " + r)
	for r in ids:
		check(r in meta.options.race, "raça sem traço visual: " + r)
