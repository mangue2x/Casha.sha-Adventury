class_name WardrobePanel
extends PagePanel
## Módulo 09 — provador do ateliê e espelho do quarto. A prova só existe nesta
## tela: nada muda no personagem até confirmar, e fechar desfaz.

const NAMES := {"outfit": "Roupa", "cloth": "Cor", "hat": "Chapéu", "accessory": "Acessório", "gear": "Detalhes", "hair": "Cabelo",
	"hair_color": "Cor do cabelo"}
const VALUES := {"tunica": "Túnica", "manto": "Manto", "armadura": "Armadura", "colete": "Colete", "teal": "Azul-água",
	"chapeu": "Chapéu", "chapeu_mago": "Chapéu de mago", "tranca": "Trança"}

var trial := {}  # só as partes que mudaram

var _character: GameModule = ModuleRegistry.get_module("character")
var _views: Array[AnimatedSprite2D] = []
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func _process(delta: float) -> void:
	_time += delta
	var way: String = ["down", "right", "up", "left"][int(_time / 1.4) % 4]
	for i in _views.size():
		var step := ("walk_" if i == 1 else "idle_") + way
		if _views[i].animation != step:
			_views[i].play(step)


## Aparência com a prova por cima. Provar fantasia tira a roupa casual da prévia.
func look() -> Dictionary:
	var identity: Dictionary = _character.sheet(_pid).identity.duplicate(true)
	identity.appearance.merge(trial, true)
	if not trial.is_empty():
		identity.erase("casual")
	return identity


func turn_part(part: String, step: int) -> void:
	var options: Array = Ritual.LOOK[part]
	var worn: Dictionary = _character.sheet(_pid).identity.appearance
	var now := str(trial.get(part, worn.get(part, options[0])))
	var next: String = options[posmod(options.find(now) + step, options.size())]
	if next == str(worn.get(part, "")):
		trial.erase(part)
	else:
		trial[part] = next
	message = ""
	refresh()


func undo() -> void:
	trial = {}
	message = "Tudo como estava."
	refresh()


## Preço das peças da prova que o personagem ainda não tem.
func total() -> int:
	var sum := 0
	for part: String in trial:
		sum += _character.look_price(_pid, part, trial[part])
	return sum


func confirm() -> void:
	if trial.is_empty():
		return
	GameSession.request("character.set_look", {"look": trial}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if not is_inside_tree():
			return
		if r.ok:
			trial = {}
		message = "Ficou com a sua cara." if r.ok else "Moedas insuficientes." if r.error == "not_enough_coins" else "Agora não dá para trocar."
		refresh())


## A estola do Guardião do Sino entra e sai por cima de qualquer roupa.
func wear_stole(on: bool) -> void:
	GameSession.request("bell.stole", {"on": on}, func(r: Dictionary) -> void:
		if r.ok:
			_checkpoint()
		if is_inside_tree():
			message = ("Estola no lugar." if on else "Estola guardada.") if r.ok else "Agora não dá para trocar."
			refresh())


func open_casual() -> void:
	var panel := AtelierPanel.create(Casual.worn(_character.sheet(_pid).identity))
	panel.confirmed.connect(func(chosen: Dictionary) -> void:
		trial = {}
		message = "De volta à fantasia." if chosen.is_empty() else "Ficou com a sua cara.")
	panel.closed.connect(func() -> void:
		_page.show()
		refresh())
	_page.hide()
	add_child(panel)


func refresh() -> void:
	super()
	_views.clear()
	_text("Provador", Rect2(16, 14, 150, 20), _page, 16, GOLD)
	_button("Fantasia", Rect2(262, 8, 122, 32), Callable(), true)
	_button("Casual", Rect2(390, 8, 122, 32), open_casual)
	_button("Cancelar" if not trial.is_empty() else "Fechar", Rect2(518, 8, 106, 32), close)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	frame.position = Vector2(16, 52)
	frame.size = Vector2(230, 236)
	_page.add_child(frame)
	var frames := CharacterSpriteBuilder.build(CharacterComposer.base_sheet(look()))
	for i in 2:
		var body := AnimatedSprite2D.new()
		body.sprite_frames = frames
		body.scale = Vector2.ONE * (7.0 if i == 0 else 4.0)
		body.position = Vector2(90, 190) if i == 0 else Vector2(180, 206)
		body.offset = PlayerView.OFFSET
		frame.add_child(body)
		body.play("idle_down")
		_views.append(body)
	var worn: Dictionary = _character.sheet(_pid).identity.appearance
	var y := 52
	for part: String in _character.look_parts(_pid):
		var value := str(trial.get(part, worn.get(part, Ritual.LOOK[part][0])))
		_text(NAMES[part], Rect2(262, y + 10, 100, 12), _page, 8)
		_button("-", Rect2(366, y, 40, 30), turn_part.bind(part, -1))
		var price: int = _character.look_price(_pid, part, value)
		var label := _text(VALUES.get(value, value.capitalize()) + ("" if price == 0 else ": %d" % price), Rect2(410, y + 10, 166, 12), _page, 8, GOLD if trial.has(part) else Color("f4e7c9"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button("+", Rect2(580, y, 40, 30), turn_part.bind(part, 1))
		y += 34
	if not _character.sheet(_pid).identity.get("custom", false):
		_text("Seu personagem tem desenho próprio, então aqui se troca a cor da roupa.", Rect2(262, y + 6, 356, 30), _page, 8, MenuKit.SOFT)
	if ModuleRegistry.get_module("bell").has(_pid, "feita"):
		var on: bool = _character.sheet(_pid).identity.get("stole", false)
		_button("Estola do Guardião: " + ("vestida" if on else "guardada"), Rect2(262, 298, 358, 36), wear_stole.bind(not on), on)
	_button("Desfazer", Rect2(16, 298, 112, 36), undo).disabled = trial.is_empty()
	var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
	var cost := total()
	_button("Confirmar" if cost == 0 else "Comprar", Rect2(134, 298, 112, 36), confirm).disabled = trial.is_empty() or cost > coins
	_text("Moedas: %d" % coins, Rect2(262, 304, 120, 12), _page, 8, GOLD)
	if cost > 0:
		_text("Total: %d moedas. %s" % [cost, "Faltam %d." % (cost - coins) if cost > coins else "A peça fica sua nesta campanha."],
			Rect2(262, 320, 360, 12), _page, 8, Color("ff8f7a") if cost > coins else GOLD)
	_text(message if message != "" else "Prove à vontade: só vale quando confirmar.", Rect2(16, 342, 600, 14), _page, 8, GOLD)
