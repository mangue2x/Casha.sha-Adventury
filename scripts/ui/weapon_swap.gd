class_name WeaponSwap
extends PagePanel
## Módulo 09 — troca rápida de arma no meio da luta: segurar o botão Arma mostra
## as armas do jogador numa faixa embaixo, para a luta continuar à vista, e um
## toque põe a escolhida na mão. Só pausa para quem joga sozinho, como a bolsa.

const PER_PAGE := 6
const HOLD := 0.3   # segundos segurando o botão para abrir
const ONLY_FISTS := "Por enquanto você só tem os punhos."

signal said(text: String)

var _forge: GameModule = ModuleRegistry.get_module("forge")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _sheet_page := 0


func _ready() -> void:
	super()
	color = Color(0.08, 0.05, 0.12, 0.15)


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
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	box.position = Vector2(40, 224)
	box.size = Vector2(560, 130)
	_page.add_child(box)
	_text("Trocar de arma", Rect2(56, 236, 240, 20), _page, 16, GOLD)
	if pages > 1:
		_button("Mais %d/%d" % [_sheet_page + 1, pages], Rect2(358, 230, 112, 30), _turn.bind((_sheet_page + 1) % pages))
	_button("Fechar", Rect2(478, 230, 110, 30), close)
	var held: String = _combat.held(_pid).instance_id
	var i := 0
	for w: Dictionary in all.slice(_sheet_page * PER_PAGE, (_sheet_page + 1) * PER_PAGE):
		var look: Dictionary = _forge.stats(w)
		var corner := Vector2(54 + i * 90, 266)
		var b := _button("", Rect2(corner, Vector2(84, 46)), pick.bind(w.instance_id), w.instance_id == held)
		_icon(ForgePanel.weapon_icon(look), Rect2(26, 7, 32, 32), b)
		_text(look.name, Rect2(corner + Vector2(0, 48), Vector2(86, 24)), _page, 8, GOLD if w.instance_id == held else MenuKit.CREAM)
		i += 1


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
