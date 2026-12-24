class_name DarkCover
extends TravelView
## Módulo 09 — a tela preta das trocas da abertura. No despertar, duas batidas soam
## no escuro com a vila já pronta, e a terceira, quando a imagem aparece.

const KNOCK := preload("res://assets/audio/abertura/batida.wav")
const BETWEEN := 0.7
const FADE := 0.15  # o preto do Transitions, entre o fim daqui e a imagem

## Quantas batidas já soaram, na ordem, com o instante de cada uma (para os testes).
static var heard: Array[int] = []

var knocks := false

var _landed := -1.0
var _dots: Label
var _turned := 0.0


func _init() -> void:
	can_skip = false


## As peças do ônibus não entram nesta tela.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		PagePanel.drop(_driver)
		PagePanel.drop(_front)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if knocks:
		heard.clear()
	_dots = MapArt.label("Carregando...", self, Rect2(0, 0, 0, 0), 8, Color("6d5a86"))
	_dots.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_dots.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_dots.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dots.offset_right = -12
	_dots.offset_bottom = -10
	_dots.hide()


func land() -> void:
	_landed = 0.0
	_dots.hide()
	if knocks:
		_knock()


func skip() -> void:
	pass


func _process(delta: float) -> void:
	_turned += delta
	if _landed < 0.0:
		_dots.visible = _turned > 0.6  # troca rápida não pisca o aviso
		return
	var before := _landed
	_landed += minf(delta, 0.05)
	if not knocks:
		done = true
		return
	if before < BETWEEN and _landed >= BETWEEN:
		_knock()
	done = _landed >= BETWEEN * 2.0 - FADE


## A terceira batida: o preto cobriu tudo, e a imagem vai aparecer agora.
func _exit_tree() -> void:
	if knocks and done:
		_knock()


## O som mora na raiz: a última batida continua depois que esta tela some.
func _knock() -> void:
	heard.append(Time.get_ticks_msec())
	var player := AudioStreamPlayer.new()
	player.stream = KNOCK
	player.bus = "Efeitos"
	player.autoplay = true
	player.finished.connect(player.queue_free)
	Transitions.add_child.call_deferred(player)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0812"))
