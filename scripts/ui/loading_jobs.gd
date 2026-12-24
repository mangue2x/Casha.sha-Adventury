class_name LoadingJobs
extends RefCounted
## Módulo 09 — monta as trocas que o jogo pede ao Transitions: o que carregar,
## em que ordem e com qual tema. Uma área nova só precisa de uma entrada em
## data/loading.json; um andar novo da masmorra é um mapa novo e já passa por aqui.

const LOBBY := "res://scenes/menus/abertura.tscn"
const VILLAGE := "res://scenes/world/vila.tscn"
const PROLOGUE := "res://scenes/prologo/prologo.tscn"
const AREA_PREFIX := {"vila": "Vila de ", "arredores": "Arredores de ", "masmorra": "Ruínas de "}
const WAIT_FRIEND := "Esperando o outro jogador..."
## Montagem da cena de exploração, em métodos de village_scene.gd.
const STAGE := ["clear_stage", "_build_ground", "_build_objects", "finish_stage", "check_spawn", ["arrive", WAIT_FRIEND]]
const VILLAGE_ENTRY := ["enter_world", "build_interface"] + STAGE


## Do salão para o mundo. O amigo já sabe em que mapa o anfitrião está.
static func to_world(owner: Node, region: String, map: VillageMap = null) -> Dictionary:
	var area := "vila" if map == null else map.area
	return {"owner": owner, "scene": VILLAGE, "entry": VILLAGE_ENTRY, "theme": theme_for(region, area),
		"title": title_for(region, area, map), "resources": area_art(region, area, map)}


## Para a cena da abertura, no escuro. `steps` rodam antes de ela se montar.
static func to_prologue(owner: Node, steps: Array = []) -> Dictionary:
	return {"owner": owner, "scene": PROLOGUE, "steps": steps, "entry": ["begin"], "theme": "vila", "title": "Uma noite qualquer",
		"resources": _folder("res://assets/abertura/") + lobby_art(), "cover": DarkCover.new(), "valid": func() -> bool: return true}


## Da roda para a briga: o mesmo mundo, que se abre já no meio dela.
static func to_brawl(owner: Node) -> Dictionary:
	var region: String = ModuleRegistry.get_module("transport").start_region(GameSession.local_player_id)
	return to_world(owner, region).merged({"title": "Bora Bora", "cover": DarkCover.new()}, true)


## Da abertura para a casa da Tia Branca. As batidas soam na primeira vez.
static func to_waking(owner: Node, steps: Array = []) -> Dictionary:
	var pid := GameSession.local_player_id
	var region: String = ModuleRegistry.get_module("transport").start_region(pid)
	var cover := DarkCover.new()
	cover.knocks = not ModuleRegistry.get_module("prologue").state(pid).get("woke", false)
	return to_world(owner, region).merged({"steps": steps, "entry": VILLAGE_ENTRY + ["wake_up"], "title": "Casa da Tia Branca", "cover": cover}, true)


static func to_lobby(owner: Node) -> Dictionary:
	return {"owner": owner, "scene": LOBBY, "theme": "salao", "title": "Salão da Casha", "resources": lobby_art(),
		"valid": func() -> bool: return true}


## Da exploração direto para o título. show_title() fecha a campanha e a sala.
static func to_title(owner: Node) -> Dictionary:
	return {"owner": owner, "scene": LOBBY, "entry": ["show_title"], "theme": "salao", "title": "Tela inicial",
		"steps": [goodbye()], "valid": func() -> bool: return true}


## Passo que espera o amigo receber o aviso de fim da sessão.
static func goodbye() -> Array:
	return [ModuleRegistry.get_module("network").gone, "Avisando o outro jogador..."]


## Mudança de mapa sem trocar de cena.
static func to_area(owner: Node, map: VillageMap) -> Dictionary:
	return {"owner": owner, "entry": STAGE, "steps": [], "theme": theme_for(map.region_id, map.area),
		"title": title_for(map.region_id, map.area, map), "resources": area_art(map.region_id, map.area, map)}


static func theme_for(region: String, area: String) -> String:
	if area == "masmorra":
		return "masmorra"
	if DataRegistry.has_def("loading", region):
		return region
	return area if DataRegistry.has_def("loading", area) else "vila"


static func title_for(region: String, area: String, map: VillageMap = null) -> String:
	var dungeon := map as DungeonMap
	if Training.is_field(map):
		return dungeon.definition().name
	if dungeon != null and dungeon.expedition != "":
		return "%s, andar %d" % [dungeon.definition().name, dungeon.floor_number]
	var name := str(DataRegistry.get_def("regions", region).get("name", region))
	if IslandMap.area_name(region, area) != "":
		return IslandMap.area_name(region, area)
	return name if theme_for(region, area) == region else AREA_PREFIX.get(area, "") + name


static func area_art(region: String, area: String, map: VillageMap = null) -> PackedStringArray:
	var out := _folder("res://assets/tilesets/%s/" % region)
	out.append("res://assets/lobby/portal.png")
	if area == "vila":
		out.append_array(_folder("res://assets/vila/"))
		out.append_array(_folder("res://assets/vila/pesca/"))
		out.append_array(_folder("res://assets/vila/viagem/"))
	else:
		for folder: String in ["creatures", "effects", "ingredients", "weapons/ataque", "weapons/projeteis"]:
			out.append_array(_folder("res://assets/%s/" % folder))
	var dungeon := map as DungeonMap
	if dungeon != null and dungeon.expedition != "":
		out.append_array(_folder("res://assets/masmorras/comum/"))
		out.append_array(_folder("res://assets/masmorras/%s/" % dungeon.definition().art))
	return out


static func lobby_art() -> PackedStringArray:
	return _folder("res://assets/lobby/amigos/")


static func ritual_art() -> PackedStringArray:
	var out := _folder("res://assets/ritual/")
	out.append_array(_folder("res://assets/ui/brasoes/64/"))
	for id in DataRegistry.list_ids("lineages"):
		for path: String in ["res://assets/characters/%s.png" % id, "res://assets/characters/%s_retrato.png" % id]:
			if ResourceLoader.exists(path):
				out.append(path)
	return out


## Texturas e tiles de uma pasta, também no jogo exportado.
static func _folder(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in ResourceLoader.list_directory(path):
		if file.get_extension() in ["png", "tres"]:
			out.append(path + file)
	return out
