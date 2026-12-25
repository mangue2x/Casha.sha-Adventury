extends RefCounted
## O Bicho Vai Pegar, o domínio do Cachorro Ouvido. Cinco lobos caçam sozinhos, o
## rugido põe a sala para correr a cada oito segundos e o dono troca de forma a cada
## dez. No fim, o Lobo da Lua morde a sala inteira. Quem decide sala, duração e
## disputa é scrap_domain.gd. Só o anfitrião simula; o que depende apenas do relógio
## (rugido, forma, Lobo da Lua) cada aparelho calcula sozinho.
const Inferno := preload("res://scripts/combat/inferno.gd")
const Spirits := preload("res://scripts/combat/spirits.gd")
const WOLVES := 5
const WOLF_SPEED := 110.0
const ROAR := 8.0            # segundos entre um rugido e outro
const FEAR := 3.0
const FEAR_PACE := 1.15
const BOSS_PACE := 0.8       # chefe não foge: só fica mais lento
const MARK := 8.0            # Cheiro de Medo
const MARK_TAKEN := 1.2
const TURN := 10.0           # segundos em cada forma
const SHAPES := ["lobisomem", "gorila", "sapo_musculoso"]
const NAMES := {"lobisomem": "Lobisomem", "gorila": "Gorila", "sapo_musculoso": "Sapo Musculoso"}
const BLEED := 3.0
const QUAKE_RADIUS := 52.0
const QUAKE_REST := 0.9
const TONGUE_PERIOD := 2.2
const TONGUE_REACH := 130.0
const TONGUE_SPEED := 300.0
const TONGUE_TIME := 0.6     # se o alvo não chegar até aqui, o soco sai assim mesmo
const PUNCH_REACH := 22.0
const MOON_RISE := 57.0      # o Lobo da Lua sai da poça
const MOON_BITE := 59.4      # e morde logo antes de o domínio acabar
const MOON := {"common": 0.15, "elite": 0.08, "chefe": 0.04}
const EFFECT_TIME := 0.6
const EFFECTS := ["garras", "tremor", "soco"]
const OWN := ["matilha", "garra", "tremor", "linguada", "lobo_da_lua", "vinculo"]  # golpes que não disparam a forma
const CLOCK_EPSILON := 0.0001

var wolves: RefCounted
var fear := {}               # criatura -> segundos que faltam de susto
var marks := {}              # criatura -> segundos com a patinha
var effects: Array = []      # {kind, pos, left}
var tongue := ""             # criatura que a língua está puxando
var _tongue_left := 0.0
var _tongue_rest := 0.0
var _quakes: Array = []      # pancadas que ainda vão tremer neste quadro
var _quake_rest := 0.0
var _roars := 0
var _turn := -1
var _bitten := false
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat
	wolves = Spirits.new(combat, "matilha", WOLF_SPEED, 9.0)


func clear() -> void:
	wolves.clear()
	fear.clear()
	marks.clear()
	effects.clear()
	_quakes.clear()
	tongue = ""
	_tongue_left = 0.0
	_tongue_rest = TONGUE_PERIOD * 0.4
	_quake_rest = 0.0
	_roars = 0
	_turn = -1
	_bitten = false


func deploy(pos: Vector2) -> void:
	clear()
	wolves.call_in(WOLVES, pos)


## Forma do dono neste ponto do domínio.
static func shape_at(clock: float) -> String:
	return SHAPES[mini(5, floori((clock + CLOCK_EPSILON) / TURN)) % SHAPES.size()]


## Segundos desde o último rugido, ou INF antes do primeiro.
static func since_roar(clock: float) -> float:
	return INF if clock + CLOCK_EPSILON < ROAR else fposmod(clock + CLOCK_EPSILON, ROAR)


## Os três usam os bônus do Lobisomem original.
static func form_mods() -> Dictionary:
	return DataRegistry.get_def("powers", "estouro").forms.lobisomem.mods


## Parte da vida máxima: comum, elite e subchefe, chefe.
static func share(foe: Dictionary, table: Dictionary) -> float:
	if Inferno.is_common(foe):
		return table.common
	return table.chefe if is_boss(foe) else table.elite


static func is_boss(foe: Dictionary) -> bool:
	return Inferno.rules(foe) == Inferno.RULES.chefe


## Chefe, e subchefe que luta como um: não foge nem é puxado.
static func is_steady(foe: Dictionary) -> bool:
	return is_boss(foe) or foe.def.behavior == "chefe"


static func _alive(foe: Dictionary) -> bool:
	return foe.hp > 0


func pace(foe: Dictionary) -> float:
	return BOSS_PACE if fear.has(foe.id) and is_steady(foe) else 1.0


func taken_mult(foe: Dictionary) -> float:
	return MARK_TAKEN if marks.has(foe.id) else 1.0


## Quem está com medo corre do dono, e quem está na língua não faz nada. Retorna
## true se a criatura não age neste quadro.
func holds(foe: Dictionary, dt: float) -> bool:
	if foe.id == tongue:
		return true
	if not fear.has(foe.id) or is_steady(foe) or foe.def.behavior == Training.DUMMY:
		return false
	if foe.state != _combat.State.CHASE:
		_combat._set_state(foe, _combat.State.CHASE)
	var from: Vector2 = _combat._world().actor(_combat.domain.owner).get("position", foe.pos)
	var away := from.direction_to(foe.pos) if from != foe.pos else Vector2.RIGHT
	foe.dir = away
	var before: Vector2 = foe.pos
	var step: float = _combat._speed(foe) * FEAR_PACE * dt
	foe.pos = _combat._world().slide(before, away * step)
	if foe.pos.distance_to(before) < step * 0.3:  # encurralado: escorrega pela parede
		var side := away.orthogonal() * (1.0 if hash(foe.id) % 2 == 0 else -1.0)
		foe.pos = _combat._world().slide(before, side * step)
	return true


## O dono feriu alguém: a garra sangra e a pancada do Gorila treme.
func landed(foe: Dictionary, pid: String, category: String, clock: float) -> void:
	if category in OWN:
		return
	match shape_at(clock):
		"lobisomem":
			_combat.wound(foe, pid, "garra", "", BLEED)
			_show("garras", foe.pos)
		"gorila":
			if _quake_rest <= 0.0:
				_quake_rest = QUAKE_REST
				_quakes.append(foe.pos)


func _show(kind: String, pos: Vector2) -> void:
	if effects.size() < 6:
		effects.append({"kind": kind, "pos": pos.round(), "left": EFFECT_TIME})


func _age(list: Dictionary, dt: float) -> void:
	for id: String in list.keys():
		list[id] -= dt
		if list[id] <= 0.0 or not _combat.enemies.has(id) or _combat.enemies[id].hp <= 0:
			list.erase(id)


func simulate(clock: float, dt: float, pid: String, live: Array) -> void:
	_age(fear, dt)
	_age(marks, dt)
	_quake_rest -= dt
	for effect: Dictionary in effects:
		effect.left -= dt
	effects = effects.filter(func(e: Dictionary) -> bool: return e.left > 0.0)
	var pos: Vector2 = _combat._world().actor(pid).position
	var turn := floori((clock + CLOCK_EPSILON) / TURN)
	if turn != _turn and turn < 6:
		_turn = turn
		_combat.notice(pos, NAMES[shape_at(clock)] + "!")
	if clock >= MOON_BITE and not _bitten:
		_bitten = true
		for foe: Dictionary in live:
			_combat.domain_hit(foe, pid, ceili(foe.max_hp * share(foe, MOON)), "lobo_da_lua")
		return
	var roars := floori((clock + CLOCK_EPSILON) / ROAR)
	if roars > _roars:
		_roars = roars
		_roar(live)
	wolves.simulate(dt, pid, live, marks)
	_quake(pid, live)
	_lick(dt, pid, pos, live, shape_at(clock) == "sapo_musculoso")


func _roar(live: Array) -> void:
	for foe: Dictionary in live:
		if not _alive(foe):
			continue
		fear[foe.id] = FEAR
		if not is_steady(foe):
			marks[foe.id] = MARK


func _level(pid: String) -> int:
	return int(_combat.domain.players[pid].level)


func _quake(pid: String, live: Array) -> void:
	for spot: Vector2 in _quakes:
		_show("tremor", spot)
		for foe: Dictionary in live:
			if _alive(foe) and spot.distance_to(foe.pos) <= QUAKE_RADIUS + _combat._radius(foe):
				_combat.strike(foe, pid, {"raw": 3.0 + 0.25 * _level(pid), "crit": false, "element": "", "category": "tremor",
					"push": spot.direction_to(foe.pos) * 6.0, "stun": 0.0})
	_quakes.clear()


## A língua pega o marcado mais longe ao alcance; sem marcado, qualquer um.
func _prey(pos: Vector2, live: Array) -> String:
	var best := ""
	var most := -1.0
	for foe: Dictionary in live:
		var away: float = pos.distance_to(foe.pos)
		if _alive(foe) and away <= TONGUE_REACH and away + (1000.0 if marks.has(foe.id) else 0.0) > most:
			most = away + (1000.0 if marks.has(foe.id) else 0.0)
			best = foe.id
	return best


func _lick(dt: float, pid: String, pos: Vector2, live: Array, on: bool) -> void:
	if not on:
		tongue = ""
		return
	if tongue == "":
		_tongue_rest -= dt
		if _tongue_rest <= 0.0:
			tongue = _prey(pos, live)
			_tongue_left = TONGUE_TIME
			_tongue_rest = TONGUE_PERIOD if tongue != "" else 0.3
		return
	var foe: Dictionary = _combat.enemies.get(tongue, {})
	if foe.is_empty() or not _alive(foe):
		tongue = ""
		return
	_tongue_left -= dt
	var gap: float = PUNCH_REACH + _combat._radius(foe)
	if not is_steady(foe) and foe.def.behavior != Training.DUMMY:
		var goal: Vector2 = pos + pos.direction_to(foe.pos) * (gap - 4.0)
		foe.pos = _combat._world().slide(foe.pos, foe.pos.move_toward(goal, TONGUE_SPEED * dt) - foe.pos)
	if _tongue_left > 0.0 and (is_steady(foe) or pos.distance_to(foe.pos) > gap):
		return
	tongue = ""
	_show("soco", foe.pos)
	_combat.strike(foe, pid, {"raw": 5.0 + 0.45 * _level(pid), "crit": false, "element": "", "category": "linguada",
		"push": pos.direction_to(foe.pos) * 6.0, "stun": 0.0 if is_steady(foe) else 0.6})


func snapshot() -> Dictionary:
	if wolves.spots.is_empty():
		return {}
	return {"w": wolves.snapshot(), "m": marks.keys(), "f": tongue,
		"e": effects.map(func(e: Dictionary) -> Array: return [EFFECTS.find(e.kind), Vector2i(e.pos), snappedf(e.left, 0.01)])}


func apply(data: Dictionary) -> void:
	wolves.spots = data.get("w", PackedVector2Array())
	marks.clear()
	for id: String in data.get("m", []):
		marks[id] = MARK
	tongue = data.get("f", "")
	effects = data.get("e", []).map(func(e: Array) -> Dictionary: return {"kind": EFFECTS[e[0]], "pos": Vector2(e[1]), "left": e[2]})
