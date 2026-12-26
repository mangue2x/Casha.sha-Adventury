class_name RoomChallenge
extends RefCounted
## Módulo 06 — o que a dificuldade põe nas salas de luta (data/room_rules.json):
## espinhos, runas, sala com o ambiente mudado, sobrevivência e subchefe extra.
## Tudo que machuca é um perigo de EnemyCombat, com aviso, e sai com a sala.

const SPIKE_WARN := 0.8
const SPIKE_UP := 0.7
const SPIKE_RADIUS := 15.0
const RUNE_RADIUS := 22.0
const RUNE_WARN := 1.1
const DAMAGE := 3.0
const DOOR_GAP := 3
## Sobrevivência: segundos, intervalo entre reforços e criaturas vivas por vez.
const SURVIVE_S := 40.0
const WAVE_S := 6.0
const WAVE_ALIVE := 4
const COUNTDOWN := [30, 20, 10, 5, 3, 2, 1]
const MODIFIERS := {
	"nevoa": {"text": "A névoa engoliu a sala!", "kind": "nuvem", "every": 5.0, "radius": 26.0, "stay": 4.0, "damage": 1.5, "ailment": "asfixia"},
	"lodo": {"text": "O chão virou lodo!", "kind": "poca", "every": 4.0, "radius": 28.0, "stay": 6.0, "damage": 0.0},
	"tremor": {"text": "O teto está caindo!", "kind": "impacto", "every": 1.6, "radius": 18.0, "stay": 0.25, "damage": 3.0},
	"fios": {"text": "Tem fio solto no chão!", "kind": "fio", "every": 2.4, "radius": 20.0, "stay": 0.5, "damage": 1.0, "ailment": "queimadura"},
	"runas": {"text": "As runas acordaram!", "kind": "glitch", "every": 2.4, "radius": 20.0, "stay": 0.35, "damage": 2.0},
}
## Os que o Destilado sorteia em qualquer masmorra. Os outros são de uma só.
const ANYWHERE := ["nevoa", "lodo", "tremor"]

## A sala em andamento, ou {}: {room, level, types, runes, rune_left, modifier,
## mod_left, survive, wave_left}.
var now := {}

var _module: GameModule
var _used := {}   # o que já apareceu neste andar


func _init(module: GameModule) -> void:
	_module = module


func reset() -> void:
	now = {}
	_used = {}


func rules() -> Dictionary:
	return DataRegistry.get_def("room_rules", _module.difficulty().id) if _module.difficulty().id != "" else {}


## Subchefe que toma o lugar de parte das criaturas desta sala, ou "".
func guest(room: Dictionary, expedition: Dictionary) -> String:
	if rules().is_empty() or room.kind != "combate" or room.goal != "" or _used.has("guest") or not expedition.has("subboss") or expedition.has("subbosses") or not _chance("subboss_pct"):
		return ""
	_used["guest"] = room.grid
	return expedition.subboss


func start(room: Dictionary, level: int, types: Array) -> void:
	var r := rules()
	now = {}
	if r.is_empty() or room.kind not in ["combate", "elite"]:
		return
	now = {"room": room, "level": level, "types": types, "runes": _chance("runes_pct"), "rune_left": float(r.rune_every),
		"modifier": "", "mod_left": 1.5, "survive": 0.0, "wave_left": WAVE_S}
	for spot: Vector2 in _spots(_module.rng.randi_range(int(r.spikes[0]), int(r.spikes[1]))):
		var h := spike(spot, float(r.spike_rest))
		h.delay = h.warn * _module.rng.randf_range(0.5, 1.0)  # sobem desencontrados
	if room.kind != "combate" or room.goal != "" or _used.get("guest", Vector2i(-1, -1)) == room.grid:
		return
	var center := VillageMap.center_of(room.rect.get_center())
	if not _used.has("survive") and _chance("survival_pct"):
		_used["survive"] = true
		now.survive = SURVIVE_S
		_module.notice(center, "Resista por %d segundos!" % int(SURVIVE_S))
	else:
		var own: String = _module.quirks.group().get("arena", "")
		if own != "" and _chance("arena_pct"):
			now.modifier = own
		elif _chance("modifier_pct"):
			now.modifier = ANYWHERE[_module.rng.randi_range(0, ANYWHERE.size() - 1)]
		if now.modifier == "":
			return
		_module.notice(center, MODIFIERS[now.modifier].text)


## true enquanto a sala não pode abrir, mesmo sem ninguém de pé.
func holds(room: Dictionary) -> bool:
	return not now.is_empty() and now.room == room and now.survive > 0.0


func ended(room: Dictionary) -> void:
	if now.is_empty() or now.room != room:
		return
	now = {}
	_module.brain.combat.hazards = _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return not h.get("room", false))


func tick(dt: float) -> void:
	if now.is_empty():
		return
	if now.runes:
		now.rune_left -= dt
		if now.rune_left <= 0.0:
			now.rune_left = float(rules().rune_every)
			_drop("impacto", _near_someone(), RUNE_RADIUS, RUNE_WARN, 0.25, DAMAGE)
	if now.modifier != "":
		var m: Dictionary = MODIFIERS[now.modifier]
		now.mod_left -= dt
		if now.mod_left <= 0.0:
			now.mod_left = float(m.every)
			for spot: Vector2 in _spots(1):
				_drop(m.kind, spot, m.radius, RUNE_WARN, m.stay, m.damage).ailment = m.get("ailment", "")
	if now.survive > 0.0:
		_survive(dt)


func _survive(dt: float) -> void:
	var before: float = now.survive
	now.survive -= dt
	var center := VillageMap.center_of(now.room.rect.get_center())
	for mark: int in COUNTDOWN:
		if before > mark and now.survive <= mark:
			_module.notice(center, "%d" % mark)
	var alive: Array = now.room.enemies.filter(func(eid: String) -> bool: return _module.enemies[eid].state != _module.State.DEFEATED)
	if now.survive <= 0.0:
		_module.notice(center, "Vocês resistiram!")
		for eid: String in alive:
			_module.elites.vanish(_module.enemies[eid])
		return
	now.wave_left -= dt
	if now.wave_left <= 0.0 or alive.is_empty():
		now.wave_left = WAVE_S
		var missing: int = mini(2, _module.room_amount(WAVE_ALIVE) - alive.size())
		if missing > 0:
			_module._fill_room(now.room, missing, now.level, now.types)


func spike(pos: Vector2, rest: float) -> Dictionary:
	return _drop("espinhos", pos, SPIKE_RADIUS, rest + SPIKE_WARN, SPIKE_UP, DAMAGE)


## Pedaço de chão que cede, com aviso.
func crack(pos: Vector2, warn: float) -> void:
	_drop("impacto", pos, RUNE_RADIUS, warn, 0.25, DAMAGE)


func clear_spikes() -> void:
	_module.brain.combat.hazards = _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind != "espinhos")


func _drop(kind: String, pos: Vector2, radius: float, delay: float, left: float, damage: float) -> Dictionary:
	var source := {"def": {"element": ""}, "level": now.level}
	var h: Dictionary = _module.brain.combat._hazard(kind, pos, radius, delay, left, damage * _module.difficulty().enemy_damage, source)
	h["room"] = true
	_module.brain.combat.hazards.append(h)
	return h


func _chance(key: String) -> bool:
	return _module.rng.randf() * 100.0 < float(rules().get(key, 0))


## Perto de um jogador de pé, para as runas pedirem movimento.
func _near_someone() -> Vector2:
	var up: Array = _module._players.keys().filter(func(pid: String) -> bool: return not _module.player(pid).down)
	if up.is_empty():
		return VillageMap.center_of(now.room.rect.get_center())
	var pid: String = up[_module.rng.randi_range(0, up.size() - 1)]
	return ModuleRegistry.get_module("world").slide(ModuleRegistry.get_module("world").actor(pid).position,
		Vector2.from_angle(_module.rng.randf() * TAU) * _module.rng.randf_range(0.0, 24.0))


## Lugares livres dentro da sala, longe das portas e uns dos outros.
func _spots(count: int) -> Array:
	var inner: Rect2i = now.room.rect.grow(-1)
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var out: Array = []
	for i in count * 20:
		var cell := inner.position + Vector2i(_module.rng.randi_range(0, inner.size.x - 1), _module.rng.randi_range(0, inner.size.y - 1))
		var spot := VillageMap.center_of(cell)
		if out.size() < count and map.is_free(cell) and out.all(func(o: Vector2) -> bool: return o.distance_to(spot) >= 40.0) \
				and now.room.doors.all(func(d: Vector2i) -> bool: return Vector2(d - cell).length() >= DOOR_GAP):
			out.append(spot)
	return out
