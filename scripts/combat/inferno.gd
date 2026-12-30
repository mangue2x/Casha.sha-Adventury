extends RefCounted
## Inferno Baiano, o domínio do Taroba. Quem decide sala, duração e disputa é
## scrap_domain.gd; aqui ficam os efeitos. Só o anfitrião simula.
const BURN_PULSE := 0.5
const WAVE_PERIOD := 10.0
const WARNING_TIME := 1.0
const BOSS_BURN_CAP := 0.5
const BLAST_RADIUS := 48.0
const IMPACT_TIME := 0.6
const CLOCK_EPSILON := 1e-8
const RULES := {
	"common": {"fire": 0.03, "hands": 5.0, "sword": 0.10, "execute": 20, "final": 0.20, "final_execute": 40, "demon": 0.0},
	"elite": {"fire": 0.02, "hands": 5.0, "sword": 0.05, "execute": 10, "final": 0.10, "final_execute": 20, "demon": 0.05},
	"subchefe": {"fire": 0.02, "hands": 3.0, "sword": 0.05, "execute": 0, "final": 0.10, "final_execute": 0, "demon": 0.05},
	"chefe": {"fire": 0.01, "hands": 3.0, "sword": 0.03, "execute": 0, "final": 0.06, "final_execute": 0, "demon": 0.02},
}
const DEMON_BIRTH := 0.5
const DEMON_SPEED := 130.0
const DEMON_REACH := 8.0
const ALLY_PERIOD := 1.2
const ALLY_SWING := 0.3
const ALLY_SPEED := 62.0
const SPARK_TIME := 0.6
const SWORD_MIN_DAMAGE := 5.0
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
var binds := {}
var warnings: Array = []
var impacts: Array = []
var _burn_tick := 1
var _next_wave := 1
var _warning_sent := false
var _heat := {}          # criatura -> fração de ponto acumulada
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func clear(keep_impacts := false) -> void:
	root = 0.0
	for list: Array in [rooted, demons, allies, sparks, spent]:
		list.clear()
	_burned.clear()
	_heat.clear()
	binds.clear()
	warnings.clear()
	if not keep_impacts:
		impacts.clear()
	_burn_tick = 1
	_next_wave = 1
	_warning_sent = false


func deploy(pid: String, live: Array) -> void:
	clear()
	slot = int(_combat.loadout(pid).get("active", 0))
	for foe: Dictionary in live:
		var duration: float = rules(foe).hands
		binds[foe.id] = duration
		root = maxf(root, duration)
		rooted.append(foe.id)


func bound(id: String) -> bool:
	return float(binds.get(id, 0.0)) > CLOCK_EPSILON


static func rules(foe: Dictionary) -> Dictionary:
	if foe.rank in ["chefe", "subchefe"]:
		return RULES[foe.rank]
	if foe.def.get("behavior", "") == "chefe":
		return RULES.chefe
	return RULES.common if foe.rank == "" and not foe.def.get("elite", false) else RULES.elite


## Elites, subchefes e chefes não são convertidos.
static func is_common(foe: Dictionary) -> bool:
	return is_same(rules(foe), RULES.common)


## A espada nunca é mais fraca que a arma que ela substitui.
static func sword(replaced: Dictionary) -> Dictionary:
	return DataRegistry.get_def("weapons", "espada").merged(SWORD, true) \
		.merged({"damage": maxf(SWORD_MIN_DAMAGE, float(replaced.get("damage", 0)) * 1.25)}, true)


## A mesma espada fora do domínio, no especial. Ela guarda a força da arma que cobre,
## no ritmo dela: arma lenta e pesada não sai ganhando, nem a rápida perdendo.
static func hexu_sword(replaced: Dictionary) -> Dictionary:
	var pace := float(SWORD.interval) / maxf(0.1, float(replaced.get("interval", SWORD.interval)))
	return DataRegistry.get_def("weapons", "espada").merged(SWORD, true) \
		.merged({"damage": maxf(1.0, float(replaced.get("damage", 1)) * maxf(1.0, float(replaced.get("pellets", 1))) * pace)}, true)


## Uma criatura caiu na sala do domínio. A convertida não solta outro demônio.
func defeated(foe: Dictionary, category: String) -> void:
	if category not in ["conversao", "explosao_infernal"]:
		demons.append({"pos": foe.pos, "dir": Vector2.RIGHT, "born": DEMON_BIRTH, "target": ""})


func age_impacts(dt: float) -> void:
	for impact: Dictionary in impacts:
		impact.left -= dt
	impacts = impacts.filter(func(i: Dictionary) -> bool: return i.left > 0.0)


func simulate(before: float, dt: float, pid: String, live: Array, center: Vector2) -> void:
	if dt <= 0.0:
		return
	var now := before + dt
	root = maxf(0.0, root - dt)
	for id: String in binds:
		binds[id] = maxf(0.0, binds[id] - dt)
	var cursor := before
	# Fogo antes da espada quando as fronteiras coincidem.
	while cursor < now and live.any(_alive):
		var wave := _next_wave * WAVE_PERIOD
		var cue := wave if _warning_sent else wave - WARNING_TIME
		var pulse := _burn_tick * BURN_PULSE
		var boundary := minf(cue, pulse)
		var step_end := minf(now, boundary)
		if step_end > cursor:
			_step_effects(step_end - cursor, pid, live)
			cursor = step_end
		if boundary > now + CLOCK_EPSILON:
			break
		if pulse <= cue:
			_burn_tick += 1
			_burn(pid, live)
		if cue <= pulse:
			var final := _next_wave == 6
			if _warning_sent:
				_impact(pid, live, center, final)
				_next_wave += 1
				_warning_sent = false
				if final:
					_explode(pid, live)
					return
			else:
				_warn(live, center, final)
				_warning_sent = true


func _step_effects(dt: float, pid: String, live: Array) -> void:
	age_impacts(dt)
	for spark: Dictionary in sparks:
		spark.left -= dt
	sparks = sparks.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	for foe: Dictionary in live:
		if _alive(foe) and foe.id not in spent:
			_heat[foe.id] = float(_heat.get(foe.id, 0.0)) + foe.max_hp * rules(foe).fire * dt
	_fly(dt, pid, live)
	_fight(dt, pid, live)


func _alive(foe: Dictionary) -> bool:
	return foe.hp > 0 and foe.state != _combat.State.DEFEATED


func _hit(foe: Dictionary, pid: String, amount: float) -> void:
	_combat.strike(foe, pid, {"raw": amount, "crit": false, "element": "", "category": "inferno",
		"push": Vector2.ZERO, "stun": 0.0})


func _burn(pid: String, live: Array) -> void:
	for foe: Dictionary in live:
		if not _alive(foe) or foe.id in spent:
			continue
		var heat := float(_heat.get(foe.id, 0.0))
		var points := floori(heat + CLOCK_EPSILON)
		_heat[foe.id] = heat - points
		if is_same(rules(foe), RULES.chefe):
			var cap := floori(foe.max_hp * BOSS_BURN_CAP)
			points = mini(points, cap - int(_burned.get(foe.id, 0)))
			_burned[foe.id] = int(_burned.get(foe.id, 0)) + points
			if _burned[foe.id] >= cap:
				spent.append(foe.id)
		_combat.domain_hit(foe, pid, points, "fogo_infernal")


func _warn(live: Array, center: Vector2, final: bool) -> void:
	warnings.clear()
	if final:
		warnings.append({"pos": center, "final": true})
		return
	for foe: Dictionary in live:
		if _alive(foe):
			warnings.append({"id": foe.id, "pos": foe.pos, "final": false})


func _impact(pid: String, live: Array, center: Vector2, final: bool) -> void:
	warnings.clear()
	if final:
		impacts.append({"pos": center, "kind": "sentenca_final", "left": IMPACT_TIME})
	for foe: Dictionary in live:
		if not _alive(foe):
			continue
		if not final:
			impacts.append({"pos": foe.pos, "kind": "espada", "left": IMPACT_TIME})
		var rule := rules(foe)
		var damage := roundi(foe.max_hp * (rule.final if final else rule.sword))
		var threshold: int = rule.final_execute if final else rule.execute
		if threshold > 0 and (foe.hp - damage) * 100 < foe.max_hp * threshold:
			damage = int(foe.hp)
		_combat.domain_hit(foe, pid, damage, "espada_infernal")


func _explode(pid: String, live: Array) -> void:
	var counts := {}
	for ally: Dictionary in allies:
		impacts.append({"pos": ally.pos, "kind": "explosao_aliado", "left": IMPACT_TIME})
		for foe: Dictionary in live:
			if _alive(foe) and ally.pos.distance_squared_to(foe.pos) <= BLAST_RADIUS * BLAST_RADIUS:
				counts[foe.id] = mini(3, int(counts.get(foe.id, 0)) + 1)
	for foe: Dictionary in live:
		var damage := roundi(foe.max_hp * 0.02 * int(counts.get(foe.id, 0)))
		_combat.domain_hit(foe, pid, damage, "explosao_infernal")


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
			_combat.domain_hit(foe, pid, roundi(foe.max_hp * rules(foe).demon), "demonio_infernal")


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


## O estado divide um pacote de 1300 bytes com o resto do jogo: vai só o que o
## amigo ainda desenha, e as posições sem fração.
func snapshot() -> Dictionary:
	var held := {}
	for id: String in binds:
		if bound(id):
			held[id] = snappedf(binds[id], 0.01)
	var flat := func(list: Array) -> Array: return list.map(func(row: Dictionary) -> Dictionary:
		return row.merged({"pos": row.pos.round()}, true))
	return {"root": root, "demons": demons, "allies": allies, "sparks": sparks, "spent": spent, "slot": slot,
		"binds": held, "warnings": flat.call(warnings), "impacts": flat.call(impacts)}


func apply(data: Dictionary) -> void:
	root = data.get("root", 0.0)
	demons = data.get("demons", [])
	allies = data.get("allies", [])
	sparks = data.get("sparks", [])
	spent = data.get("spent", [])
	slot = data.get("slot", 0)
	binds = data.get("binds", {})
	rooted = binds.keys()
	warnings = data.get("warnings", [])
	impacts = data.get("impacts", [])
