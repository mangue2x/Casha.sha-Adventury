class_name KeysPage
extends Control
## Módulo 09 — lista de teclas dentro de Configurações > Controles. Clicar numa
## ação espera a próxima tecla; Esc desiste.

const COLUMNS := 2
const ROW := Vector2(300, 19)

var waiting := ""
var _keys: Dictionary = {}  # ação -> Button
var _note: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := ceili(Shortcuts.ACTIONS.size() / float(COLUMNS))
	var i := 0
	for action: String in Shortcuts.ACTIONS:
		var at := Vector2(16 + int(i / float(rows)) * 308, 88 + i % rows * (ROW.y + 1))
		MenuKit.text(Shortcuts.ACTIONS[action], Rect2(at + Vector2(4, 6), Vector2(180, 12)), self, 8)
		_keys[action] = MenuKit.button("", Rect2(at + Vector2(188, 0), Vector2(108, ROW.y)), ask.bind(action), self)
		i += 1
	_note = MenuKit.text("", Rect2(20, 312, 430, 24), self, 8, MenuKit.GOLD)
	MenuKit.button("Teclas padrão", Rect2(464, 312, 160, 26), reset, self)
	_draw_keys("Clique numa ação para trocar a tecla. Shift corre. No mouse: esquerdo ataca, direito esquiva.")


func _draw_keys(note: String) -> void:
	_note.text = note
	for action: String in _keys:
		var b: Button = _keys[action]
		b.text = "..." if action == waiting else Shortcuts.label(action)
		b.add_theme_font_size_override("font_size", 8)


func ask(action: String) -> void:
	waiting = action
	_draw_keys("Aperte a tecla para: %s. Esc desiste." % Shortcuts.ACTIONS[action])


func reset() -> void:
	waiting = ""
	Settings.put_keys({})
	_draw_keys("As teclas voltaram ao padrão.")


func _input(event: InputEvent) -> void:
	if waiting == "" or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	take(event.physical_keycode)


func take(code: int) -> void:
	var action := waiting
	waiting = ""
	if code == KEY_ESCAPE:
		_draw_keys("Nada mudou.")
	elif Shortcuts.bind(action, code):
		Settings.put_keys(Shortcuts.changes())
		_draw_keys("Pronto! %s agora é %s." % [Shortcuts.ACTIONS[action], Shortcuts.label(action)])
	else:
		_draw_keys("Essa tecla já tem função fixa. Escolha outra.")
