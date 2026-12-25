extends Node
## ExitGuard (autoload) — fechar a janela no X ou no Alt+F4. Pergunta só quando
## há algo a perder (ver ExitRules.at_risk); sem nada a perder, grava e fecha.
## Sozinho, o jogo para enquanto a caixa está aberta.
##
## get_tree().quit() não passa por aqui: os testes que se fecham continuam iguais.

const ANSWER_TIME := 3.0  # segundos esperando o anfitrião gravar
const INSIST_MS := 1500   # outro X depois disto fecha uma troca de tela parada

## Caixa na tela, ou null.
var box: ConfirmBox = null

var _layer := CanvasLayer.new()
var _due_at := -1  # quando o X foi apertado no meio de uma troca de tela
var _saving := false
var _patience := 0.0
var _turn := 0
var _focus: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer.layer = 90  # acima de tudo, menos da tela de carregamento
	add_child(_layer)
	get_tree().auto_accept_quit = false


## O aviso chega com a árvore travada, sem poder montar a caixa: fica para depois.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		close.call_deferred()


func _process(delta: float) -> void:
	if _due_at >= 0 and not Transitions.busy:
		close()
	if _saving:
		_patience -= delta
		if _patience <= 0.0:
			_on_saved(false, _turn)


## Esc é da caixa, e não da cena por baixo dela.
func _input(event: InputEvent) -> void:
	if box != null and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu")):
		get_viewport().set_input_as_handled()
		box.cancel()


func close() -> void:
	if box != null or _saving:
		return
	if not ModuleRegistry.started:
		get_tree().quit()
		return
	if Transitions.busy:
		if _due_at < 0:
			_due_at = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - _due_at > INSIST_MS:
			_save().checkpoint()
			get_tree().quit()
		return
	_due_at = -1
	var scene := get_tree().current_scene
	var facts: Dictionary = scene.call("exit_facts") if scene != null and scene.has_method("exit_facts") else ExitRules.facts("salao")
	if ExitRules.at_risk(facts):
		_show(ExitRules.question(ExitRules.QUIT, facts), save_and_quit)
	else:
		save_and_quit()


func save_and_quit() -> void:
	box = null
	_saving = true
	_patience = ANSWER_TIME
	_turn += 1
	_save().save_now(_on_saved.bind(_turn))


func _on_saved(ok: bool, turn: int) -> void:
	if not _saving or turn != _turn:
		return
	_saving = false
	# Só a posição ficou de fora: não vale segurar ninguém.
	if ok or (GameSession.is_authority() and not _save().unsaved()):
		_quit()
	else:
		_show(ExitRules.save_error(), save_and_quit, _quit)


func _quit() -> void:
	box = null
	if Transitions.busy:
		get_tree().quit()
		return
	var network := ModuleRegistry.get_module("network")
	network.dismiss()
	Transitions.quit(network.gone, network.close)


func _show(info: Dictionary, yes: Callable, third := Callable()) -> void:
	if get_window().mode == Window.MODE_MINIMIZED:  # fechado pela barra de tarefas
		get_window().mode = Window.MODE_WINDOWED
	AppLife.release_all()
	if _focus == null:
		_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = GameSession.mode == GameSession.Mode.SOLO
	box = ConfirmBox.create(info).on(yes, _stay, third)
	_layer.add_child(box)
	_hold_focus()


func _stay() -> void:
	box = null
	get_tree().paused = false
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()
	_focus = null


## As setas e o Tab dão a volta nos botões da caixa, sem escapar para a tela de baixo.
func _hold_focus() -> void:
	var buttons := box.find_children("*", "Button", true, false)
	for i in buttons.size():
		var b: Button = buttons[i]
		var before := b.get_path_to(buttons[i - 1])
		var after := b.get_path_to(buttons[(i + 1) % buttons.size()])
		b.focus_neighbor_left = before
		b.focus_neighbor_top = before
		b.focus_previous = before
		b.focus_neighbor_right = after
		b.focus_neighbor_bottom = after
		b.focus_next = after


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")
