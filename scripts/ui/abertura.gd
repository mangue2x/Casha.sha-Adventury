extends Node2D
## Título, campanhas, Ritual da Casha e salão.
## A sala de rede local é criada ou procurada na tela "Wi-Fi Local".
## Com --smoke ou --screenshot= abre a cena de integração (ver tools/check).

const BG := preload("res://assets/inicio/piratobas.png")
const LOGO := preload("res://assets/inicio/logo.png")
const SCREEN := Vector2(640, 360)
## O arquivo tem 4x esse tamanho, para a lata continuar nítida no celular.
const LOGO_RECT := Rect2(154, 27, 332, 102)
## Caranguejo da logo, ao lado dos botões. Também é o ícone do jogo.
const CRAB := preload("res://assets/logo/titulo.png")
const CRAB_FEET := Vector2(572, 280)
const CRAB_SCALE := 0.25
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
const CUSTOM := "personalizavel"
## Nova aventura mostra os personagens nesta ordem; o Ratão só para quem já o liberou.
const CAST: Array[String] = ["crianca", "clt", "mariapolus", "peludinho", "mendigo", "taroba"]
const HIDDEN := "ratao"
const NAME_HELP := "Use um nome de 2 a 16 letras."
const LOOK_PARTS := {"skin": "Pele", "hair": "Cabelo", "hair_color": "Cor do cabelo", "eye": "Olhos", "hat": "Chapéu",
	"outfit": "Roupa", "cloth": "Cor da roupa", "accessory": "Acessório", "gear": "Detalhe"}
## Nomes que não são só o id com a primeira letra maiúscula.
const LOOK_NAMES := {"humano_claro": "Clara", "humano_medio": "Média", "humano_escuro": "Escura", "feral": "Felpuda",
	"terrano": "Terrana", "umbrano": "Umbrana", "tranca": "Trança", "teal": "Turquesa", "chapeu": "Chapéu", "chapeu_mago": "De mago",
	"tunica": "Túnica"}
const USE_WAIT := 0.2
const VERBS := {"portal": "Entrar", "ala": "Entrar", "saida": "Sair", "boneco": "Treinar", "banco": "Sentar", "mesa": "Olhar", "casinha": "Olhar"}
const PORTAL_POS := Vector2(320, 75)
const GUEST_SPOTS := [Vector2(320, 178), Vector2(262, 172), Vector2(378, 172), Vector2(320, 222)]  # onde cada amigo da sala espera
const FLASH_S := 0.5   # o clarão do portal
const ARRIVE_S := 2.0  # do clarão até parar
const PORTAL_BASE := Rect2(286, 48, 68, 56)  # o que o portal ocupa: só o botão atravessa
const STATION_BASE := Rect2(-20, -2, 40, 24)  # em volta do meio da estação
const FEET := Rect2(-8, 10, 16, 4)            # os pés, em volta do meio do personagem
const ART := "res://assets/ui/abertura/"
var lobby := false
var player_pos := Vector2(320, 280)
var hero: SpriteFrames
var friends: LobbyFriends  # os amigos que vivem no salão
var framed := false  # título e telas de texto desenham a moldura larga
var elapsed := 0.0
var crab := Sprite2D.new()
var facing := 0
var moving := false
var ui := CanvasLayer.new()
var root := Control.new()
var popup: Control
var ceremony: RitualCeremony
var record: RitualRecord  # ficha no fim do ritual
var panel: Control  # configurações ou pergunta, por cima do título
var menu: GameMenu
var hint: Label
var controls: WalkControls  # analógico e botão de usar, só no salão
var room: Label  # aviso da sala no salão
@onready var _network: GameModule = ModuleRegistry.get_module("network")
var wing: LobbyWing = null  # ala do salão em que o jogador está; null é o salão
var touch_sounds := TouchSounds.new()
var guests: Array = []  # os outros jogadores no salão: {pid, spot, art, casual, name, since}
var _note_left := 0.0
var _quiet := 0.0  # o toque que fecha uma tela não abre outra
var _found: Control = null  # lista de salas achadas, na tela de Wi-Fi
var _network_news := false  # a rede mudou durante uma troca de tela
static var last_address := ""
static var _again := false  # tentando voltar a uma partida que caiu
var _lineage := ""  # personagem marcado na tela do ritual
var _look := {}  # aparência em montagem do Personalizável
var _solo := false  # Nova aventura: a abertura vem depois da criação
var _casual := {}  # roupa casual escolhida no ritual, ou {}
var _asking := false  # o ritual foi pedido e a resposta ainda não chegou
var _name := ""  # nome digitado antes de montar a aparência


func _ready() -> void:
	add_child(crab)
	add_child(ui)
	add_child(touch_sounds)
	ui.add_child(root)
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke" or arg.begins_with("--screenshot="):
			get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
			return
	crab.texture = CRAB
	crab.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	crab.centered = false
	crab.offset = Vector2(-CRAB.get_width() / 2.0, -CRAB.get_height())
	crab.position = CRAB_FEET
	_breathe()
	root.size = SCREEN
	get_viewport().size_changed.connect(_center_screen)
	_center_screen()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameSession.mode == GameSession.Mode.OFFLINE:
		GameSession.set_mode(GameSession.Mode.SOLO)
	_network.changed.connect(_on_network_changed)
	if _character().has_character(GameSession.local_player_id):
		resume()  # voltando da exploração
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
	if panel != null:
		panel.queue_free()
		panel = null
	if menu != null:
		menu.dismiss()
	popup = null
	ceremony = null
	record = null
	hint = null
	room = null
	if controls != null:
		controls.queue_free()
		controls = null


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
	_again = false
	lobby = false
	framed = false
	if not _save().campaign.is_empty():
		_save().checkpoint()
		_save().close_campaign()
	_network.close()
	clear_ui()
	var last := _last_campaign()
	var resume := art_button("continuar", 0, open_campaign.bind(last))
	resume.disabled = last.is_empty()
	var fresh := art_button("nova", 1, create_campaign)
	art_button("campanhas", 2, show_campaigns)
	art_button("rede", 3, show_network)
	art_button("configuracoes", 4, show_settings)
	art_button("creditos", 5, show_credits)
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


## Botão do título, em duas colunas: o texto já faz parte da imagem.
func art_button(id: String, i: int, action: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load("res://assets/inicio/%s.png" % id)
	b.position = Vector2(140 + 184 * (i % 2), 153 + 38 * int(i / 2.0))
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
	if (_network.dropped or _again) and last_address != "":
		show_dropped()
		return
	open_page("Wi-Fi Local")
	paragraph("Um aparelho cria a sala. O outro, no mesmo Wi-Fi, a encontra aqui.",
		Vector2(100, 62), Vector2(440, 40))
	var last := _last_campaign()
	var create := button("Criar sala", Vector2(190, 132), Vector2(260, 36), host_room.bind(last))
	create.position.y = 104
	create.disabled = last.is_empty()
	var field := LineEdit.new()
	field.position = Vector2(140, 222)
	field.size = Vector2(230, 36)
	field.max_length = 15
	field.text = last_address
	field.placeholder_text = "192.168.0.10"
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	root.add_child(field)
	button("Entrar", Vector2(380, 222), Vector2(120, 36), func() -> void: join_room(field.text))
	_found = Control.new()
	_found.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_found)
	_network.finder.search(_network.port)
	_list_rooms()
	var text: String = _network.message
	if text == "" and last.is_empty():
		text = "Para criar a sala, comece antes uma campanha."
	center(caption(text, Vector2(0, 264), 8))
	button("Voltar", Vector2(260, 284), Vector2(120, 36), show_title).grab_focus()


## Salas que responderam. Cada uma é um botão; a de outra versão ou cheia diz o porquê.
func _list_rooms() -> void:
	for old in _found.get_children():
		_found.remove_child(old)
		old.queue_free()
	var rooms: Dictionary = _network.finder.rooms
	if rooms.is_empty():
		var wait := caption("Procurando salas no Wi-Fi..." if not _network.addresses().is_empty() else "Ligue o Wi-Fi para achar salas.", Vector2(0, 172), 8)
		center(wait)
		wait.reparent(_found)
	var i := 0
	for address: String in rooms:
		var room: Dictionary = rooms[address]
		var why := "" if room.open and room.same else (" (cheia)" if room.same else " (outra versão)")
		var b := MenuKit.button("Entrar na sala de %s%s" % [room.name if room.name != "" else address, why],
			Rect2(140, 146 + i * 37, 360, 35), join_room.bind(address), _found)
		b.disabled = why != ""
		i += 1


## A partida do amigo caiu. Voltar entra de novo pela porta normal: o anfitrião
## guarda a ficha e manda o mundo inteiro outra vez.
func show_dropped() -> void:
	open_page("Wi-Fi Local")
	center(caption("Conexão com a partida interrompida.", Vector2(0, 96)))
	paragraph("Seu personagem está guardado com o anfitrião. Confira o Wi-Fi e o jogo aberto em todos os aparelhos."
		if _network.dropped else _network.message, Vector2(100, 128), Vector2(440, 60))
	button("Tentar reconectar", Vector2(190, 200), Vector2(260, 36), func() -> void:
		_again = true
		join_room(last_address)).grab_focus()
	button("Voltar ao menu", Vector2(190, 246), Vector2(260, 36), func() -> void:
		show_title())


func host_room(campaign_id: String) -> void:
	_load("conexao", "Abrindo a sala", LoadingJobs.lobby_art(), [_host_room.bind(campaign_id)])


## Troca de tela dentro da abertura, com a tela de carregamento.
func _load(theme: String, title: String, art: PackedStringArray, steps: Array, more := {}) -> void:
	Transitions.run({"owner": self, "theme": theme, "title": title, "resources": art, "steps": steps}.merged(more))


## A passagem para o mundo não terminou.
func load_failed() -> void:
	if _network.message != "":
		_network_news = false
		show_network()
	elif lobby and hint != null:
		hint.text = "O portal falhou. Tente de novo."
		_note_left = 2.0


func _host_room(campaign_id: String) -> void:
	if not _save().open_campaign(campaign_id).ok:
		show_campaigns("Não foi possível abrir esta campanha.")
	elif ModuleRegistry.get_module("prologue").active(GameSession.local_player_id):
		_save().close_campaign()
		show_campaigns("Termine a abertura desta aventura antes de abrir a sala.")
	elif _network.host() == OK:
		resume()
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
	_load("conexao", "Conectando ao anfitrião", LoadingJobs.lobby_art(), [
		[func() -> bool: return _network.state != _network.State.CONNECTING, "Procurando a sala..."],
		_show_network_news], {"cancel": show_title})


func _on_network_changed() -> void:
	_network_news = true
	if not Transitions.busy:  # numa troca, a tela muda no fim dela
		_show_network_news()


func _show_network_news() -> void:
	_network_news = false
	if _network.state == _network.State.ONLINE:
		_again = false
		if _character().has_character(GameSession.local_player_id):
			resume()
		else:
			show_ritual()
	elif _network.state == _network.State.OFF and _network.message != "" and is_inside_tree():
		show_network()


## Texto da sala no alto do salão.
func room_text() -> String:
	match _network.state:
		_network.State.HOSTING:
			var found: PackedStringArray = _network.addresses_now()
			var open := "Sala aberta em " + " ou ".join(found) if not found.is_empty() else "Ligue o Wi-Fi para o amigo entrar."
			if _network.friends().is_empty():
				return open
			return "Sala com " + _crowd(_network.friends()) + _link_text() + ("\n" + open if _network.has_place() else "")
		_network.State.ONLINE:
			return "Na sala de " + _crowd(_network.friends() if not _network.friends().is_empty() else [_network.host_id]) + _link_text()
	return ""


## Um amigo aparece só pelo nome; com mais gente, vai também a conta da sala.
func _crowd(pids: Array) -> String:
	var names := ", ".join(pids.map(func(pid: String) -> String: return str(_character().sheet(pid).get("identity", {}).get("name", "um amigo"))))
	return names if pids.size() == 1 else "%s (%d de %d)" % [names, pids.size() + 1, _network.MAX_PLAYERS]


func _link_text() -> String:
	var now: Dictionary = _network.quality()
	return "" if now.is_empty() else "\nConexão %s, %d ms" % [["boa", "regular", "fraca", "sem resposta"][now.level], now.ms]


## Configurações, por cima do título.
func show_settings() -> void:
	clear_ui()
	panel = SettingsPanel.new()
	(panel as SettingsPanel).closed.connect(show_title)
	ui.add_child(panel)


func show_credits() -> void:
	open_page("Créditos")
	for row: Array in [["Manguex Development", 84, 16], ["Criação, arte e programação", 106, 8],
			["Feito com Godot Engine", 144, 16], ["godotengine.org/license", 166, 8],
			["Obrigado por jogar!", 214, 16], ["Casha.sha Adventury v" + Schema.GAME_VERSION, 240, 8]]:
		center(caption(row[0], Vector2(0, row[1]), row[2]))
	button("Voltar", Vector2(260, 284), Vector2(120, 36), show_title).grab_focus()


## No título não há campanha aberta: fecha sem perguntar.
func quit_game() -> void:
	if panel == null and ExitRules.can_quit():
		Transitions.quit(_network.gone, _network.close)


# --- Menu do salão


func open_menu() -> void:
	if not lobby or popup != null or menu != null or Transitions.busy:
		return
	menu = GameMenu.create(exit_facts)
	menu.closed.connect(func() -> void: menu = null)
	menu.leave.connect(_on_leave)
	add_child(menu)


func exit_facts() -> Dictionary:
	return ExitRules.facts("salao")


## O menu já perguntou e já salvou.
func _on_leave(kind: String) -> void:
	if Transitions.busy:
		return
	menu.dismiss()
	_network.dismiss()
	if kind == ExitRules.QUIT:
		Transitions.quit(_network.gone, _network.close)
	else:
		_load("salao", "Tela inicial", PackedStringArray(), [LoadingJobs.goodbye(), show_title])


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
			text = "%s, nível %d, %s" % [item.name, item.level, "uma noite qualquer" if item.opening != "" else _name_of("regions", item.region_id)]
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
	_load("salao", "Nova aventura", LoadingJobs.ritual_art(), [_create_campaign])


func _create_campaign() -> void:
	var r: Dictionary = _save().new_campaign()
	if r.ok:
		show_cast()
	else:
		show_campaigns("Não foi possível criar a campanha.")


func open_campaign(campaign_id: String) -> void:
	var kept := CampaignStore.open(campaign_id, GameSession.local_player_id, false)
	var story: GameModule = ModuleRegistry.get_module("prologue")
	if kept.ok and _in_opening(kept.player) and not Transitions.busy and _save().open_campaign(campaign_id).ok:
		Transitions.run(LoadingJobs.to_prologue(self) if story.before_village(GameSession.local_player_id) else LoadingJobs.to_waking(self))
		return
	_load("salao", "Salão da Casha", LoadingJobs.lobby_art(), [_open_campaign.bind(campaign_id)])


func _open_campaign(campaign_id: String) -> void:
	var r: Dictionary = _save().open_campaign(campaign_id)
	if not r.ok:
		show_campaigns("Não foi possível abrir esta campanha.")
	elif _character().has_character(GameSession.local_player_id):
		resume()
	else:
		show_cast()


## A ficha guardada parou no meio da abertura?
static func _in_opening(sheet: Dictionary) -> bool:
	var kept: Variant = sheet.get("journal", {}).get("prologue")
	return kept is Dictionary and str(kept.get("step", "done")) != "done"


## Quem já tem personagem vai para o salão. Se o jogo fechou durante a
## cerimônia, volta para a ficha, com o resultado que já estava gravado.
func resume() -> void:
	if _character().ritual_pending(GameSession.local_player_id):
		show_origin()
	else:
		enter_lobby()


## Pede o ritual ao anfitrião uma vez só: toques repetidos esperam a resposta.
func _perform_ritual(payload: Dictionary, refused := Callable()) -> void:
	if _asking:
		return
	_asking = true
	GameSession.request("character.perform_ritual", payload.merged({"ceremony": true}), func(r: Dictionary) -> void:
		_asking = false
		if r.ok:
			if payload.has("look") and not _casual.is_empty():
				GameSession.request("character.set_casual", {"look": _casual}, func(_r: Dictionary) -> void: _save().checkpoint())
			_name = ""
			_look = {}
			_casual = {}
			if _solo:
				_begin_opening()
			else:
				show_ceremony()
		elif refused.is_valid():
			refused.call())


## A cerimônia do ritual fica guardada para a primeira chegada ao salão.
func _begin_opening() -> void:
	GameSession.request("prologue.begin", {}, func(r: Dictionary) -> void:
		if r.ok:
			Transitions.run(LoadingJobs.to_prologue(self))
		else:
			show_ceremony())


# --- Nova aventura


## Todos os personagens, na ordem do roteiro. Quem está com cadeado também se lê.
func show_cast(selected := CUSTOM) -> void:
	_asking = false
	_solo = true
	_lineage = selected
	open_page("NOVA AVENTURA")
	center(caption("Escolha seu personagem", Vector2(0, 58), 8))
	var ids: Array[String] = [CUSTOM]
	ids.append_array(CAST)
	if Roster.has(HIDDEN):
		ids.append(HIDDEN)
	var tall := 224.0 / ids.size()
	for i in ids.size():
		var id := ids[i]
		var open: bool = id == CUSTOM or Roster.has(id)
		var row := button("" , Vector2(56, 72 + i * tall), Vector2(246, tall - 3), show_cast.bind(id))
		row.name = id
		var tag := paragraph(cast_name(id), Vector2.ZERO, Vector2(186, 20), row)
		tag.position = Vector2(12, floorf((tall - 3 - 18) / 2.0))
		if not open:
			tag.modulate = Color(0.68, 0.64, 0.74)
			var lock := TextureRect.new()
			lock.name = "Cadeado"
			lock.texture = load("res://assets/abertura/cadeado.png")
			lock.position = Vector2(220, floorf((tall - 3 - 16) / 2.0))
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(lock)
		if id == selected:
			row.add_theme_stylebox_override("normal", box("foco"))
			row.grab_focus.call_deferred()
	_cast_card(selected)
	button("Voltar", Vector2(56, 304), Vector2(120, 36), show_title)


## Com que poderes o Personalizável começa.
static func powers_note() -> String:
	if Unlocks.lending:
		return "Começa com a passiva e o especial da linhagem. Na vila, a aba Poderes da bolsa troca por qualquer outro e libera as Expansões de Domínio."
	return "Começa com um especial fraco, que você troca na aba Poderes da bolsa. A passiva, a versão base, a Expansão e a melhoria vêm nas missões dos personagens."


static func cast_name(id: String) -> String:
	return "Personalizável" if id == CUSTOM else str(DataRegistry.get_def("lineages", id).name)


## O que o escolhido faz, com a condição de quem ainda está com cadeado.
func _cast_card(id: String) -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", box("normal"))
	card.position = Vector2(318, 70)
	card.size = Vector2(268, 230)
	root.add_child(card)
	var open: bool = id == CUSTOM or Roster.has(id)
	var text := "Do seu jeito: você monta o corpo, a roupa e o nome."
	var small := "A linhagem e a família são sorteadas uma vez e ficam nesta campanha.\n\n" + powers_note()
	if id == CUSTOM:
		if _look.is_empty():
			_random_look()
		_portrait(Vector2(12, 12), card, {"appearance": _look, "race": "humano" if str(_look.skin).begins_with("humano") else _look.skin, "casual": _casual}, 48, true)
	else:
		var l := DataRegistry.get_def("lineages", id)
		_portrait(Vector2(12, 12), card, {"lineage": l.id, "race": l.body, "appearance": l.appearance}, 48, true)
		text = l.text
		small = "Vida %d   Escudo %d   Alcoolismo %d\nCresce em %s e %s\n%s" % [int(l.hearts), int(l.shield), int(l.alcoholism),
			_name_of("attributes", l.primary), _name_of("attributes", l.secondary), SheetPanel.traits_text(l, l.passive, l.power)]
	var place := func(l: Label, at: Rect2) -> Label:  # paragraph() mantém a posição na tela
		l.position = at.position
		l.size = at.size
		return l
	place.call(paragraph(cast_name(id), Vector2.ZERO, Vector2(176, 20), card), Rect2(72, 10, 190, 20))
	var state: Label = place.call(paragraph("Disponível" if open else "Bloqueado", Vector2.ZERO, Vector2(176, 20), card), Rect2(72, 32, 190, 20))
	state.modulate = Color("9ce6d1") if open else Color("e9a15a")
	place.call(paragraph(text, Vector2.ZERO, Vector2(244, 40), card), Rect2(12, 59, 248, 58))
	var facts: Label = place.call(paragraph(small, Vector2.ZERO, Vector2(244, 60), card), Rect2(12, 116, 248, 110))
	facts.add_theme_font_size_override("font_size", 8)
	if not open:
		var how := paragraph("Para liberar, conclua a quarta missão pessoal deste personagem.", Vector2(188, 306), Vector2(188, 34))
		how.add_theme_font_size_override("font_size", 8)
		how.modulate = Color("e9a15a")
	var go := button("Confirmar", Vector2(386, 304), Vector2(200, 36), show_look if id == CUSTOM else show_name)
	go.name = "Confirmar"
	go.disabled = not open


## Só o nome: a aparência de um personagem pronto é a dele.
func show_name(warning := "") -> void:
	open_page(cast_name(_lineage))
	var l := DataRegistry.get_def("lineages", _lineage)
	_portrait(Vector2(248, 64), root, {"lineage": l.id, "race": l.body, "appearance": l.appearance}, 144)
	_name_field(Rect2(180, 224, 280, 32))
	center(caption(warning, Vector2(0, 262), 8))
	button("Voltar", Vector2(100, 292), Vector2(120, 36), show_cast.bind(_lineage))
	button("Começar", Vector2(340, 292), Vector2(200, 36), func() -> void:
		_perform_ritual({"name": _name, "lineage": _lineage}, show_name.bind(NAME_HELP)))


## Campo do nome. O texto sobrevive às páginas que se refazem.
func _name_field(at: Rect2) -> LineEdit:
	var field := LineEdit.new()
	field.position = at.position
	field.size = at.size
	field.max_length = Ritual.NAME_MAX
	field.placeholder_text = "Nome"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 16)
	field.text = _name
	field.text_changed.connect(func(text: String) -> void: _name = text)
	root.add_child(field)
	return field


func show_ritual() -> void:
	_asking = false
	_solo = false
	open_page("Ritual da Casha")
	center(caption("Escolha quem você é. A casha sorteia o resto.", Vector2(0, 55)))
	center(caption("A família sorteada é permanente nesta campanha.", Vector2(0, 73), 8))
	button("Chances", Vector2(520, 14), Vector2(108, 34), show_odds.bind(show_ritual))
	var details := paragraph("", Vector2(60, 164), Vector2(520, 20))
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var numbers := paragraph("", Vector2(60, 184), Vector2(520, 46))
	numbers.add_theme_font_size_override("font_size", 8)
	numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cards := {}
	var lineages := DataRegistry.list_defs("lineages")
	for i in lineages.size():
		var l: Dictionary = lineages[i]
		var card := _card(i, l.name)
		_portrait(Vector2(8, 6), card, {"lineage": l.id, "race": l.body, "appearance": l.appearance}, 48)
		cards[l.id] = card
		if not Roster.has(l.id):
			(card.get_child(-1) as CanvasItem).modulate = Color(0.12, 0.09, 0.18)
		card.pressed.connect(func() -> void: _mark_lineage(l.id, cards, details, numbers))
	var own := _card(lineages.size(), "Criar")
	var mystery := caption("?", Vector2.ZERO, 32)
	mystery.reparent(own)
	mystery.position = Vector2(0, 14)
	mystery.size.x = 64
	mystery.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cards[CUSTOM] = own
	own.pressed.connect(func() -> void: _mark_lineage(CUSTOM, cards, details, numbers))
	_mark_lineage(_lineage if cards.has(_lineage) else CUSTOM, cards, details, numbers)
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
	field.text = _name
	var perform := func() -> void:
		if _lineage != CUSTOM and not Roster.has(_lineage):
			warning.text = "Esse personagem ainda está bloqueado."
			return
		if _lineage == CUSTOM and Ritual.clean_name(field.text) != "":
			_name = field.text
			show_look()
			return
		_perform_ritual({"name": field.text, "lineage": "" if _lineage == CUSTOM else _lineage}, func() -> void:
			warning.text = "Use um nome de %d a %d letras." % [Ritual.NAME_MIN, Ritual.NAME_MAX])
	field.text_submitted.connect(func(_text: String) -> void: perform.call())
	button("Voltar", Vector2(100, 284), Vector2(120, 36), show_title)
	button("Iniciar ritual", Vector2(340, 284), Vector2(200, 36), perform)
	field.grab_focus()


## As probabilidades do ritual, por cima da página, que volta como estava.
func show_odds(back: Callable) -> void:
	for child in root.get_children():
		if child is LineEdit:
			_name = child.text
	clear_ui()
	panel = RitualOdds.new()
	(panel as RitualOdds).closed.connect(back)
	ui.add_child(panel)


func _card(i: int, text: String) -> Button:
	var card := button("", Vector2(24 + i * 66, 82), Vector2(64, 78), Callable())
	var tag := paragraph(text, Vector2.ZERO, Vector2(64, 12), card)
	tag.position = Vector2(0, 60)  # paragraph() mantém a posição na tela
	tag.add_theme_font_size_override("font_size", 8)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return card


## Aparência do Personalizável: uma linha com setas para cada parte.
func show_look(warning := "") -> void:
	if _look.is_empty():
		_random_look()
	open_page("Sua aparência")
	if _solo:
		_name_field(Rect2(64, 48, 144, 28))
		caption(warning, Vector2(64, 280), 8)
	else:
		button("Chances", Vector2(520, 14), Vector2(108, 34), show_odds.bind(show_look))
	_portrait(Vector2(64, 82), root, {"appearance": _look, "race": "humano" if str(_look.skin).begins_with("humano") else _look.skin,
		"casual": _casual}, 144)
	button("Casual", Vector2(64, 240), Vector2(144, 36), _open_casual)
	var y := 60
	for part: String in LOOK_PARTS:
		var value: String = _look[part]
		caption(LOOK_PARTS[part], Vector2(224, y))
		var tag := caption(LOOK_NAMES.get(value, value.capitalize()), Vector2(424, y))
		tag.size.x = 116
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_arrow("esquerda", Vector2(396, y), part, -1)
		_arrow("direita", Vector2(540, y), part, 1)
		y += 25
	button("Voltar", Vector2(64, 292), Vector2(120, 36), show_cast if _solo else show_ritual)
	button("Sortear", Vector2(212, 292), Vector2(130, 36), func() -> void:
		_random_look()
		show_look())
	button("Começar" if _solo else "Iniciar ritual", Vector2(370, 292), Vector2(200, 36), func() -> void:
		_perform_ritual({"name": _name, "look": _look}, show_look.bind(NAME_HELP)))


## A fonte do jogo não tem os sinais de menor e maior: a seta é um ícone.
func _arrow(side: String, at: Vector2, part: String, step: int) -> void:
	var b := button("", at, Vector2(28, 22), _turn_look.bind(part, step))
	b.icon = load("res://assets/ui/seta_%s.png" % side)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Mexer na fantasia tira a roupa casual: a mudança tem de aparecer.
func _random_look() -> void:
	_casual = {}
	for part: String in Ritual.LOOK:
		_look[part] = (Ritual.LOOK[part] as Array).pick_random()


func _turn_look(part: String, step: int) -> void:
	var options: Array = Ritual.LOOK[part]
	_casual = {}
	_look[part] = options[posmod(options.find(_look[part]) + step, options.size())]
	show_look()


func _mark_lineage(id: String, cards: Dictionary, details: Label, numbers: Label) -> void:
	_lineage = id
	for other: String in cards:
		(cards[other] as Button).add_theme_stylebox_override("normal", box("foco" if other == id else "normal"))
	if id == CUSTOM:
		details.text = "Personalizável: do seu jeito."
		numbers.text = "Você monta a aparência. A casha sorteia a linhagem, que dá a vantagem, a fraqueza e o crescimento.\n" + powers_note()
		return
	var l := DataRegistry.get_def("lineages", id)
	if not Roster.has(id):
		details.text = "%s: bloqueado." % l.name
		numbers.text = Unlocks.prize_hint(id) + "\nEle e todos os poderes dele chegam juntos." if Unlocks.is_prize(id) else "Conclua a quarta missão pessoal deste personagem para jogar com ele.\nAté lá, os poderes que você liberar nas missões servem ao Personalizável."
		return
	details.text = l.text
	numbers.text = "Vida %d   Escudo %d   Alcoolismo %d   Cresce em %s e %s" % [int(l.hearts), int(l.shield), int(l.alcoholism),
		_name_of("attributes", l.primary), _name_of("attributes", l.secondary)] + "\n" + SheetPanel.traits_text(l, l.passive, l.power)


## Roupa casual já no ritual: fica guardada até a ficha existir.
func _open_casual() -> void:
	var atelier := AtelierPanel.create(_casual, true)
	atelier.confirmed.connect(func(chosen: Dictionary) -> void: _casual = chosen)
	atelier.closed.connect(show_look)
	clear_ui()
	panel = atelier
	ui.add_child(atelier)


## No salão, pela ficha do personagem.
func show_casual() -> void:
	for child in popup.get_children():
		child.queue_free()
	var atelier := AtelierPanel.create(Casual.worn(_sheet().identity))
	atelier.confirmed.connect(func(_chosen: Dictionary) -> void: _dress_hero(_sheet().identity))
	atelier.closed.connect(show_sheet)
	popup.add_child(atelier)


## A cerimônia mostra o resultado que já está gravado; na opção Instantânea, vai
## direto para a ficha.
func show_ceremony() -> void:
	if int(Settings.value("ritual_anim")) == RitualCeremony.INSTANT:
		show_origin()
		return
	_bare_page()
	ceremony = RitualCeremony.create(_sheet().identity)
	ceremony.finished.connect(show_origin.bind(true))
	root.add_child(ceremony)


## A ficha da guilda: a última tela do ritual.
func show_origin(animated := false) -> void:
	_bare_page()
	record = RitualRecord.create(_sheet(), animated)
	record.started.connect(enter_lobby)
	root.add_child(record)


## Tela inteira sem título, com o fundo de sempre.
func _bare_page() -> void:
	lobby = false
	framed = true
	clear_ui()
	queue_redraw()


func _portrait(pos: Vector2, parent: Control, identity: Dictionary, side := 96, show_sprite := false) -> void:
	var picture := TextureRect.new()
	if show_sprite:
		picture.texture = CharacterComposer.sprite_portrait(identity)
	else:
		picture.texture = CharacterComposer.detail(identity) if side >= 96 else CharacterComposer.portrait(identity)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = pos
	picture.size = Vector2(side, side)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)


## Brasão da família, em escala 2.
func _crest(pos: Vector2, parent: Control) -> void:
	var picture := TextureRect.new()
	picture.texture = Crest.of(_sheet().identity.family, 32)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = pos
	picture.size = Vector2(64, 64)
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
	button("Evoluir (%d)" % Evolution.points(p), Vector2(368, 8), Vector2(160, 32), show_skills, popup)
	paragraph(s.identity.name, Vector2(150, 20), Vector2(200, 20), popup)
	paragraph(SheetPanel.origin_text(s.identity), Vector2(150, 44), Vector2(450, 90), popup)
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
	button("Roupas", Vector2(368, 320), Vector2(112, 32), show_casual, popup)
	if s.identity.get("custom", false):
		button("Poderes", Vector2(488, 92), Vector2(112, 32), show_powers, popup)
	else:
		button("Cor", Vector2(520, 92), Vector2(80, 32), next_cloth, popup)
	var pid := GameSession.local_player_id
	var traits := paragraph(SheetPanel.traits_text(_character().lineage(pid), _character().passive(pid).get("id", ""), _character().power(pid), Unlocks.is_weak(_sheet(), _character().power(pid))), Vector2(160, 246), Vector2(446, 50), popup)
	traits.add_theme_font_size_override("font_size", MenuKit.readable(traits.text, Vector2(446, 50), MenuKit.SMALL))
	var badge := TextureRect.new()
	badge.texture = PowerArt.passive_icon(_character().passive(pid).get("id", ""))
	badge.position = Vector2(140, 246)
	popup.add_child(badge)
	paragraph(SheetPanel.stats_text(_character().stats(pid)), Vector2(40, 300), Vector2(430, 40), popup)
	button("Fechar", Vector2(488, 308), Vector2(112, 36), close_popup, popup).grab_focus()


func show_skills() -> void:
	for child in popup.get_children():
		child.queue_free()
	var panel := SkillsPanel.new()
	panel.closed.connect(show_sheet)
	popup.add_child(panel)


## Poderes do Personalizável: a mesma aba da bolsa, sem sair da ficha.
func show_powers() -> void:
	for child in popup.get_children():
		child.queue_free()
	var bag := InventoryPanel.new()
	bag.tab = "poderes"
	bag.closed.connect(show_sheet)
	popup.add_child(bag)


## Passa para a próxima cor de roupa.
func next_cloth() -> void:
	var at := Ritual.CLOTHS.find(str(_sheet().identity.appearance.cloth))
	GameSession.request("character.set_cloth", {"cloth": Ritual.CLOTHS[(at + 1) % Ritual.CLOTHS.size()]}, func(r: Dictionary) -> void:
		if r.ok:
			_save().checkpoint()
			_dress_hero(r.changes.identity)
			queue_redraw()
			if popup != null:
				show_sheet())


## Forja: escolhe as duas armas que vão para a aventura. `selected` é uma arma
## do jogador: instance_id ou id do modelo.
func show_weapons(selected := "", page := -1) -> void:
	for child in popup.get_children():
		child.queue_free()
	var pid := GameSession.local_player_id
	var combat := ModuleRegistry.get_module("combat")
	var forge := ModuleRegistry.get_module("forge")
	var equipped: Array = combat.loadout(pid).weapons
	var owned: Array = forge.weapons(pid)
	var chosen: Dictionary = forge.find(pid, selected)
	if chosen.is_empty():
		chosen = forge.find(pid, equipped[0])
	var pages := ceili(owned.size() / 27.0)
	page = clampi(page if page >= 0 else int(owned.find(chosen) / 27.0), 0, pages - 1)
	var level := int(_sheet().progression.level)
	paragraph("Escolha a arma e o espaço.", Vector2(40, 16), Vector2(360, 20), popup)
	button("Baú", Vector2(412, 8), Vector2(90, 30), show_chest, popup)
	if pages > 1:
		button("Mais %d/%d" % [page + 1, pages], Vector2(510, 8), Vector2(90, 30), show_weapons.bind(chosen.instance_id, (page + 1) % pages), popup)
	var i := 0
	for owned_weapon: Dictionary in owned.slice(page * 27, (page + 1) * 27):
		var look: Dictionary = forge.stats(owned_weapon)
		var b := button("", Vector2(40 + i % 9 * 62, 42 + int(i / 9.0) * 50), Vector2(58, 46), show_weapons.bind(owned_weapon.instance_id, page), popup)
		var icon := TextureRect.new()
		icon.texture = ForgePanel.weapon_icon(look)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(13, 7)
		icon.size = Vector2(32, 32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if int(look.min_level) > level:
			icon.modulate = Color(0.3, 0.3, 0.35)
		b.add_child(icon)
		if owned_weapon.instance_id == chosen.instance_id:
			b.add_theme_stylebox_override("normal", box("foco"))
		i += 1
	var w: Dictionary = forge.stats(chosen)
	var locked := int(w.min_level) > level
	var damage := CharacterRules.hearts_text(int(w.damage)) + (" x%d" % int(w.pellets) if int(w.pellets) > 1 else "")
	var mastery: int = combat.mastery_level(pid, w.category)
	var skill := DataRegistry.get_def("balance", "maestria")
	if chosen.get("fused", false):
		paragraph(w.name, Vector2(40, 194), Vector2(560, 20), popup).add_theme_color_override("font_color",
			Color(DataRegistry.get_def("forge_rarities", chosen.rarity).color))
		paragraph(ForgePanel.fused_text(chosen), Vector2(40, 214), Vector2(560, 90), popup).add_theme_font_size_override("font_size", 8)
	else:
		paragraph(w.name + ("   (nível %d)" % int(w.min_level) if locked else ""), Vector2(40, 194), Vector2(560, 20), popup)
		paragraph(w.description, Vector2(40, 214), Vector2(560, 24), popup).add_theme_font_size_override("font_size", 8)
		paragraph("Dano %s  Velocidade %s  Crítico %d%%\nAlcoolismo gasto %d  Alcance %d\nMaestria em %s: %d de %d (+%d%%)" % [
			damage, ForgePanel.pace_text(w), int(w.crit_pct), int(w.cost), int(w.range),
			skill.names[w.category], mastery, skill.wins.size(), mastery * int(skill.pct)],
			Vector2(40, 240), Vector2(560, 60), popup)
	for slot in 2:
		var here: bool = equipped[slot] == chosen.instance_id
		if here and chosen.def_id == "punhos" and equipped[1 - slot] != chosen.instance_id:
			button("Guardar", Vector2(40 + slot * 170, 304), Vector2(160, 36), put_fists_away, popup)
			continue
		var b := button("Em uso" if here else "Arma %d" % (slot + 1), Vector2(40 + slot * 170, 304),
			Vector2(160, 36), equip_weapon.bind(chosen.instance_id, slot), popup)
		b.disabled = here or locked
	button("Técnicas", Vector2(376, 304), Vector2(106, 36), show_specs, popup)
	button("Fechar", Vector2(488, 304), Vector2(112, 36), close_popup, popup).grab_focus()


## Baú das armas; ao fechar, volta para a escolha das duas armas.
func show_chest() -> void:
	for child in popup.get_children():
		child.queue_free()
	var panel := ForgePanel.chest_panel()
	panel.closed.connect(show_weapons)
	popup.add_child(panel)


## Especializações: a principal dá a técnica; as duas dão a passiva.
func show_specs(selected := "") -> void:
	for child in popup.get_children():
		child.queue_free()
	var pid := GameSession.local_player_id
	var specs: Specs = ModuleRegistry.get_module("combat").specs
	var equipped := specs.equipped(pid)
	if selected == "":
		selected = equipped[0] if equipped[0] != "" else "brasa"
	paragraph("Escolha duas especializações.", Vector2(40, 12), Vector2(560, 20), popup)
	var i := 0
	for d in DataRegistry.list_defs("specs"):
		var slot := equipped.find(d.id)
		var b := button(("" if slot < 0 else "%d. " % (slot + 1)) + d.name, Vector2(40 + i % 2 * 284, 36 + int(i / 2.0) * 28),
			Vector2(276, 26), show_specs.bind(d.id), popup)
		if specs.level(pid, d.id) == 0:
			b.modulate = Color(0.6, 0.6, 0.65)
		if d.id == selected:
			b.add_theme_stylebox_override("normal", box("foco"))
		i += 1
	var s := Specs.def(selected)
	var t: Dictionary = s.technique
	var level := specs.level(pid, selected)
	var need := int(DataRegistry.get_def("balance", "especializacoes").wins)
	var progress := specs.trial(pid, selected)
	var status := "Desafio de %s (%d/%d): %s" % [s.instructor, progress[0], progress[1], s.trial.text]
	if level == 1:
		status = "Nível 1. A técnica chega com %d vitórias (%d/%d)." % [need, specs.wins(pid, selected), need]
	elif level == 2:
		status = "Nível 2: técnica liberada."
		if not specs._combat.paths.technique(pid).is_empty():
			status += " No botão está a do seu caminho; troque com o Mestre de Habilidades."
	var text := paragraph("%s\nPassiva: %s\nTécnica %s: %s.\nGasta %d de Alcoolismo e recarrega em %d s." % [status, s.passive,
		t.name, t.text, int(t.cost), int(t.recharge)], Vector2(40, 184), Vector2(560, 110), popup)
	text.add_theme_font_size_override("font_size", 8)
	if level == 0:
		button("Aprender", Vector2(40, 304), Vector2(160, 36), _change_spec.bind("combat.learn_spec", selected, 0),
			popup).disabled = progress[0] < progress[1]
	else:
		for slot in 2:
			button(["Principal", "Secundária"][slot], Vector2(40 + slot * 170, 304), Vector2(160, 36),
				_change_spec.bind("combat.equip_spec", selected, slot), popup).disabled = equipped[slot] == selected
	button("Voltar", Vector2(488, 304), Vector2(112, 36), show_weapons, popup).grab_focus()


func _change_spec(intent: String, id: String, slot: int) -> void:
	GameSession.request(intent, {"id": id, "slot": slot}, func(r: Dictionary) -> void:
		if r.ok:
			_save().checkpoint()
		if popup != null:
			show_specs(id))


func put_fists_away() -> void:
	GameSession.request("combat.put_away", {}, func(r: Dictionary) -> void:
		if r.ok:
			_save().checkpoint()
		if popup != null:
			show_weapons())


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
	if _character().ritual_pending(GameSession.local_player_id):
		GameSession.request("character.finish_ritual", {}, func(_r: Dictionary) -> void: _save().checkpoint())
	lobby = true
	framed = false
	_dress_hero(_sheet().identity)
	friends = LobbyFriends.new()
	player_pos = Vector2(320, 280)
	wing = null
	guests.clear()
	_meet_guests(false)
	_dress_lobby()


## Os botões e avisos do salão ou da ala em que o jogador está.
func _dress_lobby() -> void:
	clear_ui()
	caption(wing.def.name if wing != null else "Salão da Casha", Vector2(12, 8))
	button("Menu", Vector2(552, 8), Vector2(80, 32), open_menu)
	hint = caption("", Vector2(12, 336))
	room = caption("", Vector2(12, 28), 8)
	room.add_theme_color_override("font_color", Color("ffcb54"))
	controls = WalkControls.new()
	ui.add_child(controls)
	ui.move_child(controls, 0)  # as telas abrem por cima
	queue_redraw()


## O caranguejo respira e balança de leve, com as patas paradas no chão.
func _breathe() -> void:
	crab.visible = not lobby and not framed
	var breath := sin(elapsed * 2.6)
	crab.scale = CRAB_SCALE * Vector2(1.0 - 0.018 * breath, 1.0 + 0.035 * breath)
	crab.skew = 0.035 * sin(elapsed * 1.3)


func _process(delta: float) -> void:
	elapsed += delta
	_breathe()
	if _network_news and not Transitions.busy:
		_show_network_news()
	if is_instance_valid(_found) and _found.is_inside_tree() and _network.finder.look(delta, _network.addresses_now()):
		_list_rooms()
	if not lobby or Transitions.busy:
		queue_redraw()
		return
	var free := popup == null and menu == null
	controls.show_controls(free)
	_quiet = maxf(0.0, _quiet - delta) if free else USE_WAIT
	if free:
		var here := nearby()
		controls.offer(not here.is_empty(), VERBS.get(here.get("id", ""), "Usar" if here.is_empty() else "Abrir"))
		if _quiet <= 0.0 and Input.is_action_just_pressed("interact"):
			interact()
			if popup != null or Transitions.busy:
				return
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir == Vector2.ZERO:
			dir = controls.stick.direction
		moving = dir != Vector2.ZERO
		if moving:
			facing = 3 if CharacterSpriteBuilder.walk_direction(dir, CharacterSpriteBuilder.DIRECTIONS[facing]) == "left" else 2
			var next := (player_pos + dir.normalized() * 85 * delta).clamp(Vector2(40, 54), Vector2(600, 316))
			for step: Vector2 in [next, Vector2(next.x, player_pos.y), Vector2(player_pos.x, next.y)]:
				if step != player_pos and not _is_blocked(step):  # encostado, desliza
					if wing != null:
						wing.seat = {}
					player_pos = step
					break
		if Input.is_action_just_pressed("attack") and nearby().get("id", "") == "boneco":
			interact()
		var target := nearby()
		_note_left -= delta
		room.text = room_text()
		if hint and _note_left <= 0.0:
			hint.text = ("%s: " % Shortcuts.label("interact") if Shortcuts.visible() else "") + str(target.get("name", "")) if not target.is_empty() else friend_line()
	if wing != null:
		wing.tick(delta)
	else:
		friends.tick(delta, player_pos)
		_redress_guests()
	_meet_guests(true)
	queue_redraw()


func _is_blocked(point: Vector2) -> bool:
	if wing != null:
		return wing.blocked(point)
	var feet := Rect2(point + FEET.position, FEET.size)
	return feet.intersects(PORTAL_BASE) \
		or STATIONS.any(func(s: Dictionary) -> bool: return feet.intersects(Rect2(s.pos + STATION_BASE.position, STATION_BASE.size))) \
		or (friends.blocks(point) and not friends.blocks(player_pos))  # encostado num amigo, dá para se afastar


## Quem está na sala trocou de roupa no Ateliê.
func _redress_guests() -> void:
	for guest: Dictionary in guests:
		var identity: Dictionary = _character().sheet(guest.pid).get("identity", {})
		if not identity.is_empty() and identity.get("casual") != guest.casual:
			guest.casual = identity.get("casual")
			guest.art = CharacterComposer.base_sheet(identity)


## Quem está na sala com o jogador aparece no salão, cada um no seu lugar. `arrives`:
## sai do portal; sem isso, já estava aqui. Quando o anfitrião atravessa para a vila,
## todos somem.
func _meet_guests(arrives: bool) -> void:
	var here: Array = _network.friends().filter(func(pid: String) -> bool: return _character().has_character(pid)) \
		if ModuleRegistry.get_module("world").map == null else []
	guests = guests.filter(func(g: Dictionary) -> bool: return g.pid in here)
	for pid: String in here:
		if guests.any(func(g: Dictionary) -> bool: return g.pid == pid):
			continue
		var free := range(GUEST_SPOTS.size()).filter(func(n: int) -> bool: return not guests.any(func(g: Dictionary) -> bool: return g.spot == n))
		if free.is_empty():
			return
		var identity: Dictionary = _character().sheet(pid).identity
		guests.append({"pid": pid, "spot": free[0], "art": CharacterComposer.base_sheet(identity), "casual": identity.get("casual"),
			"name": str(identity.name), "since": elapsed if arrives else elapsed - ARRIVE_S})
		if arrives:
			touch_sounds.touch("segredo")
			if hint != null:
				hint.text = "%s chegou pelo portal!" % identity.name
				_note_left = 3.0


func go_to_wing(id: String) -> void:
	var from := "" if wing == null else wing.id
	wing = LobbyWing.open(id) if id != "" else null
	player_pos = LobbyWing.START if wing != null else LobbyWing.door_of(DataRegistry.get_def("lobby_wings", from)) + Vector2(0, 16)
	facing = 1 if wing != null else 0
	touch_sounds.touch("porta")
	_dress_lobby()


func nearby() -> Dictionary:
	if wing != null:
		return wing.nearby(player_pos)
	var door := LobbyWing.door_near(player_pos)
	if not door.is_empty():
		return {"id": "ala", "name": door.name, "wing": door.id}
	if player_pos.distance_to(PORTAL_POS) < 42:
		return {"id":"portal", "name":"Portal para a vila"}
	for s in STATIONS:
		if player_pos.distance_to(s.pos) < 38:
			return s
	return {}


## Fala do amigo mais próximo, ou a dica padrão.
func friend_line() -> String:
	if wing != null:
		return wing.training_text() if wing.hits > 0 else "Ande até uma peça ou volte pela porta."
	var friend := friends.near(player_pos)
	if not friend.is_empty():
		return friend.def.lines[friend.line]
	return "Ande até uma estação ou ao portal."


func interact() -> void:
	if not lobby or popup != null or menu != null:
		return
	var target := nearby()
	if target.is_empty():
		return
	if target.id == "portal":
		enter_portal()
		return
	if target.id == "ala" or target.id == "saida":
		go_to_wing(target.get("wing", ""))
		return
	if _use_wing(target):
		return
	popup = ColorRect.new()
	(popup as ColorRect).color = Color(0.08, 0.05, 0.12, 0.92)
	popup.size = Vector2(640, 360)
	root.add_child(popup)
	if target.id == "personagem":
		show_sheet()
		return
	if target.id == "forja" or target.id == "suporte":
		show_weapons()
		return
	var page: PagePanel
	if target.id == "conquistas":
		page = ArcadeBoard.create("Conquistas")
	elif LobbyExhibit.TITLES.has(target.id):
		page = LobbyExhibit.create(target.id)
	else:
		page = QuestsPanel.new() if target.id == "missoes" else InventoryPanel.new()
	if target.id in ["bau", "alquimia"]:
		page.set("tab", "ingredientes" if target.id == "bau" else "selos")
	page.closed.connect(close_popup)
	popup.add_child(page)


## Peças da ala que não abrem tela. Retorna true se já resolveu.
func _use_wing(target: Dictionary) -> bool:
	match target.id:
		"boneco":
			if wing.strike(target.piece) > 0.0:
				touch_sounds.touch("placa")
				hint.text = wing.training_text()
				_note_left = 2.0
		"banco":
			if wing.seat.is_empty():
				wing.seat = target.piece
				player_pos = LobbyWing.at(target.piece) + Vector2(0, -8)
				facing = 0
				touch_sounds.touch("banco")
			else:
				_stand()
		"mesa":
			hint.text = "%s no salão com você." % ExitRules.listing(guests.map(func(g: Dictionary) -> String: return g.name)) if not guests.is_empty() else "Cadeira guardada para o amigo que entrar pela sala."
			_note_left = 3.0
		"casinha":
			hint.text = "%d no pátio. Os cuidados ficam na Casa dos Companheiros." % wing.pets.size() if not wing.pets.is_empty() \
				else "Vazia. A Nalva, na vila, conhece quem quer morar aqui."
			_note_left = 3.0
		_:
			return false
	return true


## Sai do banco para o chão livre na frente dele.
func _stand() -> void:
	player_pos = LobbyWing.at(wing.seat) + Vector2(0, LobbyWing.BODY + 2)
	wing.seat = {}


## O amigo só atravessa depois do anfitrião, que é quem abre o mundo.
func enter_portal() -> void:
	if GameSession.is_authority():
		Transitions.run(LoadingJobs.to_world(self, ModuleRegistry.get_module("transport").start_region(GameSession.local_player_id)))
		return
	var world := ModuleRegistry.get_module("world")
	if world.map == null:
		hint.text = "Espere o anfitrião atravessar o portal."
		_note_left = 2.0
		return
	Transitions.run(LoadingJobs.to_world(self, world.map.region_id, world.map).merged(
		{"valid": func() -> bool: return world.map != null}))


func close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		if ceremony != null and not ceremony.at_result():
			ceremony.skip()
		elif ceremony != null:
			show_origin(true)
		elif record != null and record.close_window():
			pass
		elif panel is PagePanel:
			(panel as PagePanel).close()
		elif popup:
			close_popup()
		elif lobby:
			if event.is_action_pressed("menu"):
				open_menu()
		elif framed:
			show_title()
		else:
			quit_game()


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
	var tint := Color(wing.def.tint) if wing != null else Color.WHITE
	for y in 23:
		for x in 40:
			var variant := 0
			if (x * 7 + y * 11) % 13 == 0:
				variant = 1 + (x + y) % 2
			draw_texture(FLOORS[variant], Vector2(x * 16, y * 16), tint)
	for x in 40:
		for y in 3:
			draw_texture(WALL, Vector2(x * 16, y * 16), tint)
	draw_line(Vector2(0, 48), Vector2(640, 48), Color("d5a451"), 2)
	if wing != null:
		wing.draw(self, player_pos.y, false)
		_draw_hero()
		wing.draw(self, player_pos.y, true)
		return
	for x in [216, 408]:
		draw_texture(BANNER, Vector2(x, 8))
	LobbyWing.draw_doors(self)
	var pf := int(elapsed * 6) % 4
	draw_texture_rect_region(PORTAL, Rect2(PORTAL_POS - Vector2(36, 36), Vector2(72,72)),
		Rect2(pf * 48, 0, 48, 48))
	_draw_stations(false)
	friends.draw(self, player_pos.y, false, FONT)
	_draw_guests(false)
	_draw_hero()
	_draw_stations(true)
	friends.draw(self, player_pos.y, true, FONT)
	_draw_guests(true)


## Quem passa por trás de uma estação fica escondido por ela.
func _draw_stations(in_front: bool) -> void:
	for s in STATIONS:
		if (s.pos.y + STATION_BASE.end.y > player_pos.y + FEET.end.y) == in_front:
			draw_texture_rect(s.tex, Rect2(s.pos - Vector2(24, 24), Vector2(48, 48)), false)


func _dress_hero(identity: Dictionary) -> void:
	hero = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity), true)


func _draw_hero() -> void:
	var clip := ("walk_" if moving else "idle_") + CharacterSpriteBuilder.DIRECTIONS[facing]
	var frame := int(elapsed * hero.get_animation_speed(clip)) % hero.get_frame_count(clip)
	draw_texture_rect(hero.get_frame_texture(clip, frame), Rect2(player_pos - Vector2(16, 16), Vector2(32, 32)), false)


## Os outros jogadores: o portal brilha, cada um surge e anda até o lugar dele.
func _draw_guests(in_front: bool) -> void:
	for guest: Dictionary in guests:
		_draw_guest(guest, in_front)


func _draw_guest(guest: Dictionary, in_front: bool) -> void:
	var time: float = elapsed - guest.since
	var walked := clampf((time - FLASH_S) / (ARRIVE_S - FLASH_S), 0.0, 1.0)
	var at := (PORTAL_POS + Vector2(0, 20)).lerp(GUEST_SPOTS[guest.spot], walked)
	if (at.y > player_pos.y) != in_front:
		return
	if time < FLASH_S * 2.0:
		var glow := 1.0 - time / (FLASH_S * 2.0)
		for ring in 3:
			draw_arc(PORTAL_POS, 20.0 + 26.0 * (1.0 - glow) + ring * 7.0, 0.0, TAU, 40, Color(0.75, 0.6, 1.0, glow * (0.8 - ring * 0.2)), 3.0)
	var col := (int(elapsed * 8) % 4) + 2 if walked > 0.0 and walked < 1.0 else int(elapsed * 2) % 2
	draw_texture_rect_region(guest.art, Rect2(at - Vector2(16, 16), Vector2(32, 32)), Rect2(col * 16, 0, 16, 16),
		Color(1, 1, 1, clampf(time / FLASH_S, 0.0, 1.0)))
	var wide := FONT.get_string_size(guest.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(FONT, at + Vector2(-wide / 2.0, -19), guest.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffcb54"))
