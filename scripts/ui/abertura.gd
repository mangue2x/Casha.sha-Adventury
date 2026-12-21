extends Node2D
## Título, campanhas, Ritual da Casha e salão.
## A sala de rede local é criada ou procurada na tela "Wi-Fi Local".
## Com --smoke ou --screenshot= abre a cena de integração (ver tools/check).

const BG := preload("res://assets/inicio/piratobas.png")
const LOGO := preload("res://assets/inicio/logo.png")
const SCREEN := Vector2(640, 360)
## O arquivo tem 4x esse tamanho, para a lata continuar nítida no celular.
const LOGO_RECT := Rect2(154, 27, 332, 102)
## Primordiais no cais do título, nas posições de assets/inicio/manifest.json.
const TITLE_SPIRITS := [
	[preload("res://assets/primordiais/brask.png"), Vector2(255, 288)],
	[preload("res://assets/primordiais/mossu.png"), Vector2(304, 291)],
	[preload("res://assets/primordiais/bluum.png"), Vector2(352, 287)],
]
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const PORTAL := preload("res://assets/lobby/portal.png")
const WALL := preload("res://assets/lobby/parede.png")
const BANNER := preload("res://assets/lobby/estandarte.png")
const MAIN_SCENE := "res://scenes/main/main.tscn"
const VILLAGE_SCENE := "res://scenes/world/vila.tscn"
const FLOORS := [
	preload("res://assets/lobby/piso_0.png"), preload("res://assets/lobby/piso_1.png"),
	preload("res://assets/lobby/piso_2.png")
]
const STATIONS := [
	{"id":"personagem", "name":"Personagem", "pos":Vector2(120, 122), "tex":preload("res://assets/lobby/personagem.png")},
	{"id":"bau", "name":"Baú", "pos":Vector2(520, 122), "tex":preload("res://assets/lobby/bau.png")},
	{"id":"alquimia", "name":"Alquimia", "pos":Vector2(120, 228), "tex":preload("res://assets/lobby/alquimia.png")},
	{"id":"forja", "name":"Forja", "pos":Vector2(520, 228), "tex":preload("res://assets/lobby/forja.png")},
	{"id":"missoes", "name":"Missões", "pos":Vector2(220, 82), "tex":preload("res://assets/lobby/missoes.png")},
]
## Viajantes que descansam no salão. As camadas ficam em assets/lobby/elenco.
const TRAVELER_LAYERS := ["corpo", "traje", "cabelo", "extra"]
const TRAVELER_FRAMES := 12
const TRAVELER_FRAME_TIME := 0.12
const TRAVELERS := [
	{"id":"brasa", "pos":Vector2(50, 175), "line":"Brasa: Se cheirar a queimado, fui eu."},
	{"id":"mare", "pos":Vector2(590, 175), "line":"Maré: Trouxe o mar no bolso. Vazou."},
	{"id":"caju", "pos":Vector2(210, 150), "line":"Caju: Eu vi primeiro. O que era mesmo?"},
	{"id":"lua", "pos":Vector2(430, 150), "line":"Lua: De dia eu só finjo que acordei."},
	{"id":"duna", "pos":Vector2(210, 215), "line":"Duna: Tem areia até no meu elixir."},
	{"id":"raio", "pos":Vector2(430, 215), "line":"Raio: Cheguei antes de sair de casa!"},
	{"id":"coral", "pos":Vector2(180, 300), "line":"Coral: A flor é cheirosa. E morde."},
	{"id":"nevoa", "pos":Vector2(460, 300), "line":"Névoa: Você me viu? Que pena."},
]
const PORTAL_POS := Vector2(320, 75)
const ART := "res://assets/ui/abertura/"
var lobby := false
var player_pos := Vector2(320, 280)
var hero: Texture2D
var traveler_art := {}  # id -> texturas na ordem de TRAVELER_LAYERS
var framed := false  # título e telas de texto desenham a moldura larga
var elapsed := 0.0
var facing := 0
var moving := false
var ui := CanvasLayer.new()
var root := Control.new()
var popup: Control
var hint: Label
var touch_dir := Vector2.ZERO
var touch_group: Control
var room: Label  # aviso da sala no salão
@onready var _network: GameModule = ModuleRegistry.get_module("network")
var _note_left := 0.0
static var last_address := ""
var _lineage := ""  # personagem marcado na tela do ritual


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke" or arg.begins_with("--screenshot="):
			get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
			return
	add_child(ui)
	ui.add_child(root)
	root.size = SCREEN
	get_viewport().size_changed.connect(_center_screen)
	_center_screen()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameSession.mode == GameSession.Mode.OFFLINE:
		GameSession.set_mode(GameSession.Mode.SOLO)
	_network.changed.connect(_on_network_changed)
	if _character().has_character(GameSession.local_player_id):
		enter_lobby()  # voltando da exploração
	elif _network.message != "":
		show_network()  # a conexão caiu durante a exploração
	else:
		show_title()


## A arte tem 640x360; em telas mais largas ela fica no centro.
func _center_screen() -> void:
	position = ((get_viewport_rect().size - SCREEN) / 2.0).floor()
	root.position = position
	queue_redraw()


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")


func _sheet() -> Dictionary:
	return _character().sheet(GameSession.local_player_id)


func _name_of(category: String, id: String) -> String:
	return str(DataRegistry.get_def(category, id).get("name", id))


func clear_ui() -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	popup = null
	hint = null
	room = null
	touch_group = null
	touch_dir = Vector2.ZERO


func caption(text: String, pos: Vector2, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("f4e7c9"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func center(l: Label) -> void:
	l.size.x = 640
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func box(state: String) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture = load(ART + "botao_" + state + ".png")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		b.set_texture_margin(side, 8)
	return b


func button(text: String, pos: Vector2, extent: Vector2, action: Callable, parent: Control = root) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = extent
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "pressed", "disabled", "focus"]:
		var asset: String = {"pressed":"pressionado", "disabled":"desativado", "focus":"foco"}.get(state, "normal")
		b.add_theme_stylebox_override(state, box(asset))
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func show_title() -> void:
	lobby = false
	framed = false
	if not _save().campaign.is_empty():
		_save().checkpoint()
		_save().close_campaign()
	_network.close()
	clear_ui()
	var last := _last_campaign()
	var resume := art_button("continuar", 145, open_campaign.bind(last))
	resume.disabled = last.is_empty()
	var fresh := art_button("nova", 181, create_campaign)
	art_button("rede", 217, show_network)
	art_button("opcoes", 253, show_options)
	for b: TextureButton in root.get_children():
		_shade(b)
	caption("v" + Schema.GAME_VERSION, Vector2(12, 344), 8)
	(fresh if resume.disabled else resume).grab_focus()
	queue_redraw()


## Campanha mais recente com personagem criado, ou "" se não houver.
func _last_campaign() -> String:
	for item in CampaignStore.list(GameSession.local_player_id):
		if item.ok and item.name != "":
			return item.campaign_id
	return ""


## Botão do título: o texto já faz parte da imagem.
func art_button(id: String, y: float, action: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load("res://assets/inicio/%s.png" % id)
	b.position = Vector2(232, y)
	if action.is_valid():
		b.pressed.connect(action)
	for changed: Signal in [b.focus_entered, b.focus_exited, b.button_down, b.button_up]:
		changed.connect(_shade.bind(b))
	root.add_child(b)
	return b


func _shade(b: TextureButton) -> void:
	if b.disabled:
		b.modulate = Color(0.55, 0.55, 0.6)
	elif b.button_pressed:
		b.modulate = Color(0.8, 0.8, 0.8)
	else:
		b.modulate = Color(1.25, 1.25, 1.25) if b.has_focus() else Color.WHITE


## Um aparelho cria a sala e o outro entra pelo endereço mostrado no salão.
func show_network() -> void:
	open_page("Wi-Fi Local")
	paragraph("Dois aparelhos no mesmo Wi-Fi. Um cria a sala; o outro escreve o endereço que aparece no salão de quem criou.",
		Vector2(100, 66), Vector2(440, 60))
	var last := _last_campaign()
	var create := button("Criar sala", Vector2(190, 132), Vector2(260, 36), host_room.bind(last))
	create.disabled = last.is_empty()
	var field := LineEdit.new()
	field.position = Vector2(140, 190)
	field.size = Vector2(230, 36)
	field.max_length = 15
	field.text = last_address
	field.placeholder_text = "192.168.0.10"
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	root.add_child(field)
	button("Entrar", Vector2(380, 190), Vector2(120, 36), func() -> void: join_room(field.text))
	var text: String = _network.message
	if text == "" and last.is_empty():
		text = "Para criar a sala, comece antes uma campanha."
	center(caption(text, Vector2(0, 244)))
	button("Voltar", Vector2(260, 284), Vector2(120, 36), show_title).grab_focus()


func host_room(campaign_id: String) -> void:
	if not _save().open_campaign(campaign_id).ok:
		show_campaigns("Não foi possível abrir esta campanha.")
	elif _network.host() == OK:
		enter_lobby()
	else:
		var reason: String = _network.message
		_save().close_campaign()
		_network.message = reason
		show_network()


func join_room(address: String) -> void:
	last_address = address
	if _network.join(address) != OK:
		show_network()
		return
	open_page("Wi-Fi Local")
	center(caption("Procurando a sala...", Vector2(0, 150)))
	button("Cancelar", Vector2(240, 284), Vector2(160, 36), show_title).grab_focus()


func _on_network_changed() -> void:
	if _network.state == _network.State.ONLINE:
		if _character().has_character(GameSession.local_player_id):
			enter_lobby()
		else:
			show_ritual()
	elif _network.state == _network.State.OFF and _network.message != "" and is_inside_tree():
		show_network()


## Texto da sala no alto do salão.
func room_text() -> String:
	match _network.state:
		_network.State.HOSTING:
			var friend: String = _network.friend()
			if friend != "":
				return "Sala com " + str(_character().sheet(friend).get("identity", {}).get("name", "um amigo"))
			var found: PackedStringArray = _network.addresses()
			return "Sala aberta em " + " ou ".join(found) if not found.is_empty() else "Ligue o Wi-Fi para o amigo entrar."
		_network.State.ONLINE:
			return "Na sala de " + str(_character().sheet(_network.host_id).get("identity", {}).get("name", "um amigo"))
	return ""


func show_options() -> void:
	open_page("Opções")
	button("Escolher campanha", Vector2(190, 110), Vector2(260, 36), show_campaigns)
	if not OS.has_feature("mobile"):
		button("Tela cheia", Vector2(190, 156), Vector2(260, 36), toggle_fullscreen)
	button("Voltar", Vector2(260, 284), Vector2(120, 36), show_title).grab_focus()


func toggle_fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


## Tela de texto: limpa tudo e escreve o título no topo.
func open_page(title: String) -> void:
	lobby = false
	framed = true
	clear_ui()
	center(caption(title, Vector2(0, 28), 24))
	queue_redraw()


func paragraph(text: String, pos: Vector2, extent: Vector2, parent: Control = root) -> Label:
	# O texto entra depois da largura; ao contrário, a linha inteira alarga o Label.
	var l := caption("", pos)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = extent
	l.text = text
	if parent != root:
		l.reparent(parent)
	return l


func show_campaigns(message: String = "") -> void:
	open_page("Campanhas")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(100, 70)
	scroll.size = Vector2(440, 176)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var items := CampaignStore.list(GameSession.local_player_id)
	for item in items:
		var text := "Personagem ainda sem ritual"
		if not item.ok:
			text = "Campanha ilegível"
		elif item.name != "":
			text = "%s, nível %d, %s" % [item.name, item.level, _name_of("regions", item.region_id)]
		var b := button(text, Vector2.ZERO, Vector2(420, 36), open_campaign.bind(item.campaign_id), list)
		b.custom_minimum_size = Vector2(420, 36)
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # deixa arrastar a lista por cima do botão
		b.disabled = not item.ok
	if items.is_empty():
		paragraph("Nenhuma campanha ainda. Crie a primeira!", Vector2(100, 120), Vector2(440, 40))
	center(caption(message, Vector2(0, 252)))
	button("Voltar", Vector2(100, 284), Vector2(120, 36), show_title)
	button("Nova campanha", Vector2(340, 284), Vector2(200, 36), create_campaign)


func create_campaign() -> void:
	var r: Dictionary = _save().new_campaign()
	if r.ok:
		show_ritual()
	else:
		show_campaigns("Não foi possível criar a campanha.")


func open_campaign(campaign_id: String) -> void:
	var r: Dictionary = _save().open_campaign(campaign_id)
	if not r.ok:
		show_campaigns("Não foi possível abrir esta campanha.")
	elif _character().has_character(GameSession.local_player_id):
		enter_lobby()
	else:
		show_ritual()


func show_ritual() -> void:
	open_page("Ritual da Casha")
	center(caption("Escolha quem você é. A casha sorteia o resto.", Vector2(0, 58)))
	var details := paragraph("", Vector2(60, 164), Vector2(520, 20))
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var numbers := paragraph("", Vector2(60, 184), Vector2(520, 46))
	numbers.add_theme_font_size_override("font_size", 8)
	numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cards := {}
	var lineages := DataRegistry.list_defs("lineages")
	for i in lineages.size():
		var l: Dictionary = lineages[i]
		var card := button("", Vector2(62 + i * 74, 82), Vector2(70, 78), Callable())
		_portrait(Vector2(11, 6), card, {"lineage": l.id, "race": l.body, "appearance": l.appearance}, 48)
		var tag := paragraph(l.name, Vector2(0, 60), Vector2(70, 12), card)
		tag.position = Vector2(0, 60)  # paragraph() mantém a posição na tela
		tag.add_theme_font_size_override("font_size", 8)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cards[l.id] = card
		card.pressed.connect(func() -> void: _mark_lineage(l.id, cards, details, numbers))
	_mark_lineage(_lineage if cards.has(_lineage) else str(lineages[0].id), cards, details, numbers)
	var field := LineEdit.new()
	field.position = Vector2(180, 236)
	field.size = Vector2(280, 32)
	field.max_length = Ritual.NAME_MAX
	field.placeholder_text = "Nome"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	root.add_child(field)
	var warning := caption("", Vector2(0, 268))
	center(warning)
	var perform := func() -> void:
		GameSession.request("character.perform_ritual", {"name": field.text, "lineage": _lineage}, func(r: Dictionary) -> void:
			if r.ok:
				show_origin()
			else:
				warning.text = "Use um nome de %d a %d letras." % [Ritual.NAME_MIN, Ritual.NAME_MAX])
	field.text_submitted.connect(func(_text: String) -> void: perform.call())
	button("Voltar", Vector2(100, 284), Vector2(120, 36), show_title)
	button("Iniciar ritual", Vector2(340, 284), Vector2(200, 36), perform)
	field.grab_focus()


func _mark_lineage(id: String, cards: Dictionary, details: Label, numbers: Label) -> void:
	_lineage = id
	for other: String in cards:
		(cards[other] as Button).add_theme_stylebox_override("normal", box("foco" if other == id else "normal"))
	var l := DataRegistry.get_def("lineages", id)
	details.text = l.text
	numbers.text = "Vida %d   Escudo %d   Alcoolismo %d   Cresce em %s e %s" % [int(l.hearts), int(l.shield), int(l.alcoholism),
		_name_of("attributes", l.primary), _name_of("attributes", l.secondary)] + "\n" + _traits_text(l)


func _traits_text(lineage: Dictionary) -> String:
	var passive := DataRegistry.get_def("passives", lineage.passive)
	var power := DataRegistry.get_def("powers", lineage.power)
	return "Passiva %s: %s\nPoder %s: %s\nVantagem: %s. Fraqueza: %s." % [passive.name, passive.text,
		power.name, power.text, lineage.strength, lineage.weakness]


func show_origin() -> void:
	var d: Dictionary = _sheet().identity
	open_page(d.name)
	_portrait(Vector2(60, 76), root, d)
	_crest(Vector2(532, 76), root)
	paragraph(_origin_text(d), Vector2(180, 72), Vector2(410, 90))
	paragraph(_sheet().journal.biography, Vector2(60, 168), Vector2(530, 134))
	button("Entrar no salão", Vector2(210, 304), Vector2(220, 36), enter_lobby).grab_focus()


func _origin_text(d: Dictionary) -> String:
	return "Família %s (%s)\n%s, classe %s\nTerra natal: %s\nTalento: %s\nAfinidade: %s" % [
		_name_of("families", d.family), _name_of("family_rarities", d.rarity),
		_name_of("lineages", d.lineage), _name_of("classes", d["class"]), _name_of("regions", d.region),
		_name_of("talents", d.talent), _name_of("elements", d.affinity)]


func _portrait(pos: Vector2, parent: Control, identity: Dictionary, side := 96) -> void:
	var picture := TextureRect.new()
	picture.texture = CharacterComposer.portrait(identity)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = pos
	picture.size = Vector2(side, side)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)


## Brasão da família, em escala 2.
func _crest(pos: Vector2, parent: Control) -> void:
	var picture := TextureRect.new()
	picture.texture = load("res://assets/ui/brasoes/%s.png" % _sheet().identity.family)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = pos
	picture.size = Vector2(64, 48)
	parent.add_child(picture)


## Ficha com os atributos, que crescem sozinhos a cada nível. O botão + só
## aparece em personagens antigos que ainda têm pontos guardados.
func show_sheet() -> void:
	for child in popup.get_children():
		child.queue_free()
	var s := _sheet()
	var p: Dictionary = s.progression
	_portrait(Vector2(40, 24), popup, s.identity)
	_crest(Vector2(536, 24), popup)
	paragraph(s.identity.name, Vector2(150, 20), Vector2(200, 20), popup)
	paragraph(_origin_text(s.identity), Vector2(150, 44), Vector2(450, 90), popup)
	var extra := "   Pontos %d" % int(p.points) if int(p.points) > 0 else ""
	paragraph("Nível %d   Experiência %d/%d   Moedas %d%s" % [int(p.level), int(p.xp),
		CharacterRules.xp_goal(int(p.level)), int(p.get("coins", 0)), extra], Vector2(40, 142), Vector2(560, 20), popup)
	var i := 0
	for a in DataRegistry.list_defs("attributes"):
		var pos := Vector2(40 + i % 3 * 190, 168 + int(i / 3.0) * 42)
		var label: String = a.abbr if int(p.points) > 0 else a.name
		paragraph("%s %d" % [label, int(p.attributes[a.id])], pos + Vector2(0, 10), Vector2(140 if int(p.points) > 0 else 188, 20), popup)
		if int(p.points) > 0:
			button("+", pos + Vector2(142, 0), Vector2(36, 36), spend_point.bind(a.id), popup)
		i += 1
	var traits := paragraph(_traits_text(_character().lineage(GameSession.local_player_id)), Vector2(160, 246), Vector2(446, 50), popup)
	traits.add_theme_font_size_override("font_size", 8)
	var stats: Dictionary = _character().stats(GameSession.local_player_id)
	paragraph("Vida %s   Escudo %s   Alcoolismo %d\nCrítico %d%%" % [CharacterRules.hearts_text(stats.max_hp),
		CharacterRules.hearts_text(stats.max_shield), stats.max_alcoholism, roundi(stats.crit_pct)],
		Vector2(40, 300), Vector2(430, 40), popup)
	button("Fechar", Vector2(488, 308), Vector2(112, 36), close_popup, popup).grab_focus()


## Forja: escolhe as duas armas que vão para a aventura.
func show_weapons(selected := "") -> void:
	for child in popup.get_children():
		child.queue_free()
	var equipped: Array = ModuleRegistry.get_module("combat").loadout(GameSession.local_player_id).weapons
	if selected == "":
		selected = equipped[0]
	var level := int(_sheet().progression.level)
	paragraph("Forja: toque na arma e escolha o espaço.", Vector2(40, 16), Vector2(560, 20), popup)
	var i := 0
	for w in DataRegistry.list_defs("weapons"):
		var b := button("", Vector2(40 + i % 6 * 94, 44 + int(i / 6.0) * 72), Vector2(88, 66), show_weapons.bind(w.id), popup)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/weapons/mao/%s.png" % w.sprite)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(20, 9)
		icon.size = Vector2(48, 48)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if int(w.min_level) > level:
			icon.modulate = Color(0.3, 0.3, 0.35)
		b.add_child(icon)
		if w.id == selected:
			b.add_theme_stylebox_override("normal", box("foco"))
		i += 1
	var w := DataRegistry.get_def("weapons", selected)
	var locked := int(w.min_level) > level
	var damage := CharacterRules.hearts_text(int(w.damage)) + (" x%d" % int(w.pellets) if int(w.pellets) > 1 else "")
	paragraph("%s%s\n%s\nDano %s  Alcance %d  Intervalo %.1f s  Alcoolismo %d" % [w.name,
		"   (nível %d)" % int(w.min_level) if locked else "", w.description,
		damage, int(w.range), float(w.interval), int(w.cost)],
		Vector2(40, 196), Vector2(560, 70), popup)
	for slot in 2:
		var here: bool = equipped[slot] == selected
		var b := button("Em uso" if here else "Arma %d" % (slot + 1), Vector2(40 + slot * 170, 304),
			Vector2(160, 36), equip_weapon.bind(selected, slot), popup)
		b.disabled = here or locked
	button("Fechar", Vector2(488, 304), Vector2(112, 36), close_popup, popup).grab_focus()


func equip_weapon(weapon: String, slot: int) -> void:
	GameSession.request("combat.equip", {"weapon": weapon, "slot": slot}, func(r: Dictionary) -> void:
		if r.ok:
			_save().checkpoint()
			if popup != null:
				show_weapons(weapon))


func spend_point(attribute: String) -> void:
	GameSession.request("character.spend_points", {"attribute": attribute, "amount": 1}, func(r: Dictionary) -> void:
		if r.ok:
			_save().checkpoint()
		if popup != null:
			show_sheet())


func enter_lobby() -> void:
	lobby = true
	framed = false
	hero = CharacterComposer.base_sheet(_sheet().identity)
	for t: Dictionary in TRAVELERS:
		traveler_art[t.id] = TRAVELER_LAYERS.map(func(layer: String) -> Texture2D:
			return load("res://assets/lobby/elenco/%s/%s.png" % [layer, t.id]))
	player_pos = Vector2(320, 280)
	clear_ui()
	caption("Salão da Casha", Vector2(12, 8))
	button("Voltar", Vector2(552, 8), Vector2(80, 28), show_title)
	hint = caption("", Vector2(12, 336))
	room = caption("", Vector2(12, 28), 8)
	room.add_theme_color_override("font_color", Color("ffcb54"))
	if OS.has_feature("mobile"):
		touch_group = Control.new()
		root.add_child(touch_group)
		for entry in [["W",Vector2(44,252),Vector2.UP],["A",Vector2(8,286),Vector2.LEFT],
				["S",Vector2(44,286),Vector2.DOWN],["D",Vector2(80,286),Vector2.RIGHT]]:
			var b := button(entry[0], entry[1], Vector2(32,32), Callable(), touch_group)
			var dir: Vector2 = entry[2]
			b.button_down.connect(func(): touch_dir = dir)
			b.button_up.connect(func(): touch_dir = Vector2.ZERO)
		button("Usar", Vector2(552, 288), Vector2(80, 36), interact, touch_group)
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if not lobby:
		queue_redraw()
		return
	if popup == null:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir == Vector2.ZERO:
			dir = touch_dir
		moving = dir != Vector2.ZERO
		if moving:
			if absf(dir.x) > absf(dir.y):
				facing = 2 if dir.x > 0 else 3
			else:
				facing = 0 if dir.y > 0 else 1
			var next := (player_pos + dir.normalized() * 85 * delta).clamp(Vector2(40, 54), Vector2(600, 316))
			var blocked := false
			for s in STATIONS + TRAVELERS:
				if next.distance_to(s.pos) < 20:
					blocked = true
			if not blocked:
				player_pos = next
		var target := nearby()
		_note_left -= delta
		room.text = room_text()
		if hint and _note_left <= 0.0:
			hint.text = "E / Usar: " + str(target.get("name", "")) if not target.is_empty() else traveler_line()
	queue_redraw()


func nearby() -> Dictionary:
	if player_pos.distance_to(PORTAL_POS) < 42:
		return {"id":"portal", "name":"Portal para a vila"}
	for s in STATIONS:
		if player_pos.distance_to(s.pos) < 38:
			return s
	return {}


## Fala do viajante mais próximo, ou a dica padrão.
func traveler_line() -> String:
	for t: Dictionary in TRAVELERS:
		if player_pos.distance_to(t.pos) < 34:
			return t.line
	return "Ande até uma estação ou ao portal."


func interact() -> void:
	if not lobby or popup != null:
		return
	var target := nearby()
	if target.is_empty():
		return
	if target.id == "portal":
		enter_portal()
		return
	popup = ColorRect.new()
	(popup as ColorRect).color = Color(0.08, 0.05, 0.12, 0.92)
	popup.size = Vector2(640, 360)
	root.add_child(popup)
	if target.id == "personagem":
		show_sheet()
		return
	if target.id == "forja":
		show_weapons()
		return
	if target.id in ["bau", "alquimia"]:
		var panel := InventoryPanel.new()
		panel.tab = "ingredientes" if target.id == "bau" else "pocoes"
		panel.closed.connect(close_popup)
		popup.add_child(panel)
		return
	show_quests()


## O amigo só atravessa depois do anfitrião, que é quem abre o mundo.
func enter_portal() -> void:
	if GameSession.is_authority():
		get_tree().change_scene_to_file(VILLAGE_SCENE)
		return
	GameSession.request("world.enter", {}, func(r: Dictionary) -> void:
		if r.ok:
			get_tree().change_scene_to_file(VILLAGE_SCENE)
		else:
			hint.text = "Espere o anfitrião atravessar o portal."
			_note_left = 2.0)


## Quadro de missões: etapas, Primordial ativo e Livro de Memórias.
func show_quests() -> void:
	var pid := GameSession.local_player_id
	var quests := ModuleRegistry.get_module("quests")
	var companions := ModuleRegistry.get_module("companions")
	var y := 20
	for quest in DataRegistry.list_defs("quests"):
		paragraph(quest.name, Vector2(40, y), Vector2(560, 20), popup).add_theme_color_override("font_color", Color("ffcb54"))
		y += 22
		var done: bool = quests.is_done(pid, quest.id)
		var step: Dictionary = quests.current_step(pid, quest.id)
		var text := "Concluída!" if done else str(step.get("text", "Converse com %s na vila." % DataRegistry.get_def("npcs", quest.giver).name))
		if not step.is_empty():
			text = "Etapa %d de %d. %s" % [quest.steps.find(step) + 1, quest.steps.size(), text]
		paragraph(text, Vector2(40, y), Vector2(560, 52), popup)
		y += 60
	var species: String = companions.active(pid)
	var bond: Dictionary = companions.bonded(pid, species)
	paragraph("Primordial: %s" % ("nenhum ainda" if bond.is_empty() else "%s, nível %d" % [_name_of("companions", species), int(bond.level)]),
		Vector2(40, y), Vector2(560, 20), popup)
	y += 30
	paragraph("Livro de Memórias", Vector2(40, y), Vector2(560, 20), popup).add_theme_color_override("font_color", Color("ffcb54"))
	var memories := PackedStringArray()
	for memory: Dictionary in _sheet().journal.memories.slice(-3):
		memories.append(memory.text)
	paragraph("\n".join(memories) if not memories.is_empty() else "Em branco, por enquanto.", Vector2(40, y + 22), Vector2(560, 100), popup)
	button("Fechar", Vector2(264, 304), Vector2(112, 36), close_popup, popup).grab_focus()


func close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if popup:
				close_popup()
			elif lobby or framed:
				show_title()
		elif event.keycode == KEY_E and lobby:
			interact()


func _draw() -> void:
	if not lobby:
		# Cópias espelhadas cobrem as laterais em telas mais largas.
		for x in [0.0, 1280.0]:
			draw_set_transform(Vector2(x, 0), 0.0, Vector2(-1, 1))
			draw_texture(BG, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
		draw_texture(BG, Vector2.ZERO)
		if framed:
			draw_rect(Rect2(40, 16, 560, 328), Color(0.12, 0.08, 0.16, 0.92))
			return
		draw_texture_rect(LOGO, LOGO_RECT, false)
		for i in TITLE_SPIRITS.size():
			var frame := (int(elapsed * 6) + i) % 4
			draw_texture_rect_region(TITLE_SPIRITS[i][0], Rect2(TITLE_SPIRITS[i][1], Vector2(32, 32)),
				Rect2(frame * 16, 0, 16, 16))
		return
	for y in 23:
		for x in 40:
			var variant := 0
			if (x * 7 + y * 11) % 13 == 0:
				variant = 1 + (x + y) % 2
			draw_texture(FLOORS[variant], Vector2(x * 16, y * 16))
	for x in 40:
		for y in 3:
			draw_texture(WALL, Vector2(x * 16, y * 16))
	for x in [216, 408]:
		draw_texture(BANNER, Vector2(x, 8))
	draw_line(Vector2(0, 48), Vector2(640, 48), Color("d5a451"), 2)
	var pf := int(elapsed * 6) % 4
	draw_texture_rect_region(PORTAL, Rect2(PORTAL_POS - Vector2(36, 36), Vector2(72,72)),
		Rect2(pf * 48, 0, 48, 48))
	for s in STATIONS:
		draw_texture_rect(s.tex, Rect2(s.pos - Vector2(24,24), Vector2(48,48)), false)
	_draw_travelers(false)
	var col := (int(elapsed * 8) % 4) + 2 if moving else int(elapsed * 2) % 2
	draw_texture_rect_region(hero, Rect2(player_pos - Vector2(16,16), Vector2(32,32)),
		Rect2(col * 16, facing * 16, 16, 16))
	_draw_travelers(true)


## Quem está mais embaixo na tela aparece na frente do jogador.
func _draw_travelers(in_front: bool) -> void:
	for i in TRAVELERS.size():
		var t: Dictionary = TRAVELERS[i]
		if (t.pos.y > player_pos.y) != in_front:
			continue
		var frame := (int(elapsed / TRAVELER_FRAME_TIME) + i * 5) % TRAVELER_FRAMES
		for texture: Texture2D in traveler_art[t.id]:
			draw_texture_rect_region(texture, Rect2(t.pos - Vector2(16, 16), Vector2(32, 32)),
				Rect2(frame * 16, 0, 16, 16))
