extends RefCounted
## Inferno Baiano, o domínio do Taroba. Quem decide sala, duração e disputa é
## scrap_domain.gd; aqui ficam os efeitos. Só o anfitrião simula.
const ROOT_TIME := 5.0        # braços que prendem na entrada
const BURN_PULSE := 0.5       # a queimadura soma e fere em pulsos, para os números não se empilharem
const BURN_COMMON := 0.02     # da vida máxima, por segundo
const BURN_BOSS := 0.01
const BOSS_BURN_CAP := 0.5    # a queimadura não tira mais que isto de um chefe
const DEMON_BOSS := 0.02      # da vida máxima, por acerto
const DEMON_BIRTH := 0.5
const DEMON_SPEED := 130.0
const DEMON_REACH := 8.0
const ALLY_PERIOD := 1.2
const ALLY_SWING := 0.3
const ALLY_SPEED := 62.0
const SPARK_TIME := 0.6
const SWORD_MIN_DAMAGE := 4
const SWORD := {"id": "espada_inferno", "name": "Espada do Inferno", "description": "Corta curto e queima fundo.",
	"range": 28, "interval": 0.5, "arc": 140, "sprite": "espada_inferno", "element": "", "price": 0}

var root := 0.0
var rooted: Array = []   # quem os braços prenderam
var demons: Array = []   # {pos, dir, born, target}
var allies: Array = []   # {type, pos, dir, delay, swing}
var sparks: Array = []   # {kind, pos, left}: conversões e impactos na tela
var spent: Array = []    # chefes que já perderam o máximo para a queimadura
var slot := 0            # espaço de arma que a espada ocupa
var _burned := {}        # chefe -> pontos já tirados pela queimadura
var _pulse := 0.0
var _heat := {}          # criatura -> fração de ponto acumulada
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func clear() -> void:
	root = 0.0
	for list: Array in [rooted, demons, allies, sparks, spent]:
		list.clear()
	_burned.clear()
	_heat.clear()
	_pulse = 0.0


func deploy(pid: String, live: Array) -> void:
	clear()
	slot = int(_combat.loadout(pid).get("active", 0))
	root = ROOT_TIME
	for foe: Dictionary in live:
		foe.held = maxf(foe.held, ROOT_TIME)
		rooted.append(foe.id)


## Elites, subchefes e chefes não são convertidos.
static func is_common(foe: Dictionary) -> bool:
	return foe.rank == "" and not foe.def.get("elite", false)


## A espada nunca é mais fraca que a arma que ela substitui.
static func sword(replaced: Dictionary) -> Dictionary:
	return DataRegistry.get_def("weapons", "espada").merged(SWORD, true) \
		.merged({"damage": maxi(SWORD_MIN_DAMAGE, int(replaced.get("damage", 0)) + 1)}, true)


## Uma criatura caiu na sala do domínio. A convertida não solta outro demônio.
func defeated(foe: Dictionary, category: String) -> void:
	if category != "conversao":
		demons.append({"pos": foe.pos, "dir": Vector2.RIGHT, "born": DEMON_BIRTH, "target": ""})


func simulate(dt: float, pid: String, live: Array) -> void:
	root = maxf(0.0, root - dt)
	for spark: Dictionary in sparks:
		spark.left -= dt
	sparks = sparks.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	_burn(dt, pid, live)
	_fly(dt, pid, live)
	_fight(dt, pid, live)


func _alive(foe: Dictionary) -> bool:
	return foe.hp > 0 and foe.state != _combat.State.DEFEATED


## `amount` já é o dano final: um bônus de perk não fura o limite do chefe.
func _hit(foe: Dictionary, pid: String, amount: float, burn := false) -> void:
	_combat.strike(foe, pid, {"raw": amount, "crit": false, "element": "", "category": "inferno",
		"push": Vector2.ZERO, "stun": 0.0, "burn": burn})


func _burn(dt: float, pid: String, live: Array) -> void:
	_pulse += dt
	var strike := _pulse >= BURN_PULSE - 0.001
	if strike:
		_pulse -= BURN_PULSE
	for foe: Dictionary in live:
		if not _alive(foe):
			continue
		var common := is_common(foe)
		_heat[foe.id] = float(_heat.get(foe.id, 0.0)) + foe.max_hp * (BURN_COMMON if common else BURN_BOSS) * dt
		var points := floori(_heat[foe.id] + 0.0001)
		if points < 1 or not strike:
			continue
		_heat[foe.id] -= points
		if common:
			_hit(foe, pid, points, true)
			continue
		var room_left := floori(foe.max_hp * BOSS_BURN_CAP) - int(_burned.get(foe.id, 0))
		if room_left <= 0:
			if foe.id not in spent:
				spent.append(foe.id)
			continue
		var before: int = foe.hp
		_hit(foe, pid, minf(points, room_left) / _combat.perks.foe_mult(pid, foe), true)
		_burned[foe.id] = int(_burned.get(foe.id, 0)) + before - int(foe.hp)


## Primeiro um comum sem demônio a caminho; depois chefes; por fim, qualquer um.
func _prey(demon: Dictionary, live: Array) -> Dictionary:
	var taken := demons.filter(func(d: Dictionary) -> bool: return not is_same(d, demon)).map(
		func(d: Dictionary) -> String: return d.target)
	var best := {}
	var best_score := INF
	for foe: Dictionary in live:
		if not _alive(foe) or foe.fades > 0.0:  # a cópia de um chefe some sozinha
			continue
		var score: float = demon.pos.distance_to(foe.pos)
		if not is_common(foe):
			score += 10000.0
		elif foe.id in taken:
			score += 20000.0
		if score < best_score:
			best_score = score
			best = foe
	return best


func _fly(dt: float, pid: String, live: Array) -> void:
	for demon: Dictionary in demons.duplicate():
		if demon.born > 0.0:
			demon.born -= dt
			continue
		var foe: Dictionary = _combat.enemies.get(demon.target, {})
		if foe.is_empty() or not _alive(foe):
			foe = _prey(demon, live)
			demon.target = foe.get("id", "")
		if foe.is_empty():
			continue
		demon.dir = demon.pos.direction_to(foe.pos)
		demon.pos = demon.pos.move_toward(foe.pos, DEMON_SPEED * dt)
		if demon.pos.distance_to(foe.pos) > DEMON_REACH:
			continue
		demons.erase(demon)
		if is_common(foe):
			_convert(foe, pid)
		else:
			sparks.append({"kind": "demonio_impacto", "pos": foe.pos, "left": SPARK_TIME})
			_hit(foe, pid, maxf(1.0, foe.max_hp * DEMON_BOSS))


## A criatura conta como vencida, com as recompensas dela, e um aliado igual
## toma o lugar até o domínio acabar.
func _convert(foe: Dictionary, pid: String) -> void:
	sparks.append({"kind": "conversao", "pos": foe.pos, "left": SPARK_TIME})
	allies.append({"type": foe.type, "pos": foe.pos, "dir": foe.dir, "delay": 0.5, "swing": 0.0})
	foe.hp = 0
	foe.hitters[pid] = true
	_combat._defeat_enemy(foe, pid, "conversao")


func _fight(dt: float, pid: String, live: Array) -> void:
	for i in allies.size():
		var ally: Dictionary = allies[i]
		ally.delay = maxf(0.0, ally.delay - dt)
		ally.swing = maxf(0.0, ally.swing - dt)
		var foe := {}
		for other: Dictionary in live:
			if _alive(other) and (foe.is_empty() or ally.pos.distance_to(other.pos) < ally.pos.distance_to(foe.pos)):
				foe = other
		if foe.is_empty():
			continue
		ally.dir = ally.pos.direction_to(foe.pos)
		# Cada aliado cerca o alvo por um lado.
		var spot: Vector2 = foe.pos + Vector2.from_angle(i * 2.4) * (_combat._radius(foe) + 8.0)
		ally.pos = ally.pos.move_toward(spot, ALLY_SPEED * dt)
		if ally.delay <= 0.0 and ally.pos.distance_to(foe.pos) <= _combat._radius(foe) + 14.0:
			ally.delay = ALLY_PERIOD
			ally.swing = ALLY_SWING
			_hit(foe, pid, 1.0 + 0.12 * int(_combat.domain.players[pid].level))


func snapshot() -> Dictionary:
	return {"root": root, "rooted": rooted, "demons": demons, "allies": allies, "sparks": sparks, "spent": spent, "slot": slot}


func apply(data: Dictionary) -> void:
	root = data.get("root", 0.0)
	rooted = data.get("rooted", [])
	demons = data.get("demons", [])
	allies = data.get("allies", [])
	sparks = data.get("sparks", [])
	spent = data.get("spent", [])
	slot = data.get("slot", 0)
