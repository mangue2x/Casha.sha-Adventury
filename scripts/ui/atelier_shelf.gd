class_name AtelierShelf
extends PagePanel
## Módulo 09 — perfis de roupa guardados no aparelho: usar, apagar, exportar e
## importar. O arquivo é o mesmo JSON do Atelie.html. Onde o sistema não tem
## janela de arquivos, o perfil vai e volta pela área de transferência.

signal picked(profile: Dictionary)

const ROW := 44
const BAD := "Esse texto não é um perfil do Ateliê, ou tem peça que este jogo não conhece."

var _files := DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func refresh() -> void:
	super()
	MenuKit.text("Perfis de roupa", Rect2(16, 14, 400, 20), _page, 16, GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 44)
	scroll.size = Vector2(608, 244)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for profile: Dictionary in CasualShelf.list():
		_row(profile, true, list)
	for profile: Dictionary in CasualShelf.samples():
		_row(profile, false, list)
	MenuKit.text(message if message != "" else "Os perfis ficam só neste aparelho. Exporte para guardar ou mandar a um amigo.",
		Rect2(16, 294, 608, 20), _page, 8, GOLD)
	if _files:
		MenuKit.button("Importar arquivo", Rect2(16, 318, 170, 36), _ask_import, _page)
	MenuKit.button("Colar perfil", Rect2(190, 318, 170, 36), func() -> void: import_text(DisplayServer.clipboard_get()), _page)
	var back := MenuKit.button("Voltar", Rect2(508, 318, 116, 36), close, _page)
	MenuKit.focus_later(back)


func _row(profile: Dictionary, own: bool, list: Control) -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(590, ROW)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(row)
	MenuKit.picture(Casual.thumbnail(profile.camadas), Rect2(4, 2, 32, 32), row)
	MenuKit.text(profile.nome, Rect2(46, 6 if not own else 14, 190, 12), row, 8)
	if not own:
		MenuKit.text("Exemplo", Rect2(46, 20, 190, 12), row, 8, MenuKit.SOFT)
	var x := 240
	var actions := {"Usar": pick.bind(profile), "Copiar": copy.bind(profile)}
	if _files:
		actions["Exportar"] = _ask_export.bind(profile)
	if own:
		actions["Apagar"] = _ask_remove.bind(profile.nome)
	for title: String in actions:
		var b := MenuKit.button(title, Rect2(x, 2, 84, 36), actions[title], row)
		b.add_theme_font_size_override("font_size", 8)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		x += 88


func _tell(text: String) -> void:
	message = text
	refresh()


func pick(profile: Dictionary) -> void:
	picked.emit(profile)
	close()


func copy(profile: Dictionary) -> void:
	DisplayServer.clipboard_set(Casual.to_text(profile))
	_tell("Perfil copiado. Cole em uma mensagem ou em um arquivo de texto.")


func _ask_remove(name: String) -> void:
	add_child(ConfirmBox.create({"title": "Apagar o perfil?", "text": "%s sai deste aparelho e não dá para desfazer." % name,
		"confirm": "Apagar"}).on(func() -> void:
			_tell(AtelierPanel.ERRORS.get(CasualShelf.remove(name), "Perfil apagado.")), refresh))


# --- Arquivos


func import_text(text: String, overwrite := false) -> void:
	var profile := Casual.parse(text)
	if profile.is_empty():
		_tell(BAD)
		return
	var error := CasualShelf.save(profile, overwrite)
	if error == "exists":
		add_child(ConfirmBox.create({"title": "Trocar o perfil?", "text": "%s já existe neste aparelho. A roupa guardada será trocada pela importada." % profile.nome,
			"confirm": "Trocar"}).on(import_text.bind(text, true), refresh))
		return
	_tell(AtelierPanel.ERRORS.get(error, "%s importado." % profile.nome))


func import_file(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > Casual.TEXT_MAX * 2:
		_tell(BAD)
		return
	import_text(f.get_buffer(f.get_length()).get_string_from_utf8().trim_prefix("\ufeff"))


func export_file(profile: Dictionary, path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_tell("Não deu para gravar nesse lugar.")
		return
	f.store_string(Casual.to_text(profile))
	f.close()
	_tell("%s exportado." % profile.nome)


func _ask_import() -> void:
	_dialog("Importar perfil", "", DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, import_file)


func _ask_export(profile: Dictionary) -> void:
	_dialog("Exportar perfil", str(profile.nome).validate_filename() + ".json", DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,
		func(path: String) -> void: export_file(profile, path))


## O caminho é sempre o que a pessoa escolheu na janela do sistema.
func _dialog(title: String, file: String, mode: DisplayServer.FileDialogMode, then: Callable) -> void:
	var error := DisplayServer.file_dialog_show(title, "", file, false, mode, PackedStringArray(["*.json;Perfil do Ateliê;application/json"]),
		func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
			if ok and not paths.is_empty() and is_inside_tree():
				then.call(paths[0]))
	if error != OK:
		_tell("O sistema não abriu a janela de arquivos. Use Copiar e Colar.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close()
