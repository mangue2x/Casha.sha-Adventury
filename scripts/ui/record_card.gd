class_name RecordCard
extends Control
## Módulo 09 — a ficha do aventureiro no livro da guilda. A mesma peça aparece na
## tela, linha por linha, e vira a imagem PNG. Só mostra o que está na ficha.

const EXTENT := Vector2(640, 316)
const STEP := 0.3  # segundos entre uma informação e a próxima
const INK := Color("3a2436")
const PAPER := Color("e6d3a8")
const SCALE := 5

var _hero: Texture2D
var _time := 0.0
var _groups: Array[Control] = []  # na ordem em que aparecem


static func create(sheet: Dictionary) -> RecordCard:
	var c := RecordCard.new()
	c.size = EXTENT
	c.custom_minimum_size = EXTENT
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c._hero = CharacterComposer.base_sheet(sheet.identity)
	c._build(sheet)
	return c


## Cada linha: [nome, valor, cor, ícone].
static func rows(d: Dictionary) -> Array:
	var lineage := DataRegistry.get_def("lineages", d.lineage)
	var power: Dictionary = DataRegistry.get_def("powers", d.get("power", lineage.power))
	var passive: Dictionary = DataRegistry.get_def("passives", d.get("passive", lineage.passive))
	var element := DataRegistry.get_def("elements", d.affinity)
	var home := DataRegistry.get_def("regions", d.region)
	return [
		["Origem", home.name, Color(DataRegistry.get_def("elements", home.element[0]).color), MenuKit.icon("lugar")],
		["Classe", DataRegistry.get_def("classes", d["class"]).name, Color("ffcb54"), _art("res://assets/ui/criacao/classe_%s.png" % d["class"])],
		["Talento", DataRegistry.get_def("talents", d.talent).name, Color("ffb878"), MenuKit.icon("memorias")],
		["Afinidade", element.name, Color(element.color), _art("res://assets/ui/elemento_%s.png" % ("ar" if d.affinity == "vento" else d.affinity))],
		["Característica", DataRegistry.get_def("quirks", d.quirk).name, Color("ff9ad8"), MenuKit.icon("language")],
		["Poder racial", power.name, Color("c9a8ff"), PowerArt.icon(power.id)],
		["Passiva", passive.name, Color("9fe0c0"), PowerArt.passive_icon(passive.id)],
	]


static func _art(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func _build(sheet: Dictionary) -> void:
	var d: Dictionary = sheet.identity
	var family := DataRegistry.get_def("families", d.family)
	var rarity := DataRegistry.get_def("family_rarities", d.rarity)
	var tint := Color(rarity.color)
	_centered(self, "Registro da Guilda dos Aventureiros", Rect2(224, 18, 392, 10), 8, INK)
	_centered(self, d.name, Rect2(18, 18, 198, 20), 16, INK)
	var lineage := DataRegistry.get_def("lineages", d.lineage)
	_centered(self, "Linhagem " + str(lineage.name), Rect2(18, 40, 198, 10), 8, INK)

	var home := _group()
	MenuKit.picture(Crest.of(d.family, 64), Rect2(138, 60, 64, 64), home)
	_plate(home, Rect2(24, 150, 188, 50), tint)
	_centered(home, "Família", Rect2(24, 156, 188, 10), 8, MenuKit.SOFT)
	_centered(home, family.name, Rect2(24, 166, 188, 20), 16, tint)
	_centered(home, rarity.name, Rect2(24, 186, 188, 10), 8, Color(rarity.color2))
	_centered(home, family.text, Rect2(24, 208, 188, 44), 8, INK).add_theme_constant_override("line_spacing", 4)
	_centered(home, RitualCeremony.bonus_text(rarity).replace("   ", "\n"), Rect2(24, 258, 188, 40), 8, INK).add_theme_constant_override("line_spacing", 4)

	var y := 34
	for row: Array in rows(d):
		var line := _group()
		_plate(line, Rect2(224, y, 392, 23), Color("6d5a8c"))
		if row[3] != null:
			MenuKit.picture(row[3], Rect2(231, y + 4, 16, 16), line)
		MenuKit.text(row[0], Rect2(254, y + 8, 110, 10), line, 8, MenuKit.SOFT)
		var small := str(row[1]).length() > 20
		MenuKit.text(row[1], Rect2(364, y + (8 if small else 3), 248, 18), line, 8 if small else 16, row[2])
		y += 25

	var last := _group()
	_plate(last, Rect2(224, y + 1, 392, 92), Color("6d5a8c"))
	MenuKit.text("Atributos iniciais", Rect2(234, y + 8, 200, 10), last, 8, MenuKit.SOFT)
	var job := DataRegistry.get_def("classes", d["class"])
	var i := 0
	for a in DataRegistry.list_defs("attributes"):
		var at := Vector2(234 + i % 4 * 96, y + 24 + int(i / 4.0) * 34)
		var strong: bool = a.id in [job.primary, job.secondary]
		MenuKit.text(a.name, Rect2(at, Vector2(94, 10)), last, 8, MenuKit.GOLD if strong else MenuKit.CREAM)
		MenuKit.text(str(int(sheet.progression.attributes[a.id])), Rect2(at + Vector2(0, 10), Vector2(94, 20)), last, 16, MenuKit.GOLD if strong else MenuKit.CREAM)
		i += 1


func _group() -> Control:
	var g := Control.new()
	g.size = EXTENT
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	_groups.append(g)
	return g


func _centered(parent: Control, text: String, area: Rect2, font_size: int, tint: Color) -> Label:
	var l := MenuKit.text(text, area, parent, font_size, tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _plate(parent: Control, area: Rect2, edge: Color) -> void:
	for step: Array in [[area, INK], [area.grow(-1), edge], [area.grow(-2), Color("231733")]]:
		var r := ColorRect.new()
		r.position = step[0].position
		r.size = step[0].size
		r.color = step[1]
		r.mouse_filter = MOUSE_FILTER_IGNORE
		parent.add_child(r)


## Mostra uma informação por vez, cada uma em 0,3 s.
func play() -> void:
	for i in _groups.size():
		var g := _groups[i]
		g.modulate.a = 0.0
		g.position.x = 10.0
		var t := g.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(g, "modulate:a", 1.0, STEP).set_delay(i * STEP)
		t.tween_property(g, "position:x", 0.0, STEP).set_delay(i * STEP)
		g.set_meta("tween", t)


func show_all() -> void:
	for g in _groups:
		if g.has_meta("tween"):
			(g.get_meta("tween") as Tween).kill()
			g.remove_meta("tween")
		g.modulate.a = 1.0
		g.position.x = 0.0


func _process(delta: float) -> void:
	var before := int(_time * 2.0)
	_time += delta
	if int(_time * 2.0) != before:
		queue_redraw()


## O livro aberto, com a moldura do retrato e o personagem respirando.
func _draw() -> void:
	draw_rect(Rect2(6, 4, 628, 310), Color("4a2a1e"))
	draw_rect(Rect2(8, 6, 624, 306), Color("7a4a2a"))
	draw_rect(Rect2(12, 9, 616, 300), PAPER)
	draw_rect(Rect2(12, 9, 616, 300), Color("b8996a"), false, 2.0)
	for x: int in [216, 217, 218, 219]:
		draw_rect(Rect2(x, 10, 1, 298), Color("8a6a48") if x in [217, 218] else Color("cdb684"))
	for corner: Vector2 in [Vector2(6, 4), Vector2(622, 4), Vector2(6, 302), Vector2(622, 302)]:
		draw_rect(Rect2(corner, Vector2(12, 12)), Color("4a2a1e"))
		draw_rect(Rect2(corner + Vector2(2, 2), Vector2(8, 8)), Color("ffcb54"))
	draw_rect(Rect2(28, 54, 92, 90), INK)
	draw_rect(Rect2(30, 56, 88, 86), Color("b8996a"))
	draw_rect(Rect2(32, 58, 84, 82), Color("33264e"))
	draw_rect(Rect2(32, 122, 84, 18), Color("231733"))
	var side := Vector2.ONE * 16.0 * SCALE
	draw_texture_rect_region(_hero, Rect2(Vector2(34, 56), side), Rect2(int(_time * 2.0) % 2 * 16, 0, 16, 16))


## Imagem da ficha inteira, em pontos nítidos, ou null se a tela não desenha.
static func to_image(host: Node, sheet: Dictionary, times := 3) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var view := SubViewport.new()
	view.size = Vector2i(EXTENT)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(create(sheet))
	host.add_child(view)
	for i in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(view):
		return null  # a tela fechou no meio
	var image := view.get_texture().get_image()
	view.queue_free()
	if image != null:
		image.resize(int(EXTENT.x) * times, int(EXTENT.y) * times, Image.INTERPOLATE_NEAREST)
	return image
