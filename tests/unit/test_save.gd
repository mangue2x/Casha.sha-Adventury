extends TestCase
## Persistência (contrato do Agente 01, evolução do Agente 10).

const DIR := "user://_tests"


func _path(name: String) -> String:
	return "%s/%s.json" % [DIR, name]


func _clean(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_roundtrip_player_save() -> void:
	var path := _path("roundtrip")
	_clean(path)
	var data := Schema.new_player_save("cmp_0000000000000001", "plr_0000000000000001")
	data.inventory.items.append({"instance_id": "itm_0000000000000001", "def_id": "colher_suprema", "qty": 1})
	check_eq(SaveManager.write(path, Schema.KIND_PLAYER, data), OK)
	var r := SaveManager.read(path, Schema.KIND_PLAYER)
	check(r.ok, r.error)
	check_eq(r.source, "main")
	check_eq(r.data.inventory.items[0].def_id, "colher_suprema")
	check_eq(int(r.data.progression.level), 1)


func test_second_write_keeps_backup() -> void:
	var path := _path("backup")
	_clean(path)
	SaveManager.write(path, Schema.KIND_PLAYER, {"n": 1})
	SaveManager.write(path, Schema.KIND_PLAYER, {"n": 2})
	check(FileAccess.file_exists(path + ".bak"), "sem .bak")
	check(not FileAccess.file_exists(path + ".tmp"), ".tmp ficou para trás")


func test_corrupted_main_recovers_from_backup() -> void:
	var path := _path("corrupt")
	_clean(path)
	SaveManager.write(path, Schema.KIND_PLAYER, {"n": 1})
	SaveManager.write(path, Schema.KIND_PLAYER, {"n": 2})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ isso não é json")
	f.close()
	var r := SaveManager.read(path, Schema.KIND_PLAYER)
	check(r.ok, "deveria recuperar")
	check_eq(r.source, "backup")
	check_eq(int(r.data.n), 1)


func test_tampered_save_fails_checksum() -> void:
	var path := _path("tamper")
	_clean(path)
	SaveManager.write(path, Schema.KIND_PLAYER, {"gold": 10})
	var text := FileAccess.get_file_as_string(path).replace("10", "99999")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var r := SaveManager.read(path, Schema.KIND_PLAYER)
	check(not r.ok, "aceitou save adulterado")
	check_eq(r.error, "checksum_mismatch")


func test_wrong_kind_and_newer_version_rejected() -> void:
	var path := _path("kind")
	_clean(path)
	SaveManager.write(path, Schema.KIND_CAMPAIGN, {"x": 1})
	check_eq(SaveManager.read(path, Schema.KIND_PLAYER).error, "wrong_kind")
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	env.schema_version = Schema.SAVE_SCHEMA_VERSION + 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	DirAccess.remove_absolute(path + ".bak")
	check_eq(SaveManager.read(path, Schema.KIND_CAMPAIGN).error, "newer_version")


func test_migration_contract() -> void:
	var same := SaveMigrations.migrate(Schema.KIND_PLAYER, Schema.SAVE_SCHEMA_VERSION, {"a": 1})
	check(same.ok, "versão atual deve passar sem migração")
	check(not SaveMigrations.migrate(Schema.KIND_PLAYER, 0, {}).ok, "versão 0 não existe")


func test_campaign_save_has_required_fields() -> void:
	var c := Schema.new_campaign_save("cmp_0000000000000001", 12345, "plr_0000000000000001")
	for k in ["campaign_id", "seed", "generator_version", "chapter", "participants", "regions", "world_changes", "quests", "bosses", "checkpoint"]:
		check(c.has(k), "falta " + k)
	check_eq(c.generator_version, Schema.GENERATOR_VERSION)


func test_profile_player_id_is_stable() -> void:
	var r := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	check(r.ok, "perfil não salvo")
	check_eq(r.data.get("player_id"), GameSession.local_player_id)
