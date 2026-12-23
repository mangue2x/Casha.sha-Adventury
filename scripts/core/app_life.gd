extends Node
## AppLife (autoload) — o jogo saindo da tela e voltando, no celular e no PC.
##
## O sistema avisa em até quatro partes (perde o foco, para, volta, ganha o
## foco), às vezes repetidas. Aqui elas viram três sinais, um de cada por saída:
##   left       os comandos acabaram de ser soltos. Chega DENTRO do aviso do
##              sistema, quando a árvore está travada: add_child() falha. Só
##              zere valores aqui.
##   suspended  o jogo foi para segundo plano, já salvo. Pode montar telas.
##   returned   o jogo voltou. Pode montar telas.

signal left
signal suspended
signal returned

const FINGERS := 10
const SETTLE_MS := 350  # depois da volta, o primeiro toque ainda não ataca

## Fora da tela ou sem foco.
var away := false

var _paused := false
var _settled_at := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_leave()
		NOTIFICATION_APPLICATION_PAUSED:
			_leave()
			if not _paused:
				_paused = true
				_save()
				suspended.emit.call_deferred()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_return()


func _leave() -> void:
	release_all()
	if away:
		return
	away = true
	left.emit()


func _return() -> void:
	_paused = false
	if not away:
		return
	away = false
	release_all()  # o que chegou no meio da saída também não vale
	_settled_at = Time.get_ticks_msec() + SETTLE_MS
	returned.emit.call_deferred()


## Logo depois da volta: quem ataca ou usa algo espera um toque novo.
func settling() -> bool:
	return away or Time.get_ticks_msec() < _settled_at


## Solta todos os dedos e todas as ações. O sistema nem sempre avisa que o dedo
## saiu da tela: sem isto, um botão de toque continua apertado e um dedo que não
## existe mais segura o mouse da interface, que para de responder.
func release_all() -> void:
	for finger in FINGERS:
		var up := InputEventScreenTouch.new()
		up.index = finger
		up.pressed = false
		up.canceled = true
		Input.parse_input_event(up)
	Input.flush_buffered_events()
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)


## O sistema pode fechar o jogo minimizado sem avisar de novo.
func _save() -> void:
	if ModuleRegistry.started:
		ModuleRegistry.get_module("save").checkpoint()
