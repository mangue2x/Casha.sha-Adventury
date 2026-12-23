class_name ResultPanel
extends ColorRect
## Módulo 09 — resultado de uma masmorra vencida: rank, tempo, prêmio e recorde.
## `summary` é o fato "result" de CombatModule.events.

signal closed

const ART := "res://assets/ui/resultados/%s.png"
const SOUND := "res://assets/audio/resultados/%s.wav"
const WINDOW := Vector2(440, 292)
const FRAME := 64   # o carimbo tem 8 quadros lado a lado
const FRAMES := 8
const FPS := 14.0

var _done := false
var _button: Button
var _letter: AtlasTexture
var _time := 0.0


static func create(summary: Dictionary) -> ResultPanel:
	var panel := ResultPanel.new()
	panel.color = MenuKit.SHADE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := Panel.new()
	window.name = "Janela"
	window.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	window.size = WINDOW
	panel.add_child(window)
	var mode := DungeonDifficulty.of(summary.difficulty)
	MenuKit.text("Masmorra concluída", Rect2(16, 18, WINDOW.x - 32, 20), window, 16, MenuKit.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var place: String = summary.name if mode.id == "" else "%s no %s" % [summary.name, mode.title]
	MenuKit.text(place, Rect2(16, 42, WINDOW.x - 32, 10), window, 8, mode.color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel._letter = AtlasTexture.new()
	panel._letter.atlas = load(ART % ("rank_" + str(summary.rank).to_lower()))
	panel._letter.region = Rect2(0, 0, FRAME, FRAME)
	MenuKit.picture(panel._letter, Rect2(20, 52, FRAME * 2, FRAME * 2), window).name = "Rank"
	if summary.record:
		MenuKit.text("Novo recorde!", Rect2(28, 180, 112, 10), window, 8, MenuKit.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y := 80
	for row: Array in [["Tempo", MenuKit.clock(summary.time)], ["Salas", str(summary.rooms)], ["Quedas", str(summary.falls)],
			["Moedas", "+%d" % summary.get("earned", summary.coins)]]:
		MenuKit.text(row[0], Rect2(168, y, 140, 20), window)
		MenuKit.text(row[1], Rect2(292, y, 116, 20), window).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 28
	if int(summary.coins) > 0:
		MenuKit.text("Prêmio da nota %s: %d" % [summary.rank, summary.coins], Rect2(168, 187, 240, 10), window, 8, MenuKit.GOLD).name = "Premio"
	var won: Array = summary.get("trophies", [])
	if not won.is_empty():
		var names := ", ".join(won.map(func(id: String) -> String: return DataRegistry.get_def("trophies", id).name))
		var line := MenuKit.text("%s: %s" % ["Troféu novo" if won.size() == 1 else "Troféus novos", names], Rect2(16, 194, WINDOW.x - 32, 10), window, 8, MenuKit.GOLD)
		line.name = "Trofeu"
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuKit.text("O portal de volta está aberto.", Rect2(24, 208, WINDOW.x - 48, 10), window, 8, MenuKit.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel._button = MenuKit.button("Continuar", Rect2(80, 236, WINDOW.x - 160, 40), panel.close, window)
	for sound: String in ["rank_" + str(summary.rank).to_lower()] + (["novo_recorde"] if summary.record else []):
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUND % sound)
		player.bus = "Efeitos"
		player.autoplay = true
		panel.add_child(player)
	return panel


func _ready() -> void:
	resized.connect(_center)
	_center()
	MenuKit.slide_in($Janela, Vector2(0, 16), MenuKit.OPEN_TIME)
	_button.grab_focus()


func _center() -> void:
	($Janela as Control).position = ((size - WINDOW) / 2.0).floor()


func _process(delta: float) -> void:
	_time += delta
	_letter.region.position.x = mini(FRAMES - 1, int(_time * FPS)) * FRAME


func close() -> void:
	if not _done:
		_done = true
		closed.emit()
