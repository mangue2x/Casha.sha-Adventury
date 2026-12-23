class_name Synergies
extends RefCounted
## Módulo 06 — sinergias: duas perks que, juntas, dão um efeito a mais
## (data/synergies.json, docs/design/PERKS.md). Surgem sozinhas e somem com a
## expedição; a ficha só guarda quais o jogador já descobriu. Os efeitos ficam
## em PerkEffects.

var _perks: PerkEffects


func _init(perks: PerkEffects) -> void:
	_perks = perks


## true se este jogador tem as duas perks, e as duas servem para ele.
func has(pid: String, id: String) -> bool:
	return DataRegistry.get_def("synergies", id).perks.all(func(perk: String) -> bool: return _perks.has(pid, perk))


static func num(id: String, key: String) -> float:
	return float(DataRegistry.get_def("synergies", id).params[key])


## Sinergias que a perk `id` fecha com as escolhas `picks` ([id, raridade]).
static func completed_by(id: String, picks: Array) -> Array:
	var owned := picks.map(func(pick: Array) -> String: return pick[0])
	return DataRegistry.list_defs("synergies").filter(func(d: Dictionary) -> bool:
		return id in d.perks and id not in owned and other(d, id) in owned)


## Sinergias ativas com estas escolhas para este jogador. Serve também para a
## tela do convidado, que só recebe as escolhas.
static func active(picks: Array, pid: String) -> Array:
	var owned := picks.map(func(pick: Array) -> String: return pick[0])
	return DataRegistry.list_defs("synergies").filter(func(d: Dictionary) -> bool:
		return d.perks.all(func(perk: String) -> bool:
			return perk in owned and Blessings.is_owner(DataRegistry.get_def("perks", perk).needs, pid)))


## A outra metade da dupla.
static func other(d: Dictionary, id: String) -> String:
	return d.perks[1] if d.perks[0] == id else d.perks[0]


## Ids que o jogador já descobriu em qualquer expedição.
static func found(pid: String) -> Array:
	return ModuleRegistry.get_module("character").sheet(pid).get("collection", {}).get("synergies", [])


## A perk `id` acabou de entrar: avisa e guarda as sinergias que ela fechou.
func granted(pid: String, id: String) -> void:
	for d: Dictionary in DataRegistry.list_defs("synergies"):
		if id in d.perks and has(pid, d.id):
			var fresh := _discover(pid, d.id)
			_perks.announce({"type": "synergy", "player": pid, "id": d.id, "fresh": fresh})


func _discover(pid: String, id: String) -> bool:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	if sheet.is_empty() or id in found(pid):
		return false
	var known: Array = sheet.get_or_add("collection", {}).get_or_add("synergies", [])
	known.append(id)
	return true
