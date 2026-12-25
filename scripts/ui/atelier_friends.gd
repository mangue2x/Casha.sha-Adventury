class_name AtelierFriends
extends PagePanel
## Módulo 09 — veste os amigos do Salão da Casha com perfis do Ateliê. Só o
## desenho muda: lugar, passeio e falas continuam. Ninguém muda sem escolha.

const ROW := 44

## Amigo que está escolhendo roupa, ou "" na lista de amigos.
var chosen := ""

var _character: GameModule = ModuleRegistry.get_module("character")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func refresh() -> void:
	super()
	var title := "Amigos do salão" if chosen == "" else "Roupa para %s" % DataRegistry.get_def("friends", chosen).name
	MenuKit.text(title, Rect2(16, 14, 600, 20), _page, 16, GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 44)
	scroll.size = Vector2(608, 244)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var mine := GameSession.is_authority()
	if chosen == "":
		for f in DataRegistry.list_defs("friends"):
			var look: Dictionary = _character.friend_look(f.id)
			var row := _row(_face(f.id, look), f.name, "Desenho original" if look.is_empty() else "Roupa do Ateliê", list)
			if mine:
				_action(row, "Trocar", 416, choose.bind(f.id))
				if not look.is_empty():
					_action(row, "Original", 504, dress.bind(f.id, {}))
	else:
		for profile: Dictionary in CasualShelf.list() + CasualShelf.samples():
			_action(_row(Casual.thumbnail(profile.camadas), profile.nome, "", list), "Vestir", 504, dress.bind(chosen, profile.camadas))
	var hint := "Cada amigo usa um perfil salvo. Posição e falas não mudam." if mine else "Só quem criou a sala troca a roupa dos amigos."
	MenuKit.text(message if message != "" else hint, Rect2(16, 294, 608, 20), _page, 8, GOLD)
	MenuKit.focus_later(MenuKit.button("Voltar", Rect2(508, 318, 116, 36), back, _page))


func _face(id: String, look: Dictionary) -> AtlasTexture:
	if not look.is_empty():
		return Casual.thumbnail(look)
	var face := AtlasTexture.new()
	face.atlas = Hd.sheet(LobbyFriends.ART % id)
	face.region = Rect2(0, 0, 16, 16)
	return face


func _row(face: Texture2D, title: String, detail: String, list: Control) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(590, ROW)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(row)
	MenuKit.picture(face, Rect2(4, 2, 32, 32), row)
	MenuKit.text(title, Rect2(46, 6 if detail != "" else 14, 350, 12), row, 8)
	MenuKit.text(detail, Rect2(46, 20, 350, 12), row, 8, MenuKit.SOFT)
	return row


func _action(row: Control, title: String, x: float, action: Callable) -> void:
	var b := MenuKit.button(title, Rect2(x, 2, 84, 36), action, row)
	b.add_theme_font_size_override("font_size", 8)
	b.mouse_filter = Control.MOUSE_FILTER_PASS


func choose(id: String) -> void:
	chosen = id
	message = ""
	refresh()


func dress(id: String, look: Dictionary) -> void:
	GameSession.request("character.dress_friend", {"friend": id, "look": look}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if not is_inside_tree():
			return
		message = "%s mudou de roupa." % DataRegistry.get_def("friends", id).name if r.ok else "Agora não dá para trocar."
		chosen = ""
		refresh())


## Da escolha de roupa volta para a lista; da lista, para o Ateliê.
func back() -> void:
	if chosen != "":
		choose("")
	else:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		back()
