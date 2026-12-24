extends RefCounted
## Módulo 06 — os mísseis do Robô de Lixo. Com Feijão com Farinha aberto, a
## transformação dispara um na metade do tempo dela e outro no fim. Se um dos dois efeitos acaba
## antes, o disparo que faltava não sai; o que já saiu segue até explodir.
## A explosão empurra e deixa uma queimadura que tira, ao todo, BURN_PCT da vida
## máxima em BURN_S segundos. Só o host decide.
const POWER := "robo_lixo"
const MARKS := [0.5, 1.0]   # partes da duração em data/powers.json
const FLIGHT := 0.55
const RADIUS := 44.0
const PUSH := 40.0
const BURN_PCT := 2.0
const BURN_S := 3.0
const EPSILON := 0.0005

var flying: Array = []      # {from, pos, aim, left, foe, by}
var burns := {}              # criatura -> {left, total, done, by}
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func reset() -> void:
	flying.clear()
	burns.clear()


## Vem antes do quadro dos jogadores: no último instante o poder ainda está ativo.
func tick(dt: float) -> void:
	for pid: String in _combat._players:
		var p: Dictionary = _combat._players[pid]
		if p.power != POWER or p.down or not _combat.domain.active(pid) or _combat.domain.kind(pid) != "mendigo":
			continue
		var before := RacePowers.time_of(p) - float(p.power_left)
		for part: float in MARKS:
			var mark := part * float(RacePowers.def(POWER).duration)
			if before < mark - EPSILON and before + dt >= mark - EPSILON:
				_fire(pid)
	_fly(dt)
	_burn(dt)


func _fire(pid: String) -> void:
	var from: Vector2 = _combat._world().actor(pid).position
	var foes: Array = _combat.domain.targets(_combat.domain.room)
	if foes.is_empty():
		return
	foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.pos) < from.distance_squared_to(b.pos))
	flying.append({"from": from, "pos": from, "aim": foes[0].pos, "left": FLIGHT, "foe": foes[0].id, "by": pid})
	_combat.notice(from, "MÍSSIL!")


func _fly(dt: float) -> void:
	for shot: Dictionary in flying:
		var foe: Dictionary = _combat.enemies.get(shot.foe, {})
		if not foe.is_empty() and foe.hp > 0:
			shot.aim = foe.pos
		shot.left -= dt
		shot.pos = shot.from.lerp(shot.aim, clampf(1.0 - shot.left / FLIGHT, 0.0, 1.0))
		if shot.left <= 0.0:
			_explode(shot)
	flying = flying.filter(func(s: Dictionary) -> bool: return s.left > 0.0)


func _explode(shot: Dictionary) -> void:
	_combat.events.append({"type": "drink", "pos": shot.aim, "amount": 0, "crit": false, "element": "fogo", "radius": RADIUS})
	for foe: Dictionary in _combat.enemies.values():
		if foe.hp <= 0 or foe.state == _combat.State.DEFEATED or shot.aim.distance_to(foe.pos) > RADIUS + _combat._radius(foe):
			continue
		var away: Vector2 = shot.aim.direction_to(foe.pos) if shot.aim.distance_to(foe.pos) > 1.0 else shot.from.direction_to(shot.aim)
		_combat.push(foe, shot.by, (away if away != Vector2.ZERO else Vector2.RIGHT) * PUSH)
		# Uma segunda explosão recomeça a queimadura, sem somar com a primeira.
		burns[foe.id] = {"left": BURN_S, "total": maxi(1, roundi(foe.max_hp * BURN_PCT / 100.0)), "done": 0, "by": shot.by}


func _burn(dt: float) -> void:
	for id: String in burns.keys():
		var b: Dictionary = burns[id]
		var foe: Dictionary = _combat.enemies.get(id, {})
		if foe.is_empty() or foe.hp <= 0:
			burns.erase(id)
			continue
		b.left -= dt
		var due := floori(b.total * (1.0 - maxf(0.0, b.left) / BURN_S) + EPSILON)
		if due > b.done:
			_combat.domain_hit(foe, b.by, due - int(b.done), "missil")
			b.done = due
		if b.left <= 0.0:
			burns.erase(id)


func snapshot() -> Dictionary:
	return {} if flying.is_empty() and burns.is_empty() else {"flying": flying.duplicate(true), "burns": burns.keys()}


func apply(data: Dictionary) -> void:
	flying = data.get("flying", [])
	burns = {}
	for id: String in data.get("burns", []):
		burns[id] = {}
