class_name DrinkPicker
extends FloatBox
## Módulo 09 — escolhe quais das cinco bebidas ficam na ilhinha da tela. É uma
## preferência do aparelho (Settings "drinks"), um bit por espaço da bolsa.

var right := 480.0   # borda direita da ilhinha, para a caixa abrir embaixo dela

var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


static func shown(slot: int) -> bool:
	return int(Settings.value("drinks")) >> slot & 1 == 1


func refresh() -> void:
	super()
	var potions: Array = _alchemy.potions(_pid)
	var size_of := box_size(potions.size())
	var corner := _box("Toque nas bebidas que ficam na ilha", potions.size(), Vector2(clampf(right - size_of.x, 8, SCREEN.x - size_of.x - 8), 54))
	for i in potions.size():
		var b := _cell(FlaskArt.icon(potions[i].flask, Color(_alchemy.COLORS[int(potions[i].color)])), corner, i, toggle.bind(i), shown(i))
		b.get_child(-1).modulate = Color.WHITE if shown(i) else Color(0.45, 0.45, 0.5)


func toggle(slot: int) -> void:
	Settings.put("drinks", int(Settings.value("drinks")) ^ (1 << slot))
	refresh()
