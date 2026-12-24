class_name ClassPaths
extends RefCounted
## Módulo 06 — caminhos das classes de combate (data/class_paths.json). Cada caminho
## tem quatro talentos, uma técnica e um talento definitivo, comprados com os mesmos
## pontos dos aprimoramentos (Evolution), com o Mestre de Habilidades.
## Na ficha: progression.path = {id, got: [nós], tech: a técnica está no botão}.
## Trocar de caminho ou de classe devolve os pontos. Só o host muda.

const MASTER := "mestre_habilidades"
## Nós na ordem da árvore, com os que cada um pede e o custo em pontos.
const NODES := {"t1": [], "t2": [], "tec": ["t1", "t2"], "t3": ["tec"], "t4": ["tec"], "fim": ["t3", "t4"]}
const COSTS := {"t1": 1, "t2": 1, "tec": 1, "t3": 1, "t4": 1, "fim": 2}
const TALENTS := {"t1": 0, "t2": 1, "t3": 2, "t4": 3}
const BEAT := 0.14         # entre um golpe e outro da mesma técnica
const REACH := 130.0
## Arma emprestada para experimentar um caminho sem ter uma do domínio.
const LENT := {"lutador": "punhos", "espadachim": "espada", "mago": "cajado", "atirador": "pistola", "berserker": "machado",
	"guardiao": "tampa_de_panela"}
const SHAPES := ["rajada", "linha", "giro", "avanco", "chuva", "espirito", "nova", "alvo"]
const TRIGGERS := ["hits", "crits", "perfect", "defeat", "broken", "tech"]
const MODS := ["haste_pct", "range_pct", "damage_pct", "defense", "crit_pct", "knockback_pct", "arc", "kill_heal", "slow", "chain",
	"homing", "stun_chance", "bleed", "cost_pct", "hurt_pct", "last_pct", "shield", "taken_pct", "focus_pct", "tech_rest_pct"]

var _combat: GameModule
var _beats: Array = []  # golpes de técnica que ainda vão sair: {pid, wait, at, hit, element}


func _init(combat: GameModule) -> void:
	_combat = combat


func setup() -> void:
	GameSession.register_handler("combat.learn_path", func(i: Dictionary) -> Dictionary:
		return learn(i.player_id, str(i.payload.get("path", "")), str(i.payload.get("node", ""))))
	GameSession.register_handler("combat.reset_path", func(i: Dictionary) -> Dictionary: return reset_path(i.player_id))
	GameSession.register_handler("combat.path_tech", func(i: Dictionary) -> Dictionary: return choose_tech(i.player_id, i.payload.get("on") == true))
	GameSession.register_handler("combat.try_path", func(i: Dictionary) -> Dictionary: return try_out(i.player_id, str(i.payload.get("path", ""))))


static func blank() -> Dictionary:
	return {"path_count": 0, "path_rest": 0.0, "path_left": 0.0, "path_pct": 0.0}


static func def(id: String) -> Dictionary:
	return DataRegistry.get_def("class_paths", id) if DataRegistry.has_def("class_paths", id) else {}


static func of_class(id: String) -> Array:
	return DataRegistry.list_defs("class_paths").filter(func(d: Dictionary) -> bool: return d["class"] == id)


func reset() -> void:
	_beats.clear()


# --- Ficha


static func spent(progression: Dictionary) -> int:
	var path: Dictionary = progression.get("path", {})
	if path.get("lent", false):
		return 0  # emprestado no treino
	return path.get("got", []).reduce(func(sum: int, node: String) -> int: return sum + int(COSTS[node]), 0)


## Confere o que veio do disco: nós desconhecidos, repetidos ou sem o pré-requisito
## saem, e os pontos deles voltam. Também sai o caminho de outra classe.
static func clean(progression: Dictionary) -> void:
	if not progression.has("path"):
		return
	var saved: Variant = progression.path
	var d := def(str(saved.get("id", ""))) if saved is Dictionary else {}
	if d.is_empty() or d["class"] != str(progression.get("combat_class", "")):
		progression.erase("path")
		return
	var raw: Variant = saved.get("got")
	var got: Array = []
	for node: String in NODES:
		if raw is Array and node in raw and NODES[node].all(func(need: String) -> bool: return need in got):
			got.append(node)
	if got.is_empty():
		progression.erase("path")
		return
	saved["got"] = got
	saved["tech"] = "tec" in got and saved.get("tech") is bool and saved.tech
	if GameSession.is_authority():
		saved.erase("lent")  # só existe durante um treino


func _progression(pid: String) -> Dictionary:
	return _character().sheet(pid).get("progression", {})


## Caminho em uso, ou "".
func current(pid: String) -> String:
	return str(_progression(pid).get("path", {}).get("id", ""))


func has(pid: String, node: String) -> bool:
	return node in _progression(pid).get("path", {}).get("got", [])


func _check(pid: String) -> String:
	if not _character().has_character(pid):
		return "no_character"
	if not _character().in_city(pid):
		return "not_in_city"
	return "" if _world().is_near_npc(pid, MASTER) else "too_far"


func learn(pid: String, id: String, node: String) -> Dictionary:
	var err := _check(pid)
	var d := def(id)
	if err != "":
		return Intent.fail(err)
	if d.is_empty() or not NODES.has(node):
		return Intent.fail("unknown_path")
	if d["class"] != _combat.classes.current(pid):
		return Intent.fail("other_class")
	if current(pid) not in ["", id]:
		return Intent.fail("other_path")
	if has(pid, node):
		return Intent.fail("already_known")
	if not NODES[node].all(func(need: String) -> bool: return has(pid, need)):
		return Intent.fail("requires_node")
	var progression := _progression(pid)
	if Evolution.points(progression) < int(COSTS[node]):
		return Intent.fail("not_enough_points")
	var path: Dictionary = progression.get_or_add("path", {"id": id, "got": [], "tech": false})
	path.got.append(node)
	if node == "tec" and not _combat.specs.has_own_technique(pid):
		path["tech"] = true  # quem já usa outra técnica escolhe quando trocar
	_changed(pid)
	return Intent.ok({"player_id": pid, "path": id, "node": node, "tech": path.tech})


func reset_path(pid: String) -> Dictionary:
	var err := _check(pid)
	if err != "":
		return Intent.fail(err)
	if current(pid) == "":
		return Intent.fail("no_path")
	forget(pid)
	return Intent.ok({"player_id": pid})


## Larga o caminho e devolve os pontos.
func forget(pid: String) -> void:
	_progression(pid).erase("path")
	_changed(pid)


func choose_tech(pid: String, on: bool) -> Dictionary:
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _character().in_city(pid):
		return Intent.fail("not_in_city")
	if not has(pid, "tec"):
		return Intent.fail("no_technique")
	_progression(pid).path["tech"] = on
	return Intent.ok({"player_id": pid, "tech": on})


func _changed(pid: String) -> void:
	Evolution.sync(_progression(pid))
	if not _combat.player(pid).is_empty():
		_combat.player(pid).merge(blank(), true)
	_combat.grow(pid)
	EventBus.skills_changed.emit(pid)


## Leva ao campo de treino com o caminho inteiro emprestado. A ficha guardada pelo
## treino volta na saída, então nada disto fica.
func try_out(pid: String, id: String) -> Dictionary:
	var err := _check(pid)
	var d := def(id)
	if err == "" and d.is_empty():
		err = "unknown_path"
	if err == "":
		err = _combat.training.open(pid, Training.DUMMIES[0])
	if err != "":
		return Intent.fail(err)
	var progression := _progression(pid)
	progression["combat_class"] = d["class"]
	progression["path"] = {"id": id, "got": NODES.keys(), "tech": true, "lent": true}
	if not CombatClasses.in_domain(CombatClasses.def(d["class"]), _combat.weapon(pid)):
		_combat._forge().lend(pid, LENT[d["class"]])
	_changed(pid)
	return Intent.ok({"player_id": pid, "path": id})


# --- Talentos


## Soma de um modificador nos talentos aprendidos, com qualquer arma na mão.
func sum(pid: String, key: String) -> float:
	var out := 0.0
	var talents: Array = def(current(pid)).get("talents", [])
	for node: String in TALENTS:
		if not talents.is_empty() and has(pid, node):
			out += float(talents[TALENTS[node]].mods.get(key, 0.0))
	return out


func _fits(pid: String, w: Dictionary) -> bool:
	return current(pid) != "" and CombatClasses.in_domain(CombatClasses.def(_combat.classes.current(pid)), w)


## Soma de um modificador que pede uma arma do domínio na mão.
func mod(pid: String, key: String, w: Dictionary) -> float:
	return sum(pid, key) if _fits(pid, w) else 0.0


## A arma do domínio com o que os talentos mudam nela.
func shape(pid: String, w: Dictionary) -> Dictionary:
	if not _fits(pid, w):
		return w
	var out := {"range": float(w.range) * (1.0 + sum(pid, "range_pct") / 100.0), "crit_pct": float(w.crit_pct) + sum(pid, "crit_pct"), "knockback": float(w.knockback) * (1.0 + sum(pid, "knockback_pct") / 100.0)}
	if float(w.cost) > 0.0:
		out["cost"] = maxf(1.0, float(w.cost) * (1.0 + sum(pid, "cost_pct") / 100.0))
	if sum(pid, "kill_heal") > 0.0:
		out["kill_heal"] = float(w.get("kill_heal", 0)) + sum(pid, "kill_heal")
	if sum(pid, "slow") > 0.0:
		out["slow"] = maxf(float(w.get("slow", 0.0)), sum(pid, "slow"))
	if sum(pid, "bleed") > 0.0:
		out["bleed"] = true
	if sum(pid, "stun_chance") > 0.0:
		out.merge({"stun_chance": float(w.get("stun_chance", 0)) + sum(pid, "stun_chance"), "stun_s": float(w.get("stun_s", 0.6)),
			"stun_text": w.get("stun_text", "Atordoou!")})
	if w.kind == "corpo":
		out["arc"] = minf(360.0, float(w.arc) + sum(pid, "arc"))
	else:
		if sum(pid, "homing") > 0.0:
			out["homing"] = maxf(float(w.get("homing", 0.0)), sum(pid, "homing"))
		if sum(pid, "chain") > 0.0:
			out["chain"] = int(w.get("chain", 0)) + int(sum(pid, "chain"))
	return w.merged(out, true)


## Multiplicador de um golpe de arma: vida baixa e o embalo do talento definitivo.
func hit_mult(pid: String, p: Dictionary, w: Dictionary) -> float:
	if not _fits(pid, w):
		return 1.0
	var lost := 1.0 - clampf(p.hp / p.max_hp, 0.0, 1.0)
	return (1.0 + sum(pid, "hurt_pct") * lost / 100.0) * (1.0 + (p.path_pct / 100.0 if p.path_left > 0.0 else 0.0))


## O golpe que fecha a sequência.
func step_mult(pid: String, w: Dictionary, step: Dictionary) -> float:
	return 1.0 + sum(pid, "last_pct") / 100.0 if step.get("last", false) and _fits(pid, w) else 1.0


# --- Talento definitivo


func landed(pid: String, e: Dictionary, crit: bool, w: Dictionary) -> void:
	if not _fits(pid, w):
		return
	trigger(pid, "hits", e.pos)
	if crit:
		trigger(pid, "crits", e.pos)


## Conta um acontecimento e, na vez certa, solta o talento definitivo.
func trigger(pid: String, what: String, at := Vector2.INF) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.down or not has(pid, "fim"):
		return
	var f: Dictionary = def(current(pid)).final
	if f.on != what or p.path_rest > 0.0:
		return
	p.path_count += 1
	if p.path_count < int(f.every):
		return
	p.path_count = 0
	p.path_rest = float(f.rest)
	var gives: Dictionary = f.gives
	if gives.get("crit", false):
		p.sure_crit = true
	_combat.gain_shield(pid, float(gives.get("shield", 0.0)))
	_aid(pid, gives.get("aid", {}))
	p.tech_rest = maxf(0.0, p.tech_rest - float(gives.get("recharge_s", 0.0)))
	if gives.has("rage_pct"):
		p.path_left = float(gives.rage_s)
		p.path_pct = float(gives.rage_pct)
	var wave: Dictionary = gives.get("wave", {})
	var center: Vector2 = at if wave.get("at", "") == "alvo" and at != Vector2.INF else _pos(pid)
	_show(pid, "final", center, center, float(wave.get("radius", 0.0)), str(wave.get("element", "")))
	if not wave.is_empty():
		_blast(pid, center, wave, str(wave.get("element", "")))


# --- Técnica


## Técnica do caminho quando é ela que está no botão, ou {}.
func technique(pid: String) -> Dictionary:
	if not has(pid, "tec") or not _progression(pid).path.get("tech", false):
		return {}
	return def(current(pid)).technique


## A técnica já foi paga: executa. Os golpes em sequência saem um a um.
func cast(pid: String, p: Dictionary, t: Dictionary) -> void:
	var element := str(_combat._weapon_element(pid, _combat.weapon(pid)))
	var from := _pos(pid)
	var dir: Vector2 = _combat.specs._aim(pid)
	match t.shape:
		"rajada":
			for i in int(t.hits):
				var last := i == int(t.hits) - 1
				_beats.append({"pid": pid, "wait": i * BEAT, "element": element, "hit": t.merged({"stun": t.get("stun", 0.0) if last else 0.0,
					"crit": last and t.get("crit", false), "single": true}, true)})
		"chuva":
			for i in t.elements.size():
				_beats.append({"pid": pid, "wait": i * BEAT * 1.5, "element": t.elements[i], "hit": t})
		"linha":
			_line(pid, from, dir, t, element)
		"avanco":
			var a: Dictionary = _world().actor(pid)
			a.position = _world().slide(from, dir * float(t.radius), _world().BODY, _world().obstacles())
			p.grace = maxf(p.grace, 0.4)
			_line(pid, from, dir, t.merged({"radius": from.distance_to(a.position) + 16.0}, true), element)
		"alvo":
			_ring(pid, _combat.specs._target_pos(pid), t, element)
		"nova":
			_combat.tricks.pull(from, float(t.radius))
			_ring(pid, from, t, element)
		"espirito":
			_combat.specs.turrets = _combat.specs.turrets.filter(func(s: Dictionary) -> bool: return s.owner != pid or s.kind != current(pid))
			_combat.specs._deploy(current(pid), pid, t)
			_show(pid, t.shape, from, from, 24.0)
		_:
			_ring(pid, from, t, element)
	_combat.gain_shield(pid, float(t.get("shield", 0.0)))
	_aid(pid, t.get("aid", {}))
	trigger(pid, "tech")


## Cura e escudo para o jogador e os aliados de pé por perto.
func _aid(pid: String, aid: Dictionary) -> void:
	if aid.is_empty():
		return
	for other: String in _world().player_ids():
		if _combat.player(other).get("down", true) or _pos(pid).distance_to(_pos(other)) > float(aid.radius):
			continue
		_combat.gain_shield(other, float(aid.get("shield", 0.0)))
		if aid.has("heal"):
			_combat.heal(other, float(aid.heal), pid)
			_combat.events.append({"type": "mend", "pos": _pos(other), "amount": int(aid.heal), "crit": false, "element": ""})


func tick(dt: float) -> void:
	for b: Dictionary in _beats:
		b.wait -= dt
		if b.wait > 0.0 or _combat.player(b.pid).get("down", true):
			continue
		var at: Vector2 = _combat.specs._target_pos(b.pid)
		_show(b.pid, "golpe", at, at, 0.0 if b.hit.has("single") else float(b.hit.radius), b.element)
		_blast(b.pid, at, b.hit, b.element, _pos(b.pid))
	_beats = _beats.filter(func(b: Dictionary) -> bool: return b.wait > 0.0)


func tick_player(p: Dictionary, dt: float) -> void:
	p.path_rest = maxf(0.0, p.path_rest - dt)
	p.path_left = maxf(0.0, p.path_left - dt)


## Golpe do espírito, pedido pela torreta de Specs.
func spirit_hit(pid: String, e: Dictionary, t: Dictionary, from: Vector2) -> void:
	_show(pid, "toque", from, e.pos, 0.0, "luz")
	_strike(pid, e, t, "luz", Vector2.ZERO)


func _ring(pid: String, center: Vector2, t: Dictionary, element: String) -> void:
	_show(pid, t.shape, center, center, float(t.radius), element)
	_blast(pid, center, t, element)


func _line(pid: String, from: Vector2, dir: Vector2, t: Dictionary, element: String) -> void:
	_show(pid, t.shape, from, from + dir * float(t.radius), float(t.width) / 2.0, element)
	for e: Dictionary in _combat.specs._standing():
		var away: Vector2 = e.pos - from
		if away.dot(dir) >= -8.0 and away.dot(dir) <= float(t.radius) and absf(away.cross(dir)) <= float(t.width) / 2.0 \
				and _world().map.has_sight(from, e.pos):
			_strike(pid, e, t, element, dir * float(t.get("push", 0.0)))


## Acerta quem está em volta de um ponto e à vista. `pusher` é de onde vem o empurrão.
func _blast(pid: String, center: Vector2, t: Dictionary, element: String, pusher := Vector2.INF) -> void:
	for e: Dictionary in _combat.specs._standing():
		if center.distance_to(e.pos) <= float(t.radius) and _world().map.has_sight(center, e.pos):
			_strike(pid, e, t, element, (center if pusher == Vector2.INF else pusher).direction_to(e.pos) * float(t.get("push", 0.0)))


func _strike(pid: String, e: Dictionary, t: Dictionary, element: String, push: Vector2) -> void:
	var raw: float = _combat.raw_damage(pid, _combat.weapon(pid)) * float(t.power)
	var crit: bool = t.get("crit", false)
	if crit:
		raw *= _combat.perks.crit_mult(pid, float(_combat._rules().crit_mult))
	_combat.strike(e, pid, {"raw": raw, "crit": crit, "element": element, "push": push, "stun": float(t.get("stun", 0.0)), "category": "tecnica"})


## Fato para a cena desenhar com o efeito do caminho.
func _show(pid: String, shape_name: String, pos: Vector2, to: Vector2, radius: float, element := "") -> void:
	_combat.events.append({"type": "path", "player": pid, "path": current(pid), "shape": shape_name, "pos": pos, "to": to, "radius": radius,
		"amount": 0, "crit": false, "element": element})


static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for d in DataRegistry.list_defs("class_paths"):
		if not DataRegistry.has_def("combat_classes", d["class"]) or not LENT.has(d["class"]):
			out.append("caminho %s de uma classe desconhecida" % d.id)
		if d.talents.size() != TALENTS.size() or d.technique.shape not in SHAPES or d.final.on not in TRIGGERS:
			out.append("caminho %s incompleto" % d.id)
		for t: Dictionary in d.talents:
			for key: String in t.mods:
				if key not in MODS:
					out.append("caminho %s com modificador desconhecido: %s" % [d.id, key])
	return out


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
