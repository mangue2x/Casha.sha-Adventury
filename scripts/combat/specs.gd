class_name Specs
extends RefCounted
## Módulo 06 — Especializações (docs/design/HABILIDADES.md §12.4), níveis 1 e 2.
## Duas equipadas: a principal dá a técnica e as duas dão a passiva.
## Na ficha: progression.specs = {wins: {id: vitórias}, trials: {id: contagem}}
## e equipment.specs = [principal, secundária]. Só o host muda.

const FACING := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const FREVO_RANGE := 80.0
const DRONE_ORBIT := 18.0

## Bigornas e drones em campo: {kind, owner, pos, left, beat}.
var turrets: Array = []

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"tech_rest": 0.0, "mist_left": 0.0, "frevo_left": 0.0, "ambush": false, "sure_crit": false}


static func def(id: String) -> Dictionary:
	return DataRegistry.get_def("specs", id)


func reset() -> void:
	turrets.clear()


# --- Ficha


func _store(pid: String) -> Dictionary:
	var progression: Dictionary = _character().sheet(pid).get("progression", {})
	if not progression.has("specs"):
		progression["specs"] = {"wins": {}, "trials": {}}
	return progression.specs


func equipped(pid: String) -> Array:
	return _character().sheet(pid).get("equipment", {}).get("specs", ["", ""])


## 0 = não aprendeu, 1 = passiva, 2 = passiva e técnica.
func level(pid: String, id: String) -> int:
	var known: Dictionary = _store(pid).wins
	if not known.has(id):
		return 0
	return 2 if int(known[id]) >= int(_rules().wins) else 1


func wins(pid: String, id: String) -> int:
	return int(_store(pid).wins.get(id, 0))


## Quanto do desafio do instrutor já foi feito: [feito, total].
func trial(pid: String, id: String) -> Array:
	var t: Dictionary = def(id).trial
	match t.kind:
		"missao":
			return [int(ModuleRegistry.get_module("quests").is_done(pid, t.targets[0])), 1]
		"primordial":
			return [int(ModuleRegistry.get_module("companions").active(pid) != ""), 1]
	return [mini(int(_store(pid).trials.get(id, 0)), int(t.amount)), int(t.amount)]


## Conta um feito para os desafios que pedem por ele.
func count(pid: String, kind: String, target := "") -> void:
	if _combat.training.on():
		return
	for d in DataRegistry.list_defs("specs"):
		if d.trial.kind != kind or (not d.trial.targets.is_empty() and target not in d.trial.targets) or level(pid, d.id) > 0:
			continue
		var trials: Dictionary = _store(pid).trials
		if int(trials.get(d.id, 0)) >= int(d.trial.amount):
			continue
		trials[d.id] = int(trials.get(d.id, 0)) + 1
		if int(trials[d.id]) == int(d.trial.amount):
			_combat.notice(_pos(pid), "Desafio de %s pronto!" % d.instructor)


func learn(pid: String, id: String) -> Dictionary:
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not DataRegistry.has_def("specs", id):
		return Intent.fail("unknown_spec")
	if not _character().in_city(pid):
		return Intent.fail("not_in_city")
	if level(pid, id) > 0:
		return Intent.fail("already_known")
	var progress := trial(pid, id)
	if progress[0] < progress[1]:
		return Intent.fail("trial_pending")
	_store(pid).wins[id] = 0
	var free := equipped(pid).find("")
	if free >= 0:
		return equip(pid, id, free)
	return Intent.ok({"player_id": pid})


## Coloca como principal (0) ou secundária (1). Se já estiver na outra, troca.
func equip(pid: String, id: String, slot: Variant) -> Dictionary:
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not DataRegistry.has_def("specs", id) or level(pid, id) == 0:
		return Intent.fail("unknown_spec")
	if not _character().in_city(pid):
		return Intent.fail("not_in_city")
	if typeof(slot) not in [TYPE_INT, TYPE_FLOAT] or int(slot) not in [0, 1]:
		return Intent.fail("bad_slot")
	var now: Array = equipped(pid).duplicate()
	if now[1 - int(slot)] == id:
		now[1 - int(slot)] = now[int(slot)]
	now[int(slot)] = id
	_character().sheet(pid).equipment["specs"] = now
	_combat.grow(pid)
	return Intent.ok({"player_id": pid, "specs": now})


## Vitória válida: soma para as equipadas e para os desafios.
func on_defeat(pid: String, e: Dictionary, category: String) -> void:
	if int(e.def.xp) <= 0:
		return
	for hitter: String in e.hitters:
		if not _combat.player(hitter).is_empty():
			count(hitter, "criatura", e.type)
	if _combat.player(pid).is_empty():
		return
	count(pid, "categoria", category)
	for id: String in equipped(pid):
		if id == "":
			continue
		var before := level(pid, id)
		_store(pid).wins[id] = wins(pid, id) + 1
		if level(pid, id) > before:
			_combat.notice(_pos(pid), "Técnica nova: %s!" % def(id).technique.name)


# --- Passivas


func mod(pid: String, key: String) -> float:
	var out := 0.0
	for id: String in equipped(pid):
		if id != "":
			out += float(def(id).mods.get(key, 0.0))
	return out


## Frevo: a passiva vale para quem está perto e a técnica, para quem dançou.
func speed_pct(pid: String) -> float:
	var out := 0.0
	for other: String in _world().player_ids():
		if not _combat.player(other).get("down", true) and _pos(pid).distance_to(_pos(other)) <= FREVO_RANGE:
			out = maxf(out, mod(other, "ally_speed_pct"))
	if _combat.player(pid).get("frevo_left", 0.0) > 0.0:
		out += float(def("frevo").technique.speed_pct)
	return out


## Multiplicador do golpe contra esta criatura. Gasta a emboscada da névoa.
func hit_mult(pid: String, p: Dictionary, e: Dictionary) -> float:
	var out := 1.0
	if e.hp < e.max_hp * 0.3:
		out += mod(pid, "execute_pct") / 100.0
	if mod(pid, "water_damage_pct") > 0.0 and _near_water(pid):
		out += mod(pid, "water_damage_pct") / 100.0
	if p.ambush:
		p.ambush = false
		out *= 2.0
	return out


func _near_water(pid: String) -> bool:
	var cell := VillageMap.cell_of(_pos(pid))
	for y in range(-2, 3):
		for x in range(-2, 3):
			if _world().map.water.has(cell + Vector2i(x, y)):
				return true
	return false


# --- Técnica


## true se a especialização principal já dá uma técnica.
func has_own_technique(pid: String) -> bool:
	var id: String = equipped(pid)[0]
	return id != "" and level(pid, id) >= 2


## Técnica que está no botão: a do caminho da classe, se o jogador a escolheu, ou a
## da especialização principal. {} sem nenhuma.
func technique(pid: String) -> Dictionary:
	var own: Dictionary = _combat.paths.technique(pid)
	if not own.is_empty():
		return own
	return def(equipped(pid)[0]).technique if has_own_technique(pid) else {}


func use(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if p.down:
		return Intent.fail("down")
	var t := technique(pid)
	if t.is_empty():
		return Intent.fail("no_technique")
	if p.tech_rest > 0.0:
		return Intent.fail("cooldown")
	var by_path: bool = not _combat.paths.technique(pid).is_empty()
	var id: String = _combat.paths.current(pid) if by_path else equipped(pid)[0]
	if not _combat.domain.active(pid) and p.alcoholism < float(t.cost):
		return Intent.fail("no_alcoholism")
	if id == "domador" and (ModuleRegistry.get_module("companions").active(pid) == "" or _combat.perks.companion_off()):
		return Intent.fail("no_companion")
	if not _combat.domain.active(pid):
		p.alcoholism -= float(t.cost)
	p.tech_rest = float(t.recharge) * (1.0 + _combat.paths.sum(pid, "tech_rest_pct") / 100.0)
	_combat.notice(_pos(pid), t.name + "!")
	if by_path:
		_combat.paths.cast(pid, p, t)
	else:
		call("_" + id, pid, p, t)
	return Intent.ok({"player_id": pid, "technique": id})


func tick(pid: String, p: Dictionary, dt: float) -> void:
	for key: String in ["tech_rest", "mist_left", "frevo_left"]:
		p[key] = maxf(0.0, p[key] - dt)
	if _world().is_dodging(pid) and mod(pid, "dodge_crit") > 0.0:
		p.sure_crit = true


func tick_turrets(dt: float) -> void:
	for t: Dictionary in turrets:
		t.left -= dt
		t.beat += dt
		if _combat.player(t.owner).is_empty():
			t.left = 0.0
			continue
		var path := ClassPaths.def(t.kind)
		if not path.is_empty():
			_tick_spirit(t, path.technique)
			continue
		var tech: Dictionary = def(t.kind).technique
		tech = tech.merged({"damage": float(tech.damage) * (1.0 + _combat.classes.mod(t.owner, "device_pct", _combat.weapon(t.owner)) / 100.0)}, true)
		if t.kind == "tecnomante":
			t.pos = _pos(t.owner) + Vector2.from_angle(t.left * 2.0) * DRONE_ORBIT
		if t.beat < float(tech.every):
			continue
		t.beat = 0.0
		if t.kind == "ferreiro":
			_blast(t.owner, t.pos, tech, "metal")
			continue
		var target: String = _combat.nearest_enemy(t.pos, float(tech.radius))
		if target != "":
			_hit(t.owner, _combat.enemies[target], tech, "eletricidade", Vector2.ZERO)
	turrets = turrets.filter(func(t: Dictionary) -> bool: return t.left > 0.0)


## O espírito do caminho gira em volta do dono e bate em quem chega perto.
func _tick_spirit(t: Dictionary, tech: Dictionary) -> void:
	t.pos = _pos(t.owner) + Vector2.from_angle(t.left * 2.0) * DRONE_ORBIT
	var target: String = _combat.nearest_enemy(t.pos, float(tech.radius))
	if t.beat >= float(tech.every) and target != "":
		t.beat = 0.0
		_combat.paths.spirit_hit(t.owner, _combat.enemies[target], tech, t.pos)


func _brasa(pid: String, _p: Dictionary, t: Dictionary) -> void:
	for e: Dictionary in _blast(pid, _pos(pid), t, "fogo"):
		_combat.wound(e, pid, "queimadura", "fogo")


func _mangue(pid: String, p: Dictionary, t: Dictionary) -> void:
	_blast(pid, _pos(pid), t, "natureza")
	_shield(p, float(t.shield))


## O frasco leva o elemento do primeiro elixir equipado e não gasta dose.
func _frascos(pid: String, _p: Dictionary, t: Dictionary) -> void:
	var drinks: Array = ModuleRegistry.get_module("alchemy").potions(pid).filter(func(p: Dictionary) -> bool: return not Seals.is_empty(p))
	_blast(pid, _target_pos(pid), t, "" if drinks.is_empty() else str(DataRegistry.get_def("ingredients", drinks[0].primary).element))


func _ferreiro(pid: String, _p: Dictionary, t: Dictionary) -> void:
	_deploy("ferreiro", pid, t)


func _tecnomante(pid: String, _p: Dictionary, t: Dictionary) -> void:
	_deploy("tecnomante", pid, t)


func _navegante(pid: String, _p: Dictionary, t: Dictionary) -> void:
	var from := _pos(pid)
	var dir := _aim(pid)
	for e: Dictionary in _standing():
		var away: Vector2 = e.pos - from
		if away.dot(dir) >= 0.0 and away.dot(dir) <= float(t.radius) and absf(away.cross(dir)) <= float(t.width) / 2.0:
			_hit(pid, e, t, "agua", dir * float(t.push))
	for i in 4:
		_combat.events.append({"type": "drink", "pos": from + dir * float(t.radius) * (i + 1) / 4.0, "amount": 0, "crit": false,
			"element": "agua", "radius": float(t.width) / 2.0})


func _domador(pid: String, _p: Dictionary, t: Dictionary) -> void:
	var species: String = ModuleRegistry.get_module("companions").active(pid)
	_blast(pid, _target_pos(pid), t, DataRegistry.get_def("companions", species).element)


func _capoeirista(pid: String, p: Dictionary, t: Dictionary) -> void:
	p.grace = maxf(p.grace, float(t.grace))
	_blast(pid, _pos(pid), t, "vento")


func _frevo(pid: String, _p: Dictionary, t: Dictionary) -> void:
	for other: String in _world().player_ids():
		var ally: Dictionary = _combat.player(other)
		if not ally.get("down", true) and _pos(pid).distance_to(_pos(other)) <= float(t.radius):
			ally.frevo_left = float(t.duration)
			_shield(ally, float(t.shield))
	_combat.events.append({"type": "drink", "pos": _pos(pid), "amount": 0, "crit": false, "element": "som", "radius": float(t.radius)})


## O deslize para na parede e na passagem fechada.
func _ceifador(pid: String, p: Dictionary, t: Dictionary) -> void:
	var a: Dictionary = _world().actor(pid)
	var dir: Vector2 = a.dir.normalized() if a.dir != Vector2.ZERO else FACING[a.facing]
	a.position = _world().slide(a.position, dir * float(t.radius), _world().BODY, _world().obstacles())
	p.mist_left = float(t.duration)
	p.ambush = true


func _deploy(kind: String, pid: String, t: Dictionary) -> void:
	turrets.append({"kind": kind, "owner": pid, "pos": _pos(pid), "left": float(t.duration), "beat": float(t.every)})


func _shield(p: Dictionary, points: float) -> void:
	p.shield = minf(p.max_shield, p.shield + points)


## Acerta todos em volta de um ponto e devolve quem foi atingido.
func _blast(pid: String, center: Vector2, t: Dictionary, element: String) -> Array:
	var struck := _standing().filter(func(e: Dictionary) -> bool:
		return center.distance_to(e.pos) <= float(t.radius) and _world().map.has_sight(center, e.pos))
	for e: Dictionary in struck:
		_hit(pid, e, t, element, center.direction_to(e.pos) * float(t.get("push", 0)))
	_combat.events.append({"type": "drink", "pos": center, "amount": 0, "crit": false, "element": element, "radius": float(t.radius)})
	return struck


## Técnicas usam o bônus de Espírito dos poderes e o dano mágico da linhagem.
func _hit(pid: String, e: Dictionary, t: Dictionary, element: String, push: Vector2) -> void:
	var raw: float = float(t.damage) * _character().stats(pid).power_mult * _combat.damage_mult(pid, true)
	_combat.strike(e, pid, {"raw": raw, "crit": false, "element": element, "push": push,
		"stun": float(t.get("stun", 0)), "category": "tecnica"})


func _standing() -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.state != _combat.State.DEFEATED)


func _aim(pid: String) -> Vector2:
	var target: String = _combat.nearest_enemy(_pos(pid), 130.0)
	return _pos(pid).direction_to(_combat.enemies[target].pos) if target != "" else FACING[_world().actor(pid).facing]


func _target_pos(pid: String) -> Vector2:
	var target: String = _combat.nearest_enemy(_pos(pid), 130.0)
	return _combat.enemies[target].pos if target != "" else _pos(pid) + _aim(pid) * 40.0


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "especializacoes")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
