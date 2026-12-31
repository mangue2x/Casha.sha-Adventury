extends Node2D
## Módulo 09 — cena de exploração (vila e arredores): desenha o mapa, envia a
## direção do jogador ao host, mostra conversas e o estado do combate.
## Nenhuma regra de jogo fica aqui.

const EDGE: Array[Vector2] = [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]
const HOME := "casa_zefinha"  # onde a abertura termina
const STAGE_ERRORS := {"ally_down": "Levante seu amigo antes de começar.", "busy": "Resolva antes a expedição proposta."}
const BRAWL_AREA := Rect2i(13, 11, 7, 4)  # a roda no campo de treino, em células
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const PORTAL := preload("res://assets/lobby/portal.png")
const MINIMAP := preload("res://scenes/world/minimapa.tscn")
const TERRAIN := {"grama": 0, "terra": 1, "agua": 2, "areia": 3, "pedra": 4}
## Ordem dos bits igual à dos manifestos em assets/tilesets.
const NEIGHBORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

const EXIT_LABELS := {"salao": "Voltar ao salão", "arredores": "Sair para os arredores", "vila": "Voltar para a vila",
	"masmorra": "Entrar nas ruínas", "atalho": "Sair das ruínas", "descer": "Descer a escada",
	"retorno": "Voltar para a vila"}
const AREA_NAMES := {"arredores": "Arredores de ", "masmorra": "Ruínas de "}
const FOUNTAIN := preload("res://assets/masmorras/comum/fonte.png")
const CRATE := preload("res://assets/masmorras/comum/caixa.png")  # inteira e rachada
const FEATURE_ART := {"bau": "res://assets/lobby/bau.png", "fonte": "res://assets/lobby/alquimia.png",
	"moto": "res://assets/bora_bora/npcs/moto.png",
	"bau_trancado": "res://assets/masmorras/comum/bau_chefe.png",
	"altar": "res://assets/masmorras/comum/altar.png"}
const WALL := preload("res://assets/lobby/parede.png")
const PENTAGRAM := preload("res://assets/dominios/taroba/missao/pentagrama.png")
const BADGE_READER := preload("res://assets/dominios/clt/leitor_cracha.png")
const BADGE_DONE := preload("res://assets/dominios/clt/leitor_cracha_aceito.png")
const DRINK_ERRORS := {"no_drink": "Espaço vazio. Procure bebida em barris, caixotes e isopores.", "cooldown": "Esse selo ainda está voltando.", "empty": "Selo sem carga. Carregue mais na bolsa.", "unknown_seal": "Selo desconhecido. Ele continua guardado.",
	"too_many_effects": "Só dois selos por vez."}
const OBJECTIVE_WIDTH := 250.0
const CARD_WIDEST := 248.0
const CARD := Vector2(200, 270)  # cartão de uma perk; três cabem em 640x360
const FISH_ERRORS := {"no_rod": "Falta uma vara. O Pescador, no píer, sabe disso.", "busy": "Já tem gente pescando aqui."}
const WATER_SOUND := preload("res://assets/audio/cachoeira.wav")
const WATER_REACH := 420.0  # pixels
## Peças que acendem: centro da luz, cor e alcance.
const PIECE_LIGHTS := {"cogumelo": [Vector2(20, 12), Color("e07bff"), 34.0], "cristal": [Vector2(16, 16), Color("b98cff"), 44.0],
	"fogueira": [Vector2(22, 20), Color("ff9a4a"), 72.0]}
const FACING_PULL := 8.0   # quanto quem está à frente ganha de quem está ao lado, em pixels
const KEEP_PULL := 5.0     # o alvo já escolhido não troca por uma diferença pequena
const CALM_TIME := 0.35    # espera até o botão Atacar virar Usar
const ENEMY_NEAR := 96.0   # inimigo a esta distância mantém o botão em Atacar
const PICK_ERRORS := {"level_too_low": "Você ainda não tem nível para essa arma.", "in_forge": "A arma que daria lugar a esta está na forja.",
	"sword_out": "Com a Espada do Inferno na mão não dá para trocar."}
const SHOP_ERRORS := {"not_enough_items": "Faltam itens.", "full": "Sua bolsa não cabe mais disso.",
	"too_far": "Chegue mais perto do balcão.", "not_bought_here": "Isso não se vende aqui."}
const TRIP_ERRORS := {"host_only": "Quem escolhe o destino é o anfitrião.", "too_far": "Chegue mais perto do ônibus.",
	"busy": "Ainda falta gente responder.", "not_enough_coins": "Faltam moedas para a passagem.", "down": "Levante seu aliado antes de embarcar."}
const EXPEDITION_ERRORS := {"host_only": "Quem escolhe a expedição é o anfitrião.", "busy": "Ainda falta gente responder.",
	"too_far": "Chegue mais perto das ruínas.", "down": "Levante seu aliado antes de entrar."}
const DRIVER_CALL := 7.0  # segundos entre um chamado e outro de Seu Silvestre
const RARITY_NAMES := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário"}
const LIFE_RED := Color("e2405a")
const VILLAGE_ART := "res://assets/vila/%s.png"
const LAKE := preload("res://assets/vila/pesca/lago.png")
## Peças com mais de um quadro: [quadros, quadros por segundo]. Sem velocidade, o
## quadro é escolhido pelo mapa.
const SHEETS := {"ferraria": [4, 6], "laboratorio": [4, 6], "lanterna": [2, 3], "detalhes": [7, 0], "cerca": [4, 0],
	"poco": [2, 0], "cajueiro": [2, 0], "acaizeiro": [2, 0],
	"horta": [4, 0], "boneco_treino": [2, 0], "pesca/plantas_lago": [4, 0]}
## Fumaça das chaminés, a partir do canto superior esquerdo da construção.
const SMOKE := {"casa_zefinha": Vector2(44, -10), "mercado": Vector2(8, -10)}
const DUMMY_RANGE := WeaponMoves.DUMMY_RANGE
## Missões que se anunciam quando o nível delas chega.
const DOMAIN_CALL := "Nível 30! Fale com o Mestre das Expansões, na praça."
const LESSONS := {"tapa_mulesta": "Nível 20! Fale com Vó Mulesta, na praça.",
	"feijao_farinha": DOMAIN_CALL, "vou_contar": DOMAIN_CALL, "inferno_baiano": DOMAIN_CALL}
const FISH_CYCLE := 9.0   # segundos entre uma sombra de peixe e outra
const FISH_SWIM := 4.0    # segundos em que ela fica visível
const TAP_RADIUS := 18.0  # distância do toque até a criatura, no mundo
const RESULTS_TIME := 8.0  # em dupla, o resultado fecha sozinho
const QUIET_TIME := 0.15   # depois de fechar uma tela: o B do controle também é a esquiva
const PARTICLES := "particulas"
## Tudo o que segura os comandos: variável da tela -> motivo.
const PANELS := {"inventory": "INVENTORY", "dialogue": "DIALOGUE", "defeat_panel": "DEFEAT", "offer_panel": "OFFER",
	"map_panel": "MAP", "menu": "PAUSE", "results_panel": "RESULTS", "_tour": "CUTSCENE"}
const HELP_AGAIN := 0.4    # com o botão ainda apertado, a reanimação interrompida recomeça

var _access := ""  # expedição escolhida num acesso da vila, até o grupo chegar às ruínas
var _falls: Array[Vector2] = []  # pés das cachoeiras do mapa
var _water: AudioStreamPlayer = null
var _lesson: MonkeyLesson = null
var _people := {}          # ponto de data/spots.json -> AnimatedSprite2D de quem está nele
var _bell_asked := false   # já pedi para ouvir o sino nesta visita
var _bell: GameModule = ModuleRegistry.get_module("bell")
## Golpes que tremem a câmera, em pixels.
const SHAKES := {"slam": 2.0, "guard_break": 2.0}
const HIT_SHAKES := [0.0, 1.0, 2.0]   # por peso do golpe do jogador
const HOLD_CHARGE := 0.22             # no modo manual, segurar além disto carrega
const SLOW_SCALE := 0.35              # câmera lenta da esquiva perfeita
const SLOW_TIME := 0.12
const NOTES_MAX := 3
const NOTE_WIDTH := 310.0  # os avisos ficam embaixo, entre o canto e os botões
const NOTE_SIZES := {8: MenuKit.SMALL, 16: MenuKit.MEDIUM, 24: 16}  # "toast_size" -> letra

var dialogue: Control = null
var defeat_panel: Control = null
var inventory: PagePanel = null
var residents := ResidentWalk.new()
var touch_sounds := TouchSounds.new()
var people := {}  # id do morador -> sprite dele no mapa
var offer_panel: Control = null
var _pick: PowerPick = null  # as cartas dos Dois Bolsos
var map_panel: MapPanel = null
var minimap: Minimap
var menu: GameMenu = null
var results_panel: InterruptedPanel = null

var _world: GameModule = ModuleRegistry.get_module("world")
var _pid: String = GameSession.local_player_id
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _scrap_view
var _missile_view
var _stage_view: StageView = null  # só na luta de uma missão pessoal
var _inferno_view
var _crayon_view
var _office_view
var _smoke_view: RealmView
var _drop_view: RealmView
var _wild_view
var _judgment_view
var _plague_view
var _domain_scene: DomainScene
var _domain_hud := preload("res://scripts/ui/scrap_hud.gd").new()
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _fishing: GameModule = ModuleRegistry.get_module("fishing")
var _fishing_view: FishingView
var _downed_view: DownedView
var _downed_hud := DownedHud.new()
var _fishing_phase := ""
var _stage: Node2D
var _drawn_map: VillageMap
var _view: CombatView
var _marker: Sprite2D
var _quest_marks: QuestMarks   # sinais de missão e a seta até a atual
var _aim: TargetMark           # desenho sobre o que o botão de usar vai pegar
var _peace := false            # na vila, longe do boneco de treino: some o que só serve para lutar
var _aimed := ""               # porta ou morador escolhido no quadro anterior
var _quick: TouchScreenButton  # usar no meio da briga, sem tirar o Atacar do lugar
var _objects: Node2D
var _player: PlayerView
var _friends: Dictionary = {}  # player_id -> PlayerView
var _link_lost := false
var _leaving := false
var _pause_due := false  # o jogo saiu da tela e a pausa ainda não apareceu
var _muted := false      # espera soltar tudo antes de voltar a atacar
var _entered := false
var _resumed := false  # já olhou se o personagem estava numa casa
var _asked_class := false
var _brawl: BrawlView = null  # a briga da abertura
var _asked := false  # já avisou o anfitrião que terminou de carregar
var _ground: Node2D       # chão da expedição, refeito quando uma sala secreta abre
var _found := 0           # salas abertas no chão desenhado
var _boss_bar: BossBar
var _goal_bar := RoomGoalBar.new()
var _training_hud := TrainingHud.new()
var _wave_hud := WaveHud.new()
var _goal_view: RoomGoalView
var _boss_speech := BossSpeech.new()
var _room := -1      # sala da masmorra em que o jogador está
var _camera := Camera2D.new()
var _room_camera := RoomCamera.new()
var _pointers := RoomPointers.new()
var _portals: Array[Sprite2D] = []
var _drawn_exits := 0
var _festa: FestaView = null  # só na festa do Entrosa
var _salao: SalaoView = null  # só no Salão do Comandante
var _animated: Array[Array] = []  # [Sprite2D, quadros, quadros por segundo]
var _buildings: Array[Sprite2D] = []
var _dummies: Dictionary = {}     # Sprite2D -> segundos do golpe
var _sparks: Sprite2D
var _fish: Sprite2D
var _fish_runs: Array[Array] = []  # trechos de água livre: [célula, comprimento]
var _hud := CanvasLayer.new()
var _stick := TouchStick.new()
var _touch := Node2D.new()
var _hint: Label
var _hurt := HurtOverlay.new()
var _shake := 0.0
var _key_tags: Array[Label] = []  # tecla de cada botão, no computador
var _info: Label
var _hearts: HeartsBar
var _shields: HeartsBar
var _ails: Label  # queimadura, veneno e asfixia, e como sair
var _alcoholism_bar: TextureProgressBar
var _alcoholism: Label
var _xp_bar := XpBar.new()
var _swap: TouchScreenButton
var _swap_icon: Sprite2D
var _swap_sign: Sprite2D  # setas de troca no botão Arma, quando há duas para alternar
var _action: TouchScreenButton  # Atacar, que vira Usar perto de algo para usar
var _calm := 0.0          # há quanto tempo dá para usar algo sem briga por perto
var _swap_held := -1.0   # há quanto tempo o botão Arma está apertado; -1 solto
var _potion_buttons: Array[TouchScreenButton] = []
var _drinks := Panel.new()   # a ilhinha das bebidas escolhidas
var _drinks_pad: TouchScreenButton
var _bag: TouchScreenButton
var _menu_pad: TouchScreenButton
## Botões de ação do canto direito: [botão, distância do canto]. Tamanho, posição
## e transparência vêm das configurações; um botão novo só precisa de uma linha.
var _pads: Array[Array] = []
var _charge_pad: TouchScreenButton  # carrega o golpe; some onde segurar Atacar já carrega
var _quiet := 0.0
var _skills: TouchScreenButton
var _known_points := -1
var _power: TouchScreenButton
var _power_face: Sprite2D
var _power_id := "-"          # especial desenhado no botão
var _reward_card: QuestRewardCard
var _bag_tip: Label
var _tech: TouchScreenButton
var _skill: TouchScreenButton
var _skill_icon: Sprite2D
var _wear: ColorRect
var _transport: GameModule = ModuleRegistry.get_module("transport")
var _story: GameModule = ModuleRegistry.get_module("prologue")
var _ballot_seen := ""  # votação de caminho já mostrada, com o estado
var _proposal_seen := ""  # proposta de expedição já mostrada, com o estado
var _result: Dictionary = {}  # resultado que ainda espera a tela ficar livre
var _synergies: Array = []  # avisos de sinergia esperando a vez
var _synergy: SynergyPopup
var _insignias: Variant = null  # {id: nível} já vistas; null antes da primeira conferência
var _told_lessons: Array = []  # lições já anunciadas nesta sessão
var _trip_seen := ""      # convite ou viagem já mostrado, com o estado
var _trip_played := 0     # última viagem já animada
var _tour: RegionTour = null
var _tour_due := ""       # região nova, que falta apresentar
var _driver: AnimatedSprite2D
var _deals: PlayerTrade = ModuleRegistry.get_module("forge").deals
var _deal_seen := ""
var _sent_attack := false
var _mouse_attack := false  # segurando o clique numa criatura
var _mouse_before := false
var _attack_time := 0.0    # há quanto tempo o ataque está apertado
var _charging := false     # a carga foi pedida e ainda não foi solta
var _charge_ask := 0.0     # espera antes de pedir a carga outra vez
var _brega := BregaFunk.new()
var _sky: GameModule = ModuleRegistry.get_module("sky")
var _sky_view: SkyView
var _effects: Label
var _toast: Label
var _toast_left := 0.0
var _weapon_card := WeaponCard.new()
var _offered := {}          # a arma no chão que o cartão mostra
var _warned_drop := false   # já disse que a arma largada se perde
var _note_from := 0.0       # faixa livre dos avisos, no pé da tela
var _note_to := NOTE_WIDTH
var _notes: Array[Dictionary] = []  # avisos na caixa: {text, count, left}
var _back := Callable()             # o que Voltar faz na conversa aberta
var _known_weapons := {}  # instance_id -> true; vazio até a primeira conferência
var _plants: Dictionary = {}  # célula -> Sprite2D
var _companions: GameModule = ModuleRegistry.get_module("companions")
var _pets: GameModule = ModuleRegistry.get_module("pets")
var _pet_nodes: Dictionary = {}  # player_id -> PetView
var _pet_pad: TouchScreenButton
var _scenery: GameModule = ModuleRegistry.get_module("scenery")
var _arcade: GameModule = ModuleRegistry.get_module("arcade")
var _spot_nodes: Dictionary = {}  # ponto de data/spots.json -> Sprite2D
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _network: GameModule = ModuleRegistry.get_module("network")
var _crates: Dictionary = {}    # célula -> Sprite2D da caixa
var _gates: Dictionary = {}     # célula -> Sprite2D da passagem fechada
var _features: Dictionary = {}  # célula -> Sprite2D
var _follower_nodes: Dictionary = {}  # player_id -> Sprite2D
var _objective: Label
var _rumor_states := {}  # rumor -> estado, para avisar quando muda
var _masks: Dictionary = {}
var _sent_dir := Vector2.ZERO
var _sent_run := false
var _time := 0.0
var _sent_help := false
var _help_at := 0.0
var _fallen := false
var _offer_note: Label
var _offer_shown: Array = []  # as opções desenhadas: outra oferta redesenha
var _purse: CoinPurse
var _offer_votes: Array[Label] = []


## Numa troca com tela de carregamento, o Transitions chama os passos, um por
## quadro. Fora dela, a cena se monta de uma vez.
func _ready() -> void:
	AppLife.left.connect(_drop_commands)
	AppLife.suspended.connect(_on_suspended)
	AppLife.returned.connect(_on_returned)
	InventoryPanel.remember()
	if not Transitions.staging:
		_call_all(LoadingJobs.VILLAGE_ENTRY)


func _call_all(steps: Array) -> void:
	for step: Variant in steps:
		call(step[0] if step is Array else step)


func enter_world() -> void:
	_entered = true
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var campaign: Dictionary = ModuleRegistry.get_module("save").campaign
	if GameSession.is_authority():  # o amigo já recebeu o mapa do anfitrião
		_world.enter_village(_pid, _transport.start_region(_pid), int(campaign.seed))
		if _story.step(_pid) == "roda":
			_combat.training.open_story(_pid, _story.RIVAL, BRAWL_AREA)
	_trip_played = _transport.trip.get("id", 0)
	EventBus.toast_requested.connect(toast)
	_camera.zoom = Vector2(2, 2)
	_camera.limit_left = 0
	_camera.limit_top = 0
	add_child(_camera)
	_camera.make_current()
	add_child(PlazaBand.create(self))
	add_child(touch_sounds)
	add_child(BarMusic.create(self))
	_combat.tick(0.0)


func build_interface() -> void:
	_build_hud()
	DevGate.attach(self)
	get_viewport().size_changed.connect(_layout_touch)
	Settings.changed.connect(func(_key: String) -> void: _apply_settings())
	_apply_settings()


## Monta o cenário do mapa atual de uma vez, sem tela de carregamento.
func _build_stage() -> void:
	_call_all(LoadingJobs.STAGE)


## O grupo mudou de área: a tela de carregamento cobre a montagem da nova.
func _change_area() -> void:
	_drawn_map = _world.map
	_boss_speech.reset()
	_lesson = null  # os macacos ficaram no mapa antigo
	_end_tour()
	_close_dialogue()  # quem conversava pode ter mudado de mapa com o grupo
	_close_menu()
	_combat.tick(0.0)  # o combate já sai do mapa antigo
	var job := LoadingJobs.to_area(self, _world.map)
	var trip: Dictionary = _transport.trip
	if trip.get("state", "") == "viajando" and trip.id != _trip_played and _pid in trip.riders and trip.region == _world.map.region_id:
		_trip_played = trip.id
		job["cover"] = TravelView.create(trip, _pid)
		_tour_due = trip.to if _pid in trip.fresh else ""
	Transitions.run(job)


func clear_stage() -> void:
	_asked = false
	_room = -1
	if _stage != null:
		_stage.free()
	_drawn_map = _world.map
	_drawn_exits = _world.map.exits.size()
	_camera.limit_right = _world.map.size.x * VillageMap.TILE
	_camera.limit_bottom = _world.map.size.y * VillageMap.TILE
	_stage = Node2D.new()
	add_child(_stage)


func finish_stage() -> void:
	if _sky_view != null:
		_sky_view.arrive()
	var ground := Node2D.new()
	_stage.add_child(ground)
	_stage.move_child(ground, _objects.get_index())
	_view = CombatView.new()
	_view.ground = ground
	_scrap_view = preload("res://scripts/ui/scrap_view.gd").new()
	_scrap_view.install(ground, _combat.domain)
	_stage.add_child(_scrap_view)
	_inferno_view = preload("res://scripts/ui/inferno_view.gd").new()
	_inferno_view.install(ground, _objects, _combat)
	_stage.add_child(_inferno_view)
	_crayon_view = preload("res://scripts/ui/crayon_view.gd").new()
	_crayon_view.install(ground, _objects, _combat)
	_stage.add_child(_crayon_view)
	_office_view = preload("res://scripts/ui/office_view.gd").new()
	_office_view.install(ground, _combat)
	_stage.add_child(_office_view)
	_smoke_view = preload("res://scripts/ui/smoke_view.gd").new()
	_drop_view = preload("res://scripts/ui/drop_view.gd").new()
	for view: RealmView in [_smoke_view, _drop_view]:
		view.install(ground, _objects, _combat)
		_stage.add_child(view)
	_wild_view = preload("res://scripts/ui/wild_view.gd").new()
	_wild_view.install(ground, _objects, _combat)
	_stage.add_child(_wild_view)
	_judgment_view = preload("res://scripts/ui/judgment_view.gd").new()
	_judgment_view.install(ground, _objects, _combat)
	_stage.add_child(_judgment_view)
	_plague_view = preload("res://scripts/ui/plague_view.gd").new()
	_plague_view.install(ground, _objects, _combat)
	_stage.add_child(_plague_view)
	_domain_scene = DomainScene.new()
	_domain_scene.install(_combat, [_scrap_view, _inferno_view, _crayon_view, _office_view, _wild_view, _judgment_view,
		_plague_view, _smoke_view, _drop_view])
	_stage.add_child(_domain_scene)
	_view.bodies = _objects
	_stage.add_child(_view)
	_missile_view = preload("res://scripts/ui/missile_view.gd").new()
	_stage.add_child(_missile_view)
	_stage_view = null
	if _combat.training.stage.on():
		_stage_view = StageView.new()
		_stage.add_child(_stage_view)
		_stage_view.install(ground, _objects)
	_goal_view = RoomGoalView.new()
	_goal_view.install(ground)
	_stage.add_child(_goal_view)
	_downed_view = DownedView.new()
	_downed_view.ground = ground
	_downed_view.sounds = _view.sounds
	_stage.add_child(_downed_view)
	_fishing_view = FishingView.new()
	_fishing_view.bodies = _objects
	_stage.add_child(_fishing_view)


## Última etapa da troca para a casa da Tia Branca: a pessoa já está na cama, com
## ela ao lado, quando a imagem aparece.
func wake_up() -> void:
	_resumed = true
	_world.actor(_pid).position = VillageMap.center_of(_world.map.places[HOME])
	_enter_home(true)
	_draw_player()


## A casa durante a abertura. Sair dela, por qualquer porta, abre a escolha de classe.
func _enter_home(in_bed := false) -> void:
	var room := RoomPanel.create(HOME)
	_open_page(room)
	if inventory != room:
		return
	room.closed.connect(_ask_class)
	if in_bed:
		room.wake_up(not _story.state(_pid).get("woke", false))
		GameSession.request("prologue.wake")


func _ask_class() -> void:
	if _leaving or _story.step(_pid) != "casa":
		return
	var panel := StoryClassPanel.new()
	_open_page(panel)
	panel.chosen.connect(func(id: String) -> void: toast("Agora você é %s." % CombatClasses.def(id).name))
	panel.closed.connect(func() -> void:
		if _leaving:
			return
		if _story.step(_pid) == "casa":
			_enter_home()
		else:  # a primeira coisa que se vê ao sair: gosmas na praça
			GameSession.request("quests.alarm"))


## A briga acabou ou foi pulada: o grupo entra no bar andando.
func _end_brawl() -> void:
	if _leaving or Transitions.busy:
		return
	_leaving = true
	Transitions.run(LoadingJobs.to_prologue(self, [_story.leave_brawl]))


func _run_brawl(delta: float) -> void:
	_brawl.refresh(delta, _is_busy())
	_camera.position = _brawl.middle()
	_camera.zoom = Vector2(2, 2)
	minimap.hide()
	for pad in [_bag, _skills, _pet_pad, _swap, _power, _tech, _skill, _charge_pad, _drinks, _drinks_pad] + _potion_buttons:
		pad.hide()  # aqui só se anda, bate e esquiva
	if _brawl.is_won() and not _is_busy():
		_open_page(_brawl.closing_talk())


func check_spawn() -> void:
	if GameSession.is_authority():
		_world.check_spawns()


## Avisa o anfitrião que esta área está pronta. O jogo só recomeça quando todos
## chegarem; até lá retorna false.
func arrive() -> bool:
	if not _asked:
		_asked = true
		GameSession.request("world.enter", {"area": _world.map.area, "seed": _world.map_seed})
	if _world.actor(_pid).is_empty() or _world.waiting():
		return false
	_stick.release()
	_sent_dir = Vector2.ZERO  # o mundo novo começa com todos parados
	_sent_run = false
	_view.refresh(0.0)
	_draw_player()
	_draw_hud()
	return true


## O Transitions pergunta antes de cada passo da troca.
func load_valid() -> bool:
	return not _entered or (_world.map != null and (_drawn_map == null or _drawn_map == _world.map))


## A troca parou no meio: o mapa mudou de novo, a conexão caiu ou algo travou.
func load_failed() -> void:
	if _leaving:
		get_tree().change_scene_to_file(LoadingJobs.LOBBY)
	elif load_valid() and GameSession.is_authority():
		_build_stage()
	elif load_valid():
		_network.close("O anfitrião não respondeu.", true)
		return_to_lobby()
	elif _world.map == null:
		return_to_lobby()
	else:
		_change_area()


## true enquanto uma troca acontece ou alguém do grupo ainda carrega. O mundo
## fica parado, mas a rede continua.
func _on_hold(delta: float) -> bool:
	if not Transitions.busy and not _leaving:
		if _world.map == null:  # o anfitrião fechou a exploração ou a conexão caiu
			return_to_lobby()
		elif _world.map != _drawn_map and results_panel == null:
			if (_drawn_map is DungeonMap or _world.interrupted.has("defeat")) and not _world.interrupted.is_empty():
				_show_results()
			else:
				_change_area()
	if not (Transitions.busy or _leaving or _world.waiting()):
		return false
	if _world.map != null:
		_combat.events.clear()
		_network.tick(delta)
		_world.wait_friends(delta)
	return true


## A expedição foi abandonada pelo menu, ou o grupo todo caiu. O mundo espera o jogador ler o resultado
## antes da viagem para a vila.
func _show_results() -> void:
	_close_dialogue()
	_close_map()
	_close_menu()
	_hint.text = ""
	_combat.tick(0.0)  # o combate já sai da masmorra, e as perks se vão
	var limit := 0.0 if GameSession.mode == GameSession.Mode.SOLO else RESULTS_TIME
	results_panel = DefeatPanel.open(_world.interrupted, limit * 2.0) if _world.interrupted.has("defeat") \
		else InterruptedPanel.create(_world.interrupted, limit)
	results_panel.closed.connect(func() -> void:
		results_panel.queue_free()
		results_panel = null
		if _world.map != null and not _leaving:
			_change_area())
	_hud.add_child(results_panel)
	_refresh_touch()


## Dano que se vê e se sente: bordas acesas, corpo piscando e a câmera tremendo.
func _feel_hurt(delta: float) -> void:
	var p: Dictionary = _combat.player(_pid)
	for fact: Dictionary in _combat.events:
		if fact.type in SHAKES and Settings.value("screen_shake") and fact.pos.distance_to(_world.actor(_pid).position) < 150.0:
			_shake = maxf(_shake, SHAKES[fact.type])
		if fact.type == "hit" and fact.get("by", "") == _pid and Settings.value("screen_shake") and Settings.value("impact") > 0:
			_shake = maxf(_shake, 4.0 if fact.get("last", false) else HIT_SHAKES[int(fact.get("weight", 0))] + (1.0 if fact.crit else 0.0))
		if fact.type == "perfect":
			_feel_perfect(fact.player)
		if fact.type != "hurt":
			continue
		if fact.player != _pid:
			if _friends.has(fact.player):
				_friends[fact.player].hurt_at = _time
			continue
		_player.hurt_at = _time
		var strength := float(fact.amount) / 4.0
		if Settings.value("flashes"):
			_hurt.hit(strength, fact.shield)
		if Settings.value("screen_shake"):
			_shake = maxf(_shake, lerpf(3.0, 6.0, clampf(strength, 0.0, 1.0)))
	_hurt.refresh(delta, p.get("hp", 0.0) / maxf(1.0, p.get("max_hp", 1)))
	_shake = move_toward(_shake, 0.0, delta * 14.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()


## Esquiva perfeita: silhuetas de quem esquivou e, sozinho, um instante de câmera
## lenta. Em dupla o tempo não muda, porque o anfitrião simula para os dois.
func _feel_perfect(pid: String) -> void:
	var view: PlayerView = _player if pid == _pid else _friends.get(pid)
	if view == null:
		return
	var art := view.sprite_frames.get_frame_texture(view.animation, view.frame)
	for i in 3:
		var ghost := Sprite2D.new()
		ghost.texture = art
		ghost.offset = view.offset
		ghost.flip_h = view.flip_h
		ghost.position = view.position - _world.actor(pid).get("dodge_dir", Vector2.ZERO) * (8.0 + i * 9.0)
		ghost.modulate = Color(0.5, 0.95, 1.4, 0.6 - i * 0.15)
		view.get_parent().add_child(ghost)
		var t := ghost.create_tween()
		t.tween_property(ghost, "modulate:a", 0.0, 0.35)
		t.tween_callback(ghost.queue_free)
	if pid == _pid and Settings.value("slow_motion") and GameSession.mode == GameSession.Mode.SOLO and is_inside_tree():
		Engine.time_scale = SLOW_SCALE
		get_tree().create_timer(SLOW_TIME, true, false, true).timeout.connect(_end_slow)


static func _end_slow() -> void:
	Engine.time_scale = 1.0


## Passar de uma sala da masmorra para outra escurece a tela por um instante.
func _track_room() -> void:
	var dungeon := _world.map as DungeonMap
	if dungeon == null:
		return
	var cell := VillageMap.cell_of(_world.actor(_pid).get("position", Vector2.ZERO))
	for i in dungeon.rooms.size():
		if i != _room and dungeon.rooms[i].rect.has_point(cell):
			if _room >= 0:
				Transitions.blink()
			_room = i
			return


func _exit_tree() -> void:
	_end_slow()
	if not GameSession.is_authority():
		GameSession.request("world.exit")
	elif _world.map != null:
		_world.leave()


## O jogo parou para perguntar se fecha: o aviso não fica pela metade atrás da caixa.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _toast != null:
		_toast.hide()
		if _reward_card != null:
			_reward_card.hide()


## O jogo saiu da tela: nada continua apertado, nem aqui nem no anfitrião. A
## árvore está travada neste momento, então nenhuma tela muda aqui.
func _drop_commands() -> void:
	_mouse_attack = false
	_mouse_before = false
	_attack_time = 0.0
	_swap_held = -1.0
	_muted = true
	if _world.map == null or _world.actor(_pid).is_empty():
		return
	if GameSession.submit_intent("world.input", {"dir": [0.0, 0.0], "run": false}).ok:
		_sent_dir = Vector2.ZERO
		_sent_run = false
	if _sent_attack:
		_sent_attack = not GameSession.submit_intent("combat.attack", {"hold": false}).ok
	if _charging:
		_charging = false
		GameSession.submit_intent("combat.charge", {"hold": false, "cancel": true, "held": 0.0})
	_hold_help({})
	_network.flush()  # o aparelho pode parar antes do próximo quadro


## Sozinho, a partida espera com a tela de pausa. O que já estava aberto fica.
func _on_suspended() -> void:
	_pause_due = GameSession.mode == GameSession.Mode.SOLO and Settings.value("pause_on_leave")
	_pause_if_due()


## No meio de uma troca de tela, a pausa aparece quando ela terminar.
func _pause_if_due() -> void:
	if not _pause_due or _leaving or Transitions.busy or _world.map == null or _world.waiting():
		return
	_pause_due = false
	open_menu(true)


func _on_returned() -> void:
	if _touch.get_child_count() > 0:
		_layout_touch()  # a tela pode ter girado ou mudado de recorte


## Quem está segurando os comandos agora, para o diagnóstico.
func blocks() -> Array[String]:
	var out: Array[String] = []
	for part: String in PANELS:
		if get(part) != null:
			out.append(PANELS[part])
	if Transitions.busy:
		out.append("TRANSITION")
	if AppLife.away:
		out.append("APP_BACKGROUND")
	if _world.waiting():
		out.append("LOADING")
	return out


## Uma tela que não está na árvore não aparece nem responde, mas seguraria os
## comandos para sempre. Cada bloqueio só vale com a tela dele no ar.
func _drop_ghosts() -> void:
	for part: String in PANELS:
		var panel: Variant = get(part)
		if panel == null or (is_instance_valid(panel) and (panel as Node).is_inside_tree()):
			continue
		GameLog.error("ui", "%s segurava os comandos sem estar na tela" % PANELS[part])
		if is_instance_valid(panel):
			(panel as Node).queue_free()
		set(part, null)
		_refresh_touch()


func _process(delta: float) -> void:
	if _reward_card == null:  # a montagem da cena ainda está coberta pelo carregamento
		return
	_time += delta
	_drop_ghosts()
	if _on_hold(delta):
		_reward_card.hide()
		return
	_pause_if_due()
	if not _resumed and _world.map != null:
		_resumed = true
		_resume_room()
	_age_notes(delta)
	_toast.visible = _toast_left > 0.0 and ExitGuard.box == null
	_place_notices()
	_reward_card.tick(delta, get_viewport_rect().size, _is_busy() or _combat.domain.frozen())
	if menu == null or GameSession.mode != GameSession.Mode.SOLO:
		ModuleRegistry.get_module("patrons").tick(delta)  # o salão vive com a página dele aberta
	if (inventory != null or map_panel != null or menu != null) and GameSession.mode == GameSession.Mode.SOLO:
		return  # sozinho, o menu, o inventário e o mapa pausam o jogo
	if (dialogue is ExpeditionPanel or dialogue is DifficultySelection) and GameSession.mode == GameSession.Mode.SOLO:
		return  # sozinho, a escolha da expedição pausa
	_draw_pick(delta)
	if _pick != null and _pick.alone:
		_draw_hud()
		return  # sozinho, os Dois Bolsos também pausam
	_draw_offer()
	if offer_panel != null and GameSession.mode == GameSession.Mode.SOLO:
		_draw_hud()
		return  # sozinho, a escolha também pausa
	_send_input()
	var hold_domain: bool = _combat.domain.frozen()
	if not hold_domain:
		_world.tick(delta)
		_alchemy.tick(delta)
		_fishing.tick(delta)
	_combat.tick(delta)
	if not hold_domain:
		_companions.tick(delta)
		_pets.tick(delta)
		_scenery.tick(delta)
	_transport.tick(delta)
	_sky.tick(delta)
	ModuleRegistry.get_module("bora").tick(delta)
	_network.tick(delta)
	if _world.map != _drawn_map:
		_on_hold(0.0)
		return
	if _world.map.exits.size() != _drawn_exits:
		_build_stage()  # uma saída nova no mesmo mapa
	_track_room()
	_follow_access()
	if _lesson != null:
		_lesson.update(delta, _world.actor(_pid).get("position", Vector2.INF))
	_sound_water()
	residents.refresh(delta, _world.map, people)
	_sky_view.refresh(delta, _world.map, _camera.get_screen_center_position())
	for portal in _portals:
		portal.frame = int(_time * 6) % portal.hframes
	_animate_village(delta)
	_view.refresh(0.0 if hold_domain else delta)
	if _festa != null:
		_festa.refresh(0.0 if hold_domain else delta, _combat, _world)
	if _salao != null:
		_salao.refresh(0.0 if hold_domain else delta, _combat, _world)
	_domain_scene.refresh(delta, _world)
	_scrap_view.refresh(delta, _world)
	_missile_view.refresh(delta)
	_downed_view.refresh(delta)
	_downed_hud.refresh(delta)
	_feel_hurt(delta)
	_fishing_view.refresh(delta)
	_watch_fishing()
	_draw_player()
	_inferno_view.refresh(delta, _world)
	_inferno_view.pose(_player, _friends)
	_crayon_view.refresh(delta, _world)
	_office_view.refresh(delta, _world)
	_smoke_view.refresh(delta, _world)
	_drop_view.refresh(delta, _world)
	_office_view.pose(_player, _friends)
	_wild_view.refresh(delta, _world)
	_judgment_view.refresh(delta, _world)
	_plague_view.refresh(delta, _world)
	_domain_scene.pose(_player, _friends)
	_draw_hud()
	if _brawl != null:
		_run_brawl(delta)
	if _stage_view != null:
		_stage_view.refresh(delta, _is_busy())
	_watch_deal()
	if _tour_due != "":
		_start_tour()
	_watch_trip()
	_watch_proposal()
	_watch_paths()
	_watch_result()
	_watch_synergies()
	_watch_lessons()
	_watch_insignias()
	_watch_weapons()
	if _combat.player(_pid).get("down", false):
		_hint.text = ""
		if _combat.downed.party():
			_play_fallen()
			return
		if defeat_panel == null:
			_show_defeat()
		return
	if defeat_panel != null:
		_close_defeat()  # um aliado ajudou
	_aim.hide()
	if _fallen:
		_fallen = false
		_show_pads(true)
	if _is_busy():
		if _sent_help:
			_hold_help({})
		return
	if _brawl != null:
		_quiet -= delta
		if Input.is_action_just_pressed("dodge") and _world.actor(_pid).dodge_cooldown <= 0.0:
			GameSession.submit_intent("world.dodge")
		return  # na briga da abertura só se anda, bate e esquiva
	if _world.map.area == "vila" and not _asked_class and not _combat.classes.asked(_pid):
		_asked_class = true
		_open_page(MasterPanel.open(true))
		return
	_hear_bell()
	var target := _target()
	_refresh_action(target, delta)
	_hint.text = "" if target.is_empty() else _use_key() + str(target.label)
	_offered = target.get("weapon", {})
	_point_at(target)
	_hold_help(target)
	_quiet -= delta
	if _quiet > 0.0:
		return
	if Input.is_action_just_pressed("dodge") and _world.actor(_pid).dodge_cooldown <= 0.0:
		GameSession.submit_intent("world.dodge")
	_swap_or_choose(delta)
	if Input.is_action_just_pressed("special"):
		if _power_id == "":
			toast("Você ainda não tem um especial.")
		else:
			GameSession.submit_intent("combat.power")
	if Input.is_action_just_pressed("technique"):
		GameSession.request("combat.technique", {}, func(r: Dictionary) -> void:
			if r.get("error") == "no_alcoholism":
				toast("Falta Alcoolismo para a técnica.")
			elif r.get("error") == "no_companion":
				toast("Nenhum Primordial está com você."))
	if Input.is_action_just_pressed("weapon_skill"):
		GameSession.submit_intent("combat.weapon_skill")
	if Input.is_action_just_pressed("attack") and target.get("id", "") == "treino":
		_hit_dummy(target.dummy)
	for i in _potion_buttons.size():
		if Input.is_action_just_pressed("potion_%d" % (i + 1)):
			drink(i)
	if Input.is_action_just_pressed("inventory"):
		open_inventory()
	elif Input.is_action_just_pressed("weapons"):
		_open_page(WeaponsPanel.new())
	elif Input.is_action_just_pressed("skills"):
		open_skills()
	elif Input.is_action_just_pressed("pet_commands"):
		open_pet_commands()
	elif Input.is_action_just_pressed("pet_special"):
		use_pet_special()
	elif Input.is_action_just_pressed("interact"):
		interact()


func interact() -> void:
	var target := _target()
	if target.is_empty():
		return
	if target.id == Fists.MASTER:
		_open_page(MasterPanel.open())
		return
	if target.id == ClassPaths.MASTER:
		_open_page(PathsPanel.new())
		return
	if target.id == _transport.DRIVER:
		_show_driver()
		return
	if target.id == "salao":
		return_to_lobby()
		return
	match target.id:
		"ajudar":
			pass  # é segurando: ver _hold_help()
		"primordial":
			GameSession.request("companions.bond", {}, func(r: Dictionary) -> void:
				if r.ok:
					toast("%s agora anda com você!" % DataRegistry.get_def("companions", r.changes.species).name))
		"pentagrama":
			GameSession.request("quests.portal", {}, func(r: Dictionary) -> void:
				if r.get("error", "") == "ally_down":
					toast("Levante seu amigo antes de entrar."))
		"leitor":
			GameSession.request("quests.badge", {}, func(r: Dictionary) -> void:
				if r.ok:
					toast("Ponto de saída registrado. Volte ao Mestre das Expansões."))
		"cativo":
			_free_captive()
		"uso":
			GameSession.request("combat.use", {}, _on_used)
		"porta":
			enter_place(target.place)
		"moto":
			_open_page(BoraPanel.create("jose_delivery"))
		"carinho":
			_cuddle()
		"cenario":
			_use_spot(target.spot)
		"treino", "alvo":
			if WeaponMoves.in_lesson(_pid) and target.id == "treino":
				_hit_dummy(target.dummy)  # a Vó Mulesta espera a Carga
			else:
				_open_page(TrainingPanel.open())
		"trocar":
			GameSession.request("trade.open", {"with": target.with}, func(r: Dictionary) -> void:
				if r.ok and r.changes.state == "convite":
					toast("Convite enviado. Espere a resposta.")
				elif r.get("error") == "partner_busy":
					toast("Essa pessoa já está trocando com outra."))
		"pesca":
			GameSession.request("fishing.cast", {}, func(r: Dictionary) -> void:
				if FISH_ERRORS.has(r.get("error")):
					toast(FISH_ERRORS[r.error]))
		"puxar":
			_pull_line()
		"coleta":
			GameSession.request("alchemy.gather", {}, func(r: Dictionary) -> void:
				if r.ok:
					toast("+%d %s" % [r.changes.amount, DataRegistry.get_def("ingredients", r.changes.item).name])
				elif r.error == "full":
					toast("Sua bolsa não cabe mais disso."))
		_:
			if target.id == "masmorra":
				_show_expeditions()
			elif target.id == "arredores" and _expedition() != null:
				_show_confirm(_travel.bind(target.id))
			elif target.id in _world.map.exits:
				if target.id == "descer":
					_choose_path()
				else:
					_travel(target.id)
			else:
				_talk_to(target.id)


func _free_captive() -> void:
	GameSession.request("quests.rescue", {}, func(r: Dictionary) -> void:
		if not r.ok:
			return
		var npc := DataRegistry.get_def("npcs", r.changes.npc)
		var face := StoryTalk.first_frame(CharacterComposer.npc_sheet(npc.id))
		_open_page(StoryTalk.create(npc.captive.talk.map(func(line: String) -> Dictionary:
			return {"name": npc.name, "face": face, "text": line}), [npc.captive.answer]))
		ModuleRegistry.get_module("save").checkpoint())


## Um toque no botão Arma troca entre as duas equipadas; segurar mostra quais são.
func _swap_or_choose(delta: float) -> void:
	if Input.is_action_just_pressed("swap_weapon"):
		_swap_held = 0.0
	if _swap_held < 0.0:
		return
	_swap_held += delta
	if _swap_held >= WeaponSwap.HOLD:
		_swap_held = -1.0
		open_weapon_swap()
	elif not Input.is_action_pressed("swap_weapon"):
		_swap_held = -1.0
		var slots: Array = _combat.loadout(_pid).weapons
		if slots[0] == slots[1]:
			open_weapon_swap()  # nada para alternar
		else:
			GameSession.submit_intent("combat.swap")


func open_weapon_swap() -> void:
	if WeaponSwap.choices(_pid).size() < 2:
		toast(WeaponSwap.excuse(_pid))
		return
	var panel := WeaponSwap.new()
	panel.said.connect(toast)
	_open_page(panel)


## Escolhe as bebidas da ilhinha. As teclas 1 a 5 valem para todas.
func open_drink_picker() -> void:
	var panel := DrinkPicker.new()
	panel.right = _drinks_pad.position.x + 21.0 - maxf(0.0, (get_viewport_rect().size.x - PagePanel.SCREEN.x) / 2.0)
	_open_page(panel)


func open_pet_commands() -> void:
	if _pets.walking(_pid) == "":
		toast("Nenhum pet está com você.")
		return
	var panel := PetCommands.new()
	panel.said.connect(toast)
	_open_page(panel)


func use_pet_special() -> void:
	GameSession.request("pets.special", {}, func(r: Dictionary) -> void:
		if not r.ok:
			toast(PetCommands.ERRORS.get(r.error, "Não deu certo.")))


func _cuddle() -> void:
	GameSession.request("pets.cuddle", {}, func(r: Dictionary) -> void:
		if r.ok:
			touch_sounds.touch("carinho")
			toast("%s gostou! Afinidade maior." % r.changes.name if r.changes.fresh else "%s adorou o carinho." % r.changes.name))


func _pull_line() -> void:
	GameSession.request("fishing.pull", {}, func(r: Dictionary) -> void:
		if r.ok and r.changes.fish == "":
			toast("Cedo demais! Puxe quando a boia afundar.")
		elif r.ok:
			ModuleRegistry.get_module("save").checkpoint())


## Convites e fim de uma troca, e a mesa quando os dois aceitam.
func _watch_deal() -> void:
	if GameSession.is_authority():
		_deals.refresh()
	var d: Dictionary = _deals.deal_of(_pid)
	var state: String = d.get("state", "")
	if state == "aberta" and not _is_busy():
		_open_page(TradePanel.new())
	var now := "%s %s" % [d.get("id", 0), state]
	if now == _deal_seen:
		return
	var was_open := _deal_seen.ends_with("aberta")
	_deal_seen = now
	if state == "convite" and d.to == _pid:
		toast("%s quer trocar! Chegue perto e aperte Usar." % ModuleRegistry.get_module("character").sheet(d.from).identity.name)
	elif state == "feita":
		toast("Troca feita!")
	elif state == "cancelada" and was_open:
		toast("A troca foi cancelada.")


# --- Terminal


## Conversa com Seu Silvestre. A fala muda a cada vez.
func _show_driver(text := "") -> void:
	if _driver != null:
		_driver.play("chamar")
	_open_panel(DataRegistry.get_def("npcs", _transport.DRIVER).name, _transport.greeting(_pid) if text == "" else text, [
		["Ver os destinos", open_terminal],
		["Conte uma história", func() -> void: _show_driver(_transport.line("historia"))],
		["Até mais", _close_dialogue]])


func open_terminal() -> void:
	_close_dialogue()
	var panel := TerminalPanel.new()
	panel.chosen.connect(_board_bus)
	_open_page(panel)


func _board_bus(stop: String) -> void:
	if inventory != null:
		inventory.close()
	GameSession.request("transport.board", {"to": stop}, func(r: Dictionary) -> void:
		if r.ok:
			if r.changes.state == "convite":
				toast("Seu Silvestre está chamando o grupo...")
			return
		var lines := {"already_here": "aqui", "closed": "obras", "locked": "bloqueado"}
		if lines.has(r.error):
			_show_driver(_transport.line(lines[r.error]))
		elif TRIP_ERRORS.has(r.error):
			toast(TRIP_ERRORS[r.error]))


func _answer_trip(yes: bool) -> void:
	_close_dialogue()
	GameSession.request("transport.answer", {"id": _transport.trip.get("id", 0), "yes": yes})


## Primeira chegada: a câmera mostra os lugares principais da região.
func _start_tour() -> void:
	var stop := DataRegistry.get_def("routes", _tour_due)
	_tour_due = ""
	var points: Array = []
	for id: String in _world.map.places:
		points.append({"position": VillageMap.center_of(_world.map.places[id]) + Vector2(0, -32), "label": DataRegistry.get_def("places", id).name})
	_tour = RegionTour.create(stop, points, _world.actor(_pid).position)
	_tour.finished.connect(_end_tour)
	var layer := CanvasLayer.new()
	layer.add_child(_tour)
	add_child(layer)
	_hud.hide()


func _end_tour() -> void:
	_tour_due = ""
	if _tour == null:
		return
	_tour.get_parent().queue_free()
	_tour = null
	_hud.show()
	_refresh_touch()


## Em grupo, o convite do anfitrião abre para os outros, e a recusa avisa a todos.
func _watch_trip() -> void:
	var trip: Dictionary = _transport.trip
	var now := "%s %s" % [trip.get("id", 0), trip.get("state", "")]
	if now == _trip_seen:
		return
	var invited: bool = trip.get("state", "") == "convite" and not trip.votes.has(_pid)
	if invited and _is_busy():
		return  # espera a janela aberta fechar
	var was_invited := _trip_seen.ends_with("convite")
	_trip_seen = now
	if invited:
		var name: String = ModuleRegistry.get_module("character").sheet(trip.by).identity.name
		_open_panel(DataRegistry.get_def("npcs", _transport.DRIVER).name, "%s quer ir para %s. %s" % [name,
			DataRegistry.get_def("routes", trip.to).name, _transport.line("saida", trip.to)],
			[["Embarcar", _answer_trip.bind(true)], ["Agora não", _answer_trip.bind(false)]])
	elif trip.get("state", "") == "recusada" and was_invited:
		if dialogue != null and trip.by != _pid:
			_close_dialogue()
		var who: Dictionary = ModuleRegistry.get_module("character").sheet(trip.by) if trip.by != "" else {}
		toast("A viagem ficou para depois." if who.is_empty() else "%s preferiu ficar." % who.identity.name)


## Avisa de cada arma nova, venha de onde vier, e diz se ela já está na mão. Vale
## também para quem visita, porque olha só a ficha. Espera a tela ficar
## livre e o aviso anterior, como o dos ingredientes do baú, sumir.
func _watch_weapons() -> void:
	if _is_busy() or _toast_left > 0.0:
		return
	var forge := ModuleRegistry.get_module("forge")
	var first := _known_weapons.is_empty()
	var fresh := {}
	var known := {}
	for w: Dictionary in forge.weapons(_pid):
		known[w.instance_id] = true
		if not first and not _known_weapons.has(w.instance_id):
			fresh = w
	_known_weapons.merge(known)  # a que volta do chão ou do baú não é nova
	if fresh.is_empty() or fresh.get("origin", "") == "treino":  # emprestada para experimentar um caminho
		return
	var how := "Está no Menu, em Armas."
	if _combat.held(_pid).instance_id == fresh.instance_id:
		how = "Já está na sua mão!"
	elif forge.is_equipped(_pid, fresh.instance_id):
		how = "Toque no botão Arma para usar."
	toast("Arma nova: %s\n%s" % [forge.stats(fresh).name, how], 5.0)


## Avisos de quando a fase da minha linha muda.
func _watch_fishing() -> void:
	var c: Dictionary = _fishing.casts.get(_pid, {})
	var phase: String = c.get("phase", "")
	if phase == _fishing_phase:
		return
	if phase == "escapou" and _fishing_phase == "fisgar" and _toast_left <= 0.0:
		toast("Escapou!")
	elif phase == "mostrar" and c.fish != "":
		var fish := DataRegistry.get_def("fish", c.fish)
		toast("%s%s! (%s)%s" % ["Espécie nova: " if c.fresh else "", fish.name, RARITY_NAMES[fish.rarity],
			"" if c.kept else "\nA bolsa está cheia, ele voltou para o lago."])
	_fishing_phase = phase


## Porta de um estabelecimento: quem tem interior abre a sala; os outros, o
## balcão direto ou uma batida na porta.
func enter_place(id: String) -> void:
	GameSession.request("quests.visit", {"place": id})
	var place := DataRegistry.get_def("places", id)
	if place.kind == IslandMap.DOOR:
		_travel("arredores")
		return
	if place.kind == IslandMap.GATE:
		_show_expeditions()
		return
	if place.kind == _world.ACCESS:
		_open_access(place.expedition)
		return
	if DataRegistry.has_def("rooms", id):
		open_room(id)
		return
	if place.kind == "terminal":
		open_terminal()
		return
	if place.kind == _pets.PLACE_KIND:
		_open_page(PetsPanel.new())
		return
	if place.has("buys"):
		_open_page(StorePanel.market(id, "Vender"))
		return
	if place.kind == "feira":
		_open_page(ForgePanel.market(id, "tiao"))
		return
	_knock(id)
	_open_panel(place.name, place.text, [["Sair", _close_dialogue]])


## Um lugar por dentro. Os serviços abrem por cima da sala.
func open_room(id: String) -> void:
	var room := RoomPanel.create(id)
	room.boarded.connect(_board_bus, CONNECT_DEFERRED)
	_open_page(room)


## Quem salvou dentro de uma casa volta para dentro dela. Se a sala não existe
## mais ou a porta mudou de lugar, o jogo segue na rua.
func _resume_room() -> void:
	var room: String = ModuleRegistry.get_module("homes").room_to_resume(_pid)
	if room != "" and not _is_busy():
		open_room(room)


## Bater numa porta fechada: a construção treme e todos ouvem.
func _knock(id: String) -> void:
	GameSession.request("scenery.knock")
	touch_sounds.touch("porta")
	var door := VillageMap.center_of(_world.map.places[id])
	for b in _buildings:
		var width := b.texture.get_width() / float(b.hframes)
		if absf(b.position.x + width / 2.0 - door.x) < width / 2.0 and absf(b.position.y - door.y) < 24.0:
			_wobble(b)
			return


func _wobble(node: Node2D) -> void:
	var home := node.position
	var t := node.create_tween()
	for step: float in [1.0, -1.0, 1.0, 0.0]:
		t.tween_property(node, "position", home + Vector2(step, 0), 0.05)


## Na primeira visita a Igarasselva o sino toca duas vezes, uma vez por
## personagem. O controle nunca sai da mão de quem joga.
func _hear_bell() -> void:
	if _bell_asked or _tour_due != "" or _world.map.area != "vila" or _world.map.region_id != _bell.REGION \
			or _bell.found(_pid, _bell.TOLL):
		return
	_bell_asked = true
	GameSession.request("bell.toll", {}, func(r: Dictionary) -> void:
		if not r.ok or not r.changes.fresh or _objects == null:
			return
		var lagoon: Vector2 = _scenery.base_of(_scenery.def(_bell.LAGOON))
		BellOmen.create(_objects, _world.map, _world.actor(_pid).position, lagoon)
		if _lesson != null:
			_lesson.hold(BellOmen.LEAVE_S, lagoon)
		toast("O sino tocou duas vezes. Os macacos olham a lagoa.", BellOmen.LEAVE_S)
		ModuleRegistry.get_module("save").checkpoint())


func _talk_to(npc: String) -> void:
	GameSession.request("quests.talk", {"npc": npc}, func(r: Dictionary) -> void:
		if r.ok:
			_show_dialogue(r.changes))


## Usa um ponto do cenário e mostra o que aconteceu.
func _use_spot(spot: Dictionary) -> void:
	if spot.kind == "mapa":
		open_map()
		map_panel.show_tab("mundo")
		return
	if spot.kind == "pessoa":
		_talk_to(spot.npc)
		return
	GameSession.request("scenery.use", {"spot": spot.id}, func(r: Dictionary) -> void:
		if not r.ok:
			toast("Sua bolsa não cabe mais disso." if r.error == "full" else "Agora não dá.")
			return
		var node: Sprite2D = _spot_nodes.get(spot.id)
		touch_sounds.touch(r.changes.kind)
		match r.changes.kind:
			"placa":
				_wobble(node)
				_open_panel("Placa", _scenery.text_of(spot), [["Fechar", _close_dialogue]])
			"poco":
				var t := node.create_tween()
				t.tween_property(node, "frame", 1, 0.0)
				t.tween_interval(0.7)
				t.tween_property(node, "frame", 0, 0.0)
				_open_panel("Poço", _scenery.text_of(spot), [["Fechar", _close_dialogue]])
			"fruta":
				_wobble(node)
				toast("%s! +%d %s" % [spot.fruit, r.changes.amount, DataRegistry.get_def("ingredients", r.changes.item).name])
			"pulsos":
				_show_pulses()
			"pista":
				_open_panel(spot.get("title", "Pista"), spot.text, [["Fechar", _close_dialogue]])
			"segredo":
				_open_panel("Achou! +%d moedas" % r.changes.coins, spot.text, [["Fechar", _close_dialogue]])
	)


## Os pulsos da lagoa. Ver até o fim é o que conta como descoberta.
func _show_pulses() -> void:
	var panel := PulsePanel.new()
	panel.seen.connect(func() -> void:
		GameSession.request("bell.watch", {}, func(r: Dictionary) -> void:
			if r.ok and r.changes.fresh:
				ModuleRegistry.get_module("save").checkpoint()))
	_open_page(panel)


## Liga cada ponto à peça que está desenhada no lugar dele.
func _find_spots() -> void:
	_spot_nodes.clear()
	_people.clear()
	_bell_asked = false
	for spot: Dictionary in _scenery.spots():
		var base: Vector2 = _scenery.base_of(spot)
		if spot.kind == "pessoa":
			var who := AnimatedSprite2D.new()
			who.sprite_frames = CharacterComposer.npc_frames(spot.npc)
			who.offset = PlayerView.OFFSET
			who.position = base
			who.visible = _bell.shows(_pid, spot)
			_objects.add_child(who)
			who.play("idle_down")
			_people[spot.id] = who
			continue
		if spot.kind in ["segredo", "pista"]:
			var shine := Sprite2D.new()
			shine.texture = load(spot.get("sprite", VILLAGE_ART % "brilho"))
			shine.hframes = 1 if spot.has("sprite") else 4
			shine.position = base
			shine.hide()
			_objects.add_child(shine)
			_spot_nodes[spot.id] = shine
			continue
		var reach := 12.0
		for node in _objects.get_children():
			if node is Sprite2D and node.texture != null:
				var foot: Vector2 = node.position + Vector2(node.texture.get_width() / float(node.hframes) / 2.0, 0)
				if not node.centered and foot.distance_to(base) < reach:
					reach = foot.distance_to(base)
					_spot_nodes[spot.id] = node


func _draw_scenery() -> void:
	var me: Vector2 = _world.actor(_pid).position
	for id: String in _spot_nodes:
		var node: Sprite2D = _spot_nodes[id]
		match _scenery.def(id).kind:
			"lampiao":
				var lit: bool = not _scenery.dark.has(id)
				node.modulate = Color.WHITE if lit else Color(0.42, 0.42, 0.58)
				for glow in node.get_children():
					glow.visible = lit and Settings.value("lights")
			"fruta":
				node.frame = 1 if _scenery.picked.has(id) else 0
			"segredo", "pista":
				node.visible = (node.hframes == 1 or me.distance_to(node.position) < 56.0) and _scenery.is_ready(_pid, _scenery.def(id))
				node.frame = int(_time * 5.0) % node.hframes
	for id: String in _people:  # vai embora quando a conversa termina
		if _people[id].visible and dialogue == null and not _bell.shows(_pid, _scenery.def(id)):
			_people[id].hide()
			toast(_scenery.def(id).gone, 4.0)
	_pose(_player)
	for pid: String in _friends:
		_pose(_friends[pid])


## Sentado no banco ou deitado na rede. Também põe o título junto do nome.
func _pose(view: PlayerView) -> void:
	view.rotation = 0.0
	# O meu título só aparece parado, para não tapar o caminho.
	var still: bool = view.pid != _pid or _world.actor(_pid).dir == Vector2.ZERO
	var title := Trophies.title_of(view.pid)
	view.show_title((title if title != "" else _arcade.title_of(view.pid)) if still and _world.map.area == "vila" and not _scenery.poses.has(view.pid) else "")
	if not _scenery.poses.has(view.pid):
		return
	var spot: Dictionary = _scenery.def(_scenery.poses[view.pid].spot)
	view.position = _scenery.base_of(spot) + Vector2(0, 1)
	view.play("idle_down")
	if spot.kind == "rede":
		view.rotation = -PI / 2.0
		view.offset = Vector2(9.0 + sin(_time * 1.6), 0)
	else:
		view.offset = PlayerView.OFFSET + Vector2(0, -float(spot.get("seat", 8)))


func _can_practice() -> bool:
	var w: Dictionary = _combat.weapon(_pid)
	return WeaponMoves.in_lesson(_pid) and WeaponMoves.can_charge(w) and w.kind == "corpo"


## O boneco balança e mostra quanto a arma da mão tira, com todos os bônus.
func _hit_dummy(dummy: Sprite2D) -> void:
	if WeaponMoves.in_lesson(_pid):
		toast("Segure a Carga e solte quando o anel ficar preto." if _can_practice() else "Vó Mulesta só aceita arma de corpo a corpo. Os punhos servem.", 3.0)
		return
	_dummies[dummy] = 0.35
	var w: Dictionary = _combat.weapon(_pid)
	var haste: float = _combat.mastery_pct(_pid, w.category) + _combat.classes.mod(_pid, "haste_pct", w)
	toast("%s: dano %s, um golpe a cada %.2f s" % [w.name, ForgePanel.damage_text(_combat.raw_damage(_pid, w) * int(w.pellets)),
		float(w.interval) / (1.0 + haste / 100.0)])


func _travel(to: String, path := "") -> void:
	_close_dialogue()
	GameSession.request("world.travel", {"to": to, "path": path}, func(r: Dictionary) -> void:
		if r.get("error") == "ally_down":
			toast("Levante seu aliado antes de descer."))


## Na escada, cada um escolhe por onde o grupo segue.
func _choose_path() -> void:
	if _world.paths.voting():
		return  # a votação já abriu a janela de cada um
	_path_panel("Por onde vamos?", func(path: String) -> void: _travel("descer", path), "Ficar mais um pouco")


func _path_panel(title: String, choose: Callable, stay: String) -> void:
	var body := "O caminho muda as salas do próximo andar."
	if _world.player_ids().size() > 1:
		body += " Vale o mais votado, em até %d segundos." % int(PathChoice.VOTE_TIME)
	var options: Array = DataRegistry.list_defs("floor_paths").map(func(d: Dictionary) -> Array:
		return ["%s: %s" % [d.name, d.text], choose.bind(str(d.id))])
	options.append([stay, _close_dialogue])
	_open_panel(title, body, options)


## Quando alguém escolhe na escada, a janela abre para quem falta votar.
func _watch_paths() -> void:
	var ballot: Dictionary = _world.paths.ballot
	var now := "%s %s" % [ballot.get("id", 0), ballot.get("state", "")]
	if now == _ballot_seen:
		return
	var asked: bool = _world.paths.voting() and not ballot.votes.has(_pid)
	if asked and _is_busy():
		return  # espera a janela aberta fechar
	var was_open := _ballot_seen.ends_with("aberta")
	_ballot_seen = now
	if asked:
		var who: Dictionary = ModuleRegistry.get_module("character").sheet(ballot.by)
		var number: int = ballot.id
		_path_panel("%s quer descer" % who.identity.name, func(path: String) -> void:
			_close_dialogue()
			GameSession.request("world.path", {"id": number, "path": path}), "Tanto faz")
	elif ballot.get("state", "") == "aberta":
		toast("Esperando o voto do grupo.")
	elif ballot.get("state", "") == "desfeita" and was_open:
		_close_dialogue()
		toast("A descida ficou para depois.")


## Todo acesso temático passa por aqui, só com o id da expedição. O grupo vai até
## a entrada das ruínas, e a escolha abre lá já nela.
func _open_access(expedition: String) -> void:
	var place := DataRegistry.get_def("places", _world.near_place(_pid))
	_open_panel(place.name, place.text, [["Ir até as ruínas", _take_access.bind(expedition)], ["Sair", _close_dialogue]])


func _take_access(expedition: String) -> void:
	_close_dialogue()
	GameSession.request("world.access", {"id": expedition}, func(r: Dictionary) -> void:
		if r.ok:
			_access = expedition)


func _follow_access() -> void:
	if _access == "" or _is_busy() or _world.waiting() or Transitions.busy:
		return
	var expedition := _access
	_access = ""
	if _world.near_exit(_pid) == "masmorra":
		_show_expeditions(expedition)


## O andar atual, se o grupo estiver em uma expedição.
## As Ruínas Antigas, a masmorra do SYN Ice.
func _first_dungeon() -> bool:
	return _world.map is DungeonMap and _expedition() == null


func _expedition() -> DungeonMap:
	var dungeon := _world.map as DungeonMap
	return dungeon if dungeon != null and dungeon.expedition != "" else null


func _show_expeditions(first := "") -> void:
	_close_dialogue()
	_hint.text = ""
	_touch.hide()
	var panel := ExpeditionPanel.new()
	panel.selected = first
	panel.closed.connect(_close_dialogue)
	panel.chosen.connect(_show_difficulty)
	_hud.add_child(panel)
	dialogue = panel


## Nenhuma masmorra abre sem a dificuldade escolhida.
func _show_difficulty(expedition: String) -> void:
	_close_dialogue()
	_touch.hide()
	var panel := DifficultySelection.open(expedition)
	panel.closed.connect(_show_expeditions)
	panel.confirmed.connect(func(mode: String) -> void:
		_close_dialogue()
		GameSession.request("world.expedition", {"id": expedition, "difficulty": mode}, func(r: Dictionary) -> void:
			if r.ok and r.changes.waiting:
				toast("Esperando todo mundo confirmar...", 4.0)
			elif EXPEDITION_ERRORS.has(r.get("error")):
				toast(EXPEDITION_ERRORS[r.error])))
	_hud.add_child(panel)
	dialogue = panel


## Em grupo, a proposta do anfitrião abre para os outros confirmarem.
func _watch_proposal() -> void:
	var asked: Dictionary = _world.difficulty.proposal
	var now := "%s %s" % [asked.get("id", 0), asked.get("state", "")]
	if now == _proposal_seen:
		return
	var invited: bool = asked.get("state", "") == "convite" and not asked.votes.has(_pid)
	if invited and _is_busy():
		return  # espera a janela aberta fechar
	var was_invited := _proposal_seen.ends_with("convite")
	_proposal_seen = now
	if invited:
		var mode := DungeonDifficulty.of(asked.difficulty)
		var facts := mode.modifiers()
		var prizes := mode.rewards()
		_open_panel("%s (%s)" % [DataRegistry.get_def("expeditions", asked.expedition).name, mode.title],
			"%s quer entrar. %s\nVida %s, dano %s, quantidade %s. XP %s, moedas %s." % [
			ModuleRegistry.get_module("character").sheet(asked.by).identity.name, mode.text,
			facts[0][1], facts[1][1], facts[3][1], prizes[0][1], prizes[1][1]],
			[["Estou pronto", _answer_proposal.bind(true)], ["Agora não", _answer_proposal.bind(false)]])
	elif asked.get("state", "") == "recusada" and was_invited:
		if dialogue != null and asked.by != _pid:
			_close_dialogue()
		var who: Dictionary = ModuleRegistry.get_module("character").sheet(asked.by) if asked.by != "" else {}
		toast("A expedição ficou para depois." if who.is_empty() else "%s ainda não está pronto." % who.identity.name)


func _answer_proposal(yes: bool) -> void:
	_close_dialogue()
	GameSession.request("world.ready", {"id": _world.difficulty.proposal.get("id", 0), "yes": yes})


## Sinergias que o próprio jogador fechou, uma de cada vez, fora da escolha.
func _watch_synergies() -> void:
	for fact: Dictionary in _combat.events:
		if fact.type == "synergy" and fact.player == _pid:
			_synergies.append(fact)
	if _synergies.is_empty() or offer_panel != null or is_instance_valid(_synergy):
		return
	var fact: Dictionary = _synergies.pop_front()
	_synergy = SynergyPopup.create(fact.id, fact.fresh)
	_synergy.position = Vector2(roundf((_hud.get_viewport().get_visible_rect().size.x - SynergyPopup.SIZE.x) / 2.0) - 24, _hud.get_viewport().get_visible_rect().size.y - 94)
	_hud.add_child(_synergy)


## Uma insígnia nova, ou um metal melhor: avisa uma de cada vez.
func _watch_insignias() -> void:
	if _toast_left > 0.0 or Engine.get_process_frames() % 30 != 0 or not ModuleRegistry.get_module("character").has_character(_pid):
		return
	var have := Insignias.owned(AdventurerLog.read(ModuleRegistry.get_module("character").sheet(_pid)).feats)
	if _insignias == null:
		_insignias = have
		return
	for id: String in have:
		if have[id] > int(_insignias.get(id, 0)):
			_insignias[id] = have[id]
			if not _is_busy():
				toast("Insígnia: %s" % Insignias.title(id, have[id]), 3.0)
			return


## Chegou o nível de uma lição que o jogador ainda não começou.
func _watch_lessons() -> void:
	if _is_busy() or _toast_left > 0.0 or not ModuleRegistry.get_module("character").has_character(_pid):
		return
	for id: String in LESSONS:
		if id not in _told_lessons and not _quests.has_started(_pid, id) and _quests.is_open(_pid, DataRegistry.get_def("quests", id)):
			_told_lessons.append(id)
			toast(LESSONS[id], 4.0)
			return


## O chefe caiu: cada um vê o próprio resultado.
func _watch_result() -> void:
	for fact: Dictionary in _combat.events:
		if fact.type == "result" and fact.player == _pid:
			_result = fact
	if _result.is_empty() or _is_busy():
		return
	var panel := ResultPanel.create(_result)
	_result = {}
	_hint.text = ""
	_touch.hide()
	panel.closed.connect(_close_dialogue)
	_hud.add_child(panel)
	dialogue = panel


## Pergunta antes de sair da expedição pela entrada.
func _show_confirm(action: Callable) -> void:
	_close_dialogue()
	_hint.text = ""
	_touch.hide()
	dialogue = ConfirmBox.create({"icon": MenuKit.portal(), "title": "Abandonar a expedição?",
		"text": "Os elixires se perdem, e o grupo todo sai.", "confirm": "Abandonar", "cancel": "Ficar"}).on(action, _close_dialogue)
	_hud.add_child(dialogue)


## O botão de Atacar vira o de Usar quando há algo para usar e nenhum inimigo perto.
## Volta a atacar na hora; para virar Usar, espera CALM_TIME sem toque nenhum, para
## quem está batendo sem parar não pegar uma arma sem querer. Levantar um aliado
## caído vale mesmo no meio da briga. No teclado, as duas teclas seguem separadas.
func _refresh_action(target: Dictionary, delta: float) -> void:
	_peace = _world.map.area == "vila" and target.get("id", "") != "treino"
	if _action.is_pressed():
		_calm = 0.0 if _action.action == "attack" else _calm
		return  # trocar a ação com o dedo no botão deixaria a antiga apertada
	var help: bool = target.get("id", "") == "ajudar"
	var usable: bool = help or (target.get("id", "") not in ["", "treino", "alvo"] and not _enemy_near())
	_calm = _calm + delta if usable else 0.0
	_show_action("interact" if usable and (help or _calm >= CALM_TIME) else "attack")
	var verb := verb_of(target)
	if _action.action == "interact":
		_name_button(_action, verb)
	# Na vila não há briga: sem nada para usar, o botão fica apagado.
	_action.self_modulate.a = 0.4 if _world.map.area == "vila" and target.is_empty() else 1.0
	# Na briga o Atacar não sai do lugar, e o item ganha um botão pequeno.
	if not _quick.is_pressed():
		var train: bool = target.get("id", "") == "alvo" or (target.get("id", "") == "treino" and not WeaponMoves.in_lesson(_pid))
		_quick.visible = Shortcuts.touch and not help and (train or (target.get("id", "") not in ["", "treino"] and _enemy_near()))
		_name_button(_quick, verb)


static func _name_button(b: TouchScreenButton, text: String) -> void:
	var l := b.get_child(0) as Label
	text = {"Conversar": "Falar", "Reanimar": "Ajudar"}.get(text, text)  # cabe ao lado da Esquiva
	if l.text != text:
		l.text = text


## O verbo do botão: a primeira palavra do que o alvo oferece.
static func verb_of(target: Dictionary) -> String:
	var first := str(target.get("label", "")).get_slice(" ", 0).trim_suffix(":")
	if first == "Fazer":
		return "Carinho"
	return first if first.length() > 2 and first.right(2) in ["ar", "er", "ir"] else "Usar"


## Onde está o alvo, para o desenho flutuar em cima. INF quando não há um lugar.
func _spot_of(target: Dictionary) -> Vector2:
	var map: VillageMap = _world.map
	var id: String = target.id
	match id:
		"porta":
			return VillageMap.center_of(map.places[target.place]) + Vector2(0, -20)
		"ajudar":
			return _world.actor(_combat.downed.ally_near(_pid)).get("position", Vector2.INF) + Vector2(0, -20)
		"trocar":
			return _world.actor(_deals.partner_near(_pid)).get("position", Vector2.INF) + Vector2(0, -20)
		"uso", "pentagrama", "leitor", "moto", "primordial", "cativo":
			return VillageMap.center_of(_world.near_feature_cell(_pid)) + Vector2(0, -14)
		"treino":
			return target.dummy.position + Vector2(8, -30)
		"coleta":
			return VillageMap.center_of(_alchemy.near_resource(_pid).cell) + Vector2(0, -14)
		"pesca":
			return VillageMap.center_of(map.fishing[_fishing.near_spot(_pid)][0]) + Vector2(0, -14)
		"cenario":
			return Vector2.INF if _scenery.poses.has(_pid) else _scenery.base_of(target.spot) + Vector2(0, -26)
	if map.npcs.has(id):
		return VillageMap.center_of(map.npcs[id]) + Vector2(0, -20)
	if map.exits.has(id):
		return VillageMap.center_of(map.exits[id]) + Vector2(0, -20)
	return Vector2.INF


func _point_at(target: Dictionary) -> void:
	var spot := Vector2.INF if target.is_empty() else _spot_of(target)
	if spot.is_finite():
		_aim.point(TargetMark.kind_for(verb_of(target)), spot, _time)


## Distância que conta para escolher entre portas e moradores: vale mais quem está
## à frente, e o alvo de agora só sai por uma diferença clara.
func _pull(id: String, at: Vector2) -> float:
	var a: Dictionary = _world.actor(_pid)
	var ahead: Vector2 = {"up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(a.facing, Vector2.DOWN)
	var way: Vector2 = at - a.position
	return way.length() - FACING_PULL * ahead.dot(way.normalized()) - (KEEP_PULL if id == _aimed else 0.0)


func _show_action(action: String) -> void:
	if _action.action == action:
		return
	var using := action == "interact"
	_action.action = action
	_action.texture_normal = load("res://assets/ui/%s.png" % ("toque_interagir" if using else "toque_ataque"))
	(_action.get_child(0) as Label).text = "Usar" if using else "Atacar"
	for tag in _key_tags:
		if tag.get_parent() == _action:
			tag.set_meta("action", action)
			tag.text = Shortcuts.label(action)


## Inimigo de pé, à vista e perto o bastante para a arma da mão ou para ele chegar.
func _enemy_near() -> bool:
	var me: Vector2 = _world.actor(_pid).get("position", Vector2.ZERO)
	var reach := maxf(ENEMY_NEAR, float(_combat.weapon(_pid).get("range", 0)))
	return _combat.enemies.values().any(func(e: Dictionary) -> bool:
		return e.state != _combat.State.DEFEATED and me.distance_to(e.pos) <= reach and _world.map.has_sight(me, e.pos))


## Caído em grupo: rasteja, pede ajuda e espera. O menu e o mapa continuam abrindo.
func _play_fallen() -> void:
	if not _fallen:  # acabou de cair: solta tudo o que estava aberto
		_fallen = true
		_sent_help = false
		_swap_held = -1.0
		_close_defeat()
		_close_dialogue()
		if inventory != null:
			inventory.close()
	_show_pads(false)
	_show_action("interact")
	_action.visible = not _combat.player(_pid).out
	_aim.hide()
	if _is_busy():
		return
	if _combat.player(_pid).out:
		_downed_hud.watch_keys()
	else:
		_hint.text = _use_key() + "Pedir ajuda"
		_name_button(_action, "Ajuda!")
		if Input.is_action_just_pressed("interact"):
			GameSession.submit_intent("combat.signal", {"kind": "socorro"})


## Quem caiu só usa o botão de pedir ajuda e o menu. Os botões que dependem da
## arma ou da situação voltam sozinhos, em _draw_hud() e _refresh_action().
func _show_pads(alive: bool) -> void:
	if alive:
		_action.show()
	for pad: Node in _touch.get_children():
		if pad is TouchScreenButton and pad not in [_action, _menu_pad] and not (alive and pad in [_skill, _tech, _pet_pad, _quick, _charge_pad]):
			pad.visible = alive and (pad not in _potion_buttons or DrinkPicker.shown(_potion_buttons.find(pad)))


func _use_key() -> String:
	return "%s: " % Shortcuts.label("interact") if Shortcuts.visible() else ""


## Reanimar um aliado: vale enquanto o botão ficar apertado.
func _hold_help(target: Dictionary) -> void:
	var holding: bool = target.get("id", "") == "ajudar" and Input.is_action_pressed("interact")
	var p: Dictionary = _combat.player(_pid)
	if p.get("helping", false):
		_hint.text = "Segure para reviver"
	elif not target.is_empty() and target.id == "ajudar":
		_hint.text = "Segure " + _hint.text
	var again: bool = holding and not p.get("helping", false) and _time - _help_at > HELP_AGAIN
	if holding != _sent_help or again:
		_sent_help = holding
		_help_at = _time
		GameSession.request("combat.help", {"hold": holding})


## Os dois poderes que o Ratão pode copiar. Em grupo a luta segue embaixo.
func _draw_pick(delta: float) -> void:
	var p: Dictionary = _combat.player(_pid)
	var picks: Array = p.get("pick", [])
	if _pick != null and _pick.picks != picks:
		_pick.queue_free()
		_pick = null
		_refresh_touch()
	if picks.is_empty():
		return
	if _pick == null:
		_pick = PowerPick.create(picks, GameSession.mode == GameSession.Mode.SOLO)
		_hud.add_child(_pick)
		if _pick.alone:
			_touch.hide()
		_pick.chosen.connect(func(option: int) -> void:
			_quiet = QUIET_TIME  # as teclas 1 e 2 também são as das bebidas
			GameSession.request("combat.pick_power", {"option": option}))
	_pick.refresh(delta, p.get("pick_left", 0.0))


## Escolha da perk: abre com a oferta e fecha quando o grupo decide.
func _draw_offer() -> void:
	var offer: Dictionary = _combat.blessings.offer
	if offer.is_empty():
		if offer_panel != null:
			offer_panel.queue_free()
			offer_panel = null
			_refresh_touch()
		return
	if offer_panel != null and _offer_shown != offer.options:
		offer_panel.queue_free()  # alguém pagou para trocar
		offer_panel = null
	if offer_panel == null:
		_show_offer(offer)
	var mine: int = offer.votes.get(_pid, -1)
	var group: int = _world.player_ids().size()
	for i in _offer_votes.size():
		var count: int = offer.votes.values().count(i)
		_offer_votes[i].text = "" if group < 2 or count == 0 else \
			"%d voto%s%s" % [count, "" if count == 1 else "s", ", com o seu" if mine == i else ""]
	if group < 2:
		_offer_note.text = "Vale até o fim da expedição."
	elif offer.votes.is_empty():
		_offer_note.text = "O grupo vota. No empate, vale o voto do anfitrião."
	else:
		_offer_note.text = ("Falta o seu voto: %d s" if mine < 0 else "Esperando o grupo: %d s") % ceili(offer.left)


func _show_offer(offer: Dictionary) -> void:
	_offer_shown = offer.options.duplicate(true)
	_close_dialogue()
	_close_map()
	_close_menu()
	_touch.hide()
	_hint.text = ""
	offer_panel = ColorRect.new()
	(offer_panel as ColorRect).color = Color(0.08, 0.05, 0.12, 0.88)
	_hud.add_child(offer_panel)
	offer_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gate := OfferGate.new()
	offer_panel.add_child(gate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	offer_panel.add_child(column)
	_label("Escolha um elixir", column).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	_offer_votes.clear()
	var looks := ElixirArt.seeds(offer.get("looks", range(offer.options.size())))
	for i: int in offer.options.size():
		gate.cards.append(_perk_card(offer.options[i], looks[i], row, choose_blessing.bind(i)))
	_offer_note = _label("", column)
	_offer_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if offer.has("swap"):
		var price := int(offer.swap)
		var coins: int = ModuleRegistry.get_module("shops").coins(_pid)
		var other := _menu_button("Trocar os três por %d moedas (você tem %d)" % [price, coins], column, swap_offer.bind(price))
		other.name = "Trocar"
		other.disabled = coins < price
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH


## Cartão de uma opção: elixir, nome, raridade, descrição, vantagem e penalidade.
func _perk_card(pick: Array, look: int, row: Node, action: Callable) -> Button:
	var info := Blessings.info(pick)
	var b := _menu_button("", row, action)
	# Em telas largas, as cartas usam a sobra dos lados.
	b.custom_minimum_size = Vector2(clampf((get_viewport_rect().size.x - 40.0) / 3.0, CARD.x, CARD_WIDEST), CARD.y)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var art := ElixirArt.create(look)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(art)
	var tint: Color = PerksPage.COLORS[info.rarity]
	PerksPage.text(info.name, box, 16, tint)
	var rarity: Label = PerksPage.text(PerksPage.RARITIES[info.rarity], box, MenuKit.MEDIUM, tint) if PerksPage.RARITIES.has(info.rarity) else null
	var taste: Label = PerksPage.text(info.text, box) if info.text != "" else null
	PerksPage.text(info.gain, box, MenuKit.MEDIUM, PerksPage.GAIN)
	if info.loss != "":
		PerksPage.text("Penalidade: " + info.loss, box, MenuKit.MEDIUM, PerksPage.LOSS)
	var change := Blessings.preview(pick, _combat.player(_pid))
	if change != "":
		PerksPage.text(change, box)
	var pair := PerksPage.pair_text(pick[0], _combat.blessings.picks, _pid)
	if pair != "":
		PerksPage.text(pair, box, MenuKit.MEDIUM, Color("ffcb54"))
	_offer_votes.append(PerksPage.text("", box, MenuKit.MEDIUM, Color("ffcb54")))
	var labels := box.get_children().filter(func(child: Node) -> bool: return child is Label)
	for l: Label in labels:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# As mais faladoras não cabem com a letra média: nelas encolhem primeiro a raridade e
	# a frase de efeito, e só depois o que a carta faz.
	var small := [rarity, taste].filter(func(l: Label) -> bool: return l != null)
	for shrink: Array in [small, labels.slice(1)]:
		if _card_height(box, b.custom_minimum_size.x - 24.0) <= CARD.y - 24.0:
			break
		for l: Label in shrink:
			l.add_theme_font_size_override("font_size", MenuKit.SMALL)
	return b


## Altura que o conteúdo da carta pede com esta largura.
func _card_height(box: VBoxContainer, width: float) -> float:
	var tall := -5.0
	for child: Control in box.get_children():
		tall += 5.0
		if child is not Label:
			tall += child.get_combined_minimum_size().y
			continue
		var l := child as Label
		var font_size := l.get_theme_font_size("font_size")
		var content := l.text if l.text != "" else "2 votos"  # a linha dos votos já ocupa o lugar dela
		tall += PerksPage.FONT.get_multiline_string_size(content, HORIZONTAL_ALIGNMENT_CENTER, width, font_size).y
	return tall


func swap_offer(price: int) -> void:
	GameSession.request("combat.swap_offer", {"price": price})
	if GameSession.mode == GameSession.Mode.SOLO:
		_draw_offer()


func choose_blessing(option: int) -> void:
	GameSession.request("combat.choose", {"option": option})
	if GameSession.mode == GameSession.Mode.SOLO:
		_combat.blessings.tick(0.0)  # o jogo está pausado
		_draw_offer()


func _on_used(r: Dictionary) -> void:
	if not r.ok:
		if r.error == "no_room":
			toast("Não há espaço no chão para deixar a outra arma.")
		elif PICK_ERRORS.has(r.error):
			toast(PICK_ERRORS[r.error])
		elif r.error == "full":
			toast("Sua bolsa não cabe mais disso.")
		elif r.error == "not_enough_coins":
			toast("Faltam moedas para abrir a tranca.")
		elif r.error == "fight":
			toast("Vença a sala antes de mexer na parede.")
		return
	match r.changes.kind:
		"fonte":
			toast("Vida recuperada!")
		"arma":
			if r.changes.left != "":
				toast("No chão: %s" % r.changes.left)
				if not _warned_drop:
					_warned_drop = true
					toast("Se sair daqui, ela se perde.", 3.0)
		"altar":
			toast("O altar trouxe seu aliado de volta!")
		DrinkFinds.KIND:
			var drink := Seals.def(r.changes.item)
			toast("+%d %s\n%s" % [r.changes.amount, drink.name, BoraPanel.short_effect(drink)], 4.0)
		"item", "recurso":
			toast("+%d %s" % [r.changes.amount, _alchemy.item_def(r.changes.item).name])
		"rachadura":
			toast("Sala secreta!")
		"bau", "bau_trancado":
			var rarity: String = r.changes.rarity
			toast("%sPegue o que quiser!" % ("" if rarity == "comum" else "Baú %s! " % RARITY_NAMES[rarity].to_lower()))


func open_inventory() -> void:
	_open_page(InventoryPanel.reopen())


func open_skills() -> void:
	_open_page(SkillsPanel.new())


## Bolsa ou balcão: um painel de tela cheia por vez.
func _open_page(panel: PagePanel) -> void:
	if _is_busy():
		panel.free()
		return
	_hint.text = ""
	_touch.hide()
	inventory = panel
	inventory.closed.connect(func() -> void:
		inventory = null
		_refresh_touch())
	_hud.add_child(inventory)


## Alguma janela já ocupa a tela.
func _is_busy() -> bool:
	return inventory != null or dialogue != null or defeat_panel != null or offer_panel != null or map_panel != null \
		or menu != null or results_panel != null or _tour != null or ExitGuard.box != null or (_pick != null and _pick.alone)


## O que cobre a tela, para o MusicManager abaixar ou calar a música.
func music_mood() -> String:
	if dialogue is ResultPanel or results_panel != null:
		return "resultado"
	if inventory is RoomPanel and _scenery.place_of(inventory.place_id) == BarSite.PLACE:  # no bar, a música é do lugar
		return "" if inventory.child == null else ("conversa" if inventory.child is TalkPanel else "menu")
	if inventory != null or map_panel != null or menu != null:
		return "menu"
	return "conversa" if dialogue != null or offer_panel != null else ""


## Os botões de toque só aparecem quando nada ocupa a tela.
func _refresh_touch() -> void:
	_touch.visible = not _is_busy()
	_sync_minimap()


func _sync_minimap() -> void:
	minimap.visible = _touch.visible and _brawl == null and _stage_view == null \
		and Settings.value("minimap") and not _approaching_village_exit()


func _approaching_village_exit() -> bool:
	var map: VillageMap = _world.map
	if map is not WildMap or not map.exits.has("vila"):
		return false
	var at: Vector2 = _world.actor(_pid).get("position", Vector2.INF)
	return at.distance_to(VillageMap.center_of(map.exits.vila)) <= VillageMap.TILE * 5.0


# --- Menu


## `paused`: o jogo voltou do segundo plano e só mostra a pausa curta.
func open_menu(paused := false) -> void:
	if _touch.get_child_count() == 0 or _is_busy() or _leaving or Transitions.busy or _world.map == null or _world.waiting():
		return
	_hint.text = ""
	_hold_help({})  # quem levantava um aliado solta o botão
	menu = GameMenu.create(exit_facts, paused)
	menu.closed.connect(func() -> void:
		menu = null
		_quiet = QUIET_TIME
		_refresh_touch())
	menu.leave.connect(_on_leave)
	add_child(menu)
	_refresh_touch()


## Onde o jogador está, para o menu e para o ExitGuard.
func exit_facts() -> Dictionary:
	if _world.map == null:
		return ExitRules.facts("vila")
	return ExitRules.facts("roda") if _brawl != null else ExitRules.facts(_world.map.area, _world.trip())


func _close_menu() -> void:
	if menu != null:
		menu.dismiss()


## O menu já perguntou e já salvou.
func _on_leave(kind: String) -> void:
	if _leaving or Transitions.busy:
		return
	if kind == ExitRules.LEAVE_DUNGEON:
		GameSession.request("world.abandon", {"seed": _world.map_seed}, func(r: Dictionary) -> void:
			if menu != null and not r.ok:
				menu.refused("Não foi possível sair agora. Tente de novo."))
		return
	_close_menu()
	if kind == ExitRules.LEAVE_WORLD:
		return_to_lobby()
		return
	_leaving = true
	_network.dismiss()
	if kind == ExitRules.QUIT:
		Transitions.quit(_network.gone, _network.close)
	else:
		Transitions.run(LoadingJobs.to_title(self))


func open_map() -> void:
	if _is_busy() or _brawl != null:
		return
	_hint.text = ""
	_touch.hide()
	map_panel = MapPanel.new()
	map_panel.closed.connect(func() -> void:
		map_panel = null
		_refresh_touch())
	_hud.add_child(map_panel)


func _close_map() -> void:
	if map_panel != null:
		map_panel.close()


func drink(slot: int) -> void:
	GameSession.request("alchemy.drink", {"slot": slot}, func(r: Dictionary) -> void:
		if r.ok:
			toast("%s\n%s" % [r.changes.effect.name, BoraPanel.short_effect(_alchemy.potions(_pid)[slot])], 3.0)
		elif DRINK_ERRORS.has(r.error):
			toast(DRINK_ERRORS[r.error]))


## Aviso curto no pé da tela.
## Avisos seguidos se somam na mesma caixa, até três. O repetido não ocupa outra
## linha, e o ganho repetido vira "x2".
func toast(text: String, seconds := 2.0) -> void:
	if _toast_left <= 0.0:
		_notes.clear()
	var same := _notes.filter(func(n: Dictionary) -> bool: return n.text == text)
	if same.is_empty():
		_notes.append({"text": text, "count": 1, "left": seconds})
		if _notes.size() > NOTES_MAX:
			_notes.pop_front()
	else:
		same[0].count += 1
		same[0].left = maxf(same[0].left, seconds)
	_toast_left = maxf(_toast_left, seconds)
	_write_notes()


func _age_notes(delta: float) -> void:
	_toast_left -= delta
	var before := _notes.size()
	for n in _notes:
		n.left -= delta
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.left > 0.0)
	if _notes.size() != before and not _notes.is_empty():
		_write_notes()


func _write_notes() -> void:
	var lines: Array = _notes.map(func(n: Dictionary) -> String:
		return n.text + (" x%d" % n.count if n.count > 1 and n.text.begins_with("+") else ""))
	_toast.text = "\n".join(lines)


## A ação fica no canto de baixo e o aviso, em cima dela. No celular o aviso fica
## ao lado do analógico. Com uma conversa ou outra tela aberta, que ocupa o pé da
## tela, ele vai para o alto.
func _place_notices() -> void:
	var view := get_viewport_rect().size
	var margin := SafeArea.margins(view)
	var bottom := view.y - margin.w - 8.0
	_weapon_card.visible = _hint.text != "" and not _offered.is_empty()
	_hint.visible = _hint.text != "" and not _weapon_card.visible
	var busy: bool = _is_busy()
	if _weapon_card.visible:
		_offer_weapon(_offered)
		_weapon_card.position = Vector2(_note_from, bottom - _weapon_card.size.y).round()
		bottom = _weapon_card.position.y - 4.0
	elif _hint.visible:
		_fit_note(_hint, _note_to - _note_from)
		_hint.position = Vector2(_note_from, bottom - _hint.size.y).round()
		bottom = _hint.position.y - 4.0
	if not _toast.visible:
		return
	if busy:
		_fit_note(_toast, NOTE_WIDTH)
		_toast.position = Vector2((view.x - _toast.size.x) / 2.0, _downed_hud.top + _downed_hud.depth()).round()
		return
	var from := _note_from
	var to := _note_to
	if not Shortcuts.visible():
		var reach := TouchStick.radius() + 8.0
		if Settings.value("left_handed"):
			to = minf(to, _stick.home().x - reach)
		else:
			from = maxf(from, _stick.home().x + reach)
	_fit_note(_toast, to - from)
	if _downed_hud.watching():
		bottom = minf(bottom, view.y - 50.0)
	if _boss_speech.visible and bottom - _toast.size.y < _boss_speech.position.y + _boss_speech.size.y:
		bottom = minf(bottom, _boss_speech.position.y - 20.0)  # acima do nome do chefe
	if _stage_view != null:
		bottom = minf(bottom, _stage_view.top() - 4.0)
	_toast.position = Vector2(from, bottom - _toast.size.y).round()


## A caixa do tamanho do texto, quebrando a linha só quando passa de `room`.
func _fit_note(label: Label, room: float) -> void:
	var edge := SpeechBox.note.get_minimum_size()
	var letter := label.get_theme_font_size("font_size")
	var wide := minf(room, NOTE_WIDTH) - edge.x
	var used := FONT.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, wide, letter)
	var lines := roundf(used.y / FONT.get_height(letter))
	var tall := used.y + (lines - 1.0) * label.get_theme_constant("line_spacing")
	label.size = Vector2(minf(wide, ceilf(used.x) + 2.0), tall) + edge


func choose(option: int) -> void:
	GameSession.request("quests.choose", {"option": option}, func(r: Dictionary) -> void:
		if r.ok and not r.changes.ended:
			_show_dialogue(r.changes)
			return
		_close_dialogue()
		if not r.ok and STAGE_ERRORS.has(r.error):
			toast(STAGE_ERRORS[r.error])
		if r.ok and r.changes.get("open", "") == "curva":
			_open_page(CurvePanel.new())
		ModuleRegistry.get_module("save").checkpoint())


func recover() -> void:
	GameSession.request("combat.recover", {}, func(r: Dictionary) -> void:
		if r.ok:
			_close_defeat())


func _close_defeat() -> void:
	if defeat_panel != null:
		defeat_panel.queue_free()
		defeat_panel = null
		_refresh_touch()


## Tocar numa criatura faz dela o alvo prioritário; tocar nela de novo desfaz.
## Toques no vazio não contam, porque os botões da direita também passam por aqui.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("domain") and _domain_hud.available():
		_domain_hud.activate()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		_go_back(event.is_action_pressed("menu"))
		return
	if map_panel != null and event.is_action_pressed("map"):
		_close_map()
		return
	if event.is_action_pressed("map"):
		open_map()
		return
	if not (event is InputEventMouseButton and event.pressed) or _is_busy():
		return
	var desktop: bool = Shortcuts.visible() and event.device != InputEvent.DEVICE_ID_EMULATION
	if desktop and event.button_index == MOUSE_BUTTON_RIGHT:
		if _world.actor(_pid).get("dodge_cooldown", 1.0) <= 0.0:
			GameSession.submit_intent("world.dodge")
		return
	if event.button_index != MOUSE_BUTTON_LEFT or _over_button(event.position) \
			or (not desktop and _stick.on_side(event.position)):
		return
	_mouse_attack = desktop  # no computador, o clique ataca até no vazio
	var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
	var best := ""
	var best_distance := TAP_RADIUS
	for e: Dictionary in _combat.enemies.values():
		var distance := point.distance_to(e.pos + Vector2(0, -5))
		if e.state != _combat.State.DEFEATED and distance < best_distance:
			best = e.id
			best_distance = distance
	if best != "":
		var same: bool = _combat.player(_pid).get("target", "") == best
		var mouse := event.device != InputEvent.DEVICE_ID_EMULATION
		_mouse_attack = mouse
		GameSession.submit_intent("combat.target", {"id": "" if same and not mouse else best})


## Os botões de toque não consomem o clique do mouse.
func _over_button(point: Vector2) -> bool:
	return _touch.get_children().any(func(b: Node) -> bool:
		return b is TouchScreenButton and b.visible \
			and Rect2(b.global_position, b.texture_normal.get_size() * b.scale).grow(4.0).has_point(point))


## Esc, Voltar do Android ou o botão de menu do controle: fecha a tela aberta ou,
## sem nenhuma, abre o menu.
func _go_back(can_open: bool) -> void:
	if _tour != null:
		_tour.skip()
	elif dialogue is DifficultySelection:
		_show_expeditions()
	elif dialogue is ExpeditionPanel or dialogue is ResultPanel:
		_close_dialogue()
	elif _back.is_valid():
		_back.call()
	elif inventory != null:
		inventory.close()
	elif map_panel != null:
		_close_map()
	elif can_open:
		open_menu()
		return
	_quiet = QUIET_TIME


func return_to_lobby() -> void:
	if _leaving or Transitions.busy:
		return
	_leaving = true
	ModuleRegistry.get_module("save").checkpoint()
	Transitions.run(LoadingJobs.to_lobby(self))


## Golpe carregado: a tecla própria ou, no modo manual, segurar o ataque. O pedido
## se repete até o anfitrião aceitar, porque a arma pode estar em espera.
func _send_charge(down: bool, delta: float) -> void:
	_charge_ask -= delta
	if down and _charge_ask <= 0.0 and _combat.player(_pid).get("charge", -1.0) < 0.0 and WeaponMoves.can_charge(_combat.weapon(_pid)):
		_charge_ask = 0.1
		if GameSession.submit_intent("combat.charge", {"hold": true}).ok:
			_charging = true
	elif not down and _charging:
		_charging = false
		_charge_ask = 0.0
		GameSession.submit_intent("combat.charge", {"hold": false, "cancel": _is_busy(), "held": float(_combat.player(_pid).get("charge", -1.0))})


## Segurar J, o botão ou o clique numa criatura repete o ataque. No modo manual,
## cada toque é um golpe.
func _send_attack() -> void:
	var delta := get_process_delta_time()
	_mouse_attack = _mouse_attack and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var tapped := Input.is_action_just_pressed("attack")
	if AppLife.settling():
		_muted = true
	elif _muted and not (_mouse_attack or Input.is_action_pressed("attack") or Input.is_action_pressed("charge")):
		_muted = false
	if _muted:
		tapped = false
	var hold := not _muted and not _is_busy() and (tapped or _mouse_attack or Input.is_action_pressed("attack"))
	var clicked := _mouse_attack and not _mouse_before and not _muted
	_mouse_before = _mouse_attack
	_attack_time = _attack_time + delta if hold else 0.0
	var manual: bool = Settings.value("attack_mode") == 1
	_send_charge(not _muted and not _is_busy() and (Input.is_action_pressed("charge") or (manual and _attack_time >= HOLD_CHARGE)), delta)
	if manual:
		if _sent_attack:
			_sent_attack = not GameSession.submit_intent("combat.attack", {"hold": false}).ok
		if hold and (tapped or clicked):
			GameSession.submit_intent("combat.attack", {"hold": false, "tap": true})
		return
	if hold == _sent_attack and not (tapped and hold):
		return
	if GameSession.submit_intent("combat.attack", {"hold": hold}).ok:
		_sent_attack = hold


## Só envia quando a direção muda; o host repete o último valor.
func _send_input() -> void:
	var dir := Vector2.ZERO
	var run := false
	if not _is_busy():
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		run = Input.is_key_pressed(KEY_SHIFT)
		if dir == Vector2.ZERO:
			dir = _stick.direction
			run = dir.length() > 0.9
	_send_attack()
	if dir.is_equal_approx(_sent_dir) and run == _sent_run:
		return
	if GameSession.submit_intent("world.input", {"dir": [dir.x, dir.y], "run": run}).ok:
		_sent_dir = dir
		_sent_run = run


func _target() -> Dictionary:
	if _scenery.poses.has(_pid):
		return {"id": "cenario", "spot": _scenery.near(_pid), "label": "Levantar"}
	var ally: String = _combat.downed.ally_near(_pid)
	if ally != "":
		return {"id": "ajudar", "label": "Reanimar " + str(ModuleRegistry.get_module("character").sheet(ally).identity.name)}
	var line: Dictionary = _fishing.casts.get(_pid, {})
	if line.get("phase", "") in ["recolher", "mostrar", "escapou"]:
		return {}
	if not line.is_empty():
		return {"id": "puxar", "label": "Puxar agora!" if line.phase == "fisgar" else "Puxar a linha"}
	if _world.map.area == "arredores" and _world.near_exit(_pid) == "vila":
		return {"id": "vila", "label": _exit_label("vila")}
	var me: Vector2 = _world.actor(_pid).get("position", Vector2.ZERO)
	var place: String = _world.near_place(_pid)
	var best := INF if place == "" else _pull(place, VillageMap.center_of(_world.map.places[place]))
	var found := {} if place == "" else {"id": "porta", "place": place, "label": "%s: %s" % [DataRegistry.get_def("places", place).get("verb", "Entrar"), DataRegistry.get_def("places", place).name]}
	for npc: String in _world.map.npcs:
		if residents.walking(npc):
			continue
		var distance := _pull(npc, VillageMap.center_of(_world.map.npcs[npc]))
		if _world.is_near_npc(_pid, npc) and distance < best:
			best = distance
			found = {"id": npc, "label": "Conversar com " + str(DataRegistry.get_def("npcs", npc).name)}
	_aimed = str(found.get("place", found.get("id", "")))
	var spot: int = _fishing.near_spot(_pid)
	if spot >= 0 and me.distance_to(VillageMap.center_of(_world.map.fishing[spot][0])) < best:
		return {"id": "pesca", "label": "Pescar"}
	for dummy: Sprite2D in _dummies:  # o boneco fica colado na mestra: vale o que está à frente
		var straw := dummy.position + Vector2(8, -8)
		if not found.is_empty() and me.distance_to(straw) <= DUMMY_RANGE and _pull("treino", straw) < best:
			_aimed = "treino"
			return {"id": "treino", "dummy": dummy, "label": "Treinar no boneco"}
	if not found.is_empty():
		return found
	var feature: Dictionary = _world.near_feature(_pid)
	match feature.get("kind", ""):  # itens no chão vêm antes de trocar com o amigo ao lado
		"item":
			return {"id": "uso", "label": "Pegar %d %s" % [feature.amount, _alchemy.item_def(feature.item).name]}
		"recurso":
			return {"id": "uso", "label": "%s %s" % ["Minerar" if DataRegistry.has_def("materials", feature.item) else "Colher", _alchemy.item_def(feature.item).name]}
		"arma":
			var found_weapon := _feature_weapon(feature)
			return {"id": "uso", "label": "Pegar " + str(found_weapon.name), "weapon": found_weapon}
	var spot_here: Dictionary = _scenery.near(_pid, 18.0)
	if not spot_here.is_empty():
		return {"id": "cenario", "spot": spot_here, "label": _scenery.label(_pid, spot_here)}
	var partner: String = _deals.partner_near(_pid)
	if partner != "":
		var name: String = ModuleRegistry.get_module("character").sheet(partner).identity.name
		return {"id": "trocar", "with": partner, "label": ("Aceitar a troca de " if _deals.invited_by(_pid) == partner else "Trocar com ") + name}
	var exit: String = _world.near_exit(_pid)
	if exit != "":
		return {"id": exit, "label": "Abandonar expedição" if exit == "arredores" and _expedition() != null else _exit_label(exit)}
	match feature.get("kind", ""):
		"cativo":
			return {"id": "cativo", "label": "Abrir a grade"}
		"pentagrama":
			return {"id": "pentagrama", "label": "Pisar no pentagrama"}
		"leitor":
			if _quests.badge_quest(_pid) != "":
				return {"id": "leitor", "label": "Passar o crachá"}
		"bau":
			return {"id": "uso", "label": "Abrir o baú do chefe" if feature.get("good", false) else "Abrir baú"}
		DungeonMap.STATUE:
			return {"id": "uso", "label": "Examinar a estátua"}
		"bau_trancado":
			var price: int = _combat.finds.lock_price()
			return {"id": "uso", "label": "Abrir com a chave" if price == 0 else "Abrir por %d moedas" % price}
		"rachadura":
			return {"id": "uso", "label": "Empurrar a parede"}
		DrinkFinds.KIND:
			return {"id": "uso", "label": DrinkFinds.LOOKS[feature.look]}
		"moto":
			return {"id": "moto", "label": "Falar com José Delivery"}
		"fonte":
			return {"id": "uso", "label": "Beber da fonte"}
		"altar":
			return {"id": "uso", "label": "Chamar o aliado de volta"}
		"primordial":
			if _quests.species_to_bond(_pid) == feature.species:
				return {"id": "primordial", "label": "Oferecer cuscuz a " + str(DataRegistry.get_def("companions", feature.species).name)}
	for dummy: Sprite2D in _dummies:
		if me.distance_to(dummy.position + Vector2(8, -8)) <= DUMMY_RANGE:
			return {"id": "treino", "dummy": dummy, "label": "Treinar no boneco"}
	var resource: Dictionary = _alchemy.near_resource(_pid)
	if not resource.is_empty():
		return {"id": "coleta", "label": "Colher " + str(DataRegistry.get_def("ingredients", resource.item).name)}
	var spot_near: Dictionary = _scenery.near(_pid)
	if not spot_near.is_empty():
		return {"id": "cenario", "spot": spot_near, "label": _scenery.label(_pid, spot_near)}
	if _pets.can_cuddle(_pid) and not _combat.training.on():
		return {"id": "carinho", "label": "Fazer carinho em " + str(_pets.entry(_pid, _pets.out[_pid].species).name)}
	return {"id": "alvo", "label": "Trocar o alvo ou reiniciar"} if _combat.training.on() and _combat.training.target != Training.DEV and not _combat.training.stage.on() else {}


func _exit_label(exit: String) -> String:
	return "Entrar na masmorra" if exit == "masmorra" and _world.map is IslandMap else str(EXIT_LABELS[exit])


func _feature_weapon(feature: Dictionary) -> Dictionary:
	return ModuleRegistry.get_module("forge").stats(feature.instance) if feature.has("instance") else DataRegistry.get_def("weapons", feature.weapon)


## Quanto a arma da mão gasta por ataque, ao lado da barra. Vermelho: já não dá para atacar.
func _drain(p: Dictionary) -> String:
	var cost := float(_combat.weapon(_pid).cost)
	_alcoholism.add_theme_color_override("font_color", Color("ff6b6b") if cost > p.get("alcoholism", 0.0) else Color.WHITE)
	return "  gasta %s" % ForgePanel.drain_text(cost) if cost > 0.0 else ""


func _draw_ails(p: Dictionary) -> void:
	var ids := Ailments.active(p)
	_ails.visible = not ids.is_empty()
	_hearts.paint(Color(DataRegistry.get_def("ailments", "veneno").color) if "veneno" in ids else LIFE_RED)
	if ids.is_empty():
		return
	var lines := ids.map(func(id: String) -> String:
		var def := DataRegistry.get_def("ailments", id)
		return "%s: %s" % [def.name, def.tip] if ids.size() < 3 else str(def.name))  # três não cabem com a dica
	_ails.text = ("\n" if ids.size() < 3 else ", ").join(lines)
	_ails.add_theme_color_override("font_color", Color(DataRegistry.get_def("ailments", ids[-1]).color).lightened(0.25))
	_ails.size = Vector2.ZERO
	_ails.position = Vector2(_hearts.position.x + maxf(_hearts.width(), _shields.width()) + 6.0, _hearts.position.y)
	if _below_goals() > 0.0 and _ails.position.x + _ails.get_combined_minimum_size().x > _goal_bar.position.x - 4.0:
		_ails.position = Vector2(_goal_bar.position.x, _below_goals() + 2.0)  # não cabe ao lado do objetivo da sala


## Onde acabam as faixas do alto, objetivo da sala e ondas, ou 0 sem nenhuma.
func _below_goals() -> float:
	if _wave_hud.visible:
		return _wave_hud.position.y + _wave_hud.size.y + 4.0
	return _goal_bar.position.y + RoomGoalBar.HEIGHT + 4.0 if _goal_bar.visible else 0.0


## Cartão da arma no chão: o dano e o gasto de Alcoolismo dela contra os da arma na
## mão e, para quem já anda com duas, qual fica no lugar. Outro número entra como mais
## um item da lista.
func _offer_weapon(w: Dictionary) -> void:
	var forge := ModuleRegistry.get_module("forge")
	var out: Dictionary = {} if forge.has_room(_pid) else forge.stats(forge.outgoing(_pid))
	var now: Dictionary = _combat.weapon(_pid)
	var hit := float(w.damage) * int(w.pellets)
	_weapon_card.offer(w, [["Dano " + ForgePanel.damage_text(hit), int(signf(snappedf(hit - float(now.damage) * int(now.pellets), 0.01)))],
		["Gasta " + ForgePanel.drain_text(w.cost), int(signf(float(now.cost) - float(w.cost)))]],
		out, Shortcuts.label("interact") if Shortcuts.visible() else "", _note_to - _note_from)


func _draw_player() -> void:
	var a: Dictionary = _world.actor(_pid)
	if a.is_empty():
		return
	_room_camera.follow(_world.map as DungeonMap, a, _combat.enemies, get_process_delta_time(), get_viewport_rect().size)
	var focus: Vector2 = a.position + _room_camera.offset if _tour == null else _tour.camera
	_camera.position = (focus * _camera.zoom).round() / _camera.zoom
	_pointers.refresh(_camera, _pid, _tour == null)
	_goal_view.refresh(_camera.position, get_process_delta_time())
	if _player.is_outdated():
		_player.remove()
		_player = PlayerView.create(_pid, _objects)
	_player.refresh(_time)
	_draw_friends()
	var target: Dictionary = _combat.enemies.get(_combat.player(_pid).get("target", ""), {})
	_marker.visible = not target.is_empty() and target.state != _combat.State.DEFEATED
	if _marker.visible:
		_marker.position = target.pos + Vector2(0, -24)
	_quest_marks.refresh(get_process_delta_time(), _pid, people, _aim, _tour == null, _time)
	_draw_features()
	_draw_followers()
	_draw_pets()
	_draw_scenery()
	for cell: Vector2i in _plants:
		_plants[cell].visible = _alchemy.is_grown(cell)


## Avisa uma vez quando o anfitrião some, antes de a conexão cair de vez.
func _watch_link() -> void:
	var silent: bool = _network.quality().get("level", 0) == 3
	if silent and not _link_lost:
		toast("O outro aparelho não está respondendo.")
	_link_lost = silent


func _draw_friends() -> void:
	_watch_link()
	for pid: String in _friends.keys():
		if _world.actor(pid).is_empty():
			_friends[pid].remove()
			_friends.erase(pid)
	for pid: String in _world.player_ids():
		if pid == _pid or not ModuleRegistry.get_module("character").has_character(pid):
			continue
		if _friends.has(pid) and _friends[pid].is_outdated():
			_friends[pid].remove()
			_friends.erase(pid)
		if not _friends.has(pid):
			_friends[pid] = PlayerView.create(pid, _objects)
		_friends[pid].refresh(_time)
		_friends[pid].visible = not _scenery.inside.has(pid)  # está dentro de um cômodo
	PlayerView.space_names(_friends.values())


func _found_rooms() -> int:
	return _expedition().rooms.filter(func(r: Dictionary) -> bool: return r.found).size()


## José avisa que chegou piscando o farol duas vezes. A figura dele não se mexe.
func _blink_headlight(rider: Sprite2D) -> void:
	var light := Polygon2D.new()
	light.polygon = PackedVector2Array([Vector2(9, -5), Vector2(40, -14), Vector2(40, 6)])
	light.color = Color(1.0, 0.95, 0.65, 0.55)
	light.visible = false
	rider.add_child(light)
	var blink := light.create_tween()
	blink.tween_interval(0.4)
	for i in 2:
		blink.tween_callback(light.show)
		blink.tween_interval(0.25)
		blink.tween_callback(light.hide)
		blink.tween_interval(0.25)


## Alguém atrás de uma caixa: ela fica meio transparente.
func _someone_behind(crate: Vector2) -> bool:
	var hides := func(pos: Vector2) -> bool: return absf(pos.x - crate.x) < 13.0 and crate.y - pos.y > 2.0 and crate.y - pos.y < 20.0
	return _world.player_ids().any(func(pid: String) -> bool: return hides.call(_world.actor(pid).position)) \
		or _combat.enemies.values().any(func(e: Dictionary) -> bool: return e.state != _combat.State.DEFEATED and hides.call(e.pos))


func _draw_features() -> void:
	if _expedition() != null and _found_rooms() != _found:
		_ground.free()
		_build_ground()
	for cell: Vector2i in _gates:
		_gates[cell].visible = _world.map.blocked.has(cell)
	var dungeon := _world.map as DungeonMap
	for cell: Vector2i in _crates:
		var hits := int(dungeon.crates.get(cell, 0)) if dungeon != null else 0
		_crates[cell].visible = hits > 0
		_crates[cell].frame = int(hits < DungeonMap.CRATE_HITS)
		_crates[cell].modulate.a = 0.55 if hits > 0 and _someone_behind(_crates[cell].position) else 1.0
		var art: Texture2D = _office_view.crate_art(cell, _inferno_view.crate_art(cell, CRATE))
		_crates[cell].texture = _plague_view.crate_art(cell, _judgment_view.crate_art(cell, _wild_view.crate_art(cell, art)))
		_crates[cell].offset.y = 8.0 - _crates[cell].texture.get_height() / 2.0  # a base fica no mesmo lugar
	for cell: Vector2i in _features.keys():  # um achado que todos já abriram sai do mapa
		if not _world.map.features.has(cell):
			_features[cell].queue_free()
			_features.erase(cell)
	for cell: Vector2i in _world.map.features:
		var feature: Dictionary = _world.map.features[cell]
		if not _features.has(cell):
			var s := Sprite2D.new()
			match feature.kind:
				DungeonMap.STATUE:
					s = SalaoView.figure(true)
				"primordial":
					s.texture = load("res://assets/primordiais/%s.png" % feature.species)
				"pentagrama":
					s.texture = PENTAGRAM
				"leitor":
					s.texture = BADGE_READER
				"cativo":
					s.texture = StoryTalk.first_frame(CharacterComposer.npc_sheet(feature.npc))
					var bars := Sprite2D.new()
					bars.texture = load("res://assets/masmorras/objetivos/grade.png")
					bars.offset = Vector2(0, -10)
					s.add_child(bars)
				"arma":
					s.texture = WeaponArt.texture("mao", DataRegistry.get_def("weapons", feature.weapon))
				"item":
					var is_drink := DataRegistry.has_def("seals", feature.item)
					s.texture = Seals.icon(feature.item) if is_drink else _alchemy.item_icon(feature.item)
					s.scale = Vector2.ONE * (0.5 if is_drink else 1.0)
				DrinkFinds.KIND:
					s.texture = load(DrinkFinds.ART[feature.look])
				"recurso":
					s.texture = _alchemy.item_icon(feature.item)
				"rachadura":
					s.texture = ExpeditionArt.piece(_expedition(), "parede_secreta")
				_:
					s.texture = load(FEATURE_ART["bau_trancado" if feature.get("good", false) else feature.kind])
			s.hframes = {"primordial": 7, "pentagrama": 16, "altar": 4, "leitor": 8}.get(feature.kind, 1)
			if feature.kind != DungeonMap.STATUE:
				s.offset = Vector2(0, {"altar": -14, "leitor": -10}.get(feature.kind, -8 if FEATURE_ART.has(feature.kind) else -5))
			s.position = VillageMap.center_of(cell)
			if feature.kind == "fonte" and _first_dungeon():
				s.texture = FOUNTAIN
				s.hframes = 4
				s.offset = Vector2(0, -16)
				Glow.add(s, Vector2(0, -14), Color("6fd8ff"), 120.0)
			if feature.get("good", false):
				Glow.add(s, Vector2(0, -8), Color("ffcf6a"), 96.0)
			if feature.kind == DrinkFinds.KIND:
				s.offset = Vector2(0, 5 - s.texture.get_height() / 2.0)
			if feature.kind == "rachadura":
				s.offset = Vector2.ZERO
				s.position = VillageMap.center_of(feature.wall)
			(_view.ground if feature.kind == "pentagrama" else _objects).add_child(s)
			_features[cell] = s
			if feature.kind == "moto":
				_blink_headlight(s)
			if feature.has("from"):
				_toss(s, VillageMap.center_of(feature.from))
		var node: Sprite2D = _features[cell]
		if feature.has("instance"):
			node.texture = WeaponArt.texture("mao", _feature_weapon(feature))  # a troca muda a arma no mesmo lugar
		if feature.kind == "primordial":
			node.frame = int(_time * 6) % 4
			node.visible = _quests.species_to_bond(_pid) == feature.species
		elif feature.kind == "pentagrama":  # desenhado no chão, acende quando alguém chega perto
			node.offset = Vector2.ZERO
			var close: bool = _world.player_ids().any(func(pid: String) -> bool: return _world.actor(pid).position.distance_to(node.position) < 56.0)
			node.frame = int(_time * 8) % 8 + (8 if close else 0)
		elif feature.kind == "leitor":
			node.texture = BADGE_DONE if _pid in feature.taken else BADGE_READER
			node.frame = int(_time * 8) % 8
		elif feature.kind == DrinkFinds.KIND:  # aberto, fica apagado até sair do mapa
			node.modulate = Color.WHITE if _world.is_available(feature, _pid) else Color(0.45, 0.45, 0.5)
		elif feature.has("taken"):
			node.visible = _world.is_available(feature, _pid)
		elif feature.kind in ["rachadura", "cativo"]:
			node.visible = not feature.used
		else:
			node.modulate = Color(0.5, 0.5, 0.55) if feature.used else Color.WHITE
			if (feature.kind == "altar" or node.texture == FOUNTAIN) and not feature.used:
				node.frame = int(_time * 6.0) % 4


## O item salta do baú até o lugar dele.
func _toss(s: Sprite2D, from: Vector2) -> void:
	var to := s.position
	var rest := s.offset.y
	s.create_tween().tween_property(s, "position", to, 0.35).from(from)
	var hop := s.create_tween()
	hop.tween_property(s, "offset:y", rest - 18.0, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(s, "offset:y", rest, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _draw_followers() -> void:
	for pid: String in _follower_nodes:
		_follower_nodes[pid].visible = _companions.followers.has(pid) and (pid == _pid or not _scenery.inside.has(pid))
	for pid: String in _companions.followers:
		var species: String = _companions.active(pid)
		if species == "":
			continue
		if not _follower_nodes.has(pid):
			var s := Sprite2D.new()
			s.texture = load("res://assets/primordiais/%s.png" % species)
			s.hframes = 7
			s.offset = Vector2(0, -5)
			_objects.add_child(s)
			_follower_nodes[pid] = s
		var f: Dictionary = _companions.followers[pid]
		var node: Sprite2D = _follower_nodes[pid]
		node.position = f.pos
		node.flip_h = f.facing_left
		node.frame = 4 + int(f.since_attack * 10) if f.since_attack < 0.3 else int(_time * 6) % 4


func _draw_pets() -> void:
	for pid: String in _pet_nodes.keys():
		if _pets.out.get(pid, {}).get("species", "") != _pet_nodes[pid].species:
			_pet_nodes[pid].queue_free()
			_pet_nodes.erase(pid)
	for pid: String in _pets.out:
		var f: Dictionary = _pets.out[pid]
		var e: Dictionary = _pets.entry(pid, f.species)
		if e.is_empty() or not f.has("state"):
			continue
		if not _pet_nodes.has(pid):
			_pet_nodes[pid] = PetView.create(f.species, e, _objects)
		_pet_nodes[pid].set_meta("life", f.hp / maxf(1.0, f.max_hp))
		_pet_nodes[pid].refresh(f, e, _time)
		_pet_nodes[pid].visible = pid == _pid or not _scenery.inside.has(pid)


## Chão de pedra sobre fundo escuro, com parede em volta de tudo que é pisável.
func _build_dungeon_ground(tiles: TileSet) -> void:
	var back := ColorRect.new()
	back.color = Color("120d1c")
	back.size = Vector2(_world.map.size * VillageMap.TILE)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(back)
	var walls := {}
	for cell: Vector2i in _world.map.plaza:
		for step in NEIGHBORS:
			if not _world.map.plaza.has(cell + step):
				walls[cell + step] = true
	for cell: Vector2i in walls:
		_wall_at(cell, _stage)
	_add_layer(tiles, "pedra", _world.map.plaza)


func _wall_at(cell: Vector2i, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = WALL
	s.position = VillageMap.center_of(cell)
	parent.add_child(s)
	return s


func _build_ground() -> void:
	_salao = null
	_festa = null
	if _expedition() != null:
		_ground = Node2D.new()
		_stage.add_child(_ground)
		_stage.move_child(_ground, 0)
		_found = _found_rooms()
		if _combat.training.story:
			_brawl = BrawlView.new()
			_brawl.ended.connect(_end_brawl)
			_ground.add_child(_brawl)
			return
		if str(_expedition().definition().get("hall", "")) == "festa":
			_festa = FestaView.new()
			_ground.add_child(_festa)
			return
		if _expedition().definition().get("hall", false):
			_salao = SalaoView.new()
			_ground.add_child(_salao)
			return
		if _expedition().definition().has("ground"):
			StageView.paint_ground(_expedition(), _ground)
			return
		ExpeditionArt.build_ground(_expedition(), _ground)
		return
	var folder := "res://assets/tilesets/%s/" % _world.map.region_id
	if _world.map is IslandMap:
		var painted := Sprite2D.new()
		painted.texture = load(folder + IslandMap.GROUNDS[_world.map.area] + ".png")
		painted.centered = false
		painted.scale = Vector2.ONE / Hd.SCALE   # o chão tem o dobro dos pontos, como os personagens
		_stage.add_child(painted)
		# O chão é uma pintura só: o caminho do bar copia pedaços do miolo da terra dela.
		var earth: Array = _world.map.paths.keys().filter(func(c: Vector2i) -> bool: return c not in _world.map.bar.path)
		var inner: Array = earth.filter(func(c: Vector2i) -> bool:
			return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].all(func(d: Vector2i) -> bool: return _world.map.paths.has(c + d)))
		if not inner.is_empty():
			earth = inner
		for cell: Vector2i in _world.map.bar.path:
			var patch := AtlasTexture.new()
			patch.atlas = painted.texture
			patch.region = Rect2(earth[posmod(hash(cell), earth.size())] * VillageMap.TILE * Hd.SCALE, Vector2.ONE * VillageMap.TILE * Hd.SCALE)
			var step := Sprite2D.new()
			step.texture = patch
			step.scale = painted.scale
			step.centered = false
			step.position = cell * VillageMap.TILE
			_stage.add_child(step)
		return
	var tiles: TileSet = load(folder + "terrenos.tres")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "manifest.json"))
	for i in manifest.masks.size():
		_masks[int(manifest.masks[i])] = i
	if _world.map.area == "masmorra":
		_build_dungeon_ground(tiles)
		return
	var all := {}
	for y: int in _world.map.size.y:
		for x: int in _world.map.size.x:
			all[Vector2i(x, y)] = true
	_add_layer(tiles, "grama", all, true)
	_add_layer(tiles, "areia", _world.map.shore)
	_add_layer(tiles, "terra", _world.map.paths)
	_add_layer(_lake_tiles(tiles) if _world.map.area == "vila" else tiles, "agua", _world.map.water)
	_add_layer(tiles, "pedra", _world.map.plaza)
	for prop: Dictionary in _world.map.props:
		if prop.flat:
			_add_piece(prop.art, prop.cell, prop.size, prop.frame, _stage)


## O lago da vila é de água doce em todas as regiões, mesmo onde a água é lava.
func _lake_tiles(tiles: TileSet) -> TileSet:
	var own: TileSet = tiles.duplicate(true)
	(own.get_source(TERRAIN.agua) as TileSetAtlasSource).texture = LAKE
	return own


func _add_layer(tiles: TileSet, terrain: String, cells: Dictionary, solid := false) -> void:
	var layer := TileMapLayer.new()
	layer.tile_set = tiles
	_stage.add_child(layer)
	for cell: Vector2i in cells:
		var mask := 255 if solid else mask_for(cells, cell)
		var i: int = _masks[mask]
		var piece := Vector2i(0, i) if terrain == "agua" else Vector2i(i % 8, floori(i / 8.0))
		if mask == 255 and terrain != "agua":
			piece = _middle(cell, piece)
		layer.set_cell(cell, TERRAIN[terrain], piece)


## Um em cada quatro quadros do meio usa uma das três variações do terreno, na
## linha 6 da folha. Depende só da célula: é igual para todos e não gasta sorteio.
static func _middle(cell: Vector2i, plain: Vector2i) -> Vector2i:
	var roll := posmod(hash(str(cell)), 12)
	return Vector2i(roll, 6) if roll < 3 else plain


## Vizinhos iguais em bits. Um canto só conta se os dois lados dele contarem.
static func mask_for(cells: Dictionary, cell: Vector2i) -> int:
	var mask := 0
	for bit: int in [0, 2, 4, 6]:
		if cells.has(cell + NEIGHBORS[bit]):
			mask |= 1 << bit
	for bit: int in [1, 3, 5, 7]:
		var sides := (1 << (bit - 1)) | (1 << ((bit + 1) % 8))
		if (mask & sides) == sides and cells.has(cell + NEIGHBORS[bit]):
			mask |= 1 << bit
	return mask


func _build_objects() -> void:
	_objects = Node2D.new()
	_objects.y_sort_enabled = true
	_stage.add_child(_objects)
	if _brawl != null:
		_brawl.dress(_objects)
	if _festa != null:
		_festa.dress(_objects)
	if _salao != null:
		_salao.dress(_objects)
	var folder := "res://assets/tilesets/%s/" % _world.map.region_id
	_driver = null
	_animated.clear()
	_buildings.clear()
	_dummies.clear()
	for i: int in _world.map.houses.size():
		_buildings.append(_add_prop(_variant(folder + "casa", i), _world.map.houses[i], Vector2i(3, 3)))
	for i: int in _world.map.trees.size():
		_add_prop(_variant(folder + "arvore", i), _world.map.trees[i], Vector2i(2, 2))
	if _world.map is IslandMap:
		_build_island(folder)
	_build_village()
	_portals.clear()
	for id: String in _world.map.exits:
		if id == "arredores" and _world.map.area == "vila":
			continue  # a saída da vila é o portão de madeira
		if _world.map is IslandMap:
			continue  # a trilha segue pelo chão até a vila
		var portal := Sprite2D.new()
		portal.texture = PORTAL
		portal.hframes = 4
		portal.offset = Vector2(0, -24)
		portal.position = VillageMap.center_of(_world.map.exits[id])
		if _expedition() != null:
			ExpeditionArt.dress_exit(portal, id)
		if id != "descer":
			Glow.add(portal, Vector2(0, -24), Color("b98cff"), 88.0)
		_objects.add_child(portal)
		_portals.append(portal)
	_features.clear()
	_follower_nodes.clear()
	_pet_nodes.clear()
	_find_spots()
	_gates.clear()
	_crates.clear()
	if _world.map is DungeonMap:
		for cell: Vector2i in (_world.map as DungeonMap).crates:
			var crate := Sprite2D.new()
			crate.texture = CRATE
			crate.hframes = 2
			crate.position = VillageMap.center_of(cell)
			crate.offset = Vector2(0, -2)
			_objects.add_child(crate)
			_crates[cell] = crate
		for room in (_world.map as DungeonMap).rooms:
			if room.kind in DungeonMap.FIGHTS:
				for cell: Vector2i in room.doors:
					_gates[cell] = _wall_at(cell, _objects)
					if _expedition() != null:
						_gates[cell].texture = ExpeditionArt.piece(_expedition(), "porta_fechada")
	_plants.clear()
	for cell: Vector2i in _world.map.resources:
		var plant := Sprite2D.new()
		plant.texture = load("res://assets/ingredients/%s.png" % _world.map.resources[cell])
		plant.position = VillageMap.center_of(cell)
		plant.offset = Vector2(0, -4)
		_objects.add_child(plant)
		_plants[cell] = plant
	people.clear()
	for npc_id: String in _world.map.npcs:
		var npc := AnimatedSprite2D.new()
		people[npc_id] = npc
		if npc_id == _transport.DRIVER:
			_driver = npc
			npc.sprite_frames = DriverArt.frames()
			npc.offset = DriverArt.OFFSET
		else:
			npc.sprite_frames = CharacterComposer.npc_frames(npc_id)
			npc.offset = Vector2(0, -6)
		npc.position = VillageMap.center_of(_world.map.npcs[npc_id])
		_objects.add_child(npc)
		npc.play("idle_down")
	Routines.follow(_world.map, ModuleRegistry.get_module("sky"))
	residents.arrive(_world.map, people)
	_friends.clear()
	_player = PlayerView.create(_pid, _objects)
	_marker = Sprite2D.new()
	_marker.texture = load("res://assets/ui/seta_direita.png")
	_marker.rotation = PI / 2.0
	_marker.scale = Vector2(0.6, 0.6)
	_stage.add_child(_marker)
	_aim = TargetMark.new()
	_aim.z_index = 50
	_aim.hide()
	_stage.add_child(_aim)
	_quest_marks = QuestMarks.new()
	_stage.add_child(_quest_marks)


## Arco que abre a trilha da mata, com os números passando.
func _add_arch(folder: String, cell: Vector2i) -> void:
	var arch := Sprite2D.new()
	arch.texture = load(folder + "entrada.png")
	arch.hframes = 8
	arch.offset = Vector2(0, -16)
	arch.position = Vector2(cell.x + 1, cell.y) * VillageMap.TILE - Vector2(0, 2)
	Glow.add(arch, Vector2(0, -14), Color("6ff7d6"), 72.0)
	_objects.add_child(arch)
	_portals.append(arch)


## A base do sprite fica na posição do nó, que é o que ordena a profundidade.
func _add_prop(texture: Texture2D, corner: Vector2i, cells: Vector2i, parent: Node = _objects) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = Vector2(0, -texture.get_height())
	s.position = Vector2(corner.x, corner.y + cells.y) * VillageMap.TILE
	parent.add_child(s)
	return s


## Alterna com o segundo desenho da região (casa_2, arvore_2) quando ele existe.
func _variant(path: String, i: int) -> Texture2D:
	return load(path + ("_2.png" if i % 2 == 1 and ResourceLoader.exists(path + "_2.png") else ".png"))


func _add_piece(art: String, corner: Vector2i, cells: Vector2i, frame: int, parent: Node) -> Sprite2D:
	var s := _add_prop(load(VILLAGE_ART % art), corner, cells, parent)
	var sheet: Array = SHEETS.get(art, [1, 0])
	s.hframes = sheet[0]
	s.frame = frame
	if sheet[1] > 0:
		_animated.append([s, sheet[0], sheet[1]])
	if art == "lanterna":
		Glow.add(s, Vector2(s.texture.get_width() / float(sheet[0]) / 2.0, 8.0 - s.texture.get_height()))
	return s


## Estabelecimentos, peças avulsas e os efeitos que dão vida à vila.
func _build_village() -> void:
	_sparks = null
	_fish = null
	for id: String in _world.map.places:
		var place := DataRegistry.get_def("places", id)
		if id == BarSite.PLACE and _world.map.bar.art == "":
			continue  # já está no desenho da cidade
		if id == BarSite.PLACE:
			_buildings.append(_add_piece(_world.map.bar.art, _world.map.bar.cell, _world.map.bar.size, 0, _objects))
			continue
		if place.art in ["casa", ""]:
			continue  # casas e peças de ilha já foram desenhadas
		var corner := VillageMap.to_cell(place.cell)
		_buildings.append(_add_piece(place.art, corner, VillageMap.to_cell(place.size), 0, _objects))
		if SMOKE.has(id):
			var smoke := _loose("fumaca_chamine", 4)
			smoke.position = Vector2(corner * VillageMap.TILE) + SMOKE[id]
			smoke.z_index = 1
			smoke.add_to_group(PARTICLES)
			smoke.visible = Settings.value("particles")
			_animated.append([smoke, 4, 5])
	for prop: Dictionary in _world.map.props:
		if prop.flat:
			continue
		var s := _add_piece(prop.art, prop.cell, prop.size, prop.frame, _objects)
		if prop.art == "boneco_treino":
			_dummies[s] = 0.0
		elif prop.art == "bigorna":
			_sparks = _loose("faiscas", 4)
			_sparks.position = s.position + Vector2(8, -14)
			_sparks.z_index = 1
	if _world.map.area == "vila":
		_find_fish_runs()
		_fish = _loose("pesca/sombra_peixe", 4)
		_fish.hide()


## Peças soltas de uma vila de desenho pronto, na posição exata delas.
func _build_island(folder: String) -> void:
	_falls.clear()
	_lesson = null
	var sharp := IslandMap.is_sharp(_world.map.region_id)
	for piece in (_world.map as IslandMap).pieces:
		if piece.art == IslandMap.ARCH:
			_add_arch(folder, Vector2i((piece.position / VillageMap.TILE).round()) + Vector2i(0, 2))
			continue
		var s := Sprite2D.new()
		s.texture = IslandMap.texture_of(folder, piece.art)
		s.centered = false
		var flat: bool = piece.art in IslandMap.FLAT
		var moving: Array = IslandMap.MOVING.get(piece.art, [1, 0])
		s.hframes = moving[0]
		if moving[1] > 0:
			_animated.append([s, moving[0], moving[1]])
		if str(piece.art).begins_with("cachoeira"):
			_falls.append(piece.position + Vector2(s.texture.get_width() / 8.0, s.texture.get_height()))
		s.offset = Vector2.ZERO if flat else Vector2(0, -s.texture.get_height())
		s.position = piece.position - s.offset
		(_stage if flat else _objects).add_child(s)
		if flat:
			_stage.move_child(s, _objects.get_index())
		if s.texture.get_width() > 100 or (sharp and s.texture.get_height() > 40) or (_world.map.area != "vila" and str(piece.art).begins_with("arvore")):
			_buildings.append(s)
		elif piece.art == "poste":
			Glow.add(s, Vector2(16, 14.0 - s.texture.get_height()))
		elif PIECE_LIGHTS.has(piece.art):
			var light: Array = PIECE_LIGHTS[piece.art]
			Glow.add(s, light[0] - Vector2(0, s.texture.get_height()), light[1], light[2])
	for light: Array in (_world.map as IslandMap).lights:
		var lamp := Node2D.new()
		lamp.position = Vector2(light[0], light[1])
		_objects.add_child(lamp)
		Glow.add(lamp, Vector2.ZERO, Color(str(light[2])), float(light[3]))
	if _world.map.area == "vila" and _world.map.region_id == _bell.REGION:
		_lesson = MonkeyLesson.create(_stage, _objects, toast)


## A água avisa da gruta: quanto mais perto das cachoeiras, mais alto.
func _sound_water() -> void:
	if _falls.is_empty() or inventory != null:
		if _water != null:
			_water.stop()
		return
	var me: Vector2 = _world.actor(_pid).get("position", Vector2.INF)
	var near := INF
	for fall in _falls:
		near = minf(near, me.distance_to(fall))
	if _water == null:
		_water = AudioStreamPlayer.new()
		var sound: AudioStreamWAV = WATER_SOUND.duplicate()
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = int(sound.get_length() * sound.mix_rate)
		_water.stream = sound
		add_child(_water)
	if near > WATER_REACH:
		_water.stop()
		return
	_water.volume_db = lerpf(-8.0, -38.0, near / WATER_REACH)
	if not _water.playing:
		_water.play()


func _loose(art: String, frames: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(VILLAGE_ART % art)
	s.hframes = frames
	_objects.add_child(s)
	return s


## Trechos retos do lago, sem píer nem plantas, por onde um peixe cabe nadando.
func _find_fish_runs() -> void:
	_fish_runs.clear()
	var busy := {}
	for prop: Dictionary in _world.map.props:
		if str(prop.art).begins_with("pesca/"):
			for y: int in prop.size.y:
				for x: int in prop.size.x:
					busy[prop.cell + Vector2i(x, y)] = true
	for y: int in _world.map.size.y:
		var length := 0
		for x: int in _world.map.size.x + 1:
			var cell := Vector2i(x, y)
			if _world.map.water.has(cell) and not busy.has(cell):
				length += 1
				continue
			if length >= 4:
				_fish_runs.append([Vector2i(x - length, y), length])
			length = 0


func _animate_village(delta: float) -> void:
	for a: Array in _animated:
		a[0].frame = int(_time * a[2]) % int(a[1])
	if _driver != null and dialogue == null:
		var call := "chamar" if fmod(_time, DRIVER_CALL) < 1.6 else "idle_down"
		if _driver.animation != call:
			_driver.play(call)
	for fact: Dictionary in _combat.events:
		if fact.type == "practice":
			for dummy: Sprite2D in _dummies:
				if fact.pos.distance_to(dummy.position + Vector2(8, -8)) < 4.0:
					_dummies[dummy] = 0.35
	for dummy: Sprite2D in _dummies:
		_dummies[dummy] = maxf(0.0, _dummies[dummy] - delta)
		dummy.frame = 1 if _dummies[dummy] > 0.0 else 0
	if _sparks != null:
		var beat := fmod(_time, 1.6)
		_sparks.visible = beat < 4.0 / 12.0 and Settings.value("particles")
		_sparks.frame = mini(3, int(beat * 12.0))
	if _fish != null and not _fish_runs.is_empty():
		var part := fmod(_time, FISH_CYCLE) / FISH_SWIM
		_fish.visible = part < 1.0
		if _fish.visible:
			var turn := int(_time / FISH_CYCLE)
			var run: Array = _fish_runs[(turn * 5 + 2) % _fish_runs.size()]
			_fish.flip_h = turn % 2 == 1
			var along := 1.0 - part if _fish.flip_h else part
			_fish.position = VillageMap.center_of(run[0]) + Vector2(along * (run[1] - 1) * VillageMap.TILE, 0)
			_fish.frame = int(_time * 6) % 4
	# Quem passa atrás de uma construção continua aparecendo.
	var me: Vector2 = _world.actor(_pid).get("position", Vector2.ZERO)
	for b in _buildings:
		var art := Vector2(b.texture.get_width() / float(b.hframes), b.texture.get_height())
		var behind := me.y < b.position.y and Rect2(b.position - Vector2(0, art.y), art).has_point(me - Vector2(0, 4))
		b.modulate.a = move_toward(b.modulate.a, 0.45 if behind else 1.0, delta * 4.0)


func _build_hud() -> void:
	add_child(_hud)
	add_child(_brega)
	_sky_view = SkyView.create(self)
	_hud.add_child(_sky_view)
	_stick.width_ratio = WalkControls.SIDE
	_hud.add_child(_hurt)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_stick)
	var margin := SafeArea.margins(get_viewport_rect().size)
	var corner := Vector2(margin.x + 8, margin.y + 8)
	_info = _label("", _hud)
	_info.position = corner
	_hearts = HeartsBar.new().setup(HeartsBar.HEART, LIFE_RED)
	_hearts.position = corner + Vector2(4, 42)
	_hud.add_child(_hearts)
	_shields = HeartsBar.new().setup(HeartsBar.SHIELD, Color("6fb7ee"))
	_shields.position = corner + Vector2(4, 56)
	_hud.add_child(_shields)
	_ails = _label("", _hud)
	_ails.add_theme_font_size_override("font_size", 8)
	var smoke := StyleBoxFlat.new()  # legível em cima de qualquer chão
	smoke.bg_color = Color("191326c0")
	smoke.set_expand_margin_all(2)
	_ails.add_theme_stylebox_override("normal", smoke)
	_alcoholism_bar = _bar("energia", corner + Vector2(0, 70))
	_alcoholism = _label("", _hud)
	_alcoholism.position = corner + Vector2(100, 70)
	_alcoholism.add_theme_font_size_override("font_size", 8)
	_edge(_info)
	_edge(_alcoholism)
	_xp_bar.position = corner + Vector2(0, 82)
	_hud.add_child(_xp_bar)
	_purse = CoinPurse.create(corner + Vector2(100, 80))
	_hud.add_child(_purse)
	_boss_bar = BossBar.new()
	_hud.add_child(_boss_bar)
	_hud.add_child(_goal_bar)
	_hud.add_child(_training_hud)
	_hud.add_child(_wave_hud)
	_hud.add_child(_boss_speech)
	_effects = _label("", _hud)
	_effects.position = corner + Vector2(0, 122)
	_objective = _label("", _hud)
	_objective.position = corner + Vector2(0, 100)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.add_theme_font_size_override("font_size", MenuKit.MEDIUM)
	_objective.add_theme_color_override("font_color", Color("ffcb54"))
	var shade := StyleBoxFlat.new()  # o objetivo passa por cima de grama clara
	shade.bg_color = Color("191326b0")
	shade.set_expand_margin_all(3)
	_objective.add_theme_stylebox_override("normal", shade)
	_objective.self_modulate.a = 0.0
	_effects.add_theme_font_size_override("font_size", 8)
	minimap = MINIMAP.instantiate()
	minimap.opened.connect(open_map)
	_hud.add_child(minimap)
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = Color("191326e8")
	plaque.border_color = MapArt.GOLD
	plaque.border_width_left = 2
	plaque.expand_margin_left = 5
	plaque.expand_margin_right = 3
	plaque.expand_margin_top = 2
	plaque.expand_margin_bottom = 2
	_domain_hud.install(_hud, plaque, _combat, _pid, _is_busy, toast)
	_touch.visibility_changed.connect(func() -> void:
		_stick.enabled = _touch.visible  # uma tela por cima solta o analógico
		_sync_minimap())
	_toast = _label("", _hud)
	_reward_card = QuestRewardCard.new()
	_hud.add_child(_reward_card)
	EventBus.quest_rewarded.connect(_on_quest_rewarded)
	_downed_hud.top = margin.y + 60
	_hud.add_child(_downed_hud)
	_hint = _label("", _hud)
	for note: Label in [_toast, _hint]:
		SpeechBox.dress_note(note).hide()
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.clip_text = true  # a altura sai de _fit_note(), e não da largura do quadro anterior
	_hud.add_child(_weapon_card)
	_hud.add_child(_pointers)
	_hud.add_child(_touch)
	_action = _touch_button("toque_ataque", "attack", "Atacar")
	_quick = _touch_button("toque_interagir", "interact", "Pegar")
	_quick.hide()
	var dodge := _touch_button("toque_habilidade", "dodge", "Esquiva")
	_power = _touch_button("toque_ataque", "special", "Poder")
	_power_face = Sprite2D.new()
	_power_face.position = Vector2(12, 12)
	_power.add_child(_power_face)
	_power.texture_normal = load("res://assets/ui/atalho.png")
	_power.get_child(0).position = Vector2(-12, 24)
	_tech = _touch_button("toque_habilidade", "technique", "Técnica")
	_swap = _touch_button("toque_ataque", "swap_weapon", "Arma")
	_swap.texture_normal = load("res://assets/ui/atalho.png")
	_swap_icon = Sprite2D.new()
	_swap_icon.position = Vector2(12, 12)
	_swap.add_child(_swap_icon)
	_swap_sign = Sprite2D.new()
	_swap_sign.texture = load("res://assets/ui/trocar.png")
	_swap_sign.position = Vector2(20, 4)
	_swap.add_child(_swap_sign)
	_wear = ColorRect.new()
	_wear.position = Vector2(3, 20)
	_wear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swap.add_child(_wear)
	_skill = _touch_button("atalho", "weapon_skill", "Magia")
	_skill_icon = Sprite2D.new()
	_skill_icon.position = Vector2(12, 12)
	_skill.add_child(_skill_icon)
	_charge_pad = _touch_button("toque_carga", "charge", "Carga")
	_pads = [[_action, WalkControls.MAIN], [dodge, Vector2(156, 88)], [_tech, Vector2(236, 88)], [_swap, Vector2(69, 168)],
		[_power, Vector2(149, 168)], [_skill, Vector2(229, 168)], [_quick, Vector2(300, 54), 0.68], [_charge_pad, Vector2(309, 128)]]
	var island := StyleBoxFlat.new()
	island.bg_color = Color(0.106, 0.078, 0.141, 0.82)
	island.border_color = Color("6d5a86")
	island.set_border_width_all(1)
	island.set_corner_radius_all(9)
	island.shadow_color = Color(0, 0, 0, 0.35)
	island.shadow_size = 3
	island.shadow_offset = Vector2(0, 3)
	_drinks.add_theme_stylebox_override("panel", island)
	_drinks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drinks_pad = _touch_button("ilha_escolher", "", "")
	_drinks.show_behind_parent = true
	_drinks_pad.add_child(_drinks)
	_drinks_pad.pressed.connect(open_drink_picker)
	for i in _alchemy.SLOTS:
		var b := _touch_button("atalho", "potion_%d" % (i + 1), "")
		b.scale = Vector2(1.25, 1.25)
		var icon := Sprite2D.new()
		icon.position = Vector2(12, 12)
		b.add_child(icon)
		b.get_child(0).position = Vector2(-12, 24)  # doses ou espera
		_potion_buttons.append(b)
	_bag = _touch_button("atalho", "inventory", "Bolsa")
	_bag.scale = Vector2(1.5, 1.5)
	_bag.get_child(0).position = Vector2(-12, 24)
	var bag_icon := Sprite2D.new()
	bag_icon.texture = load("res://assets/ui/icone_inventario.png")
	bag_icon.position = Vector2(12, 12)
	_bag.add_child(bag_icon)
	_pet_pad = _touch_button("atalho", "pet_commands", "Pet")
	_pet_pad.scale = Vector2(1.5, 1.5)
	_pet_pad.get_child(0).position = Vector2(-12, 24)
	var paw := Sprite2D.new()
	paw.texture = load("res://assets/pets/pata.png")
	paw.position = Vector2(12, 12)
	_pet_pad.add_child(paw)
	_menu_pad = _touch_button("toque_menu", "menu", "Menu")
	_menu_pad.scale = Vector2(1.25, 1.25)
	_skills = _touch_button("atalho", "skills", "")
	_skills.scale = Vector2(1.5, 1.5)
	_skills.get_child(0).position = Vector2(-12, 24)
	var skills_icon := Sprite2D.new()
	skills_icon.texture = load("res://assets/ui/evolucao/evoluir.png")
	skills_icon.position = Vector2(12, 12)
	_skills.add_child(skills_icon)


## O Personalizável pode ganhar ou trocar o especial no meio da aventura.
func _draw_power_face() -> void:
	var id: String = ModuleRegistry.get_module("character").power(_pid)
	if id != _power_id:
		_power_id = id
		_power_face.texture = PowerArt.icon(id)
	if id == Jokenpo.POWER and _combat.player(_pid).get("next_hand", "") != "":  # a mão que vem
		_power_face.texture = JoArt.hand_icon(_combat.player(_pid).next_hand)


## Depois do primeiro poder, a bolsa pulsa e diz onde tocar até ser aberta.
func _pulse_bag() -> void:
	var waiting: bool = Unlocks.of(ModuleRegistry.get_module("character").sheet(_pid)).get("tutorial", "") == Unlocks.WAITING \
		or ModuleRegistry.get_module("character").must_swap(_pid)
	_glow_pads()
	if _bag_tip == null:
		if not waiting:
			return
		_bag_tip = SpeechBox.dress(_label("", _hud))
	_bag_tip.visible = waiting and not _is_busy()
	_bag.modulate = Color.WHITE.lerp(Color(1.7, 1.5, 0.8), 0.5 + 0.5 * sin(_time * 6.0)) if waiting else Color.WHITE
	if not waiting:
		return
	_bag_tip.text = ("Aperte %s!" % Shortcuts.label("inventory")) if Shortcuts.visible() else "Toque aqui!"
	_bag_tip.size = Vector2.ZERO
	var at := _bag.position + Vector2(36 - _bag_tip.get_minimum_size().x, 58 + 3.0 * sin(_time * 6.0))
	_bag_tip.position = at.round()


## No palco, o botão que a dica pede também pulsa.
func _glow_pads() -> void:
	var want: String = _combat.training.stage.beat().get("until", "") if _stage_view != null else ""
	var glow := Color.WHITE.lerp(Color(1.7, 1.5, 0.8), 0.5 + 0.5 * sin(_time * 6.0))
	for pad: Array in [[_power, ["especial", "poder", "roubou"]], [_drinks_pad, ["bebeu"]]]:
		pad[0].self_modulate = glow if want in pad[1] else Color.WHITE
	for i in _potion_buttons.size():
		_potion_buttons[i].self_modulate = glow if want == "bebeu" and int(_alchemy.potions(_pid)[i].doses) > 0 else Color.WHITE


func _on_quest_rewarded(player_id: String, reward: Dictionary) -> void:
	if player_id == _pid:
		_reward_card.enqueue(reward)


func _bar(art: String, pos: Vector2) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = load("res://assets/ui/barra_%s.png" % art)
	b.texture_progress = load("res://assets/ui/preenchimento_%s.png" % art)
	b.texture_progress_offset = Vector2(4, 3)
	b.position = pos
	b.max_value = 1.0
	b.step = 0.001
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(b)
	return b


## As ondas ficam no alto, no meio; com um objetivo na sala, descem uma linha.
func _draw_wave_hud() -> void:
	var trip: Dictionary = _world.trip()
	var busy: bool = _is_busy()
	_wave_hud.refresh({} if busy else _combat.waves.view, "" if busy else trip.get("name", ""),
		"Andar %d/%d" % [trip.get("floor", 1), trip.get("floors", 1)], _goal_bar.visible, get_process_delta_time())
	_wave_hud.position = _goal_bar.position + Vector2(0, RoomGoalBar.HEIGHT + 2.0 if _goal_bar.visible else 0.0)
	var free: float = maxf(SafeArea.margins(get_viewport_rect().size).y + 60.0, _below_goals())
	_downed_hud.top = free  # o cartão de quem caiu desce para não cobrir a contagem


func _draw_hud() -> void:
	_sync_minimap()
	_domain_hud.refresh(_touch.visible and _brawl == null, _world.map is DungeonMap, _camera, _room_camera.zoom, _world)
	for c: CanvasItem in [_alcoholism_bar, _alcoholism, _xp_bar, _objective, _effects]:
		c.visible = _brawl == null and not Settings.value("compact_hud")
	_purse.visible = _brawl == null
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var level := int(sheet.progression.level)
	var place: String = DataRegistry.get_def("regions", _world.map.region_id).name
	var trail := IslandMap.area_name(_world.map.region_id, _world.map.area)
	place = trail if trail != "" else AREA_NAMES.get(_world.map.area, "") + place
	var boss := {} if _is_busy() else BossBar.pick(_combat, _world.actor(_pid).get("position", Vector2.ZERO))
	_boss_speech.refresh(boss, get_process_delta_time())
	_boss_bar.refresh(boss, get_process_delta_time())
	_info.visible = boss.is_empty()  # a barra do chefe fica no lugar do nome
	_goal_bar.refresh(_combat.goals.view)
	_training_hud.refresh(_combat.training, _pid, _is_busy())
	# No treino os números ocupam o lugar do objetivo, e os efeitos descem.
	_effects.position.y = _objective.position.y + (TrainingHud.HEIGHT + 4.0 if _training_hud.visible else maxf(22.0, _objective.size.y + 6.0))
	_draw_wave_hud()
	var floor_map := _expedition()
	if floor_map != null:
		place = "%s: andar %d" % [floor_map.definition().name, floor_map.floor_number]
	if _combat.training.on():
		place = floor_map.definition().name if _brawl == null else "Bora Bora"
	_write_objective("" if _combat.training.on() else _quests.objective(_pid))
	_watch_rumors()
	var mode: String = _world.difficulty.current.title
	_info.text = "%s  Nv %d%s\n%s" % [sheet.identity.name, level, "" if mode == "" else "  " + mode, place]
	var p: Dictionary = _combat.player(_pid)
	_hearts.show_points(p.get("hp", 0.0), int(p.get("max_hp", 0)))
	_shields.show_points(p.get("shield", 0.0), int(p.get("max_shield", 0)))
	_alcoholism_bar.value = p.get("alcoholism", 0.0) / float(p.get("max_alcoholism", 1))
	_alcoholism.text = "Alcoolismo %d/%d%s" % [int(p.get("alcoholism", 0.0)), int(p.get("max_alcoholism", 0)), _drain(p)]
	_draw_ails(p)
	_xp_bar.refresh(int(sheet.progression.xp), CharacterRules.xp_goal(level), level, get_process_delta_time())
	_swap_icon.texture = WeaponArt.texture("mao", _combat.weapon(_pid))
	var slots: Array = _combat.loadout(_pid).weapons
	_swap_sign.visible = slots[0] != slots[1]
	_draw_wear(_combat.held(_pid))
	var skill: Dictionary = _combat.skills.active(_pid)
	_skill.visible = not skill.is_empty() and not _peace
	_draw_power_face()
	_power.visible = not _peace and _power_id != ""
	_pulse_bag()
	if _skill.visible:
		var skill_rest: float = p.get("skill_rest", 0.0)
		_skill_icon.texture = WeaponArt.skill_icon(skill.id)
		_skill.modulate = Color.WHITE if skill_rest <= 0.0 else Color(0.5, 0.5, 0.55)
		(_skill.get_child(0) as Label).text = "%ds" % ceili(skill_rest) if skill_rest > 0.0 else "Magia"
	var points := Evolution.points(sheet.progression)
	(_skills.get_child(0) as Label).text = "+%d" % points if points > 0 else ""
	if _known_points >= 0 and points > _known_points and inventory == null:
		toast("Ponto de habilidade! Abra Evoluir Habilidades.")
	_known_points = points
	var potions: Array = _alchemy.potions(_pid)
	for i in _potion_buttons.size():
		var potion: Dictionary = potions[i]
		var wait: float = _alchemy.cooldown_left(_pid, i)
		var icon: Sprite2D = _potion_buttons[i].get_child(-1)
		icon.texture = Seals.icon(Seals.of(potion))
		icon.modulate = Color.WHITE if wait <= 0.0 and int(potion.doses) > 0 else Color(0.35, 0.35, 0.4)
		(_potion_buttons[i].get_child(0) as Label).text = "" if Seals.is_empty(potion) else ("%ds" % ceili(wait) if wait > 0.0 else "x%d" % int(potion.doses))
	var lines := PackedStringArray()
	for pid: String in _world.player_ids():
		var ally: Dictionary = _combat.player(pid)
		if pid != _pid and not ally.is_empty():
			lines.append("%s: %s" % [ModuleRegistry.get_module("character").sheet(pid).identity.name,
				"caiu!" if ally.down else "vida %s de %s" % [CharacterRules.hearts_text(ceili(ally.hp)), CharacterRules.hearts_text(ally.max_hp)]])
	var species: String = _companions.active(_pid)
	if species != "":
		lines.append("%s Nv %d" % [DataRegistry.get_def("companions", species).name, int(_companions.bonded(_pid, species).level)])
	var mine: Dictionary = _pets.out.get(_pid, {})
	_pet_pad.visible = not mine.is_empty()
	if not mine.is_empty():
		var pet: Dictionary = _pets.entry(_pid, mine.species)
		if not pet.is_empty():
			lines.append("%s Nv %d%s" % [pet.name, int(pet.level), ", descansando %ds" % ceili(mine.tired) if mine.tired > 0.0 else ""])
		(_pet_pad.get_child(0) as Label).text = "%ds" % ceili(mine.rest) if mine.rest > 0.0 else "Pet"
	var active: bool = p.get("power", "") != ""
	var rest: float = p.get("power_rest", 0.0)
	(_power.get_child(0) as Label).text = "%ds" % ceili(rest) if rest > 0.0 else "Poder"
	_power.self_modulate = Color("ffcb54") if active else (Color(0.4, 0.4, 0.45) if rest > 0.0 else Color.WHITE)
	var technique: Dictionary = _combat.specs.technique(_pid)
	_tech.visible = not _peace and not technique.is_empty()
	if _tech.visible:
		var tech_rest: float = p.get("tech_rest", 0.0)
		var ready: bool = tech_rest <= 0.0 and p.get("alcoholism", 0.0) >= float(technique.cost)
		(_tech.get_child(0) as Label).text = "%ds" % ceili(tech_rest) if tech_rest > 0.0 else "Técnica"
		_tech.self_modulate = Color.WHITE if ready else Color(0.4, 0.4, 0.45)
	_place_charge()
	if active:
		lines.append("%s %ds" % [RacePowers.of(p).name, ceili(minf(p.power_left, RacePowers.time_of(p)))])
	if p.get("after", "") != "":
		if p.get("echo", PowerUpgrades.NEVER) != PowerUpgrades.NEVER:
			lines.append("Hexu fora do corpo")
		lines.append("%s %ds" % [RacePowers.def(p.after).after.name, ceili(p.after_left)])
	for pick: Array in _combat.blessings.picks:
		var info := Blessings.info(pick)
		lines.append(info.name if Blessings.is_perk(pick) else info.gain)
	_brega.refresh(_world.player_ids().any(func(pid: String) -> bool: return _combat.player(pid).get("copied", false)))
	for effect: Dictionary in _alchemy.effects(_pid):
		lines.append("%s %ds" % [effect.name, ceili(float(effect.left))])
	_effects.text = "\n".join(lines)


func _show_defeat() -> void:
	_close_map()
	_close_menu()
	_close_dialogue()
	_touch.hide()
	defeat_panel = ColorRect.new()
	(defeat_panel as ColorRect).color = Color(0.08, 0.05, 0.12, 0.8)
	_hud.add_child(defeat_panel)
	defeat_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	defeat_panel.add_child(column)
	var title := _label("Você caiu!", column)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note := _label("Nada se perdeu, fora a pose.", column)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wake := _menu_button("Acordar na vila", column, recover)
	wake.custom_minimum_size.x = 300
	wake.grab_focus()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH


func _menu_button(text: String, parent: Node, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("hover", load("res://assets/ui/botao.tres"))
	b.add_theme_stylebox_override("pressed", load("res://assets/ui/botao_pressionado.tres"))
	b.add_theme_stylebox_override("disabled", load("res://assets/ui/botao_desativado.tres"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## TouchScreenButton aceita um dedo no analógico e outro no botão ao mesmo tempo.
func _touch_button(art: String, action: String, text: String) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = load("res://assets/ui/%s.png" % art)
	b.scale = Vector2(1.75, 1.75)
	b.action = action
	_touch.add_child(b)
	var l := _label(text, b)
	l.add_theme_font_size_override("font_size", 8)
	_edge(l)
	l.position = Vector2(-8, 32)
	l.size.x = 48
	l.pivot_offset = Vector2(24, 0)
	l.scale = Vector2(0.8, 0.8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Shortcuts.visible() and action != "":
		var tag := _label("", b)
		tag.add_theme_font_size_override("font_size", 8)
		tag.add_theme_color_override("font_color", Color("1b1424"))
		tag.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color("e4be76")
		plate.set_corner_radius_all(2)
		plate.content_margin_left = 2
		plate.content_margin_right = 2
		tag.add_theme_stylebox_override("normal", plate)
		tag.position = Vector2(-2, -5)
		tag.set_meta("action", action)
		_key_tags.append(tag)
	return b


## Barra de durabilidade no botão da arma, e o aviso quando está acabando.
func _draw_wear(w: Dictionary) -> void:
	_wear.visible = w.get("fused", false)
	var label: Label = _swap.get_child(0)
	label.text = SmithTrade.condition(w) if SmithTrade.is_low(w) else "Arma"
	label.modulate = Color("ff6b5a") if SmithTrade.is_low(w) else Color.WHITE
	if _wear.visible:
		var left := clampf(float(w.durability) / float(w.max_durability), 0.0, 1.0)
		_wear.size = Vector2(maxf(1.0, 18.0 * left), 2)
		_wear.color = Color("ff6b5a") if SmithTrade.is_low(w) else Color("8fd66a")


## O botão da carga fica na primeira vaga ao lado dos outros e some quando não serve:
## na vila, com arma que não carrega ou no modo em que segurar Atacar já carrega.
func _place_charge() -> void:
	_charge_pad.visible = Settings.value("attack_mode") == 0 and WeaponMoves.can_charge(_combat.weapon(_pid)) \
		and (_world.map.area != "vila" or (_can_practice() and WeaponMoves.dummy_near(_world.map, _world.actor(_pid).position) != Vector2.INF))
	var spot := Vector2(229, 168) if not _skill.visible else (Vector2(236, 88) if not _tech.visible else Vector2(309, 128))
	if _pads[-1][1] != spot:
		_pads[-1][1] = spot
		_layout_touch()


func _layout_touch() -> void:
	var view := get_viewport_rect().size
	var margin := SafeArea.margins(view)
	minimap.position = Minimap.spot(view, margin)
	_domain_hud.layout(view, margin)
	_goal_bar.position = Vector2(roundf(minf((view.x - RoomGoalBar.WIDTH) / 2.0, view.x - margin.z - 280 - RoomGoalBar.WIDTH)), margin.y + 52)
	_training_hud.position = Vector2(margin.x + 8, margin.y + 106)
	_boss_speech.base = Vector2(roundf(maxf(margin.x + 8, minf((view.x - BossSpeech.WIDTH) / 2.0, view.x - margin.z - 244 - BossSpeech.WIDTH))), view.y - margin.w - 46)
	if Settings.value("left_handed"):  # os botões estão do outro lado
		_boss_speech.base.x = roundf(minf(maxf((view.x - BossSpeech.WIDTH) / 2.0, margin.x + 244), view.x - margin.z - BossSpeech.WIDTH - 8))
	var corner := view - Vector2(margin.z, margin.w)
	var mini: bool = _brawl == null and _stage_view == null and Settings.value("minimap")
	var reach := Vector2.ZERO
	for pad in _pads:
		reach = reach.max(pad[1])
	var fit := WalkControls.fit_buttons(view, reach)
	var pad_scale := 0.78 if Shortcuts.visible() else 1.0
	for pad in _pads:
		pad[0].scale = Vector2.ONE * WalkControls.SCALE * fit.scale * pad_scale * (pad[2] if pad.size() > 2 else 1.0)
		pad[0].position = WalkControls.place(pad[0], fit.corner - pad[1] * fit.scale - fit.shift)
	var taken: float = reach.x * fit.scale + fit.shift.x + 12.0
	_note_from = margin.x + (taken if Settings.value("left_handed") else 8.0)
	_note_to = view.x - margin.z - (8.0 if Settings.value("left_handed") else taken)
	_menu_pad.position = Vector2(corner.x - (148 if mini else 48), margin.y + Minimap.BELOW_POTIONS + (8 if _brawl != null else 0))
	# A ilhinha das bebidas escolhidas flutua no alto, antes dos atalhos.
	var picked := range(_potion_buttons.size()).filter(DrinkPicker.shown)
	_drinks.size = Vector2(30 + picked.size() * 34, 44)
	var shore := Vector2(corner.x - 142 - _drinks.size.x, margin.y + 6)
	_drinks_pad.scale = Vector2.ONE
	_drinks_pad.position = shore + Vector2(_drinks.size.x - 21, 7)
	_drinks.position = shore - _drinks_pad.position
	_boss_bar.place(Vector2(margin.x + 8, margin.y + 6), shore.x - 8)
	for i in _potion_buttons.size():
		_potion_buttons[i].visible = i in picked
		_potion_buttons[i].position = shore + Vector2(6 + picked.find(i) * 34, 3)
	_bag.position = Vector2(corner.x - 44, margin.y + 8)
	_skills.position = Vector2(corner.x - 90, margin.y + 8)
	_pet_pad.position = Vector2(corner.x - 136, margin.y + 8)


## Aplica as preferências que esta cena desenha. As de som e de tela são do Settings.
func _apply_settings() -> void:
	_layout_touch()
	_touch.modulate.a = Settings.value("button_opacity")
	for tag in _key_tags:
		tag.text = Shortcuts.label(tag.get_meta("action"))
	_sync_minimap()
	_toast.add_theme_font_size_override("font_size", NOTE_SIZES[Settings.value("toast_size")])
	for c: CanvasItem in [_alcoholism_bar, _alcoholism, _xp_bar, _objective, _effects]:
		c.visible = not Settings.value("compact_hud")
	get_tree().call_group(PARTICLES, "set_visible", Settings.value("particles"))
	get_tree().call_group(Glow.GROUP, "set_visible", Settings.value("lights"))


## O fundo escuro do objetivo acompanha o texto e some com ele.
func _write_objective(text: String) -> void:
	if text == _objective.text:
		return
	var used := FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, OBJECTIVE_WIDTH, MenuKit.MEDIUM)
	_objective.text = ""
	var gaps := roundi(used.y / FONT.get_height(MenuKit.MEDIUM)) - 1  # sem o espaço entre as linhas, a última sumia
	_objective.size = Vector2(minf(OBJECTIVE_WIDTH, used.x + 2.0), used.y + gaps * _objective.get_theme_constant("line_spacing"))
	_objective.text = text
	_objective.self_modulate.a = 0.0 if text == "" else 1.0


func _label(text: String, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("f4e7c9"))
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(l)
	return l


## Contorno escuro, para a letra clara aparecer também em piso branco. A fonte é
## desenhada em pixels e não aceita o contorno do próprio Label.
func _edge(l: Label) -> void:
	var back := Control.new()
	back.show_behind_parent = true
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(back)
	l.draw.connect(back.queue_redraw)
	back.draw.connect(func() -> void:
		var tall := l.get_theme_font_size("font_size")
		var step := l.get_line_height() + l.get_theme_constant("line_spacing")
		var lines := l.text.split("\n")
		for i in lines.size():
			for side: Vector2 in EDGE:
				back.draw_string(FONT, side + Vector2(0, FONT.get_ascent(tall) + i * step), lines[i], l.horizontal_alignment,
					l.size.x if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else -1.0, tall, Color("1b1424")))


func _show_dialogue(view: Dictionary) -> void:
	var options: Array = []
	for i: int in view.options.size():
		options.append([view.options[i], choose.bind(i)])
	_open_panel(DataRegistry.get_def("npcs", view.npc).name, view.text, options)
	_back = func() -> void:
		GameSession.request("quests.leave", {})
		_close_dialogue()


## Caixa de conversa. Cada opção é [texto, ação], e a última é a saída: é o que o
## botão Voltar faz.
func _open_panel(title: String, body: String, options: Array) -> void:
	_close_dialogue()
	_close_map()
	_hint.text = ""
	_touch.hide()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", SpeechBox.style)
	panel.custom_minimum_size.x = 560
	_hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var gap := Control.new()  # lugar das bandeirinhas
	gap.custom_minimum_size.y = 6
	box.add_child(gap)
	SpeechBox.adorn(panel, _label(title, null))
	var text := SpeechBox.white(_label(body, box))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 534
	box.add_child(gap.duplicate())
	var answers: Array = []
	for i in options.size():
		var b := _menu_button(options[i][0], box, options[i][1])
		answers.append(b)
		if i == 0:
			b.grab_focus()
	_back = options[-1][1]
	TypedText.start(text, answers)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -8 - SafeArea.margins(get_viewport_rect().size).w
	dialogue = panel


func _close_dialogue() -> void:
	_back = Callable()
	if dialogue != null:
		dialogue.queue_free()
		dialogue = null
		_refresh_touch()


## Avisa quando algo que o jogador viu ou ouviu resolve um rumor.
func _watch_rumors() -> void:
	var now := {}
	for r: Dictionary in ModuleRegistry.get_module("rumors").heard(_pid):
		now[r.def.id] = r.state
		if r.state != "" and _rumor_states.get(r.def.id) == "":
			toast("Rumor conferido: %s! Veja no menu, em Missões." % ModuleRegistry.get_module("rumors").TRUTHS[r.state].to_lower(), 4.0)
	_rumor_states = now
