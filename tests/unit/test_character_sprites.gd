extends TestCase
## Módulo 09 (Arte): folhas de sprite dos personagens e CharacterSpriteBuilder.

const SHEET_DIR := "res://assets/characters"


func _sheet_files() -> Array:
	return Array(DirAccess.get_files_at(SHEET_DIR)).filter(
		func(f: String) -> bool: return f.ends_with(".png") and not DataRegistry.has_def("lineages",
			f.get_basename().trim_suffix("_retrato")))


func test_sheets_exist_and_ids_are_valid() -> void:
	var files := _sheet_files()
	check(files.size() >= 1, "nenhuma folha em " + SHEET_DIR)
	for f in files:
		check(Ids.is_def_id(f.get_basename()), "ID de arquivo inválido: " + f)


func test_builder_creates_all_animations() -> void:
	for f in _sheet_files():
		var img := Image.load_from_file("%s/%s" % [SHEET_DIR, f])
		var frames := CharacterSpriteBuilder.build(Hd.half(img) if img.get_width() > 96 else ImageTexture.create_from_image(img))
		check(frames != null, "folha rejeitada: " + f)
		if frames == null:
			continue
		check_eq(frames.get_animation_names().size(), 8, f)
		for d in CharacterSpriteBuilder.DIRECTIONS:
			check_eq(frames.get_frame_count("idle_" + d), 2, "%s idle_%s" % [f, d])
			check_eq(frames.get_frame_count("walk_" + d), 4, "%s walk_%s" % [f, d])
			for a in ["idle_" + d, "walk_" + d]:
				for i in frames.get_frame_count(a):
					check(not Hd.cell(frames.get_frame_texture(a, i)).is_invisible(), "quadro vazio %s %s %d" % [f, a, i])


func test_walking_uses_unmodified_art_and_keeps_stride() -> void:
	var path := CharacterComposer.OWN_DIR + "npcs/seu_tonho.png"
	var sheet := Hd.sheet(path)
	var source := Hd.image(sheet)
	var frames := CharacterSpriteBuilder.build(sheet)
	for row in CharacterSpriteBuilder.DIRECTIONS.size():
		var clip := "walk_" + CharacterSpriteBuilder.DIRECTIONS[row]
		check_eq(frames.get_animation_speed(clip), CharacterSpriteBuilder.WALK_FPS, clip)
		for step in frames.get_frame_count(clip):
			var original := source.get_region(Rect2i((step + 2) * 32, row * 32, 32, 32))
			var pose := Hd.cell(frames.get_frame_texture(clip, step))
			check_eq(pose.get_data(), original.get_data(), clip)
	check_eq(CharacterSpriteBuilder.walk_direction(Vector2.UP, "left"), "left")
	check_eq(CharacterSpriteBuilder.walk_direction(Vector2.DOWN, "right"), "right")
	check_eq(CharacterSpriteBuilder.walk_direction(Vector2.RIGHT, "left"), "right")
	check(is_equal_approx(CharacterSpriteBuilder.stride(0.75, 11.0, false), 0.25), "fase da passada")


func test_frontal_motion_only_mirrors_the_original_art() -> void:
	var player := CharacterComposer.pick_columns(Hd.sheet(SHEET_DIR + "/mariapolus.png"), CharacterComposer.OWN_COLUMNS.base)
	for sheet: Texture2D in [player, CharacterComposer.npc_sheet("seu_tonho")]:
		var source := Hd.image(sheet)
		var frames := CharacterSpriteBuilder.build(sheet, true)
		for gait: String in ["idle", "walk"]:
			for i in frames.get_frame_count(gait + "_down"):
				var column := i + (2 if gait == "walk" else 0)
				var original := source.get_region(Rect2i(column * 32, 0, 32, 32))
				for direction in ["down", "up", "right"]:
					var same := Hd.cell(frames.get_frame_texture(gait + "_" + direction, i))
					check_eq(same.get_data(), original.get_data(), gait + "_" + direction)
				original.flip_x()
				var left := Hd.cell(frames.get_frame_texture(gait + "_left", i))
				check_eq(left.get_data(), original.get_data(), gait + "_left")


func test_residents_use_the_old_directional_walk() -> void:
	var id := "seu_tonho"
	var frames := CharacterComposer.npc_frames(id)
	var source := Hd.image(CharacterComposer.npc_sheet(id))
	for row in CharacterSpriteBuilder.DIRECTIONS.size():
		var clip := "walk_" + CharacterSpriteBuilder.DIRECTIONS[row]
		var original := source.get_region(Rect2i(64, row * 32, 32, 32))
		check_eq(Hd.cell(frames.get_frame_texture(clip, 0)).get_data(), original.get_data(), clip)
		check_eq(frames.get_animation_speed(clip), 9.0, clip)
	check_eq(CharacterComposer.npc_facing(Vector2.UP, "left"), "up")
	check_eq(CharacterComposer.npc_facing(Vector2.DOWN, "right"), "down")


func test_playable_sprites_have_separate_feet_and_keep_their_floor() -> void:
	var cell := Rect2i(0, 0, 32, 32)
	var face_details := {
		"mariapolus": [Rect2i(10, 12, 13, 6), 2],
		"mendigo": [Rect2i(11, 12, 11, 6), 1],
		"taroba": [Rect2i(10, 12, 12, 7), 2],
	}
	for model in DataRegistry.list_defs("lineages"):
		var identity := {"lineage": model.id, "race": model.body, "appearance": model.appearance}
		var before := Hd.image(CharacterComposer.base_sheet(identity, {}, false)).get_region(cell)
		var sheet := Hd.image(CharacterComposer.base_sheet(identity))
		var after := sheet.get_region(cell)
		if face_details.has(model.id):
			var face: Array = face_details[model.id]
			var region: Rect2i = face[0]
			var moved := Rect2i(region.position + Vector2i(int(face[1]), 0), region.size)
			check_eq(after.get_region(moved).get_data(), before.get_region(region).get_data(), model.id + " olhos e expressão originais")
		check_eq(after.get_used_rect().end.y, before.get_used_rect().end.y, model.id)
		check_eq(after.get_pixel(13, 29), after.get_pixel(20, 29), model.id + " apoios no mesmo plano")
		check(after.get_pixel(13, 29).a == 1.0 and after.get_pixel(16, 29).a == 0.0, model.id + " pés separados")
		var step_right := sheet.get_region(Rect2i(64, 0, 32, 32))
		var step_left := sheet.get_region(Rect2i(128, 0, 32, 32))
		check(step_right.get_pixel(13, 29).a == 1.0 and step_right.get_pixel(20, 29).a == 0.0, model.id + " pé esquerdo apoia")
		check(step_left.get_pixel(13, 29).a == 0.0 and step_left.get_pixel(20, 29).a == 1.0, model.id + " pé direito apoia")


## As folhas próprias chegam aos poucos: confere o tamanho das que existirem.
func test_own_sheets_have_the_right_size() -> void:
	for l in DataRegistry.list_defs("lineages"):
		for pair in [[l.id, Vector2i(416, 128)], [l.id + "_retrato", Vector2i(32, 32)]]:
			var path: String = CharacterComposer.OWN_DIR + str(pair[0]) + ".png"
			if ResourceLoader.exists(path):
				check_eq(Vector2i((load(path) as Texture2D).get_size()), pair[1], path)


func test_own_art_is_used_and_dyed() -> void:
	for id: String in ["crianca", "mendigo", "clt", "taroba", "peludinho", "mariapolus", "ratao"]:
		_check_own_art(id)
	check(PowerArt.icon("choro") != null and PowerArt.icon("robo_lixo") != null, "ícone do poder")
	var columns := {}
	for passive in DataRegistry.list_ids("passives"):
		columns[PowerArt.passive_icon(passive).region.position.x] = passive
	check_eq(columns.size(), DataRegistry.list_ids("passives").size(), "um ícone para cada passiva")
	for power in DataRegistry.list_ids("powers"):
		check(PowerArt.icon(power) != null, "poder sem ícone: " + power)
	var l := DataRegistry.get_def("lineages", "ratao")
	check_eq(Vector2i(CharacterComposer.detail({"race": l.body, "lineage": "ratao", "appearance": l.appearance}).get_size()), Vector2i(48, 48), "desenho grande")


func test_overtime_skins() -> void:
	var l := DataRegistry.get_def("lineages", "clt")
	var identity := {"race": l.body, "lineage": "clt", "appearance": (l.appearance as Dictionary).duplicate()}
	for after: bool in [false, true]:
		var sheet := CharacterComposer.power_sheet(identity, "hora_extra", after)
		check(sheet != null, "sem a folha do poder")
		check_eq(Vector2i(sheet.get_size()), Vector2i(312, 96))
		var frames := SpriteFrames.new()
		CharacterSpriteBuilder.add_skin(frames, "x_", sheet)
		for d in CharacterSpriteBuilder.DIRECTIONS:
			for pair: Array in [["idle", 2], ["walk", 4], ["atacar", 3], ["esquiva", 2], ["dano", 1], ["queda", 1]]:
				check_eq(frames.get_frame_count("x_%s_%s" % [pair[0], d]), pair[1], pair[0])
	identity.lineage = "mendigo"
	check(CharacterComposer.power_sheet(identity, "hora_extra") == null, "outra linhagem usou a folha do CLT")


func test_call_frames_follow_the_clock() -> void:
	var info: Dictionary = DataRegistry.get_def("powers", "hora_extra").call
	check_eq(PlayerView._call_frame(info, float(info.seconds)), 0, "começo")
	check_eq(PlayerView._call_frame(info, float(info.seconds) / 2.0), 4, "meio")
	check_eq(PlayerView._call_frame(info, 0.0), 7, "fim")


func test_forms_have_all_animations() -> void:
	_check_form("robo_lixo", 4)
	var hexu := _check_form("hexu", 12)
	for shape: String in ["lobisomem", "gorila", "sapo"]:
		_check_form(shape, 0, DataRegistry.get_def("powers", "estouro").forms[shape])
	check_eq(hexu.get_frame_count("hexu_volta"), 9, "volta do Hexu")
	var time := 0.0
	for i in 12:
		time += hexu.get_frame_duration("hexu_montagem", i) / hexu.get_animation_speed("hexu_montagem")
	check(is_equal_approx(time, 1.2), "tempo da transformação")
	var tired := SpriteFrames.new()
	CharacterSpriteBuilder.add_skin(tired, "x_", Hd.sheet("res://assets/characters/formas/taroba_hexu_depois.png"))
	check_eq(tired.get_frame_count("x_walk_left"), 2, "ressaca andando")


func _check_form(power: String, assembly: int, form := {}) -> SpriteFrames:
	var frames := SpriteFrames.new()
	CharacterSpriteBuilder.add_form(frames, power, DataRegistry.get_def("powers", power).form if form.is_empty() else form)
	if assembly > 0:
		check_eq(frames.get_frame_count(power + "_montagem"), assembly)
	for d in CharacterSpriteBuilder.DIRECTIONS:
		for pair: Array in [["idle", 2], ["walk", 4], ["atacar", 3]]:
			var name := "%s_%s_%s" % [power, pair[0], d]
			check_eq(frames.get_frame_count(name), pair[1], name)
			for i in frames.get_frame_count(name):
				check(not frames.get_frame_texture(name, i).get_image().is_invisible(), "quadro vazio " + name)
	return frames


func _check_own_art(id: String) -> void:
	var l := DataRegistry.get_def("lineages", id)
	var identity := {"race": l.body, "lineage": id, "appearance": (l.appearance as Dictionary).duplicate()}
	var original := CharacterComposer.own_sheet(identity)
	check(original != null, "a folha própria não entrou: " + id)
	check_eq(Vector2i(CharacterComposer.portrait(identity).get_size()), Vector2i(32, 32), "retrato")
	var seen := {}
	for cloth: String in Ritual.CLOTHS:
		identity.appearance.cloth = cloth
		seen[hash(CharacterComposer.own_sheet(identity).get_image().get_data())] = true
	check_eq(seen.size(), Ritual.CLOTHS.size(), "a cor da roupa não muda a folha: " + id)


func test_own_sheet_columns() -> void:
	var img := Image.create(416, 128, false, Image.FORMAT_RGBA8)
	for column in 13:
		img.fill_rect(Rect2i(column * 32, 0, 32, 128), Color8(column + 1, 0, 0))
	var sheet := Hd.half(img)
	var actions := CharacterComposer.pick_columns(sheet, CharacterComposer.OWN_COLUMNS.actions)
	check(CharacterSpriteBuilder.build(CharacterComposer.pick_columns(sheet, CharacterComposer.OWN_COLUMNS.base)) != null, "base")
	var frames := CharacterSpriteBuilder.build_actions(actions)
	check(frames != null, "ações")
	check_eq(actions.get_image().get_pixel(3 * 32, 20).r8, 12, "dano")
	check_eq(actions.get_image().get_pixel(4 * 32, 20).r8, 13, "caído")
	CharacterSpriteBuilder.add_dodge(frames, CharacterComposer.pick_columns(sheet, CharacterComposer.OWN_DODGE))
	check_eq(frames.get_frame_count("esquiva_left"), 2)


func test_builder_rejects_wrong_size() -> void:
	var bad := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	check(CharacterSpriteBuilder.build(bad) == null, "aceitou folha de tamanho errado")


func test_direction_from_vector() -> void:
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(-1, 0.2)), "left")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(1, 0)), "right")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(0, -1)), "up")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2(0.1, 1)), "down")
	check_eq(CharacterSpriteBuilder.direction_from_vector(Vector2.ZERO, "right"), "right")


func test_metadata_matches_lineages() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHEET_DIR + "/characters.json"))
	for l in DataRegistry.list_defs("lineages"):
		check(l.body in meta.options.race, "linhagem sem corpo: " + l.id)
		var identity := {"race": l.body, "appearance": l.appearance}
		check(CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity)) != null, l.id)
		check(CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity)) != null, l.id)


func test_every_look_option_changes_the_sprite() -> void:
	var look := {}
	for part: String in Ritual.LOOK:
		look[part] = Ritual.LOOK[part][0]
	look.hat = "chapeu"
	look.outfit = "armadura"
	for part: String in Ritual.LOOK:
		var seen := {}
		look.hat = "nenhum" if part == "hair" else "chapeu"  # o chapéu cobre o coque
		for option: String in Ritual.LOOK[part]:
			var identity := {"race": "humano", "appearance": look.merged({part: option}, true)}
			if part == "skin" and not option.begins_with("humano"):
				identity.race = option
			seen[hash(CharacterComposer.base_sheet(identity).get_image().get_data())] = true
			check(CharacterComposer.action_sheet(identity) != null, option)
		check_eq(seen.size(), Ritual.LOOK[part].size(), part)
