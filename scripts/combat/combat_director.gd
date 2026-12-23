class_name CombatDirector
extends RefCounted
## Módulo 06 — acompanha a luta e reparte a pressão entre os jogadores: quantos
## atacam ao mesmo tempo, quem cada criatura persegue e o ritmo dos reforços
## (balance.json, `diretor`). Nunca muda vida, dano nem a quantidade de criaturas.
## Só o host, e só nas expedições com dificuldade.

enum Mood {CALM, RELIEF, HURRY}

var mood := Mood.CALM

var _module: GameModule
var _wait := 0.0


func _init(module: GameModule) -> void:
	_module = module


func reset() -> void:
	mood = Mood.CALM
	_wait = 0.0


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "diretor")


static func blank() -> Dictionary:
	return {"picked": "", "pick_left": 0.0, "hurt_by": "", "hurt_left": 0.0}


func active() -> bool:
	return _module._map is DungeonMap and _module.difficulty().id != ""


func tick(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or not active():
		return
	_wait = float(rules().every_s)
	mood = _read_mood()


## Todos machucados pedem alívio. Vida cheia com a onda caindo depressa pede ritmo.
func _read_mood() -> Mood:
	var standing: Array = _module._players.values().filter(func(p: Dictionary) -> bool: return not p.down)
	if standing.is_empty():
		return Mood.RELIEF
	var parts: Array = standing.map(func(p: Dictionary) -> float: return p.hp / maxf(1.0, p.max_hp))
	if parts.max() <= float(rules().low):
		return Mood.RELIEF
	var now: Dictionary = _module.waves.now
	if not now.get("waved", false) or standing.size() < _module._players.size() or parts.min() < float(rules().high):
		return Mood.CALM
	var fallen: int = now.arrived - _module.waves.alive()
	return Mood.HURRY if now.time >= 2.0 and fallen / now.time >= float(rules().fast_kills) * DungeonScaling.mult("enemies", now.party) else Mood.CALM


# --- Limites


## Quantos podem estar atacando no total, somando todos os jogadores.
func attackers_total(ranged: bool) -> int:
	var party: int = _module.waves.party()
	var out := DungeonScaling.limit("ranged_attackers" if ranged else "melee_attackers", party)
	if not ranged:
		out += maxi(0, _module.difficulty().attackers - int(DataRegistry.get_def("balance", "inimigos").attackers))
	return maxi(1, out - int(mood == Mood.RELIEF))


## Mais uma criatura pode começar um ataque agora?
func allows(e: Dictionary) -> bool:
	if not active():
		return true
	var ranged := EnemyBase.is_ranged(e)
	var busy := 0
	for other: Dictionary in _module.enemies.values():
		if other.id != e.id and other.def.behavior != "chefe" and EnemyBase.is_ranged(other) == ranged and is_attacking(other):
			busy += 1
	return busy < attackers_total(ranged) and (not ranged or shots_flying() < shots_max())


func is_attacking(e: Dictionary) -> bool:
	return e.state != _module.State.DEFEATED and (e.claim or e.state in [_module.State.PREPARE, _module.State.ATTACK])


## Projéteis de criaturas no ar.
func shots_flying() -> int:
	return _module.shots.filter(func(s: Dictionary) -> bool: return s.owner == "").size()


func shots_max() -> int:
	return int(rules().shots) + int(rules().shots_more) * (_module.waves.party() - 1)


## Com o grupo mal, um chefe não junta outro golpe especial aos avisos que já estão no chão.
func allows_special() -> bool:
	return mood != Mood.RELIEF or _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.delay > 0.0 and not h.get("room", false)).is_empty()


## Segundos entre duas ondas.
func rest(usual: float) -> float:
	return usual + float(rules().rest_more) if mood == Mood.RELIEF else (usual - float(rules().rest_less) if mood == Mood.HURRY else usual)


## A onda seguinte pode vir com os últimos ainda de pé?
func may_hurry(alive: int) -> bool:
	return mood == Mood.HURRY and alive <= _module.waves.party()


# --- Alvos


## Quem esta criatura persegue agora, no formato de _nearest_player.
func target(e: Dictionary) -> Dictionary:
	var options: Array = []
	for pid: String in _module._players:
		var p: Dictionary = _module._players[pid]
		var a: Dictionary = _module._world().actor(pid)
		if not p.down and p.mist_left <= 0.0 and not a.is_empty() and not _module._indoors(pid):
			options.append({"id": pid, "pos": a.position, "distance": e.pos.distance_to(a.position)})
	if options.size() < 2:
		e.picked = "" if options.is_empty() else options[0].id
		return {} if options.is_empty() else options[0]
	var held := options.filter(func(o: Dictionary) -> bool: return o.id == e.picked)
	# Um golpe já avisado termina em quem foi avisado.
	if not held.is_empty() and (e.pick_left > 0.0 or is_attacking(e)):
		return held[0]
	var best := {}
	var best_cost := INF
	for o: Dictionary in options:
		var cost := _cost(e, o)
		if cost < best_cost:
			best = o
			best_cost = cost
	if best.id != e.picked:
		e.pick_left = float(rules().hold_boss_s if e.def.behavior == "chefe" else rules().hold_s)
		e.picked = best.id
	else:
		e.pick_left = 1.0
	return best


## Quanto menor, melhor o alvo. Tudo em pixels: a distância mais o que pesa contra ou a favor.
func _cost(e: Dictionary, o: Dictionary) -> float:
	var r := rules()
	var cost: float = o.distance
	if not _module._map.has_sight(e.pos, o.pos):
		cost += float(r.hidden)
	if e.hurt_left > 0.0 and e.hurt_by == o.id:
		cost -= float(r.hurt)
	if e.def.behavior == "chefe":
		return cost + (float(r.again) if o.id == e.picked else 0.0)  # chefe alterna
	for other: Dictionary in _module.enemies.values():
		if other.id != e.id and other.picked == o.id and other.state != _module.State.DEFEATED:
			cost += float(r.crowd)
	if o.id == e.picked:
		cost -= float(r.stay)
	var close: bool = _module.weapon(o.id).get("kind", "corpo") == "corpo"
	match WaveManager.role_of(e.type):
		"flanco":  # os rápidos procuram quem luta de longe
			cost -= 0.0 if close else float(r.role)
		"frente", "pesado":
			cost -= float(r.role) if close else 0.0
	return cost
