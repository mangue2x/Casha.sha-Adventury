class_name CasualShelf
extends RefCounted
## Módulo 03 — perfis de roupa guardados neste aparelho, em user://atelie.json.
## Valem para todas as campanhas e não vão para a rede: quem veste manda só as
## camadas. Tudo o que sai do arquivo passa por Casual.clean_profile().

const MAX := 60
## Exemplos do pacote. Dá para usar e salvar, não para apagar.
const SAMPLES: Array[String] = ["pedro", "nicolas_sousa"]

static var path := "user://atelie.json"


static func samples() -> Array:
	return SAMPLES.map(func(id: String) -> Dictionary:
		return Casual.parse(FileAccess.get_file_as_string("res://vestuario/perfis/%s.json" % id)))


static func list() -> Array:
	var json := JSON.new()
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK \
			or not json.data is Dictionary or not json.data.get("perfis") is Array:
		return []
	return json.data.perfis.map(Casual.clean_profile).filter(func(p: Dictionary) -> bool: return not p.is_empty())


static func has(name: String) -> bool:
	return list().any(_named.bind(name))


## "" se guardou; "bad_profile", "exists", "full" ou "write_failed" se não.
static func save(profile: Dictionary, overwrite := false) -> String:
	var clean := Casual.clean_profile(profile)
	if clean.is_empty():
		return "bad_profile"
	var all := list()
	var at := all.find_custom(_named.bind(clean.nome))
	if at >= 0 and not overwrite:
		return "exists"
	if at < 0 and all.size() >= MAX:
		return "full"
	if at >= 0:
		all[at] = clean
	else:
		all.append(clean)
	return _write(all)


static func remove(name: String) -> String:
	return _write(list().filter(func(p: Dictionary) -> bool: return not _named(p, name)))


## "Pedro" e "pedro" são o mesmo perfil.
static func _named(profile: Dictionary, name: String) -> bool:
	return profile.nome.to_lower() == name.to_lower()


## Grava ao lado e troca no fim: uma queda no meio não estraga o que já existia.
## Um arquivo que não dá para ler fica guardado com outro nome.
static func _write(all: Array) -> String:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "write_failed"
	f.store_string(JSON.stringify({"perfis": all}, "\t", false))
	f.close()
	if FileAccess.file_exists(path) and JSON.new().parse(FileAccess.get_file_as_string(path)) != OK:
		DirAccess.rename_absolute(path, path + ".ilegivel")
	return "" if DirAccess.rename_absolute(tmp, path) == OK else "write_failed"
