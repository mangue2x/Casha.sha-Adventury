class_name WeaponsPanel
extends PagePanel
## Módulo 09 — armas do jogador durante a aventura: mostra as que ele tem e põe
## a escolhida em um dos dois espaços. O baú e as técnicas ficam na Forja do salão.

const PER_PAGE := 27
const COLUMNS := 9

var chosen := ""  # instance_id

var _forge := ModuleRegistry.get_module("forge")
var _combat := ModuleRegistry.get_module("combat")
var _sheet_page := 0


func refresh() -> void:
	super()
	var owned: Array = _forge.weapons(_pid)
	var loadout: Dictionary = _combat.loadout(_pid)
	var w: Dictionary = _forge.find(_pid, chosen)
	if w.is_empty():
		w = _combat.held(_pid)
		chosen = w.instance_id
		_sheet_page = int(owned.find(w) / float(PER_PAGE))
	var pages := ceili(owned.size() / float(PER_PAGE))
	_sheet_page = clampi(_sheet_page, 0, pages - 1)
	_text("Armas", Rect2(16, 14, 100, 20), _page, 16, GOLD)
	var stored: int = _forge.trade.chest(_pid).size()
	_text("Pegar outra troca a que está na mão.%s" % ("\nNo baú: %d." % stored if stored > 0 else ""),
		Rect2(120, 12, 270, 28), _page, 8)
	if pages > 1:
		_button("Mais %d/%d" % [_sheet_page + 1, pages], Rect2(392, 8, 112, 32), _turn.bind((_sheet_page + 1) % pages))
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	var level := int(ModuleRegistry.get_module("character").sheet(_pid).progression.level)
	var i := 0
	for one: Dictionary in owned.slice(_sheet_page * PER_PAGE, (_sheet_page + 1) * PER_PAGE):
		var look: Dictionary = _forge.stats(one)
		var at := Vector2(16 + i % COLUMNS * 68, 48 + int(i / float(COLUMNS)) * 46)
		var b := _button("", Rect2(at, Vector2(64, 42)), select.bind(one.instance_id), one.instance_id == chosen)
		var icon := _icon(ForgePanel.weapon_icon(look), Rect2(16, 5, 32, 32), b)
		if int(look.min_level) > level:
			icon.modulate = Color(0.3, 0.3, 0.35)
		var slot: int = loadout.weapons.find(one.instance_id)
		if slot >= 0:
			_text(str(slot + 1), Rect2(6, 5, 12, 10), b, 8, GOLD)
		i += 1
	var look: Dictionary = _forge.stats(w)
	var locked := int(look.min_level) > level
	_text(look.name + ("   (nível %d)" % int(look.min_level) if locked else ""), Rect2(16, 192, 600, 20), _page, 16, GOLD)
	_text(ForgePanel.fused_text(w) if w.get("fused", false) else _details(look), Rect2(16, 214, 608, 84), _page, 8)
	for slot in 2:
		var here: bool = loadout.weapons[slot] == chosen
		var text := "Na mão" if here and int(loadout.active) == slot else "Em uso" if here else "Usar na %d" % (slot + 1)
		_button(text, Rect2(16 + slot * 176, 306, 168, 40), equip.bind(slot)).disabled = here or locked
	_text(message, Rect2(376, 314, 248, 24), _page, 8, GOLD)


func _details(look: Dictionary) -> String:
	return "%s\n\nDano %s%s   Velocidade %s   Crítico %d%%\nAlcoolismo gasto %d   Alcance %d" % [look.description,
		ForgePanel.damage_text(float(look.damage)), " x%d" % int(look.pellets) if int(look.pellets) > 1 else "",
		ForgePanel.pace_text(look), int(look.crit_pct), int(look.cost), int(look.range)]


func _turn(to: int) -> void:
	_sheet_page = to
	refresh()


func select(instance_id: String) -> void:
	chosen = instance_id
	message = ""
	refresh()


func equip(slot: int) -> void:
	GameSession.request("combat.equip", {"weapon": chosen, "slot": slot}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if is_queued_for_deletion():
			return
		message = "Pronto!" if r.ok else "Não deu para usar esta arma agora."
		refresh())
