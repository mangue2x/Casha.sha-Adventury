class_name Seals
extends RefCounted
## Módulo 05 — selos do Bora Bora. Cada rótulo de data/seals.json leva a receita
## de uma poção antiga; a magia vem do selo e não muda com a arte nem com o preço.

const MIGRATION_PATH := "res://data/bora_bora/migracao_v1.json"
const MIGRATION_VERSION := 1
const ART := "res://assets/bora_bora/bebidas/%d/%s"
const PREMIUM := ["Épico", "Lendário"]
## Número de cada raridade, para não depender só da cor.
const MARKS := {"Comum": "I", "Incomum": "II", "Raro": "III", "Épico": "IV", "Lendário": "V"}
const TINTS := {"Comum": Color("f4e7c9"), "Incomum": Color("8fd66a"), "Raro": Color("6fb7ee"),
	"Épico": Color("b98cff"), "Lendário": Color("ffcb54")}

static var _map: Dictionary = {}


static func def(seal_id: String) -> Dictionary:
	return DataRegistry.get_def("seals", seal_id)


## Rótulo de uma receita, conforme o mapa de migração. "" se ela não existe.
static func for_recipe(primary: String, secondary: String, catalyst: String) -> String:
	if _map.is_empty():
		_map = JSON.parse_string(FileAccess.get_file_as_string(MIGRATION_PATH)).recipes
	return _map.get("+".join(PackedStringArray([primary, secondary, catalyst] if secondary != "" else [primary, catalyst])), "")


## Rótulo no atalho. Um atalho sem ele, de ficha antiga, segue o mapa.
static func of(potion: Dictionary) -> String:
	var seal_id := str(potion.get("seal", ""))
	return seal_id if DataRegistry.has_def("seals", seal_id) \
		else for_recipe(str(potion.primary), str(potion.secondary), str(potion.catalyst))


## Atalho sem bebida nenhuma, como todos os de uma aventura nova.
static func is_empty(potion: Dictionary) -> bool:
	return str(potion.get("primary", "")) == ""


## true se o atalho guarda a mesma receita que o selo da bolsa.
static func is_pure(potion: Dictionary) -> bool:
	var seal := def(of(potion))
	return not seal.is_empty() and [potion.primary, potion.secondary, potion.catalyst] == [seal.primary, seal.secondary, seal.catalyst]


static func icon(seal_id: String, side := 32) -> Texture2D:
	var seal := def(seal_id)
	return null if seal.is_empty() else load(ART % [side, seal.file])


static func rarity_text(seal: Dictionary) -> String:
	return "%s %s" % [seal.rarity, MARKS[seal.rarity]]


## Passa as poções de uma ficha antiga para os selos. Só acrescenta o rótulo:
## receita, cargas, apelido, efeitos ativos e tempos ficam como estavam.
## Retorna os problemas; com algum, a ficha não é dada como migrada, e a poção
## desconhecida fica guardada do jeito que veio.
static func migrate(player: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if not player.get("inventory") is Dictionary:
		return problems
	var inventory: Dictionary = player.inventory
	if int(inventory.get("seals_version", 0)) >= MIGRATION_VERSION:
		return problems
	var album: Array = inventory.get("album", [])
	for potion: Dictionary in inventory.get("shortcuts", []):
		var seal_id := for_recipe(str(potion.get("primary", "")), str(potion.get("secondary", "")), str(potion.get("catalyst", "")))
		if seal_id == "":
			problems.append("%s (%s + %s + %s)" % [potion.get("name", "?"), potion.get("primary", ""), potion.get("secondary", ""), potion.get("catalyst", "")])
			continue
		potion["seal"] = seal_id
		if seal_id not in album:
			album.append(seal_id)
	inventory["album"] = album
	if problems.is_empty():
		inventory["seals_version"] = MIGRATION_VERSION
	return problems
