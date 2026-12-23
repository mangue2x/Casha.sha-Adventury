class_name EnemyStateMachine
extends RefCounted
## Módulo 06 — decisões dos inimigos humanoides, só no host. Parado, patrulha e
## derrotado são os mesmos das outras criaturas e ficam em CombatModule.
##
## Ninguém lê o comando do jogador: a máquina só enxerga o golpe que já saiu ou o
## tiro que já voa, e ainda espera `ai.reaction` antes de responder.

const BLOCK_TIME := 0.9
const DODGE_TIME := 0.32
const DODGE_SPEED := 170.0
const DODGE_REST := 1.4
const BACKSTEP_TIME := 0.45
const MEMORY := 1.2       # segundos que ainda persegue quem sumiu de vista
const SEARCH_TIME := 4.0
const NEAR_DANGER := 48.0
const WALK := 0.7         # parte da velocidade usada para se posicionar

var coordinator: EnemyCoordinator
var combat: EnemyCombat
var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module
	coordinator = EnemyCoordinator.new(module)
	combat = EnemyCombat.new(module)


## Muda de estado guardando quanto ele dura, que é o que a animação usa.
func enter(e: Dictionary, state: int, time := 0.0) -> void:
	_module._set_state(e, state, time)


func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> void:
	var S: Dictionary = _module.State
	e.heal_rest = maxf(0.0, e.heal_rest - dt)
	if sees:
		e.seen_at = foe.pos
		e.lost = 0.0
		e.target = foe.id
	else:
		e.lost += dt
	match e.state:
		S.SPAWN, S.DETECT:
			if e.timer <= 0.0:
				enter(e, S.CHASE)
		S.STUNNED:
			coordinator.release(e)
			if e.timer <= 0.0:
				enter(e, S.POSITIONING)
		S.CHASE:
			_approach(e, foe, sees, dt)
		S.POSITIONING:
			_position(e, foe, sees, dt)
		S.INVESTIGATE:
			_search(e, sees, dt)
		S.PREPARE:
			_prepare(e, foe, sees)
		S.ATTACK:
			if combat.advance(e, dt):
				_finish(e, foe)
		S.RECOVERY:
			if e.timer <= 0.0:
				coordinator.release(e)
				if e.def.ai.get("backstep", false):
					enter(e, S.RETREAT, BACKSTEP_TIME)
				else:
					enter(e, S.POSITIONING)
		S.RETREAT:
			if not foe.is_empty():
				e.dir = e.pos.direction_to(foe.pos)
				_module._walk(e, coordinator.steer(e, -e.dir), dt)
			if e.timer <= 0.0:
				enter(e, S.POSITIONING)
		S.BLOCK:
			if not foe.is_empty():
				e.dir = e.pos.direction_to(foe.pos)
			if e.timer <= 0.0:
				enter(e, S.POSITIONING)
		S.DODGE:
			if e.held <= 0.0:
				e.pos = _world().slide(e.pos, Vector2.from_angle(e.swing) * DODGE_SPEED * dt)
			if e.timer <= 0.0:
				enter(e, S.POSITIONING)
		S.SUPPORT:
			_support(e, foe, dt)


func _approach(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> void:
	if foe.is_empty() or e.lost > MEMORY:
		_lose(e)
		return
	e.dir = e.pos.direction_to(foe.pos)
	if sees and foe.distance <= EnemyBase.ai(e, "prefer") + 30.0:
		enter(e, _module.State.POSITIONING)
		return
	_module._walk(e, coordinator.steer(e, e.dir), dt)


func _position(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> void:
	if foe.is_empty() or e.lost > MEMORY:
		_lose(e)
		return
	e.dir = e.pos.direction_to(foe.pos)
	if foe.distance > EnemyBase.ai(e, "prefer") + 60.0:
		coordinator.release(e)
		enter(e, _module.State.CHASE)
		return
	if _react(e, foe, dt):
		return
	if e.def.role == "apoio" and e.heal_rest <= 0.0 and not coordinator.wounded(e, 130.0).is_empty():
		coordinator.release(e)
		enter(e, _module.State.SUPPORT, SEARCH_TIME)
		return
	if not _world().map.has_sight(e.pos, foe.pos):  # atrás de uma caixa: dá a volta
		coordinator.release(e)
		_module._walk(e, coordinator.steer(e, e.dir), dt)
		return
	var ready: bool = e.cooldown <= 0.0 and sees and e.blind <= 0.0
	if ready and coordinator.claim(e, foe.id):
		var chosen := combat.choose(e, foe.distance)
		if not chosen.is_empty():
			combat.prepare(e, chosen)
			return
		# Tem a vez, mas ainda está longe (ou perto) demais do golpe.
		var closer: bool = foe.distance > combat.longest(e)
		_module._walk(e, coordinator.steer(e, e.dir if closer else -e.dir), dt)
		return
	var goal := coordinator.spot(e, foe, dt)
	if e.pos.distance_to(goal) > 5.0:
		_module._walk(e, coordinator.steer(e, e.pos.direction_to(goal)), dt * WALK)


func _prepare(e: Dictionary, foe: Dictionary, sees: bool) -> void:
	if foe.is_empty():
		coordinator.release(e)
		enter(e, _module.State.CHASE)
		return
	# Acompanha o alvo só na primeira metade do aviso; depois a direção fica
	# travada, e quem sai da frente escapa.
	if sees and e.timer > e.span * 0.5 and not combat.on_ally(e):
		e.dir = e.pos.direction_to(foe.pos)
	if e.timer <= 0.0:
		combat.strike(e)


## Fim de um golpe: emenda o próximo do combo ou abre a guarda.
func _finish(e: Dictionary, foe: Dictionary) -> void:
	var done := EnemyBase.move(e, e.attack)
	if done.has("next") and not foe.is_empty() and foe.distance <= float(done.get("chain", 46.0)):
		var turn := clampf(e.dir.angle_to(e.pos.direction_to(foe.pos)), -0.7, 0.7)
		e.dir = e.dir.rotated(turn)
		e.attack = done.next
		combat.strike(e)
		return
	e.cooldown = float(e.def.cooldown) * (1.5 - EnemyBase.ai(e, "aggression"))
	enter(e, _module.State.RECOVERY, float(done.get("recover", EnemyBase.ai(e, "recover"))))


## Só responde ao que já se vê: um golpe em andamento ou um tiro chegando.
func _react(e: Dictionary, foe: Dictionary, dt: float) -> bool:
	if e.alarm < 0.0:
		e.alarm = minf(e.alarm + dt, -0.001) if e.alarm < -0.001 else (EnemyBase.ai(e, "reaction") if _in_danger(e, foe) else -0.001)
		return false
	e.alarm -= dt
	if e.alarm > 0.0:
		return false
	e.alarm = -DODGE_REST  # descansa antes de reparar de novo
	var luck: float = _module.rng.randf() * 100.0
	if luck < EnemyBase.ai(e, "block_pct"):
		if e.guard <= 0.0:
			e.guard = float(e.def.guard.points)
		coordinator.release(e)
		enter(e, _module.State.BLOCK, BLOCK_TIME)
		return true
	if luck < EnemyBase.ai(e, "block_pct") + EnemyBase.ai(e, "dodge_pct"):
		coordinator.release(e)
		var side := 1.0 if _module.rng.randf() < 0.5 else -1.0
		e.swing = (e.dir.rotated(side * 1.9)).angle()
		enter(e, _module.State.DODGE, DODGE_TIME)
		_module.events.append({"type": "dust", "pos": e.pos})
		return true
	return false


func _in_danger(e: Dictionary, foe: Dictionary) -> bool:
	if foe.distance <= NEAR_DANGER and float(_module.player(foe.id).get("attack_left", 0.0)) > 0.0:
		return true
	for s: Dictionary in _module.shots:
		if s.owner != "" and s.pos.distance_to(e.pos) < 80.0 and absf(s.vel.angle_to(s.pos.direction_to(e.pos))) < 0.35:
			return true
	return false


func _support(e: Dictionary, foe: Dictionary, dt: float) -> void:
	var heal := combat.first_of(e, "cura")
	var ally := coordinator.wounded(e, 160.0)
	if ally.is_empty() or heal.is_empty() or e.timer <= 0.0:
		enter(e, _module.State.POSITIONING if not foe.is_empty() else _module.State.CHASE)
		return
	e.dir = e.pos.direction_to(ally.pos)
	if e.pos.distance_to(ally.pos) <= float(heal.reach) * 0.8:
		e.heal_rest = float(heal.rest)
		combat.prepare(e, heal)
	else:
		_module._walk(e, coordinator.steer(e, e.dir), dt)


func _lose(e: Dictionary) -> void:
	coordinator.release(e)
	enter(e, _module.State.INVESTIGATE, SEARCH_TIME * (2.0 if e.def.get("profile", "") == "cacador" else 1.0))


func _search(e: Dictionary, sees: bool, dt: float) -> void:
	if sees:
		enter(e, _module.State.CHASE)
	elif e.timer <= 0.0 or e.pos.distance_to(e.seen_at) < 12.0:
		e.target = ""
		e.home = e.pos
		enter(e, _module.State.IDLE, 1.0)
	else:
		e.dir = e.pos.direction_to(e.seen_at)
		_module._walk(e, e.dir, dt * WALK)


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
