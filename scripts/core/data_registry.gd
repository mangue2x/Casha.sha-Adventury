extends Node
## DataRegistry (autoload) — carrega DEFINIÇÕES de design de res://data/*.json.
## Dono: Módulo 01 (formato). Conteúdo de cada arquivo: módulo dono da categoria.
##
## Formato de cada arquivo data/<categoria>.json:
## {
##   "schema_version": 1,
##   "category": "families",
##   "owner_agent": 3,
##   "entries": [ { "id": "julius", ... }, ... ]
## }
## Definição (imutável, em data/) ≠ instância (estado salvo, em user://).

const DATA_DIR := "res://data"

## Campos obrigatórios por categoria, além de "id".
const REQUIRED_FIELDS := {
	"attributes": ["name"],
	"insignias": ["name", "feat", "goals"],
	"feats": ["name", "unit"],
	"elements": ["name"],
	"lineages": ["name", "text", "body", "hearts", "shield", "alcoholism", "primary", "secondary", "appearance",
		"passive", "strength", "weakness", "mods", "power"],
	"specs": ["name", "element", "instructor", "passive", "mods", "technique", "trial"],
	"blessings": ["name", "tiers"],
	"perks": ["name", "group", "rarity", "text", "gain", "loss", "mods", "params", "needs"],
	"synergies": ["name", "perks", "gain", "params"],
	"powers": ["name", "text", "shout", "duration", "recharge", "mods", "after", "tint", "scale"],
	"passives": ["name", "text", "mods"],
	"upgrades": ["name", "category"],
	"guide": ["name", "text"],
	"talents": ["name", "attribute", "text"],
	"quirks": ["name", "text"],
	"balance": [],
	"weapons": ["name", "description", "category", "rarity", "min_level", "kind", "stat", "damage", "cost", "strength", "range", "interval", "crit_pct", "element", "specialties", "sprite", "muzzle", "strike_frame", "price", "group"],
	"armors": ["name", "order", "rarity", "origin", "unlock", "material", "two", "five", "price", "pieces"],
	"materials": ["name", "text", "kind", "region", "element", "price", "buy", "available"],
	"recipes": ["weapon", "smith_level", "coins", "materials", "xp", "source"],
	"forge_rarities": ["name", "order", "slots", "coins", "materials", "essence", "boss_material", "damage_pct", "durability",
		"sell", "repair", "xp", "color"],
	"combat_classes": ["name", "text", "categories", "groups", "weapons", "mods", "dodge"],
	"class_paths": ["name", "class", "text", "color", "talents", "technique", "final"],
	"weapon_moves": ["name", "categories", "weapons", "heft", "steps"],
	"weapon_feels": ["sound", "shape", "color", "amount"],
	"weapon_looks": ["part", "name"],
	"trophies": ["name", "text", "need"],
	"friends": ["name", "at", "roam", "lines"],
	"lobby_wings": ["name", "door", "tint", "pieces"],
	"weapon_skills": ["name", "text", "group", "active", "slots", "elements", "rarity", "params", "recharge"],
	"enemies": ["name", "sprite", "behavior", "areas", "hp", "damage", "speed", "sight", "reach", "windup", "cooldown", "xp", "element", "weakness"],
	"enemy_profiles": ["name", "text"],
	"ailments": ["name", "tip", "seconds", "every", "points", "shield", "stop_shield", "slow_pct", "cure", "color", "chance_pct"],
	"room_shapes": ["name", "group", "size", "cut"],
	"room_goals": ["name", "text", "floor", "weight", "crowd", "coins", "params"],
	"boss_moves": ["cerveja", "chicletinho", "destilado"],
	"boss_domains": ["name", "who", "colors", "titles", "closed_mult", "open_s", "taps", "plan"],
	"dungeon_scaling": ["name"],
	"wave_templates": ["name"],
	"floor_paths": ["name", "text", "drop", "add", "levels"],
	"enemy_groups": ["name", "arena", "formations", "quirks"],
	"room_rules": ["spikes", "spike_rest", "runes_pct", "rune_every", "modifier_pct", "arena_pct", "survival_pct", "subboss_pct"],
	"elites": ["name", "color", "text", "clash"],
	"expeditions": ["name", "text", "stars", "floors", "art", "enemies", "subboss", "boss"],
	"stages": ["name", "art", "beats"],
	"ingredients": ["name", "element", "text", "mods"],
	"fish": ["name", "rarity", "weight", "window_s", "price", "text"],
	"foods": ["name", "text", "cost", "heal_pct", "duration_s", "mods"],
	"tools": ["name", "text", "icon", "rarity", "buy", "tier", "fishing"],
	"sellers": ["name", "art", "line", "offers", "stock"],
	"bars": ["cell", "kind"],
	"seals": ["number", "frame", "name", "file", "collection", "rarity", "price", "sellers", "family", "primary", "secondary", "catalyst", "look_of"],
	"combos": ["name", "elements", "text", "mods", "burst", "heal_pct", "visual"],
	"catalysts": ["name", "text", "power", "duration", "cooldown"],
	"rumors": ["name", "topic", "npc", "text", "hint", "check", "truth", "result"],
	"quests": ["name", "type", "giver", "steps", "rewards", "memory"],
	"npcs": ["name", "race", "appearance", "start", "return", "nodes"],
	"places": ["name", "kind", "cell", "size", "solid", "door", "art", "text"],
	"families": ["name", "rarity", "chance_bp", "text", "names"],
	"ritual_tables": ["rarities"],
	"family_rarities": ["name", "chance_bp", "resistance_pct", "learning_pct", "affinity_pct", "origin_difficulty", "color", "color2"],
	"classes": ["name", "primary", "secondary"],
	"regions": ["name", "element", "challenge", "is_origin"],
	"companions": ["name", "element"],
	"pets": ["name", "rarity", "element", "role", "stop", "how", "hp", "attack", "defense", "speed", "passive", "strike", "special"],
	"pet_league": ["name", "enabled", "team_max", "modes", "commands", "stats", "strong"],
	"weapon_stock": ["origins"],
	"trails": ["name", "enemies", "enemy_count", "levels", "resources", "resource_count"],
	"routes": ["name", "region", "order", "stars", "open", "cost", "needs", "bosses", "resources", "art", "map", "sky", "text"],
	"driver_lines": ["when", "text"],
	"boss_lines": ["open", "low"],
	"arcade_games": ["name", "text", "keys", "action", "seconds", "medals", "max", "min_s", "tune"],
	"arcade_prizes": ["name", "kind", "need", "text"],
	"rooms": ["name", "art", "start", "floor", "items"],
	"notes": ["name", "text", "room"],
	"orders": ["name", "text", "wants", "coins"],
	"spots": ["kind", "label", "region", "base"],
	"prologue": ["kind"],
	"loading": ["name", "art", "particle", "drift"],
	"tips": ["text"],
	"music_tracks": ["name", "text", "file", "gain_db", "bpm", "base"],
	"music_states": ["track", "priority", "fade", "reacts"],
	"music_rules": [],
	"weathers": ["name", "tint", "rain", "fog", "thunder"],
	"climates": ["weights"],
	"ambients": ["file", "gain_db"],
	"ambient_places": ["layers"],
}

var _defs: Dictionary = {}  # categoria -> { id -> Dictionary }
var _errors: PackedStringArray = []


func _ready() -> void:
	reload()


func reload() -> void:
	_defs.clear()
	_errors.clear()
	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		_error("Pasta de dados ausente: %s" % DATA_DIR)
		return
	for file in dir.get_files():
		# Em builds exportados os arquivos podem aparecer com sufixo .remap/.import.
		var name := file.trim_suffix(".remap")
		if name.get_extension() == "json":
			_load_file("%s/%s" % [DATA_DIR, name])
	GameLog.info("data", "Categorias carregadas: %s" % ", ".join(PackedStringArray(_defs.keys())))


func has_category(category: String) -> bool:
	return _defs.has(category)


func get_def(category: String, id: String) -> Dictionary:
	return _defs.get(category, {}).get(id, {})


func has_def(category: String, id: String) -> bool:
	return _defs.get(category, {}).has(id)


func list_ids(category: String) -> PackedStringArray:
	return PackedStringArray(_defs.get(category, {}).keys())


func list_defs(category: String) -> Array:
	return _defs.get(category, {}).values()


func errors() -> PackedStringArray:
	return _errors


func _load_file(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_error("Arquivo vazio ou ilegível: %s" % path)
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_error("JSON inválido: %s" % path)
		return
	var doc: Dictionary = parsed
	var category: String = str(doc.get("category", ""))
	if category.is_empty() or category != path.get_file().get_basename():
		_error("%s: 'category' deve ser igual ao nome do arquivo" % path)
		return
	if int(doc.get("schema_version", -1)) != Schema.DATA_SCHEMA_VERSION:
		_error("%s: schema_version incompatível" % path)
		return
	var table := {}
	var required: Array = REQUIRED_FIELDS.get(category, [])
	for entry in doc.get("entries", []):
		if typeof(entry) != TYPE_DICTIONARY:
			_error("%s: entrada não é objeto" % path)
			continue
		var id := str(entry.get("id", ""))
		if not Ids.is_def_id(id):
			_error("%s: id inválido '%s'" % [path, id])
			continue
		if table.has(id):
			_error("%s: id duplicado '%s'" % [path, id])
			continue
		var missing := required.filter(func(f): return not entry.has(f))
		if not missing.is_empty():
			_error("%s/%s: campos ausentes %s" % [path, id, missing])
			continue
		table[id] = entry
	_defs[category] = table


func _error(msg: String) -> void:
	_errors.append(msg)
	GameLog.error("data", msg)
