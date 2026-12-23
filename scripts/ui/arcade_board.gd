class_name ArcadeBoard
extends PagePanel
## Módulo 09 — quadro de recordes e estante de conquistas do arcade.

const TABS := ["Recordes", "Conquistas"]
const KINDS := {"titulo": "Título", "decoracao": "Decoração", "acessorio": "Acessório de pet"}

var tab := "Recordes"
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


func _prizes() -> void:
	var i := 0
	var book: Dictionary = _arcade.book(_pid)
	for p in DataRegistry.list_defs("arcade_prizes"):
		var at := Vector2(16 + i % 3 * 206, 46 + floori(i / 3.0) * 52)
		var won: bool = _arcade.has_prize(_pid, p.id)
		var part: Array = _arcade.progress(_pid, p.id)
		_text(p.name, Rect2(at, Vector2(196, 12)), _page, 8, GOLD if won else MenuKit.SOFT)
		_text(p.text, Rect2(at + Vector2(0, 12), Vector2(196, 26)), _page, 8)
		if not won:
			_text("%s  %d/%d" % [KINDS[p.kind], mini(part[0], part[1]), part[1]], Rect2(at + Vector2(0, 25), Vector2(196, 12)), _page, 8, MenuKit.SOFT)
		elif p.kind == "titulo":
			var on: bool = book.get("title", "") == p.id
			_button("Usando" if on else "Usar título", Rect2(at + Vector2(0, 22), Vector2(150, 28)), use_title.bind("" if on else p.id), on)
		elif p.kind == "decoracao":
			var shown: bool = p.id not in book.get("hidden", [])
			_button("No salão" if shown else "Guardada", Rect2(at + Vector2(0, 22), Vector2(150, 28)), toggle_decor.bind(p.id), shown)
		else:
			_text("Vista na Casa dos Companheiros", Rect2(at + Vector2(0, 25), Vector2(196, 12)), _page, 8, MenuKit.SOFT)
		i += 1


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
