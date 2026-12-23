class_name EnemyCoordinator
extends RefCounted
## Módulo 06 — faz o grupo de inimigos agir como grupo: só alguns atacam por vez,
## e cada um procura o seu lugar em volta do alvo em vez de formar fila.

const GAP := 0.9               # ângulo mínimo entre dois inimigos, em radianos
const ROOM := 24.0             # distância em que um começa a abrir espaço ao outro
const WAIT_ROOM := 26.0        # além do alcance, onde uma criatura comum espera a vez
const BODY_ROOM := 16.0        # distância mínima do corpo do jogador

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


## Quem está em vez de atacar este jogador. Corpo a corpo e distância têm contas
## separadas, com o mesmo limite.
func attackers(pid: String, ranged := false) -> int:
	return _peers(pid).filter(func(e: Dictionary) -> bool:
		return EnemyBase.is_ranged(e) == ranged and (e.claim or e.state in [_combat.State.PREPARE, _combat.State.ATTACK])).size()


## Pede a vez. Quem já tem continua com ela até recuar ou ser interrompido. As
## criaturas comuns não guardam a vez: ela dura enquanto preparam e atacam.
func claim(e: Dictionary, pid: String) -> bool:
	if e.claim:
		return true
	if attackers(pid, EnemyBase.is_ranged(e)) >= limit() or not _combat.director.allows(e):
		return false
	e.claim = EnemyBase.is_one(e)
	return true


func limit() -> int:
	var chosen: int = _combat.difficulty().attackers
	return chosen if chosen > 0 else int(DataRegistry.get_def("balance", "inimigos").attackers)


func release(e: Dictionary) -> void:
	e.claim = false


## Lugar em que este inimigo quer ficar agora.
func spot(e: Dictionary, foe: Dictionary, dt: float) -> Vector2:
	var from_foe: Vector2 = foe.pos.direction_to(e.pos) if foe.pos != e.pos else Vector2.RIGHT
	var angle := from_foe.angle()
	var reach := EnemyBase.ai(e, "prefer") if EnemyBase.is_one(e) else float(e.def.reach) + WAIT_ROOM
	var role: String = "guarda" if e.def.get("profile", "") == "protetor" else e.def.get("role", "")
	if role == "guarda":
		var ward := _ward(e, foe)
		if not ward.is_empty():  # fica no caminho entre o jogador e o aliado
			return foe.pos.lerp(ward.pos, 0.55) if foe.pos.distance_to(ward.pos) < 90.0 else ward.pos + ward.pos.direction_to(foe.pos) * 24.0
	if role == "flanco":
		var facing: Vector2 = Specs.FACING[_world().actor(foe.id).get("facing", "down")]
		var behind := angle_difference(angle, (-facing).angle())
		angle += clampf(behind, -1.2, 1.2) * EnemyBase.ai(e, "coordination")
	var push := 0.0
	for other: Dictionary in _peers(foe.id):
		if other.id == e.id or other.pos.distance_to(foe.pos) > reach + 40.0:
			continue
		var apart: float = angle_difference(foe.pos.direction_to(other.pos).angle(), from_foe.angle())
		if absf(apart) < GAP:
			var side := signf(apart) if absf(apart) > 0.02 else (1.0 if e.id > other.id else -1.0)
			push += side * (GAP - absf(apart))
	angle += clampf(push, -1.0, 1.0) * (0.4 + EnemyBase.ai(e, "coordination")) + e.orbit * 0.25
	var goal: Vector2 = foe.pos + Vector2.from_angle(angle) * reach
	if not _world().map.has_sight(foe.pos, goal):
		e.wary += dt
		if e.wary > 0.5:  # parede desse lado: roda para o outro
			e.wary = 0.0
			e.orbit = -e.orbit
	return goal


## Direção já corrigida para não andar por cima de outro inimigo.
func steer(e: Dictionary, dir: Vector2) -> Vector2:
	var away := Vector2.ZERO
	for other: Dictionary in _combat.enemies.values():
		if other.id == e.id or other.state == _combat.State.DEFEATED:
			continue
		var gap: float = e.pos.distance_to(other.pos)
		if gap < ROOM and gap > 0.1:
			away += other.pos.direction_to(e.pos) * (1.0 - gap / ROOM)
	for pid: String in _world().player_ids():  # nem por cima do jogador
		var gap: float = e.pos.distance_to(_world().actor(pid).position)
		if gap < BODY_ROOM and gap > 0.1:
			away += _world().actor(pid).position.direction_to(e.pos) * 1.5
	var out := dir + away * 0.9
	return dir if out.length() < 0.05 else out.normalized()


## Aliado mais ferido ao alcance, ou {}.
func wounded(e: Dictionary, reach: float, below := 0.75) -> Dictionary:
	var best := {}
	for other: Dictionary in _combat.enemies.values():
		if other.id == e.id or other.state == _combat.State.DEFEATED or other.pos.distance_to(e.pos) > reach:
			continue
		var part: float = float(other.hp) / other.max_hp
		if part < below and (best.is_empty() or part < float(best.hp) / best.max_hp):
			best = other
	return best


## Quem o guarda protege: o apoio, depois quem atira, depois o mais ferido.
func _ward(e: Dictionary, foe: Dictionary) -> Dictionary:
	for role: String in ["apoio", "distancia"]:
		for other: Dictionary in _peers(foe.id):
			if other.id != e.id and other.def.get("role", "distancia" if other.def.behavior == "atirador" else "") == role and other.pos.distance_to(e.pos) < 110.0:
				return other
	return wounded(e, 90.0, 0.4)


func _peers(pid: String) -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool:
		return e.state != _combat.State.DEFEATED and e.def.behavior != "chefe" and e.target == pid)


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
