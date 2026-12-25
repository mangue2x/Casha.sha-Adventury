class_name Ailments
extends RefCounted
## Módulo 06 — queimadura, veneno e asfixia que os golpes das criaturas deixam no
## jogador. Cada um tem um jeito de sair dele. Só o host faz a conta; os outros
## aparelhos recebem quais estão ativos em CombatModule.net_state(). Os números
## estão em data/ailments.json.

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


## Efeito que esta criatura deixa, ou "".
static func of(e: Dictionary) -> String:
	return str(e.def.get("ailment", ""))


## `by` de um golpe desta criatura, com o que o golpe já trazia.
static func blow(e: Dictionary, by := {}) -> Dictionary:
	return by.merged({"ailment": of(e)})


static func active(p: Dictionary) -> Array:
	return p.get("ails", {}).keys()


## Um golpe chegou no jogador: pode deixar o efeito dele. O mesmo efeito não soma,
## só recomeça.
func struck(pid: String, by: Dictionary) -> void:
	var def := DataRegistry.get_def("ailments", str(by.get("ailment", "")))
	if def.is_empty() or _module.training.on():
		return
	var chance := float(def.chance_pct.get(_module.difficulty().id, def.chance_pct[""]))
	if float(by.get("pierce", 0.0)) <= 0.0 and _module.rng.randf() * 100.0 >= chance:
		return
	var p: Dictionary = _module.player(pid)
	var before: Dictionary = p.ails.get(def.id, {})
	p.ails[def.id] = {"left": float(def.seconds), "next": minf(float(def.every), before.get("next", INF))}
	if before.is_empty():
		_tell(pid, def, 0.0, false)


func tick(pid: String, p: Dictionary, dt: float) -> void:
	if p.ails.is_empty():
		return
	if p.down or _module._indoors(pid):
		p.ails.clear()
		return
	var pace: float = 1.0 / (1.0 + Armor.bonus(_module._character().sheet(pid)).debuff_pct / 100.0)
	for id: String in p.ails.keys():
		var def := DataRegistry.get_def("ailments", id)
		if def.cure == "esquiva" and _module._world().is_dodging(pid):
			p.ails.erase(id)
			continue
		var now: Dictionary = p.ails[id]
		now.left -= dt * pace * (float(def.away_mult) if def.cure == "distancia" and _alone(pid, float(def.away_px)) else 1.0)
		if now.left <= 0.0:
			p.ails.erase(id)
			continue
		if def.stop_shield:
			p.calm = 0.0
		now.next -= dt
		if now.next <= 0.0:
			now.next += float(def.every)
			_bite(pid, p, def)


## Bebeu alguma coisa: o que se cura com elixir passa.
func drank(pid: String) -> void:
	var ails: Dictionary = _module.player(pid).get("ails", {})
	for id: String in ails.keys():
		if DataRegistry.get_def("ailments", id).cure == "elixir":
			ails.erase(id)


func speed_pct(pid: String) -> float:
	var out := 0.0
	for id: String in active(_module.player(pid)):
		out -= float(DataRegistry.get_def("ailments", id).slow_pct)
	return out


func _alone(pid: String, reach: float) -> bool:
	var pos: Vector2 = _module._world().actor(pid).position
	return not _module.enemies.values().any(func(e: Dictionary) -> bool:
		return e.state != _module.State.DEFEATED and e.pos.distance_to(pos) < reach)


## Tira a parte da vez, sem nunca derrubar sozinho.
func _bite(pid: String, p: Dictionary, def: Dictionary) -> void:
	if _module._powers.mod(p, "immune") > 0.0:
		return
	var points := float(def.points)
	var held := minf(p.shield, points) if def.shield else 0.0
	var lost := maxf(0.0, minf(p.hp - 1.0, points - held))
	if held + lost <= 0.0:
		return
	p.shield -= held
	p.hp -= lost
	_module.run.hurt(pid, lost)
	_tell(pid, def, held + lost, lost <= 0.0)


func _tell(pid: String, def: Dictionary, amount: float, shield: bool) -> void:
	_module.events.append({"type": "ail", "player": pid, "ailment": def.id, "amount": amount, "shield": shield,
		"pos": _module._world().actor(pid).position})


# --- Rede: um número com um bit por efeito


static func pack(p: Dictionary) -> int:
	var ids := DataRegistry.list_ids("ailments")
	var out := 0
	for id: String in active(p):
		out |= 1 << ids.find(id)
	return out


static func unpack(bits: int) -> Dictionary:
	var out := {}
	var ids := DataRegistry.list_ids("ailments")
	for i in ids.size():
		if bits & (1 << i):
			out[ids[i]] = {"left": 1.0, "next": 1.0}
	return out


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for e in DataRegistry.list_defs("enemies"):
		var id: String = e.get("ailment", "")
		if id != "" and not DataRegistry.has_def("ailments", id):
			errs.append("criatura %s com efeito inexistente %s" % [e.id, id])
	return errs
