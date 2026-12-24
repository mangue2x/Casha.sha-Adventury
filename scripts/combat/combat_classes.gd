class_name CombatClasses
extends RefCounted
## Módulo 06 — classes de combate (data/combat_classes.json). Qualquer classe usa
## qualquer arma; os bônus só valem com uma arma do domínio dela na mão.
## Na ficha: progression.combat_class, "" para quem ainda não escolheu. Não mexe
## na maestria, na linhagem, na família nem no Poder de Raça.

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


static func def(id: String) -> Dictionary:
	return DataRegistry.get_def("combat_classes", id)


static func domain_pct() -> float:
	return float(DataRegistry.get_def("balance", "classes_combate").domain_pct)


func current(pid: String) -> String:
	return str(_progression(pid).get("combat_class", ""))


## true depois da primeira resposta, mesmo que tenha sido "decidir depois".
func asked(pid: String) -> bool:
	return _progression(pid).has("combat_class")


static func in_domain(class_def: Dictionary, w: Dictionary) -> bool:
	return not class_def.is_empty() and (w.get("category", "") in class_def.categories \
		or w.get("group", "") in class_def.groups or w.get("id", "") in class_def.weapons)


## Bônus da classe com esta arma. 0 fora do domínio.
func mod(pid: String, key: String, w: Dictionary) -> float:
	var c := def(current(pid))
	return float(c.mods.get(key, 0.0)) if in_domain(c, w) else 0.0


## Dano a mais com armas do domínio, em %.
func damage_pct(pid: String, w: Dictionary) -> float:
	return domain_pct() + mod(pid, "damage_pct", w) if in_domain(def(current(pid)), w) else 0.0


## Alcance e precisão entram nos números da própria arma.
func shape(pid: String, w: Dictionary) -> Dictionary:
	var farther := mod(pid, "range_pct", w)
	var spread := mod(pid, "spread_pct", w)
	var faster := mod(pid, "shot_speed_pct", w)
	if farther == 0.0 and spread == 0.0 and faster == 0.0:
		return w
	return w.merged({"range": float(w.range) * (1.0 + farther / 100.0), "speed": float(w.speed) * (1.0 + faster / 100.0),
		"spread": float(w.spread) * (1.0 + spread / 100.0) if int(w.pellets) == 1 else float(w.spread)}, true)


## A primeira escolha vale em qualquer canto da vila; as outras, com um dos Mestres.
## Trocar de classe larga o caminho da antiga e devolve os pontos dele.
func choose(pid: String, id: String) -> Dictionary:
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if id != "" and not DataRegistry.has_def("combat_classes", id):
		return Intent.fail("unknown_class")
	if not _character().in_city(pid):
		return Intent.fail("not_in_city")
	if id == "" and ModuleRegistry.get_module("prologue").active(pid):
		return Intent.fail("class_required")  # a abertura só termina com uma classe
	if asked(pid):
		if id == current(pid):
			return Intent.fail("same_class")
		var world := ModuleRegistry.get_module("world")
		if not world.is_near_npc(pid, Fists.MASTER) and not world.is_near_npc(pid, ClassPaths.MASTER):
			return Intent.fail("too_far")
	_progression(pid)["combat_class"] = id
	if _progression(pid).has("path"):
		_combat.paths.forget(pid)
	return Intent.ok({"player_id": pid, "class": id})


func _progression(pid: String) -> Dictionary:
	return _character().sheet(pid).get("progression", {})


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
