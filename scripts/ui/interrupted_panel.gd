class_name InterruptedPanel
extends ColorRect
## Módulo 09 — resultado simples de uma aventura interrompida, sem rank.
## Provisório: a tela de resultados das expedições pode tomar o lugar deste
## painel. Ela só precisa receber o mesmo resumo e emitir `closed`.

signal closed

const SOUND := "res://assets/audio/resultados/interrompida.wav"
const WINDOW := Vector2(440, 268)

var _left := 0.0
var _button: Button
var _done := false


## summary: WorldModule.trip() no momento da saída. limit: segundos até seguir
## sozinho, para o grupo não ficar preso; zero espera o jogador.
static func create(summary: Dictionary, limit := 0.0) -> InterruptedPanel:
	var panel := InterruptedPanel.new()
	panel._left = limit
	panel.color = MenuKit.SHADE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := Panel.new()
	window.name = "Janela"
	window.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	window.size = WINDOW
	panel.add_child(window)
	var title := MenuKit.text("Aventura interrompida", Rect2(16, 18, WINDOW.x - 32, 20), window, 16, MenuKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var place := MenuKit.text(summary.name, Rect2(16, 42, WINDOW.x - 32, 20), window)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y := 76
	for row: Array in [[0, "Tempo", MenuKit.clock(summary.time)], [1, "Andar", "%d de %d" % [summary.floor, summary.floors]],
			[2, "Salas concluídas", str(summary.rooms)]]:
		MenuKit.picture(MenuKit.stat_icon(row[0]), Rect2(64, y, 16, 16), window)
		MenuKit.text(row[1], Rect2(92, y, 220, 20), window)
		MenuKit.text(row[2], Rect2(276, y, 100, 20), window).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 26
	var note := MenuKit.text("Os elixires se foram. Itens, moedas e experiência ficaram com você.", Rect2(24, 168, WINDOW.x - 48, 30),
		window, 8, MenuKit.SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel._button = MenuKit.button("Voltar para a vila", Rect2(80, 212, WINDOW.x - 160, 40), panel.close, window)
	return panel


func _ready() -> void:
	resized.connect(_center)
	_center()
	MenuKit.slide_in($Janela, Vector2(0, 16), MenuKit.OPEN_TIME)
	_button.grab_focus()
	var sound := AudioStreamPlayer.new()
	sound.stream = load(SOUND)
	sound.bus = "Efeitos"
	add_child(sound)
	sound.play()


func _center() -> void:
	($Janela as Control).position = ((size - WINDOW) / 2.0).floor()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_button.text = "Voltar para a vila (%d)" % ceili(maxf(_left, 0.0))
	if _left <= 0.0:
		close()


func close() -> void:
	if _done:
		return
	_done = true
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close()
