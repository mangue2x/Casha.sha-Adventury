class_name WaveHud
extends Control
## Módulo 09 — ondas da sala, no alto da tela: masmorra e andar ao entrar, onda
## atual, quantos faltam e a contagem da próxima. Só lê WaveManager.view. A
## contagem vem do host, então a tela do amigo mostra o mesmo número.

const WIDTH := 144.0
const TALL := 26.0
const SHORT := 14.0       # com o objetivo da sala à vista, só uma linha
const INTRO := 3.0        # segundos com o nome da masmorra
const GOLD := Color("ffcb54")
const RED := Color("ff6b5a")
const DONE := Color("8fd66a")
const LINGER := 2.0       # "SALA LIMPA" continua um pouco depois da porta abrir

var _top: Label
var _low: Label
var _view := {}
var _intro := 0.0
var _clear := 0.0
var _tight := false
var _held := false   # as ondas acabaram, mas o objetivo ainda segura a porta


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = _line(3)
	_low = _line(14)
	hide()


func _line(y: float) -> Label:
	var l := MenuKit.text("", Rect2(4, y, WIDTH - 8, 10), self, 8, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## `place` é o nome da masmorra, ou "" fora dela; `floor_text`, o andar; e `tight`
## diz que o objetivo da sala ocupa o lugar de cima.
func refresh(view: Dictionary, place: String, floor_text: String, tight: bool, delta: float) -> void:
	if not view.is_empty() and _view.is_empty():
		_intro = INTRO
	if view.is_empty() and not _view.is_empty():
		var done: bool = place != "" and _view.wave == _view.total
		_held = done and tight
		_clear = LINGER if done and not tight else 0.0
	if _held and place != "" and not tight:  # objetivo cumprido: agora sim a porta abriu
		_held = false
		_clear = LINGER
	if not view.is_empty():
		_held = false
	_view = view
	_intro = maxf(0.0, _intro - delta)
	_clear = maxf(0.0, _clear - delta)
	visible = not view.is_empty() or _clear > 0.0
	if not visible:
		return
	_tight = tight
	size = Vector2(WIDTH, SHORT if tight else TALL)
	_low.visible = not tight
	modulate.a = 1.0 if not view.is_empty() else minf(1.0, _clear)
	var lines := ["SALA LIMPA!", "Passagem aberta"] if view.is_empty() else texts(view, place if _intro > 0.0 else "", floor_text)
	_top.text = lines[0]
	_low.text = lines[1]
	_top.add_theme_color_override("font_color", tone(view))
	queue_redraw()


static func tone(view: Dictionary) -> Color:
	if view.is_empty() or view.step in [WaveManager.Step.INTERMISSION, WaveManager.Step.ROOM_CLEAR]:
		return DONE
	return RED if view.wave == view.total and view.total > 1 else GOLD


## As duas linhas. Com uma onda só, não há por que contar ondas.
static func texts(view: Dictionary, place: String, floor_text: String) -> Array:
	var wave := "Onda %d/%d" % [view.wave, view.total]
	var few := "1 inimigo restante" if view.left == 1 else "%d inimigos restantes" % view.left
	match int(view.step):
		WaveManager.Step.INTERMISSION:
			return ["ONDA %d/%d CONCLUÍDA" % [view.wave - 1, view.total], "Próxima onda em %d..." % maxi(1, ceili(view.timer))]
		WaveManager.Step.ROOM_CLEAR:
			return ["SALA LIMPA!", ""]
		WaveManager.Step.FAILED:
			return [wave, "O grupo caiu"]
	if place != "":
		return [place.to_upper(), floor_text if view.total == 1 else "%s  %s" % [floor_text, wave]]
	if view.total == 1:
		return [few, floor_text]
	return ["ÚLTIMA ONDA" if view.wave == view.total else wave, few]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("191326e0"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("6d5a86"), false, 1.0)
	var total: int = _view.get("total", 0)
	if total < 2 or _tight:
		return
	# Uma marca por onda na borda de baixo: feita, atual e por vir.
	var step := 12.0
	var from := roundf((size.x - step * total) / 2.0) + 2.0
	for i in total:
		var color := DONE if i + 1 < _view.wave else (GOLD if i + 1 == _view.wave else Color("4a3b63"))
		draw_rect(Rect2(from + step * i, size.y - 2.0, step - 4.0, 3), color)
