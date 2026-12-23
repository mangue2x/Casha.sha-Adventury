class_name WeaponSwap
extends FloatBox
## Módulo 09 — troca rápida de arma no meio da luta: segurar o botão Arma mostra
## as duas armas numa caixinha perto do botão, com a luta à vista, e um toque põe
## a escolhida na mão. Só pausa para quem joga sozinho, como a bolsa.

const HOLD := 0.3   # segundos segurando o botão para abrir
const ONLY_FISTS := "Por enquanto você só tem os punhos."

signal said(text: String)

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _combat: GameModule = ModuleRegistry.get_module("combat")


## As duas armas, com as equipadas primeiro. Os punhos só entram quando ocupam um
## dos espaços.
static func choices(pid: String) -> Array:
	var forge: GameModule = ModuleRegistry.get_module("forge")
	var level := int(ModuleRegistry.get_module("character").sheet(pid).progression.level)
	var slots: Array = ModuleRegistry.get_module("combat").loadout(pid).weapons
	var usable: Array = forge.weapons(pid).filter(func(w: Dictionary) -> bool:
		return int(forge.stats(w).min_level) <= level and (w.def_id != "punhos" or w.instance_id in slots))
	return usable.filter(func(w: Dictionary) -> bool: return w.instance_id in slots) \
		+ usable.filter(func(w: Dictionary) -> bool: return w.instance_id not in slots)


func refresh() -> void:
	super()
	var all := choices(_pid)
	var held: Dictionary = _combat.held(_pid)
	var cells := maxf(all.size(), 3)  # o nome da arma precisa caber
	# No canto do botão Arma, perto do dedo.
	var corner := _box(_forge.stats(held).name, cells, SCREEN - box_size(cells) - Vector2(8, 8))
	for i in all.size():
		_cell(ForgePanel.weapon_icon(_forge.stats(all[i])), corner, i, pick.bind(all[i].instance_id), all[i].instance_id == held.instance_id)


## A que já está no outro espaço só passa para a mão; as outras entram no lugar
## da que está na mão.
func pick(weapon: String) -> void:
	var loadout: Dictionary = _combat.loadout(_pid)
	if _combat.held(_pid).instance_id != weapon:
		if loadout.weapons[1 - int(loadout.active)] == weapon:
			GameSession.submit_intent("combat.swap")
		else:
			GameSession.submit_intent("combat.equip", {"weapon": weapon, "slot": int(loadout.active)})
		said.emit(_forge.stats(_forge.find(_pid, weapon)).name)
	close()
