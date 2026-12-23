class_name BoraPanel
extends PagePanel
## Módulo 09 — balcão do Bora Bora. Primeiro o vendedor e o saldo; depois a
## remessa, com a prateleira à esquerda e o rótulo escolhido à direita. Só mostra
## e pede: estoque, preço e espaço são do host (scripts/bora/bora_module.gd).

const COLUMNS := 4
const CELL := Vector2(70, 66)
const LOST_S := 1.0  # o primeiro estado do host pode chegar antes da visita
const ERRORS := {"closed": "A venda fechou.", "too_far": "Chegue mais perto.", "down": "Levante antes de comprar.",
	"busy": "Agora não: ainda tem luta por perto.", "repeated": "Esse pedido já foi atendido.", "not_sold_here": "Isso saiu da prateleira.",
	"sold_out": "Acabou de sair o último. Nada foi cobrado.", "full": "Não cabe na bolsa. Nada foi cobrado.",
	"not_enough_coins": "Moedas insuficientes. Nada foi cobrado."}

static var _chime: AudioStreamWAV

var seller: Dictionary
var visit := ""        # atendimento aberto no host
var browsing := false  # já passou da saudação
var selected := ""
var comparing := false
var asking := false    # o primeiro toque pergunta, o segundo compra

var _waiting := false
var _lost := 0.0
var _shown: Array = []
var _scroll := 0
var _list: ScrollContainer
var _bora: GameModule = ModuleRegistry.get_module("bora")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


static func create(seller_id: String) -> BoraPanel:
	var p := BoraPanel.new()
	p.seller = DataRegistry.get_def("sellers", seller_id)
	return p


## Duas notas de triângulo, na porta do bar.
static func chime() -> AudioStreamPlayer:
	if _chime == null:
		var data := PackedByteArray()
		data.resize(11025)
		for i in data.size():
			var t := i / 11025.0
			var wave := 0.0
			for note: Array in [[0.0, 1568.0], [0.16, 2093.0]]:
				if t >= note[0]:
					var phase := fposmod((t - note[0]) * note[1], 1.0)
					wave += (absf(phase * 4.0 - 2.0) - 1.0) * exp(-(t - note[0]) * 7.0) * 0.16
			data.encode_s8(i, int(clampf(wave, -1.0, 1.0) * 127.0))
		_chime = AudioStreamWAV.new()
		_chime.format = AudioStreamWAV.FORMAT_8_BITS
		_chime.mix_rate = 11025
		_chime.data = data
	var player := AudioStreamPlayer.new()
	player.stream = _chime
	player.bus = "Efeitos"
	player.autoplay = true
	return player


func _ready() -> void:
	super()
	GameSession.request("bora.visit", {"seller": seller.id}, func(r: Dictionary) -> void:
		if not r.ok:
			message = ERRORS.get(r.error, "Agora não dá.")
		else:
			visit = r.changes.id
			if not GameSession.is_authority():
				_bora.visits[_pid] = r.changes
		if is_inside_tree():
			refresh())


## O outro jogador pode levar o último, e o balcão fecha para quem se afasta.
func _process(delta: float) -> void:
	if visit == "":
		return
	var mine: Dictionary = _bora.visits.get(_pid, {})
	_lost = 0.0 if mine.get("id", "") == visit else _lost + delta
	if _lost > (0.0 if GameSession.is_authority() else LOST_S):
		EventBus.toast_requested.emit(ERRORS.closed)
		close()
	elif browsing and mine.get("goods", _shown) != _shown:
		asking = false
		refresh()


func close() -> void:
	if visit != "":
		visit = ""
		GameSession.request("bora.leave")
	super()


func browse() -> void:
	browsing = true
	message = ""
	refresh()


func select(seal_id: String) -> void:
	selected = seal_id
	asking = false
	message = ""
	refresh()


func compare() -> void:
	comparing = not comparing
	asking = false
	refresh()


func refresh() -> void:
	if _list != null and is_instance_valid(_list):
		_scroll = _list.scroll_vertical
	super()
	_list = null
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	if not browsing:
		_draw_greeting(coins)
		return
	_shown = _bora.visits.get(_pid, {}).get("goods", []).duplicate(true)
	_icon(portrait(32), Rect2(12, 10, 32, 32))
	_text(seller.name, Rect2(52, 10, 280, 18), _page, 16, GOLD)
	_text("Suas moedas: %d" % coins, Rect2(52, 30, 280, 12), _page, 8)
	_focusable(_button("Fechar", Rect2(534, 10, 94, 32), close))
	if _shown.is_empty():
		_text("Nada nesta remessa.", Rect2(24, 80, 300, 40), _page)
		return
	if not _shown.any(func(g: Array) -> bool: return g[0] == selected):
		selected = _shown[0][0]
	_draw_shelf()
	for g: Array in _shown:
		if g[0] == selected:
			_draw_choice(Seals.def(selected), int(g[1]), coins)


func portrait(side: int) -> Texture2D:
	return load("res://assets/bora_bora/npcs/%d/%s.png" % [side, seller.art])


func _draw_greeting(coins: int) -> void:
	_icon(portrait(64), Rect2(48, 84, 128, 128))
	_text(seller.name, Rect2(216, 84, 380, 20), _page, 16, GOLD)
	SpeechBox.dress(_text(seller.line, Rect2(208, 106, 396, 70), _page)).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text("Suas moedas: %d" % coins, Rect2(216, 184, 380, 16), _page, 8, GOLD)
	_text(message, Rect2(216, 200, 380, 16), _page, 8, Color("ff8f7a"))
	var open := _focusable(_button("Ver os selos", Rect2(216, 224, 196, 44), browse))
	open.disabled = visit == ""
	var back := _focusable(_button("Voltar", Rect2(424, 224, 120, 44), close))
	(back if open.disabled else open).grab_focus.call_deferred()
	_text("Selos de coleção, lacrados. A magia vem do selo.", Rect2(48, 300, 560, 12), _page, 8)


func _draw_shelf() -> void:
	_list = ScrollContainer.new()
	_list.position = Vector2(12, 52)
	_list.size = Vector2(CELL.x * COLUMNS + 12, 296)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.follow_focus = true
	_page.add_child(_list)
	var grid := Control.new()
	grid.custom_minimum_size = Vector2(CELL.x * COLUMNS, CELL.y * ceili(_shown.size() / float(COLUMNS)))
	_list.add_child(grid)
	for i in _shown.size():
		var seal := Seals.def(_shown[i][0])
		var left := int(_shown[i][1])
		var b := _focusable(_button("", Rect2(Vector2(i % COLUMNS, floori(i / float(COLUMNS))) * CELL, CELL - Vector2(4, 4)), select.bind(seal.id), seal.id == selected))
		b.reparent(grid, false)
		_icon(Seals.icon(seal.id), Rect2(17, 4, 32, 32), b).modulate = Color.WHITE if left > 0 else Color(0.4, 0.4, 0.45)
		_text("%s x%d" % [Seals.MARKS[seal.rarity], left], Rect2(6, 38, 58, 10), b, 8, Seals.TINTS[seal.rarity])
		_text("%d" % int(seal.price) if left > 0 else "Esgotado", Rect2(6, 49, 58, 10), b, 8, GOLD if left > 0 else Color("ff8f7a"))
		if seal.id == selected:
			b.grab_focus.call_deferred()
	(func() -> void:
		if is_instance_valid(_list):
			_list.scroll_vertical = _scroll).call_deferred()


func _draw_choice(seal: Dictionary, left: int, coins: int) -> void:
	var price := int(seal.price)
	_icon(Seals.icon(seal.id, 256), Rect2(320, 52, 96, 96))
	_text(seal.name, Rect2(424, 54, 204, 36), _page, 16 if seal.name.length() < 17 else 8, GOLD)
	_text(Seals.rarity_text(seal), Rect2(424, 92, 204, 12), _page, 8, Seals.TINTS[seal.rarity])
	_text("Estoque: %d" % left, Rect2(424, 106, 204, 12), _page, 8)
	_text("Na bolsa: %d cargas" % _alchemy.count(_pid, seal.id), Rect2(424, 120, 204, 12), _page, 8)
	_text("%d moedas, com %d cargas" % [price, _bora.CHARGES], Rect2(424, 134, 204, 12), _page, 8, GOLD)
	if comparing:
		_draw_comparison(seal)
	else:
		_text(InventoryPanel.effect_text(seal), Rect2(320, 156, 308, 72), _page, 8)
		_text("Já está no seu álbum." if seal.id in _alchemy.album(_pid) else "Rótulo novo para o seu álbum.", Rect2(320, 232, 308, 12), _page, 8)
	var why := ""
	if left < 1:
		why = "Esgotado. A próxima remessa vem depois de uma expedição."
	elif _bora.room_for(_pid, seal.id) < 1:
		why = "Sua bolsa não cabe mais cargas deste selo."
	elif coins < price:
		why = "Faltam %d moedas." % (price - coins)
	_text(message if message != "" else why, Rect2(320, 278, 308, 24), _page, 8, GOLD if message != "" else Color("ff8f7a"))
	_focusable(_button("Confirmar" if asking else "Adquirir", Rect2(320, 308, 124, 40), buy, asking)).disabled = why != "" or _waiting
	_focusable(_button("Efeito" if comparing else "Comparar", Rect2(448, 308, 104, 40), compare))
	_focusable(_button("Voltar", Rect2(556, 308, 72, 40), close))


## O selo da prateleira ao lado dos cinco atalhos.
func _draw_comparison(seal: Dictionary) -> void:
	_text("Seus atalhos:", Rect2(320, 154, 308, 12), _page, 8, GOLD)
	var y := 168
	for potion: Dictionary in _alchemy.potions(_pid):
		var mine := Seals.of(potion)
		if mine != "":
			_icon(Seals.icon(mine), Rect2(320, y - 3, 16, 16))
		var same: bool = potion.catalyst == seal.catalyst and Seals.is_pure(potion) and Seals.def(mine).family == seal.family
		_text("%s: %s" % [str(potion.name).left(12), "mesmo efeito" if same else short_effect(potion)], Rect2(342, y, 290, 12), _page, 8,
			Color("8fd66a") if same else Color("f4e7c9"))
		y += 18
	_text("Este: " + short_effect(seal), Rect2(320, 260, 308, 12), _page, 8, GOLD)


## Os números do efeito numa linha só.
static func short_effect(recipe: Dictionary) -> String:
	var lines := InventoryPanel.effect_text(recipe).split("\n", false)
	return lines[-2 if lines.size() > 1 else -1].replace("   ", ", ")


func buy() -> void:
	var price := int(Seals.def(selected).price)
	if not asking:
		asking = true
		message = "%d moedas. Você fica com %d." % [price, ModuleRegistry.get_module("shops").coins(_pid) - price]
		refresh()
		return
	if _waiting:
		return
	asking = false
	_waiting = true
	var order := {"visit": visit, "seal": selected, "amount": 1, "request": Crypto.new().generate_random_bytes(8).hex_encode()}
	GameSession.request("bora.buy", order, func(r: Dictionary) -> void:
		_waiting = false
		if not is_inside_tree():
			return
		message = ERRORS.get(r.error, "Não deu certo. Nada foi cobrado.") if not r.ok \
			else "%s: +%d cargas na bolsa.%s" % [Seals.def(r.changes.seal).name, r.changes.amount * _bora.CHARGES, " Rótulo novo!" if r.changes.fresh else ""]
		refresh())


## Botões que o controle também alcança.
func _focusable(b: Button) -> Button:
	b.focus_mode = Control.FOCUS_ALL
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color.WHITE
	ring.set_border_width_all(1)
	b.add_theme_stylebox_override("focus", ring)
	return b
