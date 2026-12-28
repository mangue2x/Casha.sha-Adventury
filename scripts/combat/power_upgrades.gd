class_name PowerUpgrades
extends RefCounted
## Módulo 06 — o que a missão de melhoria acrescenta ao especial de cada um
## (docs/design/HABILIDADES.md §4.1). Os números ficam em `upgrade`, em
## data/powers.json. O que já é do poder continua em RacePowers. Só o host decide.
##   robo_lixo  Ferro-Velho: quem cai vira peça em volta do robô, e tudo voa no fim.
##   choro      Birra: crítico que derruba faz chorar de novo, e a onda quebra tiros.
##   hexu       Hexu na Linha: na ressaca, ele sai do corpo e luta sozinho.
##   estouro    Segunda Chance, e um golpe de cada bicho.
##   invocacao  Procissão: as runas andam junto e mandam raio em quem pisa.
##   mao_leve   Dois Bolsos: escolhe entre dois poderes, com a força inteira.

const WAVE_S := 0.4      # a onda do Choro leva este tempo para chegar à borda
const SCRAP_S := 0.45    # voo de cada peça
const SCRAP_GAP := 0.08  # uma peça sai depois da outra
const TONGUE_REACH := 30.0  # onde a língua larga quem puxou
const NEVER := Vector2.INF
## Provas que valem numa ativação só; as outras somam.
const PER_USE := ["pecas", "birra", "recados"]

var scrap: Array = []       # peças no ar: {from, aim, left, wait, foe, by}
var waves: Array = []       # {by, pos, reach, age}
var _proofs: Dictionary = {}  # jogador -> {prova: quantas}
var _combat: GameModule
var _powers: RefCounted


func _init(combat: GameModule, powers: RefCounted) -> void:
	_combat = combat
	_powers = powers


static func blank() -> Dictionary:
	return {"better": false, "after_better": false,  # o poder em uso, e o que veio depois, são os melhorados
		"scraps": 0, "weeps": 0, "wept": false, "rerolled": false, "form_time": 0.0, "bolts": {},
		"echo": NEVER, "echo_dir": Vector2.DOWN, "echo_rest": 0.0,  # o Hexu fora do corpo
		"pick": [], "pick_left": 0.0}


static func rules(power: String) -> Dictionary:
	return RacePowers.def(power).get("upgrade", {})


## O jogador deixou a melhoria ligada, ou o palco precisa emprestá-la?
func has(pid: String, power: String) -> bool:
	if rules(power).is_empty():
		return false
	return _combat.training.stage.improves(power) or ModuleRegistry.get_module("quests").upgrade_enabled(pid, power)


func reset() -> void:
	scrap.clear()
	waves.clear()
	for p: Dictionary in _combat._players.values():
		p.echo = NEVER
		p.pick = []


# --- Provas das missões


func count(pid: String, proof: String) -> int:
	return int(_proofs.get(pid, {}).get(proof, 0))


func clear_proofs() -> void:
	_proofs.clear()


func _prove(pid: String, proof: String) -> void:
	_proofs.get_or_add(pid, {})[proof] = count(pid, proof) + 1


# --- Começo, meio e fim de cada uso


func begin(pid: String, p: Dictionary, power: String) -> void:
	# Quem copia leva o poder como ele é, sem a melhoria do dono.
	p.better = not p.copied and has(pid, power)
	p.scraps = 0
	p.weeps = 0
	p.wept = false
	p.rerolled = false
	p.form_time = 0.0
	p.bolts = {}
	p.echo = NEVER
	for proof: String in PER_USE:
		_proofs.get(pid, {}).erase(proof)


## O botão do poder com ele já ligado: só a Segunda Chance responde.
func again(pid: String, p: Dictionary) -> Dictionary:
	if p.power != "estouro" or not p.better or p.rerolled or p.power_age > float(rules("estouro").window_s):
		return Intent.fail("active")
	var others: Dictionary = RacePowers.def("estouro").forms.duplicate()
	others.erase(p.shape)
	var total := 0.0
	for id: String in others:
		total += float(others[id].chance)
	p.rerolled = true
	p.shape = RacePowers.roll_shape(others, _combat.rng.randf() * total)
	p.form_time = 0.0
	_combat.events.append({"type": "puff", "pos": _pos(pid)})
	_combat.notice(_pos(pid), "%s!" % others[p.shape].name)
	return Intent.ok({"player_id": pid, "power": p.power, "shape": p.shape})


func tick_player(pid: String, p: Dictionary, dt: float) -> void:
	if not p.pick.is_empty():
		_wait_pick(pid, p, dt)
	if p.echo != NEVER:
		if p.after != "hexu" or p.power != "" or p.down:
			p.echo = NEVER
		else:
			_haunt(pid, p, dt)
	if p.power == "" or not p.better:
		return
	if p.power == "invocacao":
		_strike_runes(pid, p, dt)
	elif p.power == "estouro" and not RacePowers.form(p).is_empty():
		p.form_time += dt
		if p.shape == "gorila" and p.form_time >= float(rules("estouro").slam_every_s):
			p.form_time = 0.0
			_slam(pid, p)
		elif p.shape == "sapo" and p.form_time >= float(rules("estouro").tongue_every_s):
			if _lick(pid):
				p.form_time = 0.0


func finish(pid: String, p: Dictionary) -> void:
	if not p.better:
		return
	if p.power == "robo_lixo" and p.scraps > 0:
		_throw(pid, p)
	elif p.power == "hexu" and not p.down and p.hp > 0.0:
		p.echo = _combat._world().slide(_pos(pid), Vector2(18, 0))
		p.echo_rest = 0.0
		p.charge = -1.0


## Alguém caiu pelas mãos deste jogador.
func fell(pid: String, e: Dictionary) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.power == "" or not p.better:
		return
	match p.power:
		"robo_lixo":
			if p.scraps < int(rules("robo_lixo").max):
				p.scraps += 1
				_prove(pid, "pecas")
				_combat.notice(_pos(pid), "+%d%% de dano" % (p.scraps * int(rules("robo_lixo").damage_pct)))
		"choro":
			if p.cry == "agora":
				_prove(pid, "birra")
				if not p.wept and p.weeps < int(rules("choro").times):
					p.weeps += 1
					p.wept = true  # chora no quadro seguinte: este golpe já gastou o crítico dele
		"hexu":
			_prove(pid, "recados")
		"estouro":
			if p.shape == "lobisomem" and not RacePowers.form(p).is_empty() and not p.down:
				p.hp = minf(p.max_hp, p.hp + float(rules("estouro").kill_heal))
				_combat.events.append({"type": "mend", "pos": _pos(pid), "amount": float(rules("estouro").kill_heal)})


## Multiplicador de dano das peças penduradas no robô.
func damage_mult(p: Dictionary) -> float:
	return 1.0 + p.scraps * float(rules("robo_lixo").damage_pct) / 100.0 if p.power == "robo_lixo" and p.scraps > 0 else 1.0


## Com o Hexu fora do corpo, quem ficou só anda, e devagar.
func helpless(pid: String) -> bool:
	return _combat.player(pid).get("echo", NEVER) != NEVER


# --- Uma vez por quadro


func tick(dt: float) -> void:
	for w: Dictionary in waves:
		w.age += dt
		var reach: float = float(w.reach) * minf(1.0, w.age / WAVE_S)
		_combat.shots = _combat.shots.filter(func(s: Dictionary) -> bool:
			if s.owner != "" or w.pos.distance_to(s.pos) > reach:
				return true
			_combat.events.append({"type": "spark", "pos": s.pos, "amount": 0, "crit": false, "element": s.element})
			_prove(w.by, "tiros")
			return false)
	waves = waves.filter(func(w: Dictionary) -> bool: return w.age < WAVE_S)
	for s: Dictionary in scrap:
		_fly(s, dt)
	scrap = scrap.filter(func(s: Dictionary) -> bool: return s.left > 0.0)


func wave(pid: String, pos: Vector2, reach: float) -> void:
	waves.append({"by": pid, "pos": pos, "reach": reach, "age": 0.0})


# --- Ferro-Velho


## As peças se dividem entre os mais próximos; sem ninguém por perto, caem em volta.
func _throw(pid: String, p: Dictionary) -> void:
	var from := _pos(pid)
	var foes := _near(from, float(rules("robo_lixo").throw_px))
	for i in int(p.scraps):
		var foe: Dictionary = {} if foes.is_empty() else foes[i % foes.size()]
		scrap.append({"from": from, "aim": foe.get("pos", from + Vector2.from_angle(TAU * i / p.scraps) * 60.0),
			"left": SCRAP_S, "wait": i * SCRAP_GAP, "foe": foe.get("id", ""), "by": pid})
	p.scraps = 0


func _fly(s: Dictionary, dt: float) -> void:
	if s.wait > 0.0:
		s.wait -= dt
		return
	var foe: Dictionary = _combat.enemies.get(s.foe, {})
	if not foe.is_empty() and foe.hp > 0:
		s.aim = foe.pos
	s.left -= dt
	if s.left > 0.0:
		return
	_combat.events.append({"type": "spark", "pos": s.aim, "amount": 0, "crit": false, "element": ""})
	if not foe.is_empty() and foe.state != _combat.State.DEFEATED:
		_weapon_hit(s.by, foe, s.from.direction_to(s.aim))


# --- Hexu na Linha


## Vai até o inimigo mais próximo e bate com parte da força que o Hexu tinha.
func _haunt(pid: String, p: Dictionary, dt: float) -> void:
	var r := rules("hexu")
	p.echo_rest = maxf(0.0, p.echo_rest - dt)
	var foes := _near(p.echo, float(r.echo_sight))
	var goal: Vector2 = foes[0].pos if not foes.is_empty() else _pos(pid) + Vector2(18, 0)
	var stop: float = float(r.echo_reach) + _combat._radius(foes[0]) if not foes.is_empty() else 4.0
	if p.echo.distance_to(goal) > stop:
		p.echo_dir = p.echo.direction_to(goal)
		p.echo = _combat._world().slide(p.echo, p.echo_dir * float(r.echo_speed) * dt)
	elif not foes.is_empty() and p.echo_rest <= 0.0:
		p.echo_rest = float(r.echo_every_s)
		p.echo_dir = p.echo.direction_to(goal)
		_combat.events.append({"type": "arc", "points": [p.echo + Vector2(0, -14), goal + Vector2(0, -8)], "element": "sombra"})
		_weapon_hit(pid, foes[0], p.echo_dir, float(r.echo_pct) / 100.0 * (1.0 + float(RacePowers.def("hexu").mods.damage_pct) / 100.0))


## Quem está perto do Hexu fora do corpo vai nele, no formato de _nearest_player.
## Chefes não se enganam.
func decoy_for(e: Dictionary) -> Dictionary:
	if e.def.behavior == "chefe":
		return {}
	for pid: String in _combat._players:
		var at: Vector2 = _combat._players[pid].echo
		if at != NEVER and e.pos.distance_to(at) <= float(rules("hexu").echo_sight):
			return {"id": pid, "pos": at, "distance": e.pos.distance_to(at), "decoy": true}
	return {}


# --- Cada Bicho, um Golpe


func _slam(pid: String, p: Dictionary) -> void:
	var r := rules("estouro")
	_powers._repel(_pos(pid), float(r.slam_px), float(r.slam_push) * p.power_scale)
	_combat.events.append({"type": "slam", "pos": _pos(pid), "amount": 0, "crit": false, "element": "terra", "radius": float(r.slam_px)})


## Puxa o mais próximo fora do alcance da boca. Retorna false sem ninguém para lamber.
func _lick(pid: String) -> bool:
	var pos := _pos(pid)
	var foes := _near(pos, float(rules("estouro").tongue_px))
	if foes.is_empty():
		return false
	var e: Dictionary = foes[0]
	var way: Vector2 = e.pos.direction_to(pos)
	_combat.events.append({"type": "tongue", "player": pid, "pos": pos, "to": e.pos})
	_combat.push(e, pid, way * maxf(0.0, e.pos.distance_to(pos) - TONGUE_REACH))
	_weapon_hit(pid, e, Vector2.ZERO)
	return true


# --- Procissão


func _strike_runes(pid: String, p: Dictionary, dt: float) -> void:
	var r := rules("invocacao")
	for id: String in p.bolts:
		p.bolts[id] -= dt
	for e: Dictionary in _standing():
		if p.bolts.get(e.id, 0.0) > 0.001 or not RacePowers._inside(p, e.pos):
			continue
		p.bolts[e.id] = float(r.bolt_every_s)
		var part: float = float(r.bolt_pct[DungeonScaling.rank_of(e.def, e.get("rank", ""))]) / 100.0
		_prove(pid, "raios")
		_combat.events.append({"type": "bolt", "pos": e.pos})
		_combat.domain_hit(e, pid, maxi(1, roundi(e.max_hp * part)), "raio")


# --- Dois Bolsos


## Abre a escolha. Sozinho, o jogo espera; em grupo, o tempo corre.
func offer(pid: String, p: Dictionary, ids: Array) -> Dictionary:
	p.pick = ids
	p.pick_left = float(rules(RacePowers.COPY).seconds)
	p.power_age = 0.0
	return Intent.ok({"player_id": pid, "pick": ids})


func choose(pid: String, option: Variant) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.get("pick", []).is_empty():
		return Intent.fail("nothing_to_pick")
	if typeof(option) not in [TYPE_INT, TYPE_FLOAT] or int(option) < 0 or int(option) >= p.pick.size():
		return Intent.fail("bad_option")
	var id: String = p.pick[int(option)]
	p.pick = []
	_prove(pid, "copia_" + id)
	return _powers._begin(pid, id, "", true, true)


## Acabou o tempo de escolher: fica o primeiro.
func _wait_pick(pid: String, p: Dictionary, dt: float) -> void:
	if p.down:
		p.pick = []
	elif GameSession.mode != GameSession.Mode.SOLO:
		p.pick_left -= dt
		if p.pick_left <= 0.0:
			choose(pid, 0)


# --- Rede


func snapshot() -> Array:
	return scrap.filter(func(s: Dictionary) -> bool: return s.wait <= 0.0).map(func(s: Dictionary) -> Array: return [s.from, s.aim, s.left])


func apply(rows: Array) -> void:
	scrap = rows.map(func(n: Array) -> Dictionary: return {"from": n[0], "aim": n[1], "left": n[2], "wait": 0.0})


# --- Peças


func _weapon_hit(pid: String, e: Dictionary, dir: Vector2, strength := 1.0) -> void:
	if not _combat.player(pid).is_empty():
		_combat._hit_enemy(e, pid, _combat.weapon(pid), dir, strength)


func _standing() -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool:
		return e.hp > 0 and e.state != _combat.State.DEFEATED and not EnemyProfiles.is_hidden(e))


## Quem está de pé, à vista e dentro de `reach`, do mais próximo ao mais longe.
func _near(pos: Vector2, reach: float) -> Array:
	var out := _standing().filter(func(e: Dictionary) -> bool:
		return pos.distance_to(e.pos) <= reach and _combat._map.has_sight(pos, e.pos))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return pos.distance_squared_to(a.pos) < pos.distance_squared_to(b.pos))
	return out


func _pos(pid: String) -> Vector2:
	return _combat._world().actor(pid).position
