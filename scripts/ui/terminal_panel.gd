class_name TerminalPanel
extends PagePanel
## Módulo 09 — quadro de destinos do Terminal Pelopedas Silvestre: o mapa das
## estradas à esquerda e a parada escolhida à direita. Só mostra: quem decide se o
## ônibus sai é o módulo de transporte.

signal chosen(stop: String)

const BOARD := Rect2(12, 44, 344, 304)
const SIDE := Rect2(364, 44, 264, 304)
const THUMB := Vector2(46, 28)
const PAPER := Color("d9bd8b")
const INK := Color("5a3d28")
const GREEN := Color("9ce6d1")
const RED := Color("ff8f7a")
const STATES := {"aqui": ["Você está aqui", GOLD], "aberta": ["Estrada aberta", GREEN],
	"bloqueada": ["Estrada bloqueada", RED], "obras": ["Estrada em obras", Color("b8a9c9")]}

var selected := ""
var tab := "info"  # info ou requisitos

var _transport: GameModule = ModuleRegistry.get_module("transport")
var _world: GameModule = ModuleRegistry.get_module("world")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _stops: Array = []
var _board := Control.new()
var _time := 0.0


func _ready() -> void:
	_stops = DataRegistry.list_defs("routes")
	_stops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	selected = _transport.here()
	for stop: Dictionary in _stops:  # já abre na primeira parada para onde dá para ir
		if _transport.status_of(_pid, stop.id) == "aberta":
			selected = stop.id
			break
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_board):
		_board.queue_redraw()


func select(stop: String) -> void:
	selected = stop
	refresh()


func show_tab(id: String) -> void:
	tab = id
	refresh()


func refresh() -> void:
	super()
	MenuKit.text("Terminal Pelopedas Silvestre", Rect2(16, 14, 480, 20), _page, 16, GOLD)
	MenuKit.button("Voltar", Rect2(516, 6, 112, 32), close, _page)
	_board = Control.new()
	_board.position = BOARD.position
	_board.size = BOARD.size
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	_page.add_child(_board)
	for stop: Dictionary in _stops:
		_add_stop(stop)
	_draw_side(DataRegistry.get_def("routes", selected))


func _point(stop: Dictionary) -> Vector2:
	return Vector2(float(stop.map[0]), float(stop.map[1]))


## O papel, a estrada pontilhada e a moldura de cada parada.
func _draw_board() -> void:
	var area := Rect2(Vector2.ZERO, BOARD.size)
	_board.draw_rect(area, INK)
	_board.draw_rect(area.grow(-2), PAPER)
	for i in 60:  # manchas do papel, sempre nos mesmos lugares
		var spot := Vector2(posmod(i * 97, 330) + 6, posmod(i * 53, 286) + 6)
		_board.draw_rect(Rect2(spot, Vector2(4 + i % 5, 2)), PAPER.darkened(0.06))
	for i in _stops.size() - 1:
		var from := _point(_stops[i])
		var to := _point(_stops[i + 1])
		var ready: bool = _transport.status_of(_pid, _stops[i + 1].id) in ["aqui", "aberta"]
		var steps := floori(from.distance_to(to) / 8.0)
		for s in steps:
			var at := from.lerp(to, (s + 0.5) / steps).floor()
			_board.draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 3)), Color("a8482f") if ready else INK.lightened(0.25))
	for stop: Dictionary in _stops:
		var state: String = _transport.status_of(_pid, stop.id)
		var frame := Rect2(_point(stop) - THUMB / 2.0, THUMB)
		if state == "aberta":
			_board.draw_rect(frame.grow(4 + roundi(1.0 + sin(_time * 4.0))), Color(1.0, 0.85, 0.35, 0.45))
		_board.draw_rect(frame.grow(3), GOLD if stop.id == selected else INK)
		_board.draw_rect(frame.grow(1), INK)


func _add_stop(stop: Dictionary) -> void:
	var state: String = _transport.status_of(_pid, stop.id)
	var corner := BOARD.position + _point(stop) - THUMB / 2.0
	_thumb(stop, Rect2(corner, THUMB), _page)
	if state in ["bloqueada", "obras"]:
		_padlock(corner + THUMB / 2.0)
	var name := MenuKit.text(stop.name, Rect2(corner.x - 40, corner.y + THUMB.y + 5, THUMB.x + 80, 10), _page, 8, INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if state == "aqui":
		var here := MenuKit.text("Você está aqui", Rect2(corner.x - 40, corner.y - 14, THUMB.x + 80, 10), _page, 8, Color("a8482f"))
		here.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := Button.new()
	b.flat = true
	b.position = corner - Vector2(4, 4)
	b.size = THUMB + Vector2(8, 20)
	b.tooltip_text = stop.name
	b.pressed.connect(select.bind(stop.id))
	_page.add_child(b)
	if stop.id == selected:
		b.grab_focus.call_deferred()


## Recorte do meio da paisagem da região. O que ainda não abriu é só silhueta.
func _thumb(stop: Dictionary, rect: Rect2, parent: Control) -> void:
	if _transport.status_of(_pid, stop.id) in ["bloqueada", "obras"]:
		var shade := Control.new()
		shade.position = rect.position
		shade.size = rect.size
		shade.clip_contents = true
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.draw.connect(_draw_shade.bind(shade, int(stop.order)))
		parent.add_child(shade)
		return
	var cut := AtlasTexture.new()
	cut.atlas = load(stop.art)
	var whole := cut.atlas.get_size()
	var part := Vector2(whole.x, whole.x * rect.size.y / rect.size.x)
	if part.y > whole.y:
		part = Vector2(whole.y * rect.size.x / rect.size.y, whole.y)
	cut.region = Rect2(((whole - part) / 2.0).floor(), part)
	MenuKit.picture(cut, rect, parent)


## Morros, casas e copas escuros, diferentes em cada parada.
static func _draw_shade(canvas: Control, order: int) -> void:
	var extent := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, extent), Color("4b3f63"))
	for i in ceili(extent.x / 2.0):
		var h := extent.y * (0.42 + 0.16 * sin(i * 0.11 + order * 1.7) + 0.08 * sin(i * 0.31 + order))
		canvas.draw_rect(Rect2(i * 2, extent.y - floorf(h), 2, h), Color("332a47"))
	var unit := floorf(extent.y / 7.0)
	for i in ceili(extent.x / (unit * 3.0)):
		var x := i * unit * 3.0 + posmod(i * 5 + order, 3)
		var tall := unit * (1.6 + posmod(i * 7 + order * 3, 4) * 0.5)
		if posmod(i + order, 3) == 0:  # casa
			canvas.draw_rect(Rect2(x, extent.y - tall, unit * 2.4, tall), Color("1b1424"))
			canvas.draw_rect(Rect2(x + unit * 0.4, extent.y - tall - unit * 0.6, unit * 1.6, unit * 0.6), Color("1b1424"))
		else:  # árvore
			canvas.draw_rect(Rect2(x + unit * 0.8, extent.y - tall, unit * 0.5, tall), Color("1b1424"))
			canvas.draw_rect(Rect2(x, extent.y - tall - unit, unit * 2.1, unit * 1.4), Color("1b1424"))


func _padlock(center: Vector2) -> void:
	var lock := Control.new()
	lock.position = center.floor() - Vector2(6, 8)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.draw.connect(func() -> void:
		lock.draw_rect(Rect2(2, 0, 8, 2), Color("d5cfe0"))
		lock.draw_rect(Rect2(2, 0, 2, 7), Color("d5cfe0"))
		lock.draw_rect(Rect2(8, 0, 2, 7), Color("d5cfe0"))
		lock.draw_rect(Rect2(0, 6, 12, 9), Color("1b1424"))
		lock.draw_rect(Rect2(1, 7, 10, 7), GOLD)
		lock.draw_rect(Rect2(5, 9, 2, 3), Color("1b1424")))
	_page.add_child(lock)


func _draw_side(stop: Dictionary) -> void:
	var state: String = _transport.status_of(_pid, stop.id)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	box.position = SIDE.position
	box.size = SIDE.size
	_page.add_child(box)
	_thumb(stop, Rect2(12, 12, 240, 66), box)
	MenuKit.text(stop.name, Rect2(12, 84, 240, 18), box, 16, GOLD)
	if int(stop.stars) > 0:
		var stars := HeartsBar.new().setup(HeartsBar.STAR, GOLD)
		stars.position = Vector2(12, 106)
		box.add_child(stars)
		stars.show_points(int(stop.stars) * 2, 10)
	else:
		MenuKit.text("Estrelas a definir", Rect2(12, 108, 120, 10), box, 8)
	MenuKit.text(STATES[state][0], Rect2(132, 108, 120, 10), box, 8, STATES[state][1]).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	MenuKit.button("Informações", Rect2(12, 122, 118, 24), show_tab.bind("info"), box, null, tab == "info")
	MenuKit.button("Requisitos", Rect2(134, 122, 118, 24), show_tab.bind("requisitos"), box, null, tab == "requisitos")
	var y := 154.0
	for row: Array in _info(stop) if tab == "info" else _requirements(stop):
		var l := MenuKit.text(row[0], Rect2(12, y, 240, 10), box, 8, row[1])
		y += maxf(14.0, l.get_minimum_size().y + 4.0)
	var go := MenuKit.button("Viajar", Rect2(12, 260, 240, 34), func() -> void: chosen.emit(stop.id), box)
	var reason: String = _transport.refusal(stop.id)
	go.disabled = reason != "" or not _may_choose()
	if not go.disabled:
		go.grab_focus.call_deferred()


## Em grupo, quem escolhe o destino é o anfitrião.
func _may_choose() -> bool:
	return GameSession.is_authority() or _world.player_ids().size() < 2


func _info(stop: Dictionary) -> Array:
	var cream := Color("f4e7c9")
	var rows: Array = [[stop.text, cream]]
	if GameSession.is_authority() and stop.open:
		var region: String = stop.region if stop.region != "" else str(ModuleRegistry.get_module("character").sheet(_pid).identity.region)
		rows.append(["Exploração: %d%%" % _world.explored_pct(region), cream])
	if not stop.bosses.is_empty():
		var known: Array = stop.bosses.filter(func(b: Dictionary) -> bool: return b.expedition != "")
		var beaten := known.filter(func(b: Dictionary) -> bool: return _quests.expeditions_done(_pid, b.expedition) > 0).size()
		var names := ", ".join(stop.bosses.map(func(b: Dictionary) -> String: return b.name))
		rows.append(["Chefes vencidos: %d de %d (%s)" % [beaten, stop.bosses.size(), names], cream])
	if stop.id == _transport.HOME:
		rows.append(["Missões pendentes: %d" % _quests.tracked(_pid).size(), cream])
	if stop.resources != "":
		rows.append(["Recursos: " + stop.resources, cream])
	if stop.open and stop.id != _transport.here():
		var cost: int = _transport.price(_pid, stop.id)
		rows.append(["Passagem: " + ("de graça" if cost == 0 else "%d moedas" % cost), GREEN])
	return rows


## O que falta para cada pessoa do grupo.
func _requirements(stop: Dictionary) -> Array:
	var state: String = _transport.status_of(_pid, stop.id)
	if state == "obras":
		return [["Esta estrada ainda está em obras. Ela abre em uma próxima versão.", Color("b8a9c9")]]
	if stop.needs.is_empty():
		return [["Nenhum requisito.", GREEN]]
	var rows: Array = [["Concluir uma vez cada expedição:", Color("f4e7c9")]]
	var group: Array = _world.player_ids()
	for pid: String in group:
		var needs: Array = _transport.missing(pid, stop.id)
		if group.size() > 1:
			rows.append([str(ModuleRegistry.get_module("character").sheet(pid).identity.name) + (": tudo pronto" if needs.is_empty() else ": falta"),
				GREEN if needs.is_empty() else GOLD])
			if needs.is_empty():
				continue
		for id: String in stop.needs if group.size() < 2 else needs:
			rows.append(["%s  %s" % ["Falta" if id in needs else "Feita", DataRegistry.get_def("expeditions", id).name],
				RED if id in needs else GREEN])
	return rows
