class_name BarMusic
extends Node
## Módulo 09 — a música do Bora Bora. No salão ela toca inteira, no balcão um
## pouco abafada, e do lado de fora só o grave atravessa a parede, mais claro
## quanto mais perto da porta. Toca pelo MusicManager, então a música de base
## desce enquanto o bar está ao alcance e volta de onde parou.

const NEAR := 130.0   # distância da porta em que a música começa a chegar
const FAR := 170.0    # e em que some; a folga evita trocar na beirada
const HALL := 1.0
const COUNTER := 0.7
const STREET := 0.4   # na porta, do lado de fora
const EVERY := 0.1
const MOVED := -1.0
const STEP := 24.0    # quanto andar até a porta para ouvir o bar, chegando já perto dele

static var song := ""   # a que toca ou tocou por último
static var left := 0.0  # segundos até a próxima
static var _won: Array = []  # músicas de missão que este jogador já liberou

var _scene: Node
var _wait := 0.0
var _on := false
var _map: VillageMap  # mapa em que o jogador chegou por último
var _arrival := MOVED  # distância da porta na chegada, que pode ser 0; MOVED depois que ele se mexe


static func create(scene: Node) -> BarMusic:
	var b := BarMusic.new()
	b._scene = scene
	return b


## As músicas do bar a esta hora: de madrugada, só as mais tristes. As de missão
## tocam para quem terminou a missão.
static func songs() -> Array:
	var late: bool = ModuleRegistry.get_module("patrons").is_late()
	return DataRegistry.list_defs("music_tracks").filter(func(t: Dictionary) -> bool: return t.get("bar", false) and (not late or t.get("late", false)) \
		and (not t.has("quest") or ModuleRegistry.get_module("quests").is_done(GameSession.local_player_id, t.quest))) \
		.map(func(t: Dictionary) -> String: return t.id)


## Passa para a próxima música e devolve o nome dela. É o botão da máquina.
static func skip() -> String:
	var all := songs()
	return play(all.pick_random() if song == "" else all[(all.find(song) + 1) % all.size()])


static func play(id: String) -> String:
	song = id
	var def := DataRegistry.get_def("music_tracks", song)
	left = (load(def.file) as AudioStream).get_length() - 1.0  # a próxima entra enquanto esta termina
	return def.name


func _process(delta: float) -> void:
	if _on:
		left -= delta
	_wait -= delta
	if _wait > 0.0 or Transitions.busy:
		return
	_wait = EVERY
	var open := openness()
	if open < 0.0:
		if _on:
			MusicManager.release(self)
		_on = false
		return
	var won := songs().filter(func(id: String) -> bool: return DataRegistry.get_def("music_tracks", id).has("quest"))
	var debut := won.filter(func(id: String) -> bool: return id not in _won)
	_won = won
	if _on and not debut.is_empty():
		play(debut[0])  # a estreia: quem terminou a missão no salão ouve na hora
	elif not _on or left <= 0.0:
		skip()
	_on = true
	MusicManager.claim(self, song, open)


## De 0 (só o grave) a 1 (a música inteira), ou -1 fora do alcance do bar.
func openness() -> float:
	var world := ModuleRegistry.get_module("world")
	if _scene.inventory is RoomPanel:
		var room: String = _scene.inventory.place_id
		if ModuleRegistry.get_module("scenery").place_of(room) != BarSite.PLACE:
			return -1.0
		_map = world.map
		_arrival = MOVED
		return COUNTER if room == BarSite.PLACE else HALL
	if world.map == null or world.map is DungeonMap or not world.map.places.has(BarSite.PLACE) or MusicManager.fighting():
		return -1.0
	var me: Vector2 = world.actor(GameSession.local_player_id).get("position", Vector2.INF)
	if not me.is_finite():
		return -1.0
	var distance := me.distance_to(VillageMap.center_of(world.map.places[BarSite.PLACE]))
	return -1.0 if _just_arrived(world.map, distance) else from_door(distance, _on)


## Quem chega num mapa ao lado do bar ouve primeiro a música do lugar. O bar entra
## quando a pessoa anda até a porta, ou se afasta e volta.
func _just_arrived(map: VillageMap, distance: float) -> bool:
	if not is_same(map, _map):
		_map = map
		_arrival = distance
	elif _arrival >= 0.0:
		_arrival = maxf(_arrival, distance)
	if distance > FAR or distance < _arrival - STEP:
		_arrival = MOVED
	return _arrival >= 0.0


static func from_door(distance: float, playing := false) -> float:
	return -1.0 if distance > (FAR if playing else NEAR) else STREET * clampf(1.0 - distance / FAR, 0.0, 1.0)
