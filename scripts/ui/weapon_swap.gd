class_name WeaponSwap
extends FloatBox
## Módulo 09 — troca rápida de arma no meio da luta: segurar o botão Arma mostra
## as armas do jogador numa caixinha perto do botão, com a luta à vista, e um
## toque põe a escolhida na mão. Só pausa para quem joga sozinho, como a bolsa.

const PER_PAGE := 4
const HOLD := 0.3   # segundos segurando o botão para abrir
const ONLY_FISTS := "Por enquanto você só tem os punhos."

signal said(text: String)

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _sheet_page := 0


## As que o jogador já consegue usar, com as duas equipadas primeiro.
static func choices(pid: String) -> Array:
	var forge: GameModule = ModuleRegistry.get_module("forge")
	var level := int(ModuleRegistry.get_module("character").sheet(pid).progression.level)
	var slots: Array = ModuleRegistry.get_module("combat").loadout(pid).weapons
	var usable: Array = forge.weapons(pid).filter(func(w: Dictionary) -> bool: return int(forge.stats(w).min_level) <= level)
	return usable.filter(func(w: Dictionary) -> bool: return w.instance_id in slots) \
		+ usable.filter(func(w: Dictionary) -> bool: return w.instance_id not in slots)


func refresh() -> void:
	super()
	var all := choices(_pid)
	var pages := ceili(all.size() / float(PER_PAGE))
	_sheet_page = clampi(_sheet_page, 0, pages - 1)
	var held: Dictionary = _combat.held(_pid)
	var cells := mini(all.size(), PER_PAGE) + int(pages > 1)
	# No canto do botão Arma, perto do dedo.
	var corner := _box(_forge.stats(held).name, maxf(cells, 3), SCREEN - box_size(maxf(cells, 3)) - Vector2(8, 8))
	var i := 0
	for w: Dictionary in all.slice(_sheet_page * PER_PAGE, (_sheet_page + 1) * PER_PAGE):
		_cell(ForgePanel.weapon_icon(_forge.stats(w)), corner, i, pick.bind(w.instance_id), w.instance_id == held.instance_id)
		i += 1
	if pages > 1:
		_button("%d/%d" % [_sheet_page + 1, pages], Rect2(corner + Vector2(PER_PAGE * STEP, 0), CELL), _turn.bind((_sheet_page + 1) % pages)) \
			.add_theme_font_size_override("font_size", 8)


func _turn(to: int) -> void:
	_sheet_page = to
	refresh()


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
