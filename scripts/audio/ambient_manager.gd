extends Node
## AmbientManager (autoload, Módulo 09) — os sons do lugar: pássaros, mata, vento,
## água, caverna e brasa. Cada lugar mistura alguns (data/ambient_places.json), e
## a água cresce perto de lagos e rios. Dentro de casa, tudo chega abafado.
## Só escuta o jogo: não tem estado de partida nem passa pela rede.

const BUS := "Ambiente"

var wanted: Dictionary = {}  # som -> volume pedido, de 0 a 1

var _voices: Dictionary = {}  # som -> {player, level}
var _clock := 0.0
var _duck := 0.0
var _duck_to := 0.0
var _inside := false
var _open := 0.0  # quanto da rua entra no cômodo: 0 fechado, 1 a céu aberto
var _asleep := false
var _wall := AudioEffectLowPassFilter.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := AudioServer.get_bus_index(BUS)  # criado por Settings, com o volume
	AudioServer.add_bus_effect(bus, _wall)
	AudioServer.set_bus_effect_enabled(bus, 0, false)


## No celular, o jogo minimizado não toca.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_asleep = what == NOTIFICATION_APPLICATION_PAUSED
		for voice: Dictionary in _voices.values():
			voice.player.stream_paused = _asleep


func _process(delta: float) -> void:
	if _asleep or not ModuleRegistry.started:
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = rules().every
		look()
	advance(minf(delta, 0.1))


static func rules() -> Dictionary:
	return DataRegistry.get_def("ambient_places", "regras")


## Lê o jogo agora. Durante uma tela de carregamento, tudo segue como estava.
func look() -> void:
	var scene := get_tree().current_scene
	var world := ModuleRegistry.get_module("world")
	if Transitions.busy or world == null:
		return
	var pid := GameSession.local_player_id
	var rooms: Dictionary = ModuleRegistry.get_module("scenery").inside
	_inside = world.map != null and rooms.has(pid)
	_open = float(DataRegistry.get_def("rooms", rooms[pid].room).get("open", 0.0)) if _inside else 0.0
	if world.map == null:
		wanted = {} if scene is OpeningScreen else place("salao" if scene != null and scene.get("lobby") == true else "titulo")
	else:
		wanted = place_of(world.map)
		var near := water_level(world.map, world.actor(pid).get("position", Vector2.INF))
		if near > 0.0:
			wanted["agua"] = maxf(near, wanted.get("agua", 0.0))
		if SkyView.outdoors(world.map):
			var sky := ModuleRegistry.get_module("sky")
			wanted = under_the_sky(wanted, sky.darkness(sky.hour()), float(sky.weather_def().rain))
	var mood := MusicDirector.mood(scene)
	_duck_to = float(rules().fight_db) if MusicManager.fighting() else float(rules().menu_db) if mood != "" else 0.0


static func place(id: String) -> Dictionary:
	return DataRegistry.get_def("ambient_places", id).get("layers", {}).duplicate()


## Mistura de um mapa: a da região, a do elemento dela ou a da área.
static func place_of(map: VillageMap) -> Dictionary:
	var keys: Array[String] = ["%s_%s" % [map.region_id, map.area]]
	for element: String in DataRegistry.get_def("regions", map.region_id).get("element", []):
		keys.append("%s_%s" % [element, map.area])
	for key in keys:
		if DataRegistry.has_def("ambient_places", key):
			return place(key)
	return place(map.area)


## A hora e a chuva mudam a mistura: de noite os pássaros dão lugar aos grilos, e
## na chuva quase todo bicho se cala.
static func under_the_sky(mix: Dictionary, dark: float, rain: float) -> Dictionary:
	var out := mix.duplicate()
	var calm := lerpf(1.0, float(rules().birds_in_rain), minf(1.0, rain * 1.5))
	if dark > 0.0 and maxf(mix.get("passaros", 0.0), mix.get("mata", 0.0)) > 0.0:
		out["grilos"] = float(rules().crickets) * dark * calm
	if mix.has("passaros"):
		out["passaros"] = mix.passaros * (1.0 - dark) * calm
	if rain > 0.0:
		out["chuva"] = float(rules().rain) * rain
	return out


## Quanto se ouve da água, pela célula de água mais perto.
static func water_level(map: VillageMap, from: Vector2) -> float:
	if map.water.is_empty() or from == Vector2.INF:
		return 0.0
	var reach := int(rules().water_cells)
	var me := VillageMap.cell_of(from)
	var best := float(reach)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if map.water.has(me + Vector2i(x, y)):
				best = minf(best, Vector2(x, y).length())
	return (1.0 - best / reach) * float(rules().water)


## Anda as passagens. Separado do _process para os testes.
func advance(delta: float) -> void:
	_duck = move_toward(_duck, _duck_to, delta * 12.0)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(BUS), 0, _inside)
	_wall.cutoff_hz = float(rules().indoors_hz) * pow(20000.0 / float(rules().indoors_hz), _open)
	for id: String in wanted:
		if not _voices.has(id) and wanted[id] > 0.0:
			_voices[id] = {"player": _new_player(id), "level": 0.0}
	for id: String in _voices.keys():
		var voice: Dictionary = _voices[id]
		var player: AudioStreamPlayer = voice.player
		var goal := float(wanted.get(id, 0.0)) * (lerpf(float(rules().indoors), 1.0, _open) if _inside else 1.0)
		voice.level = move_toward(voice.level, goal, delta / float(rules().fade))
		if voice.level <= 0.0 and goal <= 0.0:
			_voices.erase(id)
			player.queue_free()
			continue
		player.volume_db = linear_to_db(maxf(0.0001, voice.level)) + _duck + float(DataRegistry.get_def("ambients", id).gain_db)


func _new_player(id: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var sound: AudioStreamOggVorbis = load(DataRegistry.get_def("ambients", id).file)
	sound.loop = true
	player.stream = sound
	player.bus = BUS
	player.volume_db = -80.0
	add_child(player)
	player.play(randf() * sound.get_length())  # duas visitas não começam iguais
	return player
