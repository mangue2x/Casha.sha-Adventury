class_name AtelierPanel
extends PagePanel
## Módulo 09 — aba Casual do editor: prévia fixa à esquerda, categorias e grade
## de peças à direita. Nada muda no personagem até Confirmar. Funciona com toque,
## teclado e controle: tudo aceita foco, e a grade acompanha quem está em foco.

## Roupa escolhida; {} é voltar para a fantasia.
signal confirmed(look: Dictionary)

const WAYS: Array[String] = ["down", "right", "up", "left"]
const COLUMNS := 5
const CELL := Vector2(82, 86)
const SPARE_ROWS := 1  # linhas montadas fora da vista, para o foco poder descer
const UNDO_MAX := 50
const ERRORS := {"not_in_city": "Só dá para trocar no salão ou na vila.", "bad_look": "Esta roupa não vale nesta versão.",
	"exists": "Já existe um perfil com esse nome.", "full": "O aparelho já guarda %d perfis. Apague um." % CasualShelf.MAX,
	"bad_profile": "Escreva um nome de até %d letras, sem colchetes." % Casual.NAME_MAX, "write_failed": "Não deu para gravar no aparelho."}

## false no ritual: a roupa só é entregue por `confirmed`, porque ainda não há ficha.
var sends := true
var look := {}
var category := "Camisa"
var tag := ""

var _start := {}  # como estava ao abrir
var _saved := {}  # última roupa guardada ou trazida de um perfil
var _undo: Array[Dictionary] = []
var _way := 0
var _walking := false
var _items: Array = []
var _cells := {}  # posição na lista -> botão
var _tabs := {}
var _filters := {}
var _body := AnimatedSprite2D.new()
var _scroll: ScrollContainer
var _canvas: Control
var _name: LineEdit
var _search: LineEdit
var _note: Label
var _undo_button: Button


## `worn` é a roupa casual em uso, ou {} para começar de uma pronta.
static func create(worn: Dictionary, in_ritual := false) -> AtelierPanel:
	var panel := AtelierPanel.new()
	panel.sends = not in_ritual
	panel._start = worn.duplicate()
	panel.look = (Casual.FIRST if worn.is_empty() else worn).duplicate()
	panel._saved = panel.look.duplicate()
	return panel


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()
	MenuKit.focus_later(_tabs[category])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		drop(_body)


func refresh() -> void:
	super()
	_build_preview()
	_build_picker()
	MenuKit.button("Cancelar", Rect2(8, 318, 116, 36), close, _page).name = "Cancelar"
	_undo_button = MenuKit.button("Desfazer", Rect2(128, 318, 116, 36), undo, _page)
	MenuKit.button("Fantasia", Rect2(248, 318, 116, 36), take_off, _page).name = "Fantasia"
	if sends:  # no ritual ainda não há ficha para guardar a escolha
		MenuKit.button("Amigos", Rect2(368, 318, 116, 36), open_friends, _page).name = "Amigos"
	MenuKit.button("Confirmar", Rect2(492, 318, 140, 36), confirm, _page).name = "Confirmar"
	show_category(category)
	_dress()
	say("Escolha uma peça. Só vale quando confirmar.")


func _build_preview() -> void:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	frame.position = Vector2(8, 8)
	frame.size = Vector2(192, 170)
	_page.add_child(frame)
	_body.scale = Vector2.ONE * 8.0
	_body.position = Vector2(96, 86)
	frame.add_child(_body)
	MenuKit.button("Girar", Rect2(8, 182, 94, 32), turn, _page)
	MenuKit.button("Andar", Rect2(106, 182, 94, 32), walk, _page)
	_name = _field("Nome do perfil", Rect2(8, 218, 192, 30))
	_name.max_length = Casual.NAME_MAX
	MenuKit.button("Salvar como", Rect2(8, 252, 94, 32), save_profile, _page)
	MenuKit.button("Perfis", Rect2(106, 252, 94, 32), open_shelf, _page)
	_note = MenuKit.text("", Rect2(8, 288, 192, 28), _page, 8, GOLD)


func _build_picker() -> void:
	var strip := ScrollContainer.new()
	strip.position = Vector2(208, 8)
	strip.size = Vector2(424, 36)
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.follow_focus = true
	_page.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	strip.add_child(row)
	for cat: String in Casual.CATEGORIES:
		var b := MenuKit.button(cat, Rect2(0, 0, 74, 32), show_category.bind(cat), row)
		b.add_theme_font_size_override("font_size", 8)
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # deixa arrastar as abas por cima do botão
		_tabs[cat] = b
	_search = _field("Buscar", Rect2(208, 48, 172, 28))
	_search.max_length = Casual.NAME_MAX
	_search.text_changed.connect(func(_text: String) -> void: _show_items())
	var x := 384
	for t: String in ["", "Times", "Marcas", "Casual"]:
		_filters[t] = MenuKit.button("Tudo" if t == "" else t, Rect2(x, 48, 59, 28), show_tag.bind(t), _page)
		x += 63
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(208, 80)
	_scroll.size = Vector2(424, 234)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_page.add_child(_scroll)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_canvas)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_at: float) -> void: _fill())


func _field(hint: String, rect: Rect2) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.position = rect.position
	field.size = rect.size
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 8)
	_page.add_child(field)
	return field


func say(text: String) -> void:
	_note.text = text


# --- Grade


func show_category(cat: String) -> void:
	category = cat
	tag = ""
	for other: String in _tabs:
		_mark(_tabs[other], other == cat)
	_show_items()


func show_tag(t: String) -> void:
	tag = t
	_show_items()


static func _mark(b: Button, on: bool) -> void:
	for state: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, load("res://assets/ui/%s.tres" % ("botao_pressionado" if on else "botao")))
	for state: String in ["font_color", "font_focus_color", "font_hover_color"]:
		b.add_theme_color_override(state, GOLD if on else MenuKit.CREAM)


func _show_items() -> void:
	for t: String in _filters:
		_filters[t].visible = category == "Camisa"
		_mark(_filters[t], t == tag)
	_items = Casual.pieces(category, _search.text, tag)
	for cell: Button in _cells.values():
		cell.queue_free()
	_cells.clear()
	_canvas.custom_minimum_size = Vector2(CELL.x * COLUMNS, CELL.y * ceili(_items.size() / float(COLUMNS)))
	_scroll.scroll_vertical = 0
	_fill()
	if _items.is_empty():
		say("Nenhuma peça com esse nome.")


## Monta só as linhas que aparecem, e a vizinha de cada lado.
func _fill() -> void:
	var first := maxi(0, int(_scroll.scroll_vertical / CELL.y) - SPARE_ROWS)
	var last := int((_scroll.scroll_vertical + _scroll.size.y) / CELL.y) + SPARE_ROWS
	for at: int in _cells.keys():
		if (at / COLUMNS < first or at / COLUMNS > last) and not _cells[at].has_focus():
			_cells[at].queue_free()
			_cells.erase(at)
	for at in range(first * COLUMNS, mini((last + 1) * COLUMNS, _items.size())):
		if not _cells.has(at):
			_cells[at] = _cell(at)


func _cell(at: int) -> Button:
	var item: Dictionary = _items[at]
	var b := MenuKit.button("", Rect2(Vector2(at % COLUMNS, at / COLUMNS) * CELL, CELL - Vector2(2, 2)), choose.bind(item.id), _canvas)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # deixa arrastar a grade por cima do botão
	MenuKit.picture(null, Rect2(16, 2, 48, 48), b).name = "Peca"
	# A fonte do jogo não tem a bolinha que separa o modelo da cor.
	var label := MenuKit.text(str(item.name).replace(" • ", "\n"), Rect2(3, 50, 74, 32), b, 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mark := ReferenceRect.new()
	mark.name = "Marca"
	mark.border_color = GOLD
	mark.border_width = 2.0
	mark.editor_only = false
	mark.size = b.size
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(mark)
	_paint(b, item.id)
	return b


## A miniatura é o personagem de agora com esta peça.
func _paint(cell: Button, id: String) -> void:
	(cell.get_node("Peca") as TextureRect).texture = Casual.thumbnail(look.merged({category: id}, true))
	(cell.get_node("Marca") as Control).visible = look[category] == id


# --- Roupa


func choose(id: String) -> void:
	if look[category] != id:
		put(look.merged({category: id}, true))


## Troca a roupa da prévia, com volta pelo Desfazer.
func put(next: Dictionary) -> void:
	_undo.append(look)
	if _undo.size() > UNDO_MAX:
		_undo.pop_front()
	look = next.duplicate()
	_dress()
	say("Mudança só na prévia. Confirme para vestir.")


func undo() -> void:
	if _undo.is_empty():
		return
	look = _undo.pop_back()
	_dress()
	say("Desfeito.")


func _dress() -> void:
	_body.sprite_frames = CharacterSpriteBuilder.build(Casual.sheet(look))
	_play()
	for at: int in _cells:
		_paint(_cells[at], _items[at].id)
	_undo_button.disabled = _undo.is_empty()


func _play() -> void:
	_body.play(("walk_" if _walking else "idle_") + WAYS[_way])


func turn() -> void:
	_way = (_way + 1) % WAYS.size()
	_play()


func walk() -> void:
	_walking = not _walking
	_play()


# --- Confirmar e sair


func is_dirty() -> bool:
	return look != _start and look != _saved


func confirm() -> void:
	_finish(look)


func take_off() -> void:
	_finish({})


func _finish(chosen: Dictionary) -> void:
	if not sends:
		_leave(chosen)
		return
	GameSession.request("character.set_casual", {"look": chosen}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if not is_inside_tree():
			return
		if r.ok:
			_leave(chosen)
		else:
			say(ERRORS.get(r.error, "Agora não dá para trocar.")))


func _leave(chosen: Dictionary) -> void:
	confirmed.emit(chosen.duplicate())
	_quit()


func _quit() -> void:
	super.close()


func close() -> void:
	if not is_dirty():
		_quit()
		return
	add_child(ConfirmBox.create({"title": "Sair sem confirmar?", "text": "A roupa que você montou não foi vestida nem salva em um perfil.",
		"confirm": "Sair", "cancel": "Continuar"}).on(_quit, _refocus))


func _refocus() -> void:
	MenuKit.focus_later(_tabs[category])


# --- Perfis


func save_profile(overwrite := false) -> void:
	var profile := {"nome": _name.text, "camadas": look}
	var error := CasualShelf.save(profile, overwrite)
	if error == "exists":
		add_child(ConfirmBox.create({"title": "Trocar o perfil?", "text": "Já existe um perfil com esse nome. A roupa guardada nele será trocada por esta.",
			"confirm": "Trocar"}).on(save_profile.bind(true), _refocus))
		return
	if error == "":
		_saved = look.duplicate()
	say(ERRORS.get(error, "Perfil salvo neste aparelho."))


func open_shelf() -> void:
	var shelf := AtelierShelf.new()
	_page.hide()
	shelf.picked.connect(func(profile: Dictionary) -> void:
		put(profile.camadas)
		_saved = look.duplicate()
		_name.text = profile.nome
		say("Perfil na prévia. Confirme para vestir."))
	_cover(shelf)


func open_friends() -> void:
	_page.hide()
	_cover(AtelierFriends.new())


func _cover(page: PagePanel) -> void:
	page.closed.connect(func() -> void:
		_page.show()
		_refocus())
	add_child(page)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_undo"):
		get_viewport().set_input_as_handled()
		undo()
