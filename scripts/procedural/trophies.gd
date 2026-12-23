class_name Trophies
extends RefCounted
## Módulo 04 — troféus das expedições e de algumas missões (data/trophies.json):
## título, moldura do retrato e visual exclusivo da arma do chefe. Nenhum muda
## atributos.
##
## Ter um troféu sai sempre dos recordes de DifficultyManager ou da missão feita
## (need.quest); a ficha só guarda
## a escolha em journal.honor {title, frame, plain: [armas sem o visual]}.

const FRAME := "res://assets/ui/molduras/%s.png"
const KINDS := ["title", "frame", "look"]


static func has(pid: String, id: String) -> bool:
	return DataRegistry.has_def("trophies", id) and count(pid, id) >= goal(id)


## Quantas partes o desafio tem.
static func goal(id: String) -> int:
	return DataRegistry.get_def("trophies", id).need.get("expeditions", [""]).size()


static func of_quest(quest: String) -> Array:
	return DataRegistry.list_defs("trophies").filter(func(def: Dictionary) -> bool: return def.need.get("quest", "") == quest) \
		.map(func(def: Dictionary) -> String: return def.id)


## Quantas expedições do desafio já foram cumpridas.
static func count(pid: String, id: String) -> int:
	var need: Dictionary = DataRegistry.get_def("trophies", id).need
	if need.has("quest"):
		return int(ModuleRegistry.get_module("quests").is_done(pid, need.quest))
	var manager: DifficultyManager = ModuleRegistry.get_module("world").difficulty
	var least := DifficultyManager.RANKS.find(need.rank)
	return need.expeditions.filter(func(place: String) -> bool:
		return DifficultyManager.RANKS.find(str(manager.record(pid, place, need.mode).get("rank", ""))) >= least).size()


static func all(pid: String) -> Array:
	return Array(DataRegistry.list_ids("trophies")).filter(func(id: String) -> bool: return has(pid, id))


static func title_of(pid: String) -> String:
	var id := _chosen(pid, "title")
	return str(DataRegistry.get_def("trophies", id).name) if id != "" else ""


## A moldura do retrato, ou null.
static func frame_of(pid: String) -> Texture2D:
	var id := _chosen(pid, "frame")
	return load(FRAME % DataRegistry.get_def("trophies", id).frame) if id != "" else null


## O troféu está em uso nesta parte (title, frame ou look)?
static func using(pid: String, id: String, kind: String) -> bool:
	if kind == "look":
		return has(pid, id) and DataRegistry.get_def("trophies", id).has("weapon") and id not in _plain(pid)
	return _chosen(pid, kind) == id


## Só o host. Põe ou tira o troféu numa parte. Retorna o erro, ou "".
static func wear(pid: String, id: Variant, kind: Variant, on: Variant) -> String:
	if id is not String or kind is not String or on is not bool or kind not in KINDS or not has(pid, id):
		return "locked"
	var def := DataRegistry.get_def("trophies", id)
	if (kind == "frame" and not def.has("frame")) or (kind == "look" and not def.has("weapon")):
		return "locked"
	var honor := _to_write(pid)
	if kind == "look":
		var plain := _plain(pid).filter(func(other: Variant) -> bool: return other is String and other != id)
		if not on:
			plain.append(id)
		honor["plain"] = plain
		dress(pid)
	elif on:
		honor[kind] = id
	elif _chosen(pid, kind) == id:
		honor[kind] = ""
	return ""


## Só o host. Veste o que o desafio cumprido agora rendeu.
static func award(pid: String, fresh: Array) -> void:
	for id: String in fresh:
		wear(pid, id, "title", true)
		wear(pid, id, "frame", true)
	if not fresh.is_empty():
		dress(pid)


## Marca na bolsa as armas de chefe com o visual do dono. Quem recebe a arma numa
## troca não leva o visual junto.
static func dress(pid: String) -> void:
	for w: Dictionary in ModuleRegistry.get_module("forge").weapons(pid):
		w.erase("trophy")
		for def in DataRegistry.list_defs("trophies"):
			if def.get("weapon", "") == w.def_id and using(pid, def.id, "look"):
				w["trophy"] = def.id


## O visual que o troféu põe por cima do da ferraria.
static func look_of(w: Dictionary) -> Dictionary:
	var id := str(w.get("trophy", ""))
	return DataRegistry.get_def("trophies", id).get("look", {}) if id != "" and DataRegistry.has_def("trophies", id) else {}


static func drop_title(pid: String) -> void:
	if _chosen(pid, "title") != "":
		_to_write(pid)["title"] = ""


static func _chosen(pid: String, kind: String) -> String:
	var id := str(_honor(pid).get(kind, ""))
	return id if id != "" and has(pid, id) and (kind == "title" or DataRegistry.get_def("trophies", id).has(kind)) else ""


static func _plain(pid: String) -> Array:
	var saved: Variant = _honor(pid).get("plain", [])
	return saved if saved is Array else []


static func _honor(pid: String) -> Dictionary:
	var saved: Variant = ModuleRegistry.get_module("character").sheet(pid).get("journal", {}).get("honor", {})
	return saved if saved is Dictionary else {}


static func _to_write(pid: String) -> Dictionary:
	var journal: Dictionary = ModuleRegistry.get_module("character").sheet(pid).journal
	if journal.get("honor") is not Dictionary:
		journal["honor"] = {}
	return journal.honor
