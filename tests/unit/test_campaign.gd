extends TestCase
## Módulo 10: campanhas em disco e gravação do ritual.


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")


func _remove(cid: String) -> void:
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)


func test_list_without_campaigns_directory() -> void:
	var missing := "user://_tests/" + Ids.new_id(Ids.PREFIX_CAMPAIGN) + "/campaigns"
	check(CampaignStore.list(GameSession.local_player_id, missing).is_empty(), "lista não vazia")
	check(not DirAccess.dir_exists_absolute(missing), "list criou a pasta")


func test_future_profile_keeps_character_across_startups() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var path := "user://_tests/" + pid + ".json"
	check_eq(SaveManager.write(path, Schema.KIND_PROFILE, Schema.new_profile(pid)), OK)
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	env.schema_version = Schema.SAVE_SCHEMA_VERSION + 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	var original := FileAccess.get_file_as_bytes(path)
	var r := CampaignStore.create(pid, 7)
	r.player.identity = {"name": "Zefinha"}
	check_eq(CampaignStore.save(r.campaign, [r.player]), OK)
	for attempt in 2:
		var session: Node = GameSession.get_script().new()
		session._load_or_create_profile(path)
		check_eq(session.local_player_id, pid)
		var opened := CampaignStore.open(r.campaign.campaign_id, session.local_player_id)
		check_eq(opened.player.identity.get("name", ""), "Zefinha")
		check_eq(FileAccess.get_file_as_bytes(path), original)
		session.free()
	_remove(r.campaign.campaign_id)
	DirAccess.remove_absolute(path)


func test_ritual_survives_reopening_and_cannot_repeat() -> void:
	var character := ModuleRegistry.get_module("character")
	var pid := GameSession.local_player_id
	var r: Dictionary = _save().new_campaign()
	check(r.ok, str(r.error))
	if not r.ok:
		return
	var cid: String = r.campaign.campaign_id
	check(not character.has_character(pid), "campanha nova já tem personagem")
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefinha"}).ok, "ritual falhou")
	var family: String = character.sheet(pid).identity.family
	_save().close_campaign()
	check(not character.has_character(pid), "ficha continuou aberta")
	check(_save().open_campaign(cid).ok, "não reabriu")
	check_eq(character.sheet(pid).identity.family, family)
	check_eq(GameSession.submit_intent("character.perform_ritual", {"name": "Outra"}).get("error"), "ritual_already_done")
	var listed := CampaignStore.list(pid).filter(func(c: Dictionary) -> bool: return c.campaign_id == cid)
	check_eq(listed.size(), 1)
	if listed.size() == 1:
		check_eq(listed[0].name, "Zefinha")
	_save().close_campaign()
	_remove(cid)


func test_corrupted_player_is_never_replaced() -> void:
	var pid := GameSession.local_player_id
	var r := CampaignStore.create(pid, 7)
	var cid: String = r.campaign.campaign_id
	var f := FileAccess.open(Schema.player_path(cid, pid), FileAccess.WRITE)
	f.store_string("{ estragado")
	f.close()
	check_eq(CampaignStore.open(cid, pid).ok, false)
	_remove(cid)


func test_rejects_path_as_campaign_id() -> void:
	check_eq(CampaignStore.open("../profile", GameSession.local_player_id).get("error"), "bad_campaign_id")


func test_composer_builds_every_look() -> void:
	for i in 40:
		var identity: Dictionary = Ritual.perform("Teste", i).identity
		check(CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity)) != null, "folha base")
		check(CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity)) != null, "folha de ações")


func test_composer_builds_every_hair() -> void:
	var identity: Dictionary = Ritual.perform("Teste", 1).identity
	for hair in Ritual.HAIRS:
		identity.appearance.hair = hair
		check(CharacterComposer.base_sheet(identity) != null, hair)
		check(CharacterComposer.action_sheet(identity) != null, hair)


func test_every_family_has_a_crest() -> void:
	for id in DataRegistry.list_ids("families"):
		for side: int in Crest.SIZES:
			var art := Crest.of(id, side)
			check(art != null and art.get_size() == Vector2(side, side), "sem brasão de %d: %s" % [side, id])


func test_composer_changes_hair_color() -> void:
	var identity: Dictionary = Ritual.perform("Teste", 1).identity
	identity.appearance.hair = "longo"
	identity.appearance.hair_color = "azul"
	var blue := CharacterComposer.base_sheet(identity).get_image().get_data()
	identity.appearance.hair_color = "rosa"
	check(blue != CharacterComposer.base_sheet(identity).get_image().get_data(), "cor do cabelo não mudou")
