class_name StoryClassPanel
extends PagePanel
## Módulo 09 — a escolha de classe na primeira saída da casa da Tia Branca. Usa o
## catálogo e o pedido de sempre; aqui não existe "decidir depois", mas dá para
## voltar para dentro da casa e pensar.

## A classe foi gravada e a abertura acabou.
signal chosen(id: String)

const CARD := Vector2(196, 75)

var selected := ""
var _box: ConfirmBox = null
var _asking := false
var _warning := ""


func refresh() -> void:
	super()
	_text("ESCOLHA SUA CLASSE", Rect2(0, 10, SCREEN.x, 20), _page, 16, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text("Ela define que armas você domina.", Rect2(0, 31, SCREEN.x, 12), _page, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var classes := DataRegistry.list_defs("combat_classes")
	for i in classes.size():
		var c: Dictionary = classes[i]
		var at := Vector2(18 + i % 3 * (CARD.x + 8), 46 + int(i / 3.0) * (CARD.y + 2))
		var b := _button("", Rect2(at, CARD), pick.bind(c.id), c.id == selected)
		b.name = c.id
		b.focus_mode = Control.FOCUS_ALL
		var icon := _icon(load("res://assets/classes/%s.png" % c.id), Rect2(8, 13, 40, 40), b)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text(c.name, Rect2(56, 4, 136, 18), b)
		_text(c.text, Rect2(56, 21, 138, 52), b, 8)
		if c.id == selected or (selected == "" and i == 0):
			b.grab_focus()
	var words := "Escolha uma classe para ver o domínio dela." if selected == "" else "%s: domínio de %s (+%d%% de dano)." % [
		CombatClasses.def(selected).name, MasterPanel.domain_text(CombatClasses.def(selected)), int(CombatClasses.domain_pct())]
	_text(_warning if _warning != "" else words, Rect2(18, 282, 604, 28), _page, 8, GOLD)
	_button("Voltar para dentro", Rect2(18, 312, 200, 36), close).focus_mode = Control.FOCUS_ALL
	var ok := _button("Confirmar", Rect2(422, 312, 200, 36), ask)
	ok.focus_mode = Control.FOCUS_ALL
	ok.name = "Confirmar"
	ok.disabled = selected == ""


func pick(id: String) -> void:
	if _box != null or _asking:
		return
	selected = id
	_warning = ""
	refresh()


func ask() -> void:
	if selected == "" or _box != null or _asking:
		return
	_box = ConfirmBox.create({"icon": load("res://assets/classes/%s.png" % selected), "title": "Ser %s?" % CombatClasses.def(selected).name,
		"text": "A escolha fica salva nesta campanha.\nPara mudar depois, fale com o Mestre de Lutas, no campo de treino."})
	_box.on(confirm, func() -> void: _box = null)
	add_child(_box)


func confirm() -> void:
	_box = null
	if _asking:
		return
	_asking = true
	GameSession.request("combat.set_class", {"id": selected}, func(r: Dictionary) -> void:
		if not r.ok:
			_refuse()
			return
		GameSession.request("prologue.finish", {}, func(done: Dictionary) -> void:
			if not done.ok:
				_refuse()
				return
			chosen.emit(selected)
			close()))


func _refuse() -> void:
	_asking = false
	_warning = "Não deu para guardar a escolha. Tente de novo."
	refresh()
