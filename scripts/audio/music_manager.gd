extends Node
## MusicManager (autoload, Módulo 09) — a única fonte de música contínua do jogo.
##
## A cada 0,25 s pergunta ao MusicDirector o que acontece e leva o som até lá:
## uma faixa sobe, todas as outras descem. Como cada faixa só persegue um volume,
## trocar depressa nunca deixa duas tocando nem recomeça a que já toca.
##
## Quem tem música própria (o fliperama, um bar) reserva o som com claim():
##   MusicManager.claim(self)            silêncio, para tocar o próprio AudioStreamPlayer
##   MusicManager.claim(self, "brega")   uma faixa de data/music_tracks.json
##   MusicManager.claim(self, "brega", 0.3)   a mesma, abafada (1 é a faixa inteira)
## e devolve com release(self) ou ao sair da árvore. A música volta de onde parou.

signal track_changed(id: String)

const BUS := "Trilha"  # passa por Musica, que tem o volume escolhido pela pessoa
const BASE := "base"

var state := ""       # situação em music_states.json
var track := ""       # faixa que sobe ou já toca; vazio é silêncio
var intensity := 0.0  # 0 a 100, já suavizada

var _voices: Dictionary = {}    # faixa -> {player, level (0 a 1)}
var _claims: Array[Array] = []  # [nó, faixa, abertura]; vale a última
var _open := 1.0      # abertura do lugar que reservou o som, já suavizada
var _fade := 0.85
var _clock := 0.0
var _calm := 0.0      # segundos que faltam para a intensidade começar a cair
var _wanted := 0.0
var _duck := 0.0      # decibéis a menos agora
var _duck_to := 0.0
var _asleep := false
var _filter := AudioEffectLowPassFilter.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_send(bus, Settings.BUSES["music_volume"])
	AudioServer.add_bus_effect(bus, _filter)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	Settings.changed.connect(func(key: String) -> void:
		if key == "base_music":
			_choose())


## No celular, o jogo minimizado não toca.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_asleep = what == NOTIFICATION_APPLICATION_PAUSED
		for voice: Dictionary in _voices.values():
			voice.player.stream_paused = _asleep or voice.level <= 0.0


func _process(delta: float) -> void:
	if _asleep or not ModuleRegistry.started:
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = _rules("reacao").every
		look()
	advance(minf(delta, 0.1))  # um quadro lento não corta a passagem


## Faixas que a pessoa pode escolher, na ordem de Settings.
static func bases() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in DataRegistry.list_defs("music_tracks"):
		if def.base:
			out.append(def)
	return out


static func base_track() -> String:
	return bases()[Settings.value("base_music")].id


func claim(by: Node, id := "", open := 1.0) -> void:
	# Trocar de faixa não passa pela música de base nem perde o lugar na fila.
	var at := _claims.find_custom(func(c: Array) -> bool: return is_same(c[0], by))
	if at < 0:
		_claims.append([by, id, open])
	else:
		_claims[at] = [by, id, open]
	if not by.tree_exiting.is_connected(release.bind(by)):
		by.tree_exiting.connect(release.bind(by))
	_choose()


func release(by: Node) -> void:
	var left := _claims.filter(func(c: Array) -> bool: return is_instance_valid(c[0]) and c[0] != by)
	if left.size() != _claims.size():
		_claims.assign(left)
		_choose()


## Há luta em volta deste jogador?
func fighting() -> bool:
	return _wanted > 0.0


## Lê o jogo agora. Durante uma tela de carregamento, tudo segue como estava.
func look() -> void:
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	if Transitions.busy or world == null or combat == null:
		return
	var scene := get_tree().current_scene
	state = MusicDirector.pick(MusicDirector.happening(scene, world, ModuleRegistry.get_module("scenery")))
	_wanted = MusicDirector.intensity(world, combat, GameSession.local_player_id)
	var low := _rules("abaixar")
	# A pausa antes de um domínio se abrir vale mais que uma janela aberta.
	_duck_to = float(low.dominio) if combat.domain.frozen() else float(low.get(MusicDirector.mood(scene), 0.0))
	for e: Dictionary in combat.enemies.values():
		if e.has("syn") and e.attack in ["explosao", "renascer"]:
			_duck_to = -60.0
		elif Olorff.is_one(e) and e.pose in ["abre", "despeja", "gota", "inverte"]:
			_duck_to = -60.0
	_choose()


func _choose() -> void:
	var def := DataRegistry.get_def("music_states", state) if state != "" else {}
	var id: String = def.get("track", "")
	if not _claims.is_empty():
		id = _claims.back()[1]
	if id == BASE:
		id = base_track()
	if id == track:
		return
	track = id
	_fade = float(def.get("fade", 0.85))
	if track != "" and not _voices.has(track):
		_voices[track] = {"player": _new_player(track), "level": 0.0}
	track_changed.emit(track)


func _new_player(id: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load(DataRegistry.get_def("music_tracks", id).file)
	song.loop = true
	player.stream = song
	player.bus = BUS
	player.volume_db = -80.0
	add_child(player)
	player.play()
	return player


## Anda as passagens. Separado do _process para os testes.
func advance(delta: float) -> void:
	_follow(delta)
	_duck = move_toward(_duck, _duck_to, float(_rules("abaixar").speed) * delta)
	var reacts: bool = state != "" and _claims.is_empty() and DataRegistry.get_def("music_states", state).reacts
	_open = move_toward(_open, 1.0 if _claims.is_empty() else float(_claims.back()[2]), delta * 1.5)
	var open := _openness() if reacts else _open
	_tone(open)
	var quiet := _duck + lerpf(float(_rules("reacao").calm_db), 0.0, open)
	for id: String in _voices.keys():
		var voice: Dictionary = _voices[id]
		var player: AudioStreamPlayer = voice.player
		voice.level = move_toward(voice.level, 1.0 if id == track else 0.0, delta / _fade)
		player.stream_paused = voice.level <= 0.0
		if voice.level <= 0.0 and not _keeps(id):
			_voices.erase(id)
			player.queue_free()
			continue
		# A curva do seno mantém a soma das duas faixas estável no meio da passagem.
		player.volume_db = linear_to_db(maxf(0.0001, sin(voice.level * PI / 2.0))) + quiet \
			+ float(DataRegistry.get_def("music_tracks", id).gain_db)


## A faixa calada que ainda vai voltar espera pausada; as outras saem da memória.
func _keeps(id: String) -> bool:
	return id == base_track() or (state != "" and MusicDirector.priority(state) >= MusicDirector.priority("masmorra"))


## Sobe depressa. Depois da luta, espera e desce devagar, para uma criatura
## derrotada não derrubar a música.
func _follow(delta: float) -> void:
	var rules := _rules("reacao")
	if _wanted >= intensity:
		_calm = rules.hold
		intensity = move_toward(intensity, _wanted, float(rules.rise) * delta)
	elif _calm > 0.0:
		_calm -= delta
	else:
		intensity = move_toward(intensity, _wanted, float(rules.fall) * delta)


## 0: abafada, longe da luta. 1: a faixa inteira.
func _openness() -> float:
	return clampf(intensity / float(_rules("reacao").full), 0.0, 1.0)


func _tone(open: float) -> void:
	var rules := _rules("reacao")
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(BUS), 0, open < 1.0)
	# O ouvido percebe frequência por oitavas, então o filtro abre em potência.
	_filter.cutoff_hz = float(rules.calm_hz) * pow(float(rules.open_hz) / float(rules.calm_hz), open)


static func _rules(id: String) -> Dictionary:
	return DataRegistry.get_def("music_rules", id)
