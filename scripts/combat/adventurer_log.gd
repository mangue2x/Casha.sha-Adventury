class_name AdventurerLog
extends RefCounted
## Módulo 06 — os feitos de cada personagem, para o perfil do aventureiro: números
## de sempre, vitórias por arma e as últimas expedições. Só o host conta.
##
## A contagem fica na memória e passa para a ficha a cada WRITE_S e em toda gravação:
## uma ficha que muda a cada golpe seria reenviada ao amigo o tempo todo.
## Na ficha: chronicle {feats: {id: valor}, arms: {arma: vitórias}, trips: [...]}.

const TRIPS := 20
const WRITE_S := 10.0
const COMBO_S := 2.0   # tempo máximo entre dois acertos do mesmo combo
const PEAKS := ["max_hit", "max_combo"]  # guardam o maior, e não a soma

var _combat: GameModule
var _new: Dictionary = {}    # player_id -> {feats, arms} ainda fora da ficha
var _combos: Dictionary = {} # player_id -> [acertos, tempo do último]
var _trip: Dictionary = {}   # expedição em curso; `who` são os participantes
var _clock := 0.0
var _wait := 0.0


func _init(combat: GameModule) -> void:
	_combat = combat


func setup() -> void:
	(Engine.get_main_loop() as SceneTree).process_frame.connect(_on_frame)
	EventBus.player_defeated.connect(func(pid: String) -> void: add(pid, "deaths"))
	EventBus.weapon_forged.connect(func(pid: String, _weapon: Dictionary) -> void: add(pid, "crafted"))


# --- Consulta


## Crônica de um personagem, já com o que ainda não foi para a ficha.
func of(pid: String) -> Dictionary:
	flush(pid)
	return read(_character().sheet(pid))


## A crônica guardada na ficha, sempre completa e com números inteiros.
static func read(sheet: Dictionary) -> Dictionary:
	var saved: Variant = sheet.get("chronicle")
	if saved is not Dictionary:
		saved = _first(sheet)
	var out := {"feats": {}, "arms": {}, "trips": []}
	for part: String in ["feats", "arms"]:
		var kept: Variant = saved.get(part)
		if kept is Dictionary:
			for id: String in kept:
				if typeof(kept[id]) in [TYPE_INT, TYPE_FLOAT]:
					out[part][id] = int(kept[id])
	if saved.get("trips") is Array:
		out.trips = saved.trips.filter(func(t: Variant) -> bool: return t is Dictionary)
	return out


## Id da arma que mais venceu, ou "".
static func favorite(chronicle: Dictionary) -> String:
	var best := ""
	for id: String in chronicle.arms:
		if DataRegistry.has_def("weapons", id) and (best == "" or chronicle.arms[id] > chronicle.arms[best]):
			best = id
	return best


## O que uma ficha anterior ao perfil já sabia contar.
static func _first(sheet: Dictionary) -> Dictionary:
	var done := 0
	var times: Variant = sheet.get("journal", {}).get("expeditions", {})
	if times is Dictionary:
		for id: String in times:
			done += int(times[id])
	var feats := {}
	for row: Array in [["trips", done], ["trips_done", done], ["crafted", int(sheet.get("progression", {}).get("smith", {}).get("made", 0))]]:
		if row[1] > 0:
			feats[row[0]] = row[1]
	return {"feats": feats, "arms": {}, "trips": []}


# --- Contagem


func add(pid: String, feat: String, amount := 1.0) -> void:
	if _combat.training.on() and feat != "play_s":
		return  # o treino tem os números dele e não vira feito
	if amount > 0.0 and _counts(pid):
		var feats: Dictionary = _pending(pid).feats
		feats[feat] = float(feats.get(feat, 0.0)) + amount


func peak(pid: String, feat: String, value: float) -> void:
	if _counts(pid):
		var feats: Dictionary = _pending(pid).feats
		feats[feat] = maxf(float(feats.get(feat, 0.0)), value)


## Um golpe entrou, com a vida da criatura já descontada.
func hit(pid: String, e: Dictionary, blow: Dictionary, amount: int) -> void:
	if _combat.training.on():
		_combat.training.hit(pid, blow, amount)
		return
	if blow.has("arm"):  # golpe da mão do jogador; companheiros e explosões não contam
		peak(pid, "max_hit", amount)
		var combo: Array = _combos.get_or_add(pid, [0, -COMBO_S])
		combo[0] = combo[0] + 1 if _clock - combo[1] <= COMBO_S else 1
		combo[1] = _clock
		peak(pid, "max_combo", combo[0])
	if e.hp > 0 or e.fades > 0.0 or int(e.def.xp) <= 0:
		return
	add(pid, "foes")
	if blow.has("arm") and _counts(pid):
		var arms: Dictionary = _pending(pid).arms
		arms[blow.arm] = int(arms.get(blow.arm, 0)) + 1
	if e.def.behavior == "chefe":
		for other: String in _world().player_ids():
			add(other, "bosses")


func break_combo(pid: String) -> void:
	_combos.erase(pid)
	_combat.training.break_combo(pid)


# --- Expedições


func trip_began(map: DungeonMap) -> void:
	var def := map.definition()
	if def.get("arena", false):
		return
	_trip = {"id": map.expedition if map.expedition != "" else "ruinas_antigas", "mode": _world().difficulty.current.id,
		"floor": map.floor_number, "floors": int(def.get("floors", 1)), "time": 0.0, "who": {}, "done": false}


func floor_reached(number: int) -> void:
	if not _trip.is_empty():
		_trip.floor = number


## Chamado a cada quadro do combate: o tempo e os participantes de agora.
func tick(dt: float) -> void:
	_clock += dt
	if _trip.is_empty() or _trip.done:
		return
	_trip.time = _world().trip_time
	for pid: String in _world().player_ids():
		if not _trip.who.has(pid):
			_trip.who[pid] = true
			add(pid, "trips")


## A expedição foi vencida por este jogador.
func trip_won(pid: String, rank: String, falls: int, coins: int) -> void:
	add(pid, "trips_done")
	if rank == "S":
		add(pid, "s_ranks")
	if _world().player_ids().size() > 1:
		add(pid, "coop_wins")
	if not _trip.is_empty():
		_trip.done = true
		_write_trip(pid, {"done": true, "rank": rank, "falls": falls, "coins": coins})


## O grupo saiu da expedição. Sem vitória, ela entra no histórico como interrompida.
func trip_ended() -> void:
	var trip := _trip
	if trip.is_empty():
		return
	if not trip.done:
		for pid: String in trip.who:
			_write_trip(pid, {"done": false})
	_trip = {}
	if not trip.done:
		ModuleRegistry.get_module("save").checkpoint()  # sair do jogo por aqui não perde a linha


func _write_trip(pid: String, more: Dictionary) -> void:
	if not _counts(pid):
		return
	var line := {"id": _trip.id, "mode": _trip.mode, "floor": _trip.floor, "floors": _trip.floors,
		"time": roundi(_trip.time), "party": maxi(1, _trip.who.size()), "at": int(Time.get_unix_time_from_system())}
	line.merge(more)
	var trips: Array = _open(pid).trips
	trips.push_front(line)
	trips.resize(mini(trips.size(), TRIPS))


# --- Ficha


## Passa para a ficha o que foi contado. Sem `pid`, vale para todos.
func flush(pid := "") -> void:
	for who: String in ([pid] if pid != "" else _new.keys()):
		if not _new.has(who) or _combat.training.holds(who):  # a ficha do treino vai ser trocada
			continue
		var fresh: Dictionary = _new[who]
		_new.erase(who)
		if not _counts(who):
			continue
		var kept := _open(who)
		for id: String in fresh.feats:
			var before := int(kept.feats.get(id, 0))
			var whole := floori(fresh.feats[id])
			if id in PEAKS:
				kept.feats[id] = maxi(before, whole)
				continue
			if whole > 0:
				kept.feats[id] = before + whole
			if fresh.feats[id] > whole:  # a fração espera juntar um inteiro
				_pending(who).feats[id] = fresh.feats[id] - whole
		for id: String in fresh.arms:
			kept.arms[id] = int(kept.arms.get(id, 0)) + fresh.arms[id]


## Outra campanha vai abrir: nada do que sobrou é dela.
func clear() -> void:
	_new.clear()
	_combos.clear()
	_trip = {}


## A crônica que mora na ficha, pronta para mudar.
func _open(pid: String) -> Dictionary:
	var sheet: Dictionary = _character().sheet(pid)
	sheet["chronicle"] = read(sheet)
	return sheet.chronicle


func _pending(pid: String) -> Dictionary:
	return _new.get_or_add(pid, {"feats": {}, "arms": {}})


func _counts(pid: String) -> bool:
	return GameSession.is_authority() and _character().has_character(pid)


## Tempo de jogo, também no salão, de quem está com a campanha aberta.
func _on_frame() -> void:
	if AppLife.away or ModuleRegistry.get_module("save").campaign.is_empty() or not GameSession.is_authority():
		return
	var dt := minf((Engine.get_main_loop() as SceneTree).root.get_process_delta_time(), 1.0)
	add(GameSession.local_player_id, "play_s", dt)
	if GameSession.mode == GameSession.Mode.HOST and ModuleRegistry.get_module("network").friend() != "":
		add(ModuleRegistry.get_module("network").friend(), "play_s", dt)
	_wait += dt
	if _wait >= WRITE_S:
		_wait = 0.0
		flush()


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
