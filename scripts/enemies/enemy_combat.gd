class_name EnemyCombat
extends RefCounted
## Módulo 06 — golpes dos humanoides. Todo golpe tem aviso (PREPARE), execução
## (ATTACK) e recuperação (RECOVERY). A área de dano segue os 12 quadros da
## animação: só vale nos quadros 6 a 8 e varre o mesmo caminho da arma. Cada alvo
## leva no máximo um acerto por golpe.
##
## Também cuida do que os golpes deixam no chão (`hazards`): {kind, pos, radius,
## delay, left, span, element, level, damage, struck}.

const KINDS := ["arco", "estocada", "investida", "tiro", "onda", "area", "cura", "teleporte"]
const BODY_KINDS := ["arco", "estocada"]
const FRAMES := 12.0
const HIT_FROM := 5.0 / FRAMES   # começo do quadro 6
const HIT_TO := 8.0 / FRAMES     # fim do quadro 8
const MIN_WARNING := DungeonDifficulty.MIN_WINDUP
const BLADE := 6.0               # meia largura da arma
const BITE_ARC := 140.0
const BITE_ROOM := 6.0
const WAVE_SPEED := 95.0
const WAVE_WIDTH := 7.0
const SNARE_TIME := 1.4
const BACK_MULT := 1.35
const LASTING := ["nuvem", "poca", Entrosa.PUDDLE, Olorff.FIRE]   # ficam no chão depois do aviso
const LINGER_EVERY := 1.1

var hazards: Array = []

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


# --- Escolha e aviso


## Sorteia um golpe que alcance o alvo a esta distância, ou {}.
func choose(e: Dictionary, distance: float) -> Dictionary:
	var fits: Array = e.def.moves.filter(func(m: Dictionary) -> bool:
		return float(m.get("weight", 1)) > 0.0 and distance >= float(m.get("near", 0)) and distance <= float(m.far))
	var total := 0.0
	for m: Dictionary in fits:
		total += float(m.get("weight", 1))
	var roll: float = _module.rng.randf() * total
	for m: Dictionary in fits:
		roll -= float(m.get("weight", 1))
		if roll <= 0.0:
			return m
	return {} if fits.is_empty() else fits[-1]


## Maior distância em que algum golpe começa.
func longest(e: Dictionary) -> float:
	var out := 0.0
	for m: Dictionary in e.def.moves:
		if float(m.get("weight", 1)) > 0.0:
			out = maxf(out, float(m.far))
	return out


func first_of(e: Dictionary, kind: String) -> Dictionary:
	for m: Dictionary in e.def.moves:
		if m.kind == kind:
			return m
	return {}


func on_ally(e: Dictionary) -> bool:
	return EnemyBase.move(e, e.attack).get("kind", "") == "cura"


func prepare(e: Dictionary, m: Dictionary) -> void:
	e.attack = m.id
	if m.kind == "teleporte":
		e.spot = _blink_spot(e, float(m.jump))  # a silhueta mostra onde ele vai sair
	_module._set_state(e, _module.State.PREPARE, maxf(MIN_WARNING, float(m.get("windup", e.def.windup))))


## Começa a execução do golpe em `e.attack`.
func strike(e: Dictionary) -> void:
	var m := EnemyBase.move(e, e.attack)
	e.struck = {}
	e.landed = false
	e.side = -e.side
	_module._set_state(e, _module.State.ATTACK, float(m.get("time", 0.6)))
	_module.events.append({"type": "swing", "pos": e.pos, "kind": m.kind})


# --- Execução


## Avança o golpe. Retorna true quando ele acabou.
func advance(e: Dictionary, dt: float) -> bool:
	var m := EnemyBase.move(e, e.attack)
	var span: float = maxf(0.01, e.span)
	var now := clampf(1.0 - e.timer / span, 0.0, 1.0)
	var before := clampf(now - dt / span, 0.0, 1.0)
	if m.kind == "investida":
		if now >= 3.0 / FRAMES and now <= 9.0 / FRAMES and e.held <= 0.0:
			e.pos = _world().slide(e.pos, e.dir * float(m.speed) * dt)
			_touch(e, e.pos, _module.strike_radius(e), m)
	elif m.kind in BODY_KINDS:
		if m.has("step") and now >= 3.0 / FRAMES and now <= HIT_TO and e.held <= 0.0:
			e.pos = _world().slide(e.pos, e.dir * float(m.step) * dt / (span * (HIT_TO - 3.0 / FRAMES)))
		# Um passo longo do jogo não pode pular a janela inteira.
		if now >= HIT_FROM and before < HIT_TO:
			_sweep(e, m, _part(before), _part(now))
	elif not e.landed and now >= HIT_FROM:
		e.landed = true
		_release(e, m)
	return e.timer <= 0.0


## Parte da janela de impacto já percorrida, de 0 a 1.
static func _part(progress: float) -> float:
	return clampf((progress - HIT_FROM) / (HIT_TO - HIT_FROM), 0.0, 1.0)


## A arma passa por todos os ângulos entre os dois instantes, sem pular ninguém.
func _sweep(e: Dictionary, m: Dictionary, from: float, to: float) -> void:
	var reach := float(m.reach)
	if m.kind == "estocada":
		_blade(e, e.dir, reach * lerpf(0.4, 1.0, to), m)
		return
	var arc := deg_to_rad(float(m.arc))
	var steps := maxi(1, ceili(arc * (to - from) / 0.2))
	for i in steps + 1:
		var angle: float = (lerpf(from, to, float(i) / steps) - 0.5) * arc * e.side
		_blade(e, e.dir.rotated(angle), reach, m)


func _blade(e: Dictionary, dir: Vector2, reach: float, m: Dictionary) -> void:
	var at := 0.0
	while at < reach:
		at = minf(at + BLADE * 1.5, reach)
		_touch(e, e.pos + dir * at, 0.0, m)


func _touch(e: Dictionary, point: Vector2, radius: float, m: Dictionary) -> void:
	for pid: String in _module._players:
		if e.struck.has(pid) or not _can_hit(pid) or not _module.touches(pid, point, radius):
			continue
		if not _world().map.has_sight(e.pos, _world().actor(pid).position):
			continue
		e.struck[pid] = true
		_hurt(pid, e.level, _module._enemy_damage(e) * float(m.get("mult", 1.0)), e.def.element if m.get("magic", false) else "", Ailments.blow(e))
		if m.has("shove") and not _world().is_dodging(pid):
			_world().shove(pid, e.dir * float(m.shove))


func _can_hit(pid: String) -> bool:
	var p: Dictionary = _module.player(pid)
	return not p.down and p.mist_left <= 0.0


func _hurt(pid: String, level: int, damage: float, element: String, by := {}) -> void:
	_module._hurt_player(pid, level, damage, element, by)


## O que não é golpe de contato sai todo no quadro 6.
func _release(e: Dictionary, m: Dictionary) -> void:
	var damage: float = _module._enemy_damage(e) * float(m.get("mult", 1.0))
	match m.kind:
		"tiro":
			var amount := int(m.get("shots", 1))
			for i in amount:
				var angle := 0.0 if amount == 1 else deg_to_rad(float(m.fan)) * (float(i) / (amount - 1) - 0.5)
				_module.shots.append({"pos": e.pos, "vel": e.dir.rotated(angle) * float(m.speed), "left": float(m.reach),
					"hold": _module.shot_hold(e.pos), "flown": 0.0, "owner": "", "weapon": {"id": e.type}, "damage": damage, "element": e.def.element, "level": e.level, "ailment": Ailments.of(e)})
		"onda":
			hazards.append(_hazard("onda", e.pos + e.dir * float(m.get("offset", 0)), float(m.radius), 0.0,
				float(m.radius) / WAVE_SPEED, damage, e))
			_module.events.append({"type": "slam", "pos": e.pos, "radius": 14.0, "element": e.def.element})
		"area":
			var foe: Dictionary = _module._foe_of(e)
			var center: Vector2 = foe.get("pos", e.pos + e.dir * 40.0)
			for i in int(m.get("count", 1)):
				var spot := center if i == 0 else center + Vector2.from_angle(TAU * i / int(m.count) + e.swing) * float(m.spread)
				hazards.append(_hazard(m.get("hazard", "impacto"), spot, float(m.radius),
					maxf(MIN_WARNING, float(m.delay)) + i * 0.12, 0.3, damage, e))
		"cura":
			for ally: Dictionary in _module.enemies.values():
				if ally.id != e.id and ally.state != _module.State.DEFEATED and ally.pos.distance_to(e.pos) <= float(m.reach) and ally.hp < ally.max_hp \
						and not _module.domain.dry(ally):
					var points := maxi(1, roundi(ally.max_hp * float(m.pct) / 100.0))
					ally.hp = mini(ally.max_hp, int(ally.hp) + points)
					_module.events.append({"type": "mend", "pos": ally.pos, "amount": points})
			_module.events.append({"type": "pulse", "pos": e.pos, "radius": float(m.reach), "element": "natureza"})
		"teleporte":
			_module.events.append({"type": "puff", "pos": e.pos})
			e.pos = e.spot
			_module.events.append({"type": "puff", "pos": e.pos})


func _hazard(kind: String, pos: Vector2, radius: float, delay: float, left: float, damage: float, e: Dictionary) -> Dictionary:
	return {"kind": kind, "pos": pos, "radius": radius, "delay": delay, "warn": maxf(0.01, delay), "left": left, "span": left,
		"damage": damage, "element": e.def.element, "level": e.level, "struck": {}, "by": {}, "ailment": Ailments.of(e)}


## Ponto livre e à vista a até `jump` de distância, o mais longe do alvo.
func _blink_spot(e: Dictionary, jump: float) -> Vector2:
	var foe: Dictionary = _module._foe_of(e)
	var best: Vector2 = e.pos
	var score := -INF
	for i in 12:
		var goal: Vector2 = _world().slide(e.pos, Vector2.from_angle(TAU * i / 12.0) * jump)
		var worth: float = goal.distance_to(e.pos) * 0.3 + minf(110.0, goal.distance_to(foe.get("pos", e.pos)))
		if worth > score:
			best = goal
			score = worth
	return best


# --- O que fica no chão


func tick(dt: float) -> void:
	var alive: Array = []
	for h: Dictionary in hazards:
		if h.kind == "espinhos":
			_spikes(h, dt)
			alive.append(h)  # sai junto com a sala
			continue
		if h.kind == BossHeralds.LEAVES_KIND:
			h.left -= dt
			_module.heralds.lend(h)
			if h.left > 0.0:
				alive.append(h)
			continue
		if h.kind in LASTING:
			if h.delay > 0.0:
				h.delay -= dt
			else:
				h.left -= dt
				_linger(h, dt)
			if h.left > 0.0:
				alive.append(h)
			continue
		if h.delay > 0.0:
			h.delay -= dt
			if h.has("follow") and h.delay > h.stop and _module._players.has(h.follow) and not _module.player(h.follow).down:
				h.pos = _world().actor(h.follow).get("position", h.pos)
			if h.delay <= 0.0:
				if h.has("king") and h.kind != "meteoro":
					_module.events.append({"type": "jo", "fx": h.kind, "hand": "", "pos": h.pos, "player": ""})
				else:
					_module.events.append({"type": "slam", "pos": h.pos, "radius": h.radius, "element": h.element})
				for pid: String in _module._players:
					if _can_hit(pid) and _module.touches(pid, _nearest(h, pid), h.radius - 4.0):
						h.struck[pid] = true
						if h.kind in ["raiz", "fio"] and not _world().is_dodging(pid):
							_module.player(pid).snare = SNARE_TIME
						_hurt(pid, h.level, h.damage, h.element, h.by.merged({"ailment": h.ailment}))
			alive.append(h)
			continue
		h.left -= dt
		if h.kind == "onda":
			_spread(h)
		if h.left > 0.0:
			alive.append(h)
	hazards = alive


## Ponto do perigo mais perto do jogador: o meio dele ou, num corte (`way` é metade do
## comprimento), qualquer ponto da linha.
func _nearest(h: Dictionary, pid: String) -> Vector2:
	var me: Vector2 = _world().actor(pid).get("position", h.pos)
	var spot: Vector2 = h.pos if not h.has("way") else Geometry2D.get_closest_point_to_segment(me, h.pos - h.way, h.pos + h.way)
	if h.has("flat"):  # visto de cima, o golpe alcança menos para cima e para baixo
		var gap := spot - me
		return me + Vector2(gap.x, gap.y / float(h.flat))
	return spot


## Placa de espinhos: recolhida, avisa, sobe e recolhe. Um acerto por subida.
func _spikes(h: Dictionary, dt: float) -> void:
	if h.delay > 0.0:
		h.delay -= dt
		return
	h.left -= dt
	for pid: String in _module._players:
		if not h.struck.has(pid) and _can_hit(pid) and _module.touches(pid, h.pos, h.radius - 4.0):
			h.struck[pid] = true
			_hurt(pid, h.level, h.damage, "")
	if h.left <= 0.0:
		h.delay = h.warn
		h.left = h.span
		h.struck = {}


## Fumaça e gosma que ficam: a fumaça machuca de tempos em tempos quem continua
## dentro, e a gosma só deixa lento.
func _linger(h: Dictionary, dt: float) -> void:
	for pid: String in h.struck.keys():
		h.struck[pid] -= dt
		if h.struck[pid] <= 0.0:
			h.struck.erase(pid)
	for pid: String in _module._players:
		if not _can_hit(pid) or not _module.touches(pid, _nearest(h, pid), h.radius - 8.0):
			continue
		if h.kind in ["poca", Entrosa.PUDDLE]:
			_module.player(pid).snare = maxf(_module.player(pid).snare, 0.15)
		elif not h.struck.has(pid):
			h.struck[pid] = LINGER_EVERY
			_hurt(pid, h.level, h.damage, h.element, h.by.merged({"ailment": h.ailment}))


## A onda só pega quem está na crista dela; esquivar na hora certa atravessa.
func _spread(h: Dictionary) -> void:
	var crest := wave_radius(h)
	for pid: String in _module._players:
		if h.struck.has(pid) or not _can_hit(pid):
			continue
		var gap: float = h.pos.distance_to(_world().actor(pid).position)
		if absf(gap - crest) <= WAVE_WIDTH and _world().map.has_sight(h.pos, _world().actor(pid).position):
			h.struck[pid] = true
			_hurt(pid, h.level, h.damage, h.element, h.by.merged({"ailment": h.ailment}))


static func wave_radius(h: Dictionary) -> float:
	return h.radius * clampf(1.0 - h.left / h.span, 0.0, 1.0)


# --- Defesa


## Multiplicador do dano que chega a este inimigo. Pela frente, o escudo segura;
## pelas costas, dói mais. Quebrar a defesa deixa o inimigo tonto.
func guard_mult(e: Dictionary, pid: String, hit: Dictionary) -> float:
	var guard: Dictionary = e.def.get("guard", {})
	var from: Vector2 = _world().actor(pid).get("position", Vector2.INF)
	if guard.is_empty() or hit.get("wound", false) or from == Vector2.INF or from == e.pos:
		return 1.0
	var facing: float = e.dir.dot(e.pos.direction_to(from))
	if facing < -0.35:
		return BACK_MULT
	if facing < 0.35:
		return 1.0
	if e.state == _module.State.BLOCK:
		e.guard -= hit.raw
		if e.guard <= 0.0:
			e.guard = 0.0
			hit.stun = 0.0
			_module.events.append({"type": "guard_break", "pos": e.pos})
			_module._set_state(e, _module.State.STUNNED, 1.4)
			return 1.0
		hit.stun = 0.0
		hit.push = Vector2.ZERO
		_module.events.append({"type": "guard", "pos": e.pos + e.dir * 10.0})
		return 0.2
	if e.state in [_module.State.STUNNED, _module.State.RECOVERY]:
		return 1.0
	return 1.0 - float(guard.get("front_pct", 0)) / 100.0


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
