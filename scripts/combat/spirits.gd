extends RefCounted
## Bando de espíritos que caça sozinho dentro de um domínio: os lobos do Cachorro
## Ouvido e os serafins da Mariapolus. Cada um cerca um inimigo e bate de tempos em
## tempos. Só o anfitrião simula; a rede leva só as posições.
const PERIOD := 1.2

var spots := PackedVector2Array()
var speed := 0.0
var reach := 0.0           # distância que ele guarda do corpo do inimigo
var category := ""
var _delays := PackedFloat32Array()
var _combat: GameModule


func _init(combat: GameModule, kind: String, pace: float, gap: float) -> void:
	_combat = combat
	category = kind
	speed = pace
	reach = gap


func clear() -> void:
	spots.clear()
	_delays.clear()


func call_in(amount: int, center: Vector2) -> void:
	clear()
	for i in amount:
		spots.append(center + Vector2.from_angle(TAU * i / amount) * Vector2(16, 10))
		_delays.append(0.4 + 0.15 * i)


## Dano de uma mordida ou de um corte, igual ao de um robô do Mendigo (provisório).
static func damage(level: int) -> float:
	return 1.0 + 0.12 * level


## `first`: quem o bando procura antes dos outros, por id.
func simulate(dt: float, pid: String, live: Array, first := {}) -> void:
	var herd: Array = live.filter(func(foe: Dictionary) -> bool: return foe.hp > 0 and first.has(foe.id))
	if herd.is_empty():
		herd = live
	for i in spots.size():
		_delays[i] = maxf(0.0, _delays[i] - dt)
		var foe: Dictionary = herd[i % herd.size()]
		if foe.hp <= 0 or foe.state == _combat.State.DEFEATED:
			continue
		var gap: float = _combat._radius(foe) + reach
		var side := Vector2.from_angle(TAU * i / spots.size() + 0.4)
		spots[i] = spots[i].move_toward(foe.pos + side * Vector2(gap, gap * 0.6), speed * dt)
		if _delays[i] <= 0.0 and spots[i].distance_to(foe.pos) <= gap + 4.0:
			_delays[i] = PERIOD
			_combat.strike(foe, pid, {"raw": damage(int(_combat.domain.players[pid].level)), "crit": false, "element": "",
				"category": category, "push": Vector2.ZERO, "stun": 0.0})


## Posições sem fração: o pacote é pequeno.
func snapshot() -> PackedVector2Array:
	var out := spots.duplicate()
	for i in out.size():
		out[i] = out[i].round()
	return out
