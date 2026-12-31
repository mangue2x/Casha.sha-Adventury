class_name ArcadeBoard
extends PagePanel
## Módulo 09 — quadro de recordes e estante de conquistas do arcade.

const TABS := ["Recordes", "Conquistas"]
const KINDS := {"titulo": "Título", "decoracao": "Decoração", "acessorio": "Acessório de pet"}

const CARD := Vector2(299, 48)
const TEXT_WIDTH := 170.0

var tab := "Recordes"
var _scrolled := 0.0
var _arcade: GameModule = ModuleRegistry.get_module("arcade")


static func create(first: String) -> ArcadeBoard:
	var p := ArcadeBoard.new()
	p.tab = first
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func show_tab(id: String) -> void:
	tab = id
	message = ""
	refresh()


func refresh() -> void:
	super()
	for i in TABS.size():
		_button(TABS[i], Rect2(16 + i * 150, 8, 146, 32), show_tab.bind(TABS[i]), TABS[i] == tab)
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	if tab == "Recordes":
		_records()
	else:
		_prizes()
	if message != "":
		_text(message, Rect2(16, 342, 600, 14), _page, 8, GOLD)


func _records() -> void:
	var players := [_pid]
	for pid: String in ModuleRegistry.get_module("world").player_ids():
		if pid != _pid:
			players.append(pid)
	for i in players.size():
		_text("Você" if i == 0 else str(ModuleRegistry.get_module("character").sheet(players[i]).identity.name).left(12), Rect2(290 + i * 110, 50, 104, 12), _page, 8, GOLD)
	_text("Próxima medalha", Rect2(510, 50, 120, 12), _page, 8, GOLD)
	var y := 68.0
	for def in DataRegistry.list_defs("arcade_games"):
		_text(def.name, Rect2(20, y + 4, 270, 14), _page, 8)
		for i in players.size():
			var medal: int = _arcade.medal(players[i], def.id)
			_cup(medal, Rect2(290 + i * 110, y - 2, 18, 21))
			_text(str(_arcade.record(players[i], def.id)), Rect2(314 + i * 110, y + 4, 70, 12), _page, 8)
		var mine: int = _arcade.medal(_pid, def.id)
		_text("Completo" if mine == 3 else "%s: %d" % [_arcade.MEDALS[mine + 1], int(def.medals[mine])], Rect2(510, y + 4, 120, 12), _page, 8)
		y += 30.0
	_text("Bronze, prata e ouro pagam %d, %d e %d moedas, uma vez cada. Jogar não custa nada." % DataRegistry.get_def("balance", "arcade").medal_coins,
		Rect2(20, 318, 600, 14), _page, 8, MenuKit.SOFT)


func _cup(medal: int, rect: Rect2) -> void:
	var cup := AtlasTexture.new()
	cup.atlas = load("res://assets/arcade/trofeus.png")
	cup.region = Rect2(medal * 12, 0, 12, 14)
	_icon(cup, rect)


## Duas colunas que rolam: à esquerda o nome e o que fazer, à direita o botão ou
## quanto falta. Assim o botão nunca cobre o texto.
func _prizes() -> void:
	var list := ScrollContainer.new()
	list.name = "Lista"
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.position = Vector2(12, 46)
	list.size = Vector2(618, 292)
	_page.add_child(list)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	var book: Dictionary = _arcade.book(_pid)
	for p in DataRegistry.list_defs("arcade_prizes"):
		var card := Control.new()
		card.custom_minimum_size = CARD
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(card)
		var won: bool = _arcade.has_prize(_pid, p.id)
		var part: Array = _arcade.progress(_pid, p.id)
		_text(p.name, Rect2(4, 2, TEXT_WIDTH, 14), card, 8, GOLD if won else MenuKit.SOFT)
		_text(p.text, Rect2(4, 18, TEXT_WIDTH, 28), card, 8)
		var side := Rect2(TEXT_WIDTH + 10, 8, CARD.x - TEXT_WIDTH - 12, 32)
		if not won:
			_text("%s\n%d/%d" % [KINDS[p.kind], mini(part[0], part[1]), part[1]], side, card, 8, MenuKit.SOFT)
		elif p.kind == "titulo":
			var on: bool = book.get("title", "") == p.id
			_pass(_button("Usando" if on else "Usar título", side, use_title.bind("" if on else p.id), on, card))
		elif p.kind == "decoracao":
			var shown: bool = p.id not in book.get("hidden", [])
			_pass(_button("No salão" if shown else "Guardada", side, toggle_decor.bind(p.id), shown, card))
		else:
			_text("Vista na Casa dos Companheiros", side, card, 8, MenuKit.SOFT)
	list.get_v_scroll_bar().value_changed.connect(func(at: float) -> void: _scrolled = at)
	list.set_deferred("scroll_vertical", int(_scrolled))  # depois de tocar num botão, a lista fica onde estava


## O dedo que começa em cima do botão ainda rola a lista.
func _pass(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS


func use_title(id: String) -> void:
	_order("arcade.title", id)


func toggle_decor(id: String) -> void:
	_order("arcade.decor", id)


func _order(intent: String, id: String) -> void:
	GameSession.request(intent, {"id": id}, func(r: Dictionary) -> void:
		if is_inside_tree():
			message = "" if r.ok else "Ainda não está liberado."
			_checkpoint()
			refresh())
