class_name BrawlView
extends Node2D
## Módulo 09 — a roda na frente do bar durante o tutorial: o chão pintado, a galera
## em volta, Júlio no chão, as dicas e o botão de pular. A luta é a do campo de
## treino (Training.open_story), com o personagem e os controles de verdade.

signal ended

const GROUND := preload("res://assets/abertura/bora_bora_briga.png")
const CORNER := Vector2(104, 94)   # onde o desenho de 320x180 fica no mapa
const JULIO := Vector2(160, 79)
const REST_S := 1.0
const STEPS := ["andar", "atacar", "esquivar", "vencer"]
const FAR := 26.0

var step := 0
var talk: StoryTalk = null

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _pid := GameSession.local_player_id
var _crowd: Array[FriendBody] = []
var _hud := CanvasLayer.new()
var _tip: Label
var _skip: Button
var _time := 0.0
var _rest := 0.0
var _from := Vector2.INF
var _over := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var back := Sprite2D.new()
	back.texture = GROUND
	back.centered = false
	back.position = CORNER
	add_child(back)
	add_child(_hud)
	_hud.layer = 2
	_tip = SpeechBox.dress_note(MenuKit.text("", Rect2(), _hud, MenuKit.MEDIUM))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_OFF  # com quebra de linha, a caixa encolhe até uma letra por linha
	_skip = MenuKit.button("Pular tutorial", Rect2(0, 0, 108, 24), finish, _hud)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.name = "Pular"


## A galera entra no mesmo plano dos lutadores, para a ordem de desenho valer.
func dress(bodies: Node2D) -> void:
	_crowd = FriendBody.ring(CORNER, CORNER + Vector2(160, 114), bodies)
	FriendBody.create("julio", CORNER + JULIO, bodies).fall()


func middle() -> Vector2:
	return CORNER + GROUND.get_size() / 2.0


## `busy` é uma janela por cima: as dicas saem da frente.
func refresh(delta: float, busy: bool) -> void:
	_time += delta
	_hud.visible = not busy and not _over
	var view := get_viewport_rect().size
	var safe := SafeArea.margins(view)
	_skip.position = Vector2(view.x - safe.z - _skip.size.x - 12, safe.y + 8).floor()
	_tip.text = hint()
	_tip.size = Vector2.ZERO
	_tip.position = Vector2((view.x - _tip.size.x) / 2.0, safe.y + 40.0).floor()
	for i in _crowd.size():
		_crowd[i].offset.y = FriendBody.FEET.y - (1.0 if int(_time * 6.0 + i * 1.7) % 3 == 0 else 0.0)
	_learn()
	if _combat.training.beaten and talk == null and not _over:
		_rest += delta


## A luta acabou e o último golpe já se viu.
func is_won() -> bool:
	return _rest >= REST_S and talk == null and not _over


## Nicolas e Rômulo dizem que já deu.
func closing_talk() -> StoryTalk:
	talk = StoryTalk.create(PrologueModule.def("roda").won.map(func(l: Dictionary) -> Dictionary: return StoryTalk.said(l.who, l.text)), ["Entrar no bar"])
	talk.closed.connect(finish)
	return talk


## Uma vez só: vencer, pular e fechar a conversa levam ao mesmo lugar.
func finish() -> void:
	if _over or Transitions.busy:
		return
	_over = true
	_hud.hide()
	ended.emit()


func _learn() -> void:
	var a: Dictionary = _world.actor(_pid)
	if a.is_empty():
		return
	if _from == Vector2.INF:
		_from = a.position
	match STEPS[step]:
		"andar":
			if _from.distance_to(a.position) > FAR:
				step = 1
		"atacar":
			if _combat.training.row(_pid).hits >= 3:
				step = 2
		"esquivar":
			if a.dodge_cooldown > 0.0:
				step = 3


func hint() -> String:
	var keys := Shortcuts.visible()
	match STEPS[step]:
		"andar":
			return "%s, %s, %s e %s: andar" % [Shortcuts.label("move_up"), Shortcuts.label("move_left"), Shortcuts.label("move_down"),
				Shortcuts.label("move_right")] if keys else "Arraste no lado esquerdo para andar"
		"atacar":
			return "%s ou clique: atacar" % Shortcuts.label("attack") if keys else "Chegue perto e toque em Atacar"
		"esquivar":
			return "%s: esquivar do golpe" % Shortcuts.label("dodge") if keys else "Toque em Esquivar quando ele armar o golpe"
	return "Agora termina a briga"
