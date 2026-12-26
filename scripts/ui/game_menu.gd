class_name GameMenu
extends CanvasLayer
## Módulo 09 — menu de pausa, usado no salão e na exploração. Abre as telas do
## personagem por cima de si mesmo e, antes de cada saída, pergunta e salva. Quem
## troca de lugar e pausa o mundo é a cena, que ouve `leave` e `closed`.

signal closed
signal leave(kind: String)

const SCREEN := Vector2(640, 360)
const WINDOW := Rect2(110, 0, 420, 0)  # a altura vem do que couber dentro
const BUTTON := Vector2(196, 28)
const SHORT := Vector2(248, 178)  # a pausa curta
const ANSWER_TIME := 6.0  # segundos esperando o anfitrião

## Só o essencial: a pausa de quem voltou do segundo plano.
var short := false
## Devolve os fatos do momento (ver ExitRules).
var facts: Callable
## Tela ou caixa aberta por cima do menu.
var page: Control = null
## Uma saída já foi confirmada: nada mais responde.
var busy := false
## "Salvar jogo" esperando a resposta de quem grava.
var saving := false

var _shade := ColorRect.new()
var _base := Control.new()
var _window := Control.new()
var _note: Label
var _asked := ""      # saída confirmada que espera resposta
var _patience := 0.0
var _turn := 0
var _last: Button
var _state := ""
var _top := 0.0


static func create(from: Callable, only_pause := false) -> GameMenu:
	var menu := GameMenu.new()
	menu.short = only_pause
	menu.facts = from
	return menu


func _ready() -> void:
	layer = 5
	_shade.color = MenuKit.SHADE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.modulate.a = 0.0
	create_tween().tween_property(_shade, "modulate:a", 1.0, MenuKit.OPEN_TIME)
	add_child(_base)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_base.resized.connect(_center)
	_base.add_child(_window)
	_center()
	_build()
	MenuKit.slide_in(_window, Vector2(0, 16), MenuKit.OPEN_TIME)


## O menu tem 640x360; em telas mais largas ele fica no centro.
func _center() -> void:
	_window.position = ((_base.size - SCREEN) / 2.0).floor().max(Vector2.ZERO) + Vector2(0, _top)


## "Jogo pausado", com três botões, um embaixo do outro.
func _build_short() -> void:
	var left := (SCREEN.x - SHORT.x) / 2.0
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	frame.position = Vector2(left, 0)
	frame.size = SHORT
	_window.add_child(frame)
	_state = "Jogo pausado"
	_note = MenuKit.text(_state, Rect2(left + 10, 14, SHORT.x - 20, 20), _window, 16, MenuKit.GOLD)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y := 44.0
	for row: Array in [["continuar", "Continuar", open], ["configuracoes", "Configurações", open], [ExitRules.TO_TITLE, "Voltar ao menu", ask]]:
		var b := MenuKit.button(row[1], Rect2(left + 14, y, SHORT.x - 28, 36), Callable(), _window, ExitRules.icon(row[0]))
		b.name = row[0]
		b.pressed.connect(func() -> void:
			_last = b
			row[2].call(row[0]))
		y += 42.0
	_top = floorf((SCREEN.y - SHORT.y) / 2.0)
	_center()
	(_window.find_child("continuar", true, false) as Button).grab_focus()


func _build() -> void:
	if short:
		_build_short()
		return
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	frame.position = WINDOW.position
	_window.add_child(frame)
	var now: Dictionary = facts.call()
	MenuKit.text("Menu", Rect2(WINDOW.position.x + 14, 10, 80, 20), _window, 16, MenuKit.GOLD)
	_state = "O jogo está pausado."
	if now.role != "solo" and now.place != "salao":
		_state = "Com a sala aberta, o jogo não pausa."
	elif now.place == "salao":
		_state = "Salão da Casha"
	_note = MenuKit.text(_state, Rect2(WINDOW.position.x + 100, 14, WINDOW.size.x - 114, 12), _window, 8, MenuKit.SOFT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var y := _grid(ExitRules.pages(now), 34.0, open)
	y = _grid(ExitRules.exits(now), y + 6.0, ask) + 6.0
	frame.size = Vector2(WINDOW.size.x, y)
	_top = floorf((SCREEN.y - y) / 2.0)
	_center()
	var first: Button = _window.find_child("continuar", true, false)
	first.grab_focus()


## Duas colunas de botões. Retorna onde a última linha termina.
func _grid(ids: Array[String], top: float, action: Callable) -> float:
	for i in ids.size():
		var at := Vector2(WINDOW.position.x + 10 + i % 2 * (BUTTON.x + 8), top + int(i / 2.0) * (BUTTON.y + 4))
		var b := MenuKit.button(ExitRules.LABELS[ids[i]], Rect2(at, BUTTON), Callable(), _window, ExitRules.icon(ids[i]))
		b.name = ids[i]
		b.add_theme_constant_override("icon_max_width", 16)
		b.pressed.connect(func() -> void:
			_last = b
			action.call(ids[i]))
	return top + ceilf(ids.size() / 2.0) * (BUTTON.y + 4)


## Abre uma tela do personagem por cima do menu.
func open(id: String) -> void:
	if busy or page != null:
		return
	var panel: Control = null
	match id:
		"continuar":
			close()
			return
		"salvar":
			save_progress()
			return
		"preso":
			unstick()
			return
		"ficha":
			panel = SheetPanel.new()
		"perfil":
			panel = ProfilePanel.new()
		"inventario":
			panel = InventoryPanel.reopen()
		"armas":
			panel = WeaponsPanel.new()
		"habilidades":
			panel = (load(ExitRules.SKILLS) as GDScript).new()
		"missoes":
			panel = QuestsPanel.new()
		"guia":
			panel = GuidePanel.new()
		"perks":
			panel = ActivePerksPanel.new()
		"mapa":
			panel = MapPanel.new()
		"configuracoes":
			panel = SettingsPanel.new()
	panel.connect("closed", _back)
	_show(panel)


const STUCK := {"down": "Espere alguém levantar você.", "cooldown": "Espere um pouco para usar de novo.",
	"no_room": "Não achei um lugar livre por perto."}


## Pede ao anfitrião um lugar livre e volta ao jogo.
func unstick() -> void:
	GameSession.request("world.unstick", {}, func(r: Dictionary) -> void:
		if not is_inside_tree() or is_queued_for_deletion():
			return
		if r.ok:
			close()
			EventBus.toast_requested.emit("Pronto, você está em um lugar livre.")
		else:
			_note.text = STUCK.get(r.error, "Agora não dá."))


## Grava na hora e continua no menu. Na sala do amigo, quem grava é o anfitrião.
func save_progress() -> void:
	if saving:
		return
	saving = true
	_patience = ANSWER_TIME
	_note.text = "Salvando..."
	_turn += 1
	ModuleRegistry.get_module("save").save_now(_on_progress.bind(_turn))


func _on_progress(ok: bool, turn: int) -> void:
	if not saving or turn != _turn or is_queued_for_deletion():
		return
	saving = false
	if not ok:
		_note.text = "Não deu para salvar."
	elif facts.call().place == "masmorra":
		_note.text = "Salvo. A volta será pela vila."
	else:
		_note.text = "Progresso salvo."
	_note.add_theme_color_override("font_color", MenuKit.GOLD if ok else Color("ff6b5a"))


## Pergunta antes de uma saída. Fechar o jogo sem nada a perder não pergunta.
func ask(kind: String) -> void:
	if busy or page != null:
		return
	var now: Dictionary = facts.call()
	if kind not in ExitRules.exits(now, true):
		return
	if kind == ExitRules.QUIT and not ExitRules.at_risk(now):
		_go(kind)
		return
	_show(ConfirmBox.create(ExitRules.question(kind, now)).on(_go.bind(kind), _back))


func _go(kind: String, force := false) -> void:
	saving = false
	busy = true
	page = null
	_window.show()
	_window.modulate = Color(0.6, 0.6, 0.65)
	_note.text = "Salvando..."
	_asked = kind
	_patience = ANSWER_TIME
	if force or kind == ExitRules.LEAVE_DUNGEON:
		leave.emit(kind)
		return
	_turn += 1
	ModuleRegistry.get_module("save").save_now(_on_saved.bind(kind, _turn))


## Uma resposta que chega depois da desistência não vale mais.
func _on_saved(ok: bool, kind: String, turn: int) -> void:
	if not busy or turn != _turn or is_queued_for_deletion():
		return
	if ok:
		leave.emit(kind)
	else:
		save_failed(kind)


## Sem resposta do anfitrião, a pessoa não fica presa no menu.
func _process(delta: float) -> void:
	if saving:
		_patience -= delta
		if _patience <= 0.0:
			_on_progress(false, _turn)
		return
	if not busy or Transitions.busy:
		return
	_patience -= delta
	if _patience <= 0.0:
		if _asked == ExitRules.LEAVE_DUNGEON:
			refused("O anfitrião não respondeu.")
		else:
			save_failed(_asked)


## Não deu para salvar: a pessoa decide o que fazer.
func save_failed(kind: String) -> void:
	_wake()
	_show(ConfirmBox.create(ExitRules.save_error()).on(_go.bind(kind), _back, _go.bind(kind, true)))


## O anfitrião recusou a saída.
func refused(reason: String) -> void:
	_wake()
	_back()
	_note.text = reason


func _wake() -> void:
	busy = false
	_window.modulate = Color.WHITE
	_note.text = _state


func _show(panel: Control) -> void:
	page = panel
	_window.hide()  # escondido, o foco do teclado não escapa para trás da tela
	_base.add_child(panel)
	if not panel is ConfirmBox:
		panel.modulate.a = 0.0
		panel.create_tween().tween_property(panel, "modulate:a", 1.0, MenuKit.TAB_TIME)


func _back() -> void:
	page = null
	_window.show()
	if _last != null:
		_last.grab_focus()


## Volta um passo: da tela para o menu, do menu para o jogo.
func back() -> void:
	if busy:
		return
	if page is ConfirmBox:
		(page as ConfirmBox).cancel()
	elif page != null:
		page.call("close")
	else:
		close()


func close() -> void:
	if busy:
		return
	dismiss()


## Fecha sem perguntar: o mundo mudou por baixo do menu.
func dismiss() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		back()
