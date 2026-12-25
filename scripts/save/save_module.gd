extends GameModule
## Módulo 10 — Salvamento, qualidade e builds.
## Mantém a campanha aberta e grava checkpoints. A criação do personagem é
## salva na hora, para que o ritual não possa ser repetido reabrindo o jogo.

## Campanha aberta (vazia = nenhuma).
var campaign: Dictionary = {}

## Segundos entre gravações automáticas: moedas, itens e armas pegos entre um
## acontecimento e outro não se perdem se o jogo fechar de repente.
const AUTOSAVE := 60.0
var _clock: Timer
var _warned := false
var _saved := ""  # resumo do que está no disco (ver unsaved)


func _init() -> void:
	id = "save"
	agent = 10
	title = "Salvamento, qualidade e builds"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world"]


func setup() -> void:
	start_autosave(ModuleRegistry)
	GameSession.register_handler("save.request", func(_intent: Dictionary) -> Dictionary:
		return Intent.ok() if checkpoint() == OK else Intent.fail("save_error"))
	EventBus.character_created.connect(_checkpoint_for)
	EventBus.player_leveled_up.connect(func(pid: String, _level: int) -> void: _checkpoint_for(pid))
	EventBus.skills_changed.connect(_checkpoint_for)
	EventBus.unlock_granted.connect(func(pid: String, _lineage: String, _step: String) -> void: _checkpoint_for(pid))
	EventBus.character_met.connect(func(pid: String, _lineage: String) -> void: _checkpoint_for(pid))
	EventBus.quest_updated.connect(func(_quest: String, _state: String) -> void: checkpoint())
	# Adiado: a conclusão precisa estar na ficha antes de gravar.
	EventBus.expedition_completed.connect(func(pid: String, _id: String) -> void: _checkpoint_for(pid), CONNECT_DEFERRED)
	EventBus.expedition_ranked.connect(func(pid: String, _id: String, _rank: String) -> void: _checkpoint_for(pid), CONNECT_DEFERRED)
	EventBus.forge_used.connect(_checkpoint_for, CONNECT_DEFERRED)
	EventBus.companion_bonded.connect(func(pid: String, _species: String) -> void: _checkpoint_for(pid))
	EventBus.region_entered.connect(func(pid: String, _region: String) -> void: _checkpoint_for(pid))


func start_autosave(host: Node) -> void:
	_clock = Timer.new()
	_clock.wait_time = AUTOSAVE
	_clock.autostart = true
	_clock.process_mode = Node.PROCESS_MODE_ALWAYS
	_clock.timeout.connect(autosave)
	host.add_child(_clock)


## Avisa só na primeira falha seguida, para não encher a tela.
func autosave() -> void:
	if campaign.is_empty() or not GameSession.is_authority():
		return
	var failed := checkpoint() != OK
	if failed and not _warned:
		EventBus.toast_requested.emit("O jogo não conseguiu salvar. Veja o espaço livre.")
	_warned = failed


func new_campaign() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return _activate(CampaignStore.create(GameSession.local_player_id, rng.randi()))


func open_campaign(campaign_id: String) -> Dictionary:
	return _activate(CampaignStore.open(campaign_id, GameSession.local_player_id))


func close_campaign() -> void:
	campaign = {}
	ModuleRegistry.get_module("combat").chronicle.clear()
	ModuleRegistry.get_module("combat").training.clear()
	ModuleRegistry.get_module("world").load_discoveries({})
	GameSession.campaign_id = ""
	_character().unload_all()


## Grava a campanha e as fichas dos participantes carregados.
func checkpoint() -> Error:
	if campaign.is_empty() or not GameSession.is_authority():
		return ERR_UNCONFIGURED
	var players := _gather()
	var mark := _mark(players)
	var err := CampaignStore.save(campaign, players)
	if err == OK:
		_saved = mark
	return err


## Houve progresso depois da última gravação. Andar e deixar o tempo passar não
## contam, mas são gravados em toda saída. Na sala do amigo, quem sabe e quem grava é o anfitrião.
func unsaved() -> bool:
	return not campaign.is_empty() and GameSession.is_authority() and _mark(_gather()) != _saved


## Passa para a campanha o que os módulos guardam e devolve as fichas a gravar.
func _gather() -> Array:
	ModuleRegistry.get_module("world").store_locations()
	ModuleRegistry.get_module("combat").chronicle.flush()
	if not campaign.get("regions") is Dictionary:
		campaign["regions"] = {}
	ModuleRegistry.get_module("world").store_discoveries(campaign.regions)
	var players: Array = []
	for pid: String in campaign.participants:
		var s: Dictionary = ModuleRegistry.get_module("combat").training.saved(pid)
		if not s.is_empty():
			players.append(s)
	return players


## Resumo da campanha e das fichas, sem o que muda sozinho: a hora da gravação, o
## relógio do céu, a posição e o tempo de jogo.
func _mark(players: Array) -> String:
	var shared := campaign.duplicate()
	shared.erase("checkpoint")
	if shared.get("world_changes") is Dictionary and shared.world_changes.get("sky") is Dictionary:
		shared.world_changes = shared.world_changes.duplicate()
		shared.world_changes.sky = shared.world_changes.sky.duplicate()
		shared.world_changes.sky.erase("minutes")
		if shared.world_changes.sky.is_empty():
			shared.world_changes.erase("sky")
	var sheets := players.map(func(s: Dictionary) -> Dictionary:
		var sheet := s.duplicate()
		sheet.erase("location")
		sheet["chronicle"] = AdventurerLog.read(s)
		sheet.chronicle.feats.erase("play_s")
		return sheet)
	return SaveManager.checksum({"campaign": shared, "players": sheets})


## Grava para quem vai sair e chama done(true ou false). O personagem do amigo
## mora na campanha do anfitrião, então é o anfitrião quem grava. Sem campanha
## aberta não há o que perder.
func save_now(done: Callable) -> void:
	if not GameSession.is_authority():
		GameSession.request("save.request", {}, func(r: Dictionary) -> void:
			if done.is_valid():
				done.call(r.ok))
		return
	done.call(campaign.is_empty() or checkpoint() == OK)


## Prepara a ficha de um amigo que entrou na sala. Quem já jogou esta campanha
## recebe o mesmo personagem de volta.
func join_player(player_id: String) -> Error:
	if campaign.is_empty() or not GameSession.is_authority():
		return ERR_UNCONFIGURED
	if _character().sheet(player_id).is_empty():
		var r := CampaignStore.open(campaign.campaign_id, player_id)
		if not r.ok:
			return ERR_FILE_CORRUPT
		_character().load_sheet(r.player)
	if player_id not in campaign.participants:
		campaign.participants.append(player_id)
	return checkpoint()


func _activate(result: Dictionary) -> Dictionary:
	if not result.ok:
		return result
	_character().unload_all()
	ModuleRegistry.get_module("combat").chronicle.clear()
	ModuleRegistry.get_module("combat").training.clear()
	campaign = result.campaign
	ModuleRegistry.get_module("world").load_discoveries(campaign.get("regions"))
	GameSession.campaign_id = campaign.campaign_id
	_character().load_sheet(result.player)
	_saved = _mark(_gather())
	return result


func _checkpoint_for(player_id: String) -> void:
	if not campaign.is_empty() and player_id in campaign.participants:
		checkpoint()


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var path := "user://_selftest/save_module.json"
	var payload := {"probe": 1}  # JSON relido devolve números como float: use int()
	if SaveManager.write(path, "selftest", payload) != OK:
		errs.append("write falhou")
	else:
		var r := SaveManager.read(path, "selftest")
		if not r.ok or int(r.data.get("probe", 0)) != 1:
			errs.append("read não confere: %s" % r.error)
	return errs
