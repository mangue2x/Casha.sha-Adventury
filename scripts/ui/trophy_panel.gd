class_name TrophyPanel
extends PagePanel
## Módulo 09 — troféus das expedições: o que falta para cada um e o que dá para
## usar (título, moldura do retrato e visual da arma do chefe).

const ROW := 50
const LABELS := {"title": "Título", "frame": "Moldura", "look": "Arma"}
const WIDTH := {"title": 66, "frame": 74, "look": 64}

var _waiting := false
var _list: Control
var _at := 0  # até onde a lista rolou


func refresh() -> void:
	super()
	color.a = 1.0  # abre por cima da ficha
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	_text("Troféus", Rect2(24, 14, 200, 20), _page, 16, GOLD)
	_text(message if message != "" else "São só aparência: nada aqui deixa mais forte.", Rect2(140, 20, 364, 10), _page, 8, MenuKit.SOFT)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0, 46)
	scroll.size = Vector2(636, 310)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	_list = Control.new()
	_list.mouse_filter = Control.MOUSE_FILTER_PASS  # a roda do mouse chega à lista
	_list.custom_minimum_size = Vector2(620, ROW * DataRegistry.list_ids("trophies").size() + 4)
	scroll.add_child(_list)
	var y := 4.0
	var fixed := _page.get_child_count()
	for def in DataRegistry.list_defs("trophies"):
		_row(def, y)
		y += ROW
	for piece in _page.get_children().slice(fixed):  # ícones e botões rolam com a lista
		piece.reparent(_list, false)
	scroll.set_deferred("scroll_vertical", _at)
	scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void: _at = int(v))


func _row(def: Dictionary, y: float) -> void:
	var own := Trophies.has(_pid, def.id)
	var dim := Color.WHITE if own else Color(0.35, 0.33, 0.42)
	if def.has("frame"):
		if own:
			_icon(CharacterComposer.detail(ModuleRegistry.get_module("character").sheet(_pid).identity), Rect2(28, y + 4, 32, 32))
		_icon(load(Trophies.FRAME % def.frame), Rect2(24, y, 40, 40)).modulate = dim
	if def.has("weapon"):
		var w := DataRegistry.get_def("weapons", def.weapon).merged({"look": def.look}, true)
		_icon(ForgePanel.weapon_icon(w), Rect2(72, y + 4, 32, 32)).modulate = dim
	_text(def.name, Rect2(116, y + 2, 290, 20), _list, 16 if str(def.name).length() * 12 <= 290 else 8, GOLD if own else MenuKit.SOFT)
	_text(def.text, Rect2(116, y + 24, 300, 10), _list, 8)
	if not own:
		_text("%d de %d" % [Trophies.count(_pid, def.id), Trophies.goal(def.id)], Rect2(424, y + 14, 192, 10), _list, 8, MenuKit.SOFT)
		return
	var x := 412.0
	for kind: String in Trophies.KINDS:
		if (kind == "frame" and not def.has("frame")) or (kind == "look" and not def.has("weapon")):
			continue
		var on := Trophies.using(_pid, def.id, kind)
		var b := _button(LABELS[kind], Rect2(x, y + 4, WIDTH[kind], 32), _wear.bind(def.id, kind, not on), on)
		b.add_theme_font_size_override("font_size", 8)
		x += WIDTH[kind] + 4


func _wear(id: String, kind: String, on: bool) -> void:
	if _waiting:
		return
	_waiting = true
	GameSession.request("world.trophy", {"id": id, "kind": kind, "on": on}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		_waiting = false
		message = "" if r.ok else "Não deu para trocar agora."
		refresh())
