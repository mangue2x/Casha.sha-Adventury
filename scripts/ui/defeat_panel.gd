class_name DefeatPanel
extends InterruptedPanel
## Módulo 06 — derrota coletiva: até onde o grupo foi, o que cada um fez e as
## notas. `summary` é WorldModule.interrupted com a chave `defeat`, feita por
## PartyTally.summary. Dano e cura chegam em pontos; a tela mostra corações.

const SIZE := Vector2(500, 324)
const RANK_ART := "res://assets/ui/resultados/rank_%s.png"
const RANK_FRAME := 64  # o carimbo tem 8 quadros; o último é a letra parada
const RED := Color("ff6b5a")


static func open(summary: Dictionary, limit := 0.0) -> DefeatPanel:
	var panel := DefeatPanel.new()
	var defeat: Dictionary = summary.defeat
	panel._left = limit
	panel.color = MenuKit.SHADE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := Panel.new()
	window.name = "Janela"
	window.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	window.size = SIZE
	panel.add_child(window)
	_centered("O grupo caiu", Rect2(16, 14, SIZE.x - 32, 20), window, 16, RED)
	var place: String = summary.name if int(summary.floors) == 0 else "%s, andar %d de %d" % [summary.name, summary.floor, summary.floors]
	_centered(place, Rect2(16, 36, SIZE.x - 32, 10), window, 8, MenuKit.SOFT)
	_stamp(defeat.rank, Rect2(28, 50, 96, 96), window)
	_centered("Nota do grupo", Rect2(16, 146, 120, 10), window, 8, MenuKit.GOLD)
	var i := 0
	for row: Array in rows(defeat):
		var at := Vector2(156 + 166 * (i % 2), 58 + 32 * (i / 2))
		MenuKit.text(row[0], Rect2(at, Vector2(150, 10)), window, 8, MenuKit.SOFT)
		MenuKit.text(row[1], Rect2(at + Vector2(0, 10), Vector2(150, 18)), window)
		i += 1
	var y := 168.0
	for s: Dictionary in defeat.players:
		_player_row(s, y, window)
		y += 36.0
	_centered("Itens, moedas e experiência ficaram com vocês.", Rect2(24, 246, SIZE.x - 48, 10), window, 8, MenuKit.SOFT)
	panel._button = MenuKit.button("Voltar para a vila", Rect2(110, 268, SIZE.x - 220, 40), panel.close, window)
	return panel


## Os números do grupo, na ordem da tela.
static func rows(defeat: Dictionary) -> Array:
	return [["Tempo de sobrevivência", MenuKit.clock(defeat.time)], ["Inimigos derrotados", str(int(defeat.total.kills))],
		["Dano causado", str(roundi(defeat.total.damage))], ["Cura em corações", hearts(defeat.total.healed)],
		["Reanimações", str(int(defeat.total.revives))], ["Quedas", str(int(defeat.total.falls))]]


static func hearts(points: float) -> String:
	return ("%.1f" % (points / 2.0)).trim_suffix(".0").replace(".", ",")


static func _player_row(s: Dictionary, y: float, window: Panel) -> void:
	var who: Dictionary = ModuleRegistry.get_module("character").sheet(s.player)
	_stamp(s.rank, Rect2(20, y, 32, 32), window)
	var named: String = "Jogador" if who.is_empty() else "%s, nível %d" % [who.identity.name, int(who.progression.level)]
	MenuKit.text(named, Rect2(60, y + 4, 420, 10), window, 8, MenuKit.GOLD)
	MenuKit.text("Dano %d   Cura %s   Inimigos %d   Reanimou %d   Caiu %d" % [roundi(s.damage), hearts(s.healed),
		int(s.kills), int(s.revives), int(s.falls)], Rect2(60, y + 18, 420, 10), window, 8)


static func _stamp(rank: String, rect: Rect2, window: Panel) -> void:
	var letter := AtlasTexture.new()
	letter.atlas = load(RANK_ART % rank.to_lower())
	letter.region = Rect2(RANK_FRAME * 7, 0, RANK_FRAME, RANK_FRAME)
	MenuKit.picture(letter, rect, window)


static func _centered(text: String, rect: Rect2, window: Panel, size: int, tint: Color) -> void:
	MenuKit.text(text, rect, window, size, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _center() -> void:
	($Janela as Control).position = ((size - SIZE) / 2.0).floor()
