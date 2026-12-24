class_name ImageSaver
extends RefCounted
## Módulo 09 — imagens para guardar ou mostrar aos amigos: a ficha do ritual e a
## carteira do perfil. Nada é enviado: quem escolhe o lugar é a pessoa.
##
## No iPhone o jogo não tem a janela de arquivos, e abrir a pasta dele no app
## Arquivos deixaria as campanhas salvas ao alcance de quem fosse apagar a imagem.
## Lá a imagem ocupa a tela, para uma captura.

const FILTER := "*.png;Imagem PNG;image/png"
const HINT := "Faça uma captura de tela para guardar. Toque para fechar."


## A peça desenhada fora da tela, ampliada sem borrar; null sem placa de vídeo ou se
## a tela fechou no meio. A peça é apagada no fim.
static func render(host: Node, piece: Control, extent: Vector2i, times := 3) -> Image:
	if DisplayServer.get_name() == "headless":
		piece.free()
		return null
	var view := SubViewport.new()
	view.size = extent
	view.transparent_bg = true
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(piece)
	host.add_child(view)
	for i in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(view):
		return null
	var image := view.get_texture().get_image()
	view.queue_free()
	if image != null:
		image.resize(extent.x * times, extent.y * times, Image.INTERPOLATE_NEAREST)
	return image


## Pede o lugar e grava. `done` recebe (gravou, onde); não é chamado se a pessoa desiste
## ou se a tela fecha antes. `folder` serve aos aparelhos sem janela de arquivos.
static func save(host: Control, image: Image, title: String, file: String, folder: String, done: Callable) -> void:
	if OS.has_feature("ios"):
		show_full(host, image)
		return
	var data := image.save_png_to_buffer()
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var error := DisplayServer.file_dialog_show(title, OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), file, false,
			DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray([FILTER]),
			func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
				if ok and not paths.is_empty():
					var stored := store(data, paths[0])
					if done.is_valid():
						done.call(stored, "A imagem está no lugar que você escolheu."))
		if error == OK:
			return
	DirAccess.make_dir_recursive_absolute(folder)
	done.call(store(data, folder.path_join(file)), ProjectSettings.globalize_path(folder.path_join(file)))


static func store(data: PackedByteArray, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null or data.is_empty():
		return false
	f.store_buffer(data)
	f.close()
	return f.get_error() == OK


## A imagem na tela inteira, por cima de tudo, até um toque.
static func show_full(host: Control, image: Image) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 100
	host.add_child(layer)
	var back := ColorRect.new()
	back.color = Color("120c18")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(image)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	picture.offset_bottom = -28
	back.add_child(picture)
	var hint := MenuKit.text(HINT, Rect2(), back, 8, MenuKit.SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -20
	hint.offset_bottom = -8
	back.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not event.pressed:
			layer.queue_free())
	return layer
