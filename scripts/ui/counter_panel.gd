class_name CounterPanel
extends PagePanel
## Módulo 09 — balcão de um estabelecimento da vila: abas com listas de linhas.
## Cada aba é uma função que devolve as linhas:
## {icon, title, text, button, enabled, action}. Sem `button`, a linha só informa.

const ROWS := 5

var title := ""
var tabs: Dictionary = {}  # nome da aba -> Callable que devolve as linhas
var tab := ""
var page := 0
var empty_text := "Nada por aqui ainda."


static func create(name: String, tab_list: Dictionary) -> CounterPanel:
	var panel := CounterPanel.new()
	panel.title = name
	panel.tabs = tab_list
	panel.tab = tab_list.keys()[0]
	return panel


func show_tab(id: String) -> void:
	tab = id
	page = 0
	message = ""
	refresh()


func turn(step: int) -> void:
	page += step
	refresh()


func refresh() -> void:
	super()
	var width := mini(162, int(500.0 / tabs.size()) - 2)
	var x := 16
	for id: String in tabs:
		_button(id, Rect2(x, 8, width, 32), show_tab.bind(id), id == tab)
		x += width + 2
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	var rows: Array = tabs[tab].call()
	var pages := maxi(1, ceili(rows.size() / float(ROWS)))
	page = clampi(page, 0, pages - 1)
	if rows.is_empty():
		_text(empty_text, Rect2(24, 60, 590, 40), _page)
	var y := 48
	for row: Dictionary in rows.slice(page * ROWS, (page + 1) * ROWS):
		_draw_row(row, y)
		y += 52
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	_text("Moedas: %d" % coins, Rect2(16, 334, 200, 14), _page, 8, GOLD)
	_text(message if message != "" else title, Rect2(16, 314, 420, 18), _page, 8, GOLD)
	if pages > 1:
		_button("Antes", Rect2(430, 314, 64, 34), turn.bind(-1)).disabled = page == 0
		_text("%d/%d" % [page + 1, pages], Rect2(504, 324, 40, 14), _page, 8)
		_button("Mais", Rect2(548, 314, 64, 34), turn.bind(1)).disabled = page == pages - 1


func _draw_row(row: Dictionary, y: int) -> void:
	var enabled: bool = row.get("enabled", true)
	if row.get("icon") != null:
		_icon(row.icon, Rect2(20, y + 2, 40, 40)).modulate = Color.WHITE if enabled else Color(0.5, 0.5, 0.55)
	_text(row.title, Rect2(72, y, 440, 18), _page)
	_text(row.text, Rect2(72, y + 20, 430, 30), _page, 8)
	if row.has("button"):
		_button(row.button, Rect2(512, y + 2, 112, 40), row.action).disabled = not enabled


## Manda o pedido ao host e mostra o resultado no rodapé.
func order(intent: String, payload: Dictionary, done: Callable, errors: Dictionary) -> void:
	GameSession.request(intent, payload, func(r: Dictionary) -> void:
		message = done.call(r.changes) if r.ok else errors.get(r.error, "Não deu certo.")
		if r.ok:
			_checkpoint()
		refresh())
