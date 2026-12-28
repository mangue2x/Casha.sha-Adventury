extends RefCounted
## Eu Vou Contar Pra Minha Mãe, o domínio da Criança. A mãe pula no meio da sala
## a cada dois segundos e solta uma roda de bolinhas lentas, que param no chão e
## só ferem inimigos. Quem decide sala, duração e disputa é scrap_domain.gd.
## O caminho de cada bolinha sai só da sala e do número dela: a rede leva o
## relógio e quais já foram gastas, e cada aparelho desenha o resto.
const JUMP := 2.0          # segundos entre um pulo e outro
const PER_JUMP := 12
const JUMPS := 29          # o último cai aos 58 s, para as bolinhas ainda correrem
const SPEED := 45.0
const START := 6.0          # a roda nasce debaixo dela, e quem está ali também leva
const EDGE := 10.0         # distância que a bolinha guarda da parede
const RADIUS := 5.0
const DAMAGE := 2.0        # no nível 10 (provisório)
const DAMAGE_LEVEL := 0.1  # a mais por nível (provisório)
const GAP := 0.2          # a mesma criatura não gasta duas bolinhas de uma vez

var time := 0.0
var used := PackedByteArray()  # um bit por bolinha gasta
var _paths := PackedVector2Array()  # saída e parada de cada bolinha
var _room := Rect2i()
var _rest := {}  # criatura -> segundos até poder levar outra
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func clear() -> void:
	time = 0.0
	used = PackedByteArray()
	_rest.clear()


func deploy() -> void:
	clear()
	used.resize(ceili(JUMPS * PER_JUMP / 8.0))


static func center(room: Rect2i) -> Vector2:
	return (Vector2(room.position) + Vector2(room.size) / 2.0) * VillageMap.TILE


static func damage(level: int) -> float:
	return DAMAGE + DAMAGE_LEVEL * (level - 10)


## Quantas bolinhas já saíram.
func thrown() -> int:
	return mini(JUMPS, floori(time / JUMP + 0.0001)) * PER_JUMP


func is_spent(id: int) -> bool:
	return id >> 3 < used.size() and used[id >> 3] & (1 << (id & 7)) != 0


func ball(id: int, room: Rect2i, seconds_ago := 0.0) -> Vector2:
	if room != _room or _paths.is_empty():
		_plan(room)
	var age := time - seconds_ago - (floori(id / float(PER_JUMP)) + 1) * JUMP
	return _paths[id * 2].move_toward(_paths[id * 2 + 1], maxf(0.0, age) * SPEED)


## Cada roda gira um pouco e para em distâncias diferentes, para encher a sala.
func _plan(room: Rect2i) -> void:
	_room = room
	_paths.clear()
	var middle := center(room)
	var half := Vector2(room.size) * VillageMap.TILE / 2.0 - Vector2.ONE * EDGE
	for id in JUMPS * PER_JUMP:
		var wave := floori(id / float(PER_JUMP))
		var way := Vector2.from_angle(TAU * (id % PER_JUMP) / PER_JUMP + wave * 0.19)
		var wall := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		var stop := wall * sqrt(lerpf(0.1, 1.0, fposmod(id * 0.618034, 1.0)))
		_paths.append(middle + way * minf(START, stop))
		_paths.append(middle + way * stop)


func simulate(dt: float, pid: String, live: Array, room: Rect2i) -> void:
	time += dt
	for foe_id: String in _rest.keys():
		_rest[foe_id] -= dt
		if _rest[foe_id] <= 0.0:
			_rest.erase(foe_id)
	var amount := thrown()
	for foe: Dictionary in live:
		if foe.hp <= 0 or foe.state == _combat.State.DEFEATED or _rest.has(foe.id):
			continue
		var reach: float = _combat._radius(foe) + RADIUS
		for id in amount:
			if is_spent(id) or ball(id, room).distance_squared_to(foe.pos) > reach * reach:
				continue
			used[id >> 3] |= 1 << (id & 7)
			_rest[foe.id] = GAP
			_combat.strike(foe, pid, {"raw": damage(int(_combat.domain.players[pid].level)), "crit": false, "element": "",
				"category": "giz", "push": Vector2.ZERO, "stun": 0.0})
			break


func snapshot() -> Dictionary:
	return {} if used.is_empty() else {"time": time, "used": used.duplicate()}


func apply(data: Dictionary) -> void:
	time = data.get("time", 0.0)
	used = data.get("used", PackedByteArray())
