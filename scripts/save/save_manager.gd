extends Node
## SaveManager (autoload) — persistência local versionada e segura.
## Contrato e esqueleto: Módulo 01. Evolução (slots, checkpoints, backups
## múltiplos, exportação): Módulo 10.
##
## Envelope gravado em disco (todo save usa este formato):
## {
##   "schema_version": 1,          # Schema.SAVE_SCHEMA_VERSION no momento da gravação
##   "kind": "player",             # profile | player | campaign
##   "game_version": "0.0.1",
##   "saved_at_unix": 1766080000,
##   "checksum": "<sha256 do JSON canônico de data>",
##   "data": { ... }               # conteúdo do contrato (Schema.new_*_save)
## }
##
## Gravação atômica: escreve <arquivo>.tmp, relê e valida, move o atual para
## <arquivo>.bak e renomeia .tmp para o nome final.
## Leitura: tenta o principal; se corrompido/inválido, recupera do .bak.

const TMP_SUFFIX := ".tmp"
const BAK_SUFFIX := ".bak"


func write(path: String, kind: String, data: Dictionary) -> Error:
	# Uma gravação direta também pode substituir o principal ou descartar o backup.
	for existing in [path, path + BAK_SUFFIX]:
		if FileAccess.file_exists(existing):
			var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(existing))
			if stored is Dictionary and _is_future(stored):
				EventBus.save_failed.emit(kind, path, "newer_version")
				return FAILED
	var envelope := {
		"schema_version": Schema.SAVE_SCHEMA_VERSION,
		"kind": kind,
		"game_version": Schema.GAME_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"checksum": checksum(data),
		"data": data,
	}
	var dir_err := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		return _fail(kind, path, "mkdir_failed:%d" % dir_err)
	var tmp := path + TMP_SUFFIX
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail(kind, path, "open_tmp_failed:%d" % FileAccess.get_open_error())
	f.store_string(JSON.stringify(envelope, "\t", true))
	f.flush()
	f.close()
	# Verifica o temporário antes de substituir o arquivo bom.
	var check := _parse_and_verify(tmp, kind)
	if not check.ok:
		DirAccess.remove_absolute(tmp)
		return _fail(kind, path, "verify_tmp_failed:" + check.error)
	if FileAccess.file_exists(path):
		var bak := path + BAK_SUFFIX
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		var mv_err := DirAccess.rename_absolute(path, bak)
		if mv_err != OK:
			return _fail(kind, path, "backup_failed:%d" % mv_err)
	var rn_err := DirAccess.rename_absolute(tmp, path)
	if rn_err != OK:
		return _fail(kind, path, "rename_failed:%d" % rn_err)
	EventBus.save_completed.emit(kind, path)
	return OK


## Retorna { ok: bool, data: Dictionary, source: "main"|"backup"|"", error: String }.
func read(path: String, kind: String) -> Dictionary:
	var main := _parse_and_verify(path, kind)
	if main.ok:
		main.source = "main"
		return main
	if main.error == "newer_version":
		return main
	var bak := _parse_and_verify(path + BAK_SUFFIX, kind)
	if bak.error == "newer_version":
		return bak
	if bak.ok:
		bak.source = "backup"
		GameLog.warn("save", "Save principal inválido (%s); recuperado do backup: %s" % [main.error, path])
		EventBus.save_recovered.emit(kind, path, "backup")
		return bak
	return {"ok": false, "data": {}, "source": "", "error": main.error}


func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + BAK_SUFFIX)


## Checksum do JSON canônico. Normaliza via ida-e-volta em JSON porque inteiros
## voltam como float ao reler (1 -> 1.0); assim o hash é o mesmo antes e depois.
static func checksum(data: Dictionary) -> String:
	var normalized: Variant = JSON.parse_string(JSON.stringify(data))
	return JSON.stringify(normalized, "", true).sha256_text()


func _parse_and_verify(path: String, kind: String) -> Dictionary:
	var bad := func(e: String) -> Dictionary: return {"ok": false, "data": {}, "source": "", "error": e}
	if not FileAccess.file_exists(path):
		return bad.call("not_found")
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return bad.call("empty")
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return bad.call("corrupt_json")
	var env: Dictionary = parsed
	if _is_future(env):
		var result: Dictionary = bad.call("newer_version")
		# Só a identidade é compatível. O perfil continua recusado e nunca é migrado.
		if kind == Schema.KIND_PROFILE and env.get("kind") == kind and env.get("data") is Dictionary:
			var pid: Variant = env.data.get("player_id")
			if pid is String and Ids.is_instance_id(pid, Ids.PREFIX_PLAYER) and env.get("checksum") == checksum(env.data):
				result.player_id = pid
		return result
	if str(env.get("kind", "")) != kind:
		return bad.call("wrong_kind")
	if typeof(env.get("data")) != TYPE_DICTIONARY:
		return bad.call("missing_data")
	if str(env.get("checksum", "")) != checksum(env.data):
		return bad.call("checksum_mismatch")
	var version := int(env.get("schema_version", 0))
	var migrated := SaveMigrations.migrate(kind, version, env.data)
	if not migrated.ok:
		return bad.call("migration_failed:" + str(migrated.error))
	return {"ok": true, "data": migrated.data, "source": "", "error": "", "migrated_from": version}


func _is_future(env: Dictionary) -> bool:
	var version: Variant = env.get("schema_version")
	return (version is int or version is float) and version > Schema.SAVE_SCHEMA_VERSION


func _fail(kind: String, path: String, error: String) -> Error:
	GameLog.error("save", "%s (%s): %s" % [path, kind, error])
	EventBus.save_failed.emit(kind, path, error)
	return FAILED
