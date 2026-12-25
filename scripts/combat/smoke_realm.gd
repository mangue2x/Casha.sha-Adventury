extends "res://scripts/combat/boss_realm.gd"
## Reino da Fumaça, o domínio do Renato: Os Finados, Foice do Compadre, Roda do
## Beque, Chuva de Bitucas, Brisa Pesada e Última Tragada. A brasa das bitucas é a
## brecha dele (fogo é a fraqueza), e a bituca em pé protege do golpe final.
const KIND := "renato"
const RISE := 1.0          # a alma sobe do chão antes de andar
const SOUL := 8.0          # tamanho da alma para os golpes
const SWEEP := 0.4         # a foice passa neste tempo
const BLAST := 0.9         # a caveira de fumaça na tela
const SPIN_REST := 1.2     # o beque não acerta duas vezes na mesma volta
const FLAT := 0.92         # o beque quase chega nas paredes


func begin(power: String) -> void:
	say(power)
	match power:
		"finados":
			_raise_souls()
		"bitucas":
			acts[power] = {"at": time, "warn": warning(rules.bitucas.warn), "drops": _drops()}
		"foice":
			grip(lead.pos)
			acts[power] = {"at": time, "warn": warning(rules.foice.warn), "from": lead.pos, "dir": _aim(), "left": by_mode(rules.foice.sweeps), "done": false}
		"roda":
			grip(area.get_center())
			acts[power] = {"at": time, "warn": warning(rules.roda.warn), "turn": (crowd() - area.get_center()).angle() + PI * 0.75, "rest": {}}
		"brisa":
			_split()
		"tragada":
			grip(area.get_center())
			if _butts().size() < 3:
				acts["bitucas"] = {"at": time, "warn": 0.0, "drops": _drops()}  # ninguém fica sem abrigo
			acts[power] = {"at": time, "warn": warning(rules.tragada.warn), "from": lead.pos, "done": false}


func casting() -> bool:
	return acts.has("foice") or acts.has("roda") or acts.has("brisa") or acts.has("tragada")


func slow_pct() -> float:
	return float(rules.brisa.slow_pct) if acts.has("brisa") else 0.0


func step(power: String, act: Dictionary, dt: float) -> void:
	match power:
		"finados":
			_walk_souls(act, dt)
		"bitucas":
			_fall(act)
		"foice":
			_sweep(act)
		"roda":
			_spin(act, dt)
		"brisa":
			_breeze(act)
		"tragada":
			_inhale(act, dt)


func fell(role: String, id: String, body: Dictionary) -> void:
	if role == "falso":
		hurt(body.get("hurt_by", ""), rules.brisa.hearts)
		if acts.has("brisa"):
			acts.brisa.fakes = acts.brisa.fakes.filter(func(f: Array) -> bool: return f[0] != id)
	elif acts.has("finados"):
		for soul: Dictionary in acts.finados.souls:
			if soul.id == id:
				soul.merge({"id": "", "wait": float(rules.finados.back_s), "pos": body.get("pos", soul.pos)}, true)


# --- Os Finados


func _raise_souls() -> void:
	var souls: Array = []
	var spots := [area.position + Vector2(36, 40), Vector2(area.end.x - 36, area.position.y + 40), Vector2(area.get_center().x, area.end.y - 28)]
	for i in int(rules.finados.count):
		souls.append({"id": "", "pos": spots[i % spots.size()], "wait": RISE})
	acts["finados"] = {"at": time, "souls": souls, "rest": {}}


## Cada uma segue um jogador; com menos gente que almas, elas dividem.
func _walk_souls(act: Dictionary, dt: float) -> void:
	for pid: String in act.rest.keys():
		act.rest[pid] = maxf(0.0, act.rest[pid] - dt)
	var free := fighters()
	for soul: Dictionary in act.souls:
		if soul.wait > 0.0:
			soul.wait -= dt
			if soul.wait <= 0.0:
				soul.id = prop("alma", soul.pos, SOUL)
			continue
		if not _combat.enemies.has(soul.id):
			continue
		if free.is_empty():
			free = fighters()
		var pid := nearest(soul.pos, free)
		if pid == "":
			continue
		free.erase(pid)
		var body: Dictionary = _combat.enemies[soul.id]
		var gap := at(pid).distance_to(soul.pos)
		if gap > 6.0:
			soul.pos = soul.pos.move_toward(at(pid), float(rules.finados.speed) * dt)
		body.pos = soul.pos
		if gap <= float(rules.finados.reach) and act.rest.get(pid, 0.0) <= 0.0:
			act.rest[pid] = float(rules.finados.bite_s)  # duas almas no mesmo não dobram a conta
			_choke(pid, true)


## Sem ar. Quem é agarrado também perde meio coração, nunca o último.
func _choke(pid: String, bite: bool) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.down or p.grace > 90.0 or _combat._world().is_dodging(pid):
		return
	_combat.ailments.struck(pid, {"ailment": "asfixia", "pierce": 1.0})
	if bite:
		_combat.ailments._bite(pid, p, DataRegistry.get_def("ailments", "asfixia"))


# --- Chuva de Bitucas: cada uma é [lugar, hora da queda, caiu, acesa]


func _drops() -> Array:
	var out: Array = []
	var heads := fighters()
	var amount := int(rules.bitucas.count) + int(rules.bitucas.per_player) * heads.size()
	for i in amount:
		var goal: Vector2 = at(heads[i]) if i < heads.size() else area.position + Vector2(_combat.rng.randf() * area.size.x, _combat.rng.randf() * area.size.y)
		for turn in 12:
			if out.all(func(d: Array) -> bool: return d[0].distance_to(goal) > 46.0) and goal.distance_to(area.get_center()) > 40.0:
				break
			goal = area.position + Vector2(_combat.rng.randf() * area.size.x, _combat.rng.randf() * area.size.y)
		out.append([free_near(goal), time + warning(rules.bitucas.warn) + i * float(rules.bitucas.gap), false, true])
	return out


func _fall(act: Dictionary) -> void:
	for drop: Array in act.drops:
		if not drop[2]:
			if time < drop[1]:
				continue
			drop[2] = true
			_combat.events.append({"type": "slam", "pos": drop[0], "radius": float(rules.bitucas.radius), "element": "fogo"})
			for pid: String in fighters():
				if _combat.touches(pid, drop[0], float(rules.bitucas.radius) - 4.0):
					hurt(pid, rules.bitucas.hearts, {"ailment": "queimadura"})
		elif drop[3] and open_left <= 0.0 and not casting() and lead.pos.distance_to(drop[0]) <= float(rules.bitucas.ember):
			drop[3] = false
			open("Pegou fogo! Dano cheio!")
			_combat.events.append({"type": "slam", "pos": lead.pos, "radius": 24.0, "element": "fogo"})


func _butts() -> Array:
	return acts.get("bitucas", {}).get("drops", []).filter(func(d: Array) -> bool: return d[2])


# --- Foice do Compadre


func _aim() -> Vector2:
	var pid := nearest(lead.pos, fighters())
	return lead.dir if pid == "" else lead.pos.direction_to(at(pid))


## O ponto está dentro do pedaço marcado.
func reaped(act: Dictionary, pos: Vector2) -> bool:
	var away: Vector2 = pos - act.from
	return away.length() <= float(rules.foice.radius) and (away.length() < 10.0 or absf(act.dir.angle_to(away)) <= deg_to_rad(float(rules.foice.arc)) / 2.0)


func _sweep(act: Dictionary) -> void:
	if not act.done and time >= act.at + act.warn:
		act.done = true
		act.left -= 1
		_combat.events.append({"type": "slam", "pos": act.from + act.dir * 80.0, "radius": 60.0, "element": "fogo"})
		for pid: String in fighters():
			if reaped(act, at(pid)):
				hurt(pid, rules.foice.hearts, {"ailment": "queimadura", "pierce": 0.5})
	elif act.done and time >= act.at + act.warn + SWEEP:
		if act.left <= 0:
			acts.erase("foice")
		else:
			act.merge({"at": time, "warn": warning(rules.foice.again), "dir": _aim(), "done": false}, true)


# --- Roda do Beque


func turn(act: Dictionary) -> float:
	return act.turn + maxf(0.0, time - act.at - act.warn) * float(rules.roda.speed)


## Ponta do beque, que acompanha o formato da sala.
func tip(angle: float) -> Vector2:
	return area.get_center() + Vector2.from_angle(angle) * area.size / 2.0 * FLAT


func _spin(act: Dictionary, dt: float) -> void:
	for pid: String in act.rest.keys():
		act.rest[pid] = maxf(0.0, act.rest[pid] - dt)
	if time < act.at + act.warn:
		return
	if time >= act.at + act.warn + float(rules.roda.seconds):
		acts.erase("roda")
		return
	var angle := turn(act)
	for pid: String in fighters():
		var away: Vector2 = at(pid) - area.get_center()
		var touch := Geometry2D.get_closest_point_to_segment(at(pid), area.get_center(), tip(angle))
		if touch.distance_to(at(pid)) <= float(rules.roda.width) and act.rest.get(pid, 0.0) <= 0.0:
			act.rest[pid] = SPIN_REST
			hurt(pid, rules.roda.hearts)
		var late := wrapf(angle - (away / (area.size / 2.0)).angle(), -PI, PI)
		if late > 0.12 and late < float(rules.roda.trail) and away.length() > 20.0 and time > act.at + act.warn + 0.8:
			_choke(pid, false)


# --- Brisa Pesada


func _split() -> void:
	var side := -1.0 if crowd().y > area.get_center().y else 1.0  # para o lado com espaço, à vista do grupo
	var middle := Vector2(clampf(crowd().x, area.position.x + 112.0, area.end.x - 112.0), crowd().y + side * 48.0)
	var spots := [Vector2(-86, 0), Vector2(0, side * 14.0), Vector2(86, 0)].map(func(away: Vector2) -> Vector2:
		return free_near(middle + away))
	var real: int = _combat.rng.randi_range(0, 2)
	grip(spots[real])
	lead.wounds.clear()
	var fakes: Array = []
	for i in 3:
		if i != real:
			fakes.append([prop("falso", spots[i], float(lead.def.radius)), spots[i]])
			_combat.events.append({"type": "puff", "pos": spots[i]})
	acts["brisa"] = {"at": time, "fakes": fakes, "hp": lead.hp}


## Acertar o verdadeiro desfaz a fumaça antes da hora.
func _breeze(act: Dictionary) -> void:
	var found: bool = lead.hp < act.hp
	if found:
		_combat.notice(lead.pos + Vector2(0, -20), "Achou! Era o da sombra.")
	if found or time >= act.at + float(rules.brisa.seconds):
		acts.erase("brisa")
		drop_props("falso")


# --- Última Tragada


## Atrás de uma bituca em pé, do lado contrário ao do chefe.
func sheltered(act: Dictionary, pos: Vector2) -> bool:
	return _butts().any(func(drop: Array) -> bool:
		var way: Vector2 = act.from.direction_to(drop[0])
		var away: Vector2 = pos - drop[0]
		var deep := away.dot(way)
		return deep > -2.0 and deep <= float(rules.tragada.shade) and absf(away.dot(way.orthogonal())) <= shade(deep))


## Meia largura da sombra do abrigo a esta distância da bituca.
static func shade(deep: float) -> float:
	return 14.0 + maxf(0.0, deep) * 0.12


func _inhale(act: Dictionary, dt: float) -> void:
	if act.done:
		if time >= act.at + act.warn + BLAST:
			acts.erase("tragada")
		return
	var caught := fighters().filter(func(pid: String) -> bool: return not sheltered(act, at(pid)))
	if time < act.at + act.warn:
		for pid: String in caught:
			if at(pid).distance_to(act.from) > 24.0:
				_combat._world().shove(pid, at(pid).direction_to(act.from) * float(rules.tragada.pull) * dt)
		return
	act.done = true
	_combat.events.append({"type": "slam", "pos": act.from, "radius": 90.0, "element": "vento"})
	for pid: String in caught:
		hurt(pid, rules.tragada.hearts, {"ailment": "asfixia", "pierce": 0.5})
