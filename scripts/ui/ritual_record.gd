class_name RitualRecord
extends Control
## Módulo 09 — a tela final do ritual: a ficha da guilda e as três saídas. Um
## toque em qualquer lugar mostra a ficha inteira na hora.

signal started

const FOLDER := "user://fichas"

var card: RecordCard
var _sheet: Dictionary
var _window: Control
var _sharing := false


static func create(sheet: Dictionary, animated: bool) -> RitualRecord:
	var r := RitualRecord.new()
	r.size = PagePanel.SCREEN
	r._sheet = sheet
	r.card = RecordCard.create(sheet)
	r.add_child(r.card)
	MenuKit.button("Ver detalhes", Rect2(6, 319, 164, 38), r.show_details, r)
	MenuKit.button("Compartilhar ficha", Rect2(174, 319, 234, 38), r.share, r).name = "Compartilhar"
	var go := MenuKit.button("Começar aventura", Rect2(412, 319, 222, 38), r._start, r)
	go.name = "Comecar"
	MenuKit.focus_later(go)
	if animated:
		r.ready.connect(r.card.play)
	return r


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		card.show_all()


func _start() -> void:
	started.emit()


func show_details() -> void:
	card.show_all()
	var d: Dictionary = _sheet.identity
	var lineage := DataRegistry.get_def("lineages", d.lineage)
	_open(d.name, "%s\n\n%s\n\nFamília: %s\n%s" % [_sheet.journal.biography,
		SheetPanel.traits_text(lineage, d.get("passive", lineage.passive), d.get("power", lineage.power), Unlocks.is_weak(_sheet, d.get("power", lineage.power))),
		DataRegistry.get_def("families", d.family).text,
		RitualCeremony.bonus_text(DataRegistry.get_def("family_rarities", d.rarity))])


## Guarda a ficha em PNG, ou a mostra na tela inteira no iPhone.
func share() -> void:
	if _sharing:
		return
	_sharing = true
	card.show_all()
	var image: Image = await RecordCard.to_image(self, _sheet)
	_sharing = false
	if image == null or not is_inside_tree():
		_open("Ficha", "Não deu para montar a imagem agora. Tente de novo.")
		return
	var file := str(_sheet.identity.name).validate_filename().replace(" ", "_") + "_casha.png"
	ImageSaver.save(self, image, "Salvar ficha", file, FOLDER, func(ok: bool, where: String) -> void:
		if is_inside_tree():
			_open("Ficha salva" if ok else "Ficha", where if ok else "Não deu para gravar nesse lugar."))


func close_window() -> bool:
	if _window == null:
		return false
	_window.queue_free()
	_window = null
	return true


func _open(title: String, text: String) -> void:
	close_window()
	_window = ColorRect.new()
	(_window as ColorRect).color = MenuKit.SHADE
	_window.position = Vector2(-400, -200)
	_window.size = Vector2(1440, 760)
	add_child(_window)
	var long := text.length() > 160
	var area := Rect2(460, 236, 520, 288) if long else Rect2(480, 310, 480, 140)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	frame.position = area.position
	frame.size = area.size
	_window.add_child(frame)
	MenuKit.text(title, Rect2(20, 16, area.size.x - 40, 20), frame, 16, MenuKit.GOLD)
	MenuKit.text(text, Rect2(20, 44, area.size.x - 40, area.size.y - 96), frame, 8).add_theme_constant_override("line_spacing", 6)
	MenuKit.focus_later(MenuKit.button("Fechar", Rect2(area.size.x - 140, area.size.y - 50, 120, 36), close_window, frame))
