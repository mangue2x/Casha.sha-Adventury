class_name Jokenpo
extends RefCounted
## Módulo 06 — o especial do Jô Quempô (docs/design/HABILIDADES.md §4.2). As três
## formas são as `forms` do poder "jokenpo" em data/powers.json; os números das
## armas e das posturas ficam em balance.json, em `jokenpo`. Só o host decide.
##   pedra    soco, soco, martelada; segurar arranca um pedregulho do chão e joga.
##   tesoura  voa em cima do tesourão: morde, gira; segurar corta quem está na linha.
##   papel    atira papéis, e um a cada cinco explode; segurar abre um leque. Folhas
##            giram em volta dele: cortam quem encosta, rasgam tiros e estouram no fim.
##            Os três primeiros golpes só pegam papel: a folha que ficou estoura, e ele
##            se refaz em outro lugar.
## A postura do Papel usa a espada com alguém por perto e atira papéis sem ninguém.
## A mão nunca repete a anterior, e a próxima já se sabe. Quando o poder acaba fica a
## postura da última forma, com a arma dela no segundo espaço, até o próximo uso.

const POWER := "jokenpo"
const HANDS := ["pedra", "tesoura", "papel"]
## Cada mão ganha desta.
const BEATS := {"pedra": "tesoura", "tesoura": "papel", "papel": "pedra"}
const SLOT := 1           # o espaço da arma da postura
const NEVER := Vector2.INF
const NEAR_SLACK := 8.0   # quem já está de espada só volta a atirar com esta folga
const BOMB := "jo_papel_bomba"
const PREFIX := "jo_"     # as armas daqui não estão no catálogo

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"next_hand": "", "stance": "", "stance_on": false, "paper": 0,
		"thrown": 0, "storm_rest": 0.0, "tear_rest": 0.0, "far": false,
		"decoy": NEVER, "decoy_left": 0.0, "decoy_rest": 0.0}


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", POWER)


## A mão que não perde para esta e nem é ela.
static func winner_of(hand: String) -> String:
	for other: String in HANDS:
		if BEATS[other] == hand:
			return other
	return ""


## Esta ficha tem o jokenpô como poder próprio? Então o segundo espaço é da postura.
static func owns(sheet: Dictionary) -> bool:
	var identity: Dictionary = sheet.get("identity", {})
	if identity.is_empty():
		return false
	return str(identity.get("power", DataRegistry.get_def("lineages", identity.get("lineage", "")).get("power", ""))) == POWER


## Quantas armas do chão cabem com o jogador.
static func max_weapons(sheet: Dictionary, most: int) -> int:
	return 1 if owns(sheet) else most


static func is_own_weapon(id: String) -> bool:
	return id.begins_with(PREFIX) and rules().weapons.has(id.trim_prefix(PREFIX))


# --- A mão


## Sorteia a mão depois de `last`, que não pode sair de novo.
func _draw(last: String) -> String:
	var left := HANDS.filter(func(h: String) -> bool: return h != last)
	return left[_combat.rng.randi_range(0, left.size() - 1)]


## O poder começou: vale a mão que o botão já mostrava.
func begin(p: Dictionary) -> String:
	var hand: String = p.next_hand if p.next_hand != "" else _draw("")
	p.next_hand = _draw(hand)
	p.paper = 0
	p.thrown = 0
	p.stance = ""
	p.stance_on = false
	p.decoy = NEVER
	return hand


## A transformação terminou e a forma já vale.
func transformed(pid: String, p: Dictionary) -> void:
	p.paper = int(rules().paper_saves) if p.shape == "papel" else 0
	_combat.grow(pid)  # os escudos da Pedra chegam cheios
	_combat.events.append({"type": "jo", "fx": "pronto", "hand": p.shape, "pos": _pos(pid), "player": pid})


## O poder acabou. Quem copiou não fica com a postura.
func finish(pid: String, p: Dictionary, copied: bool) -> void:
	p.paper = 0
	_combat.refit(pid)
	if p.shape == "papel" and not p.down:
		_burst(pid, _pos(pid), float(rules().storm.end_px), float(rules().storm.end_s))
	if copied or not owns(_sheet(pid)) or p.down:
		return
	p.stance = p.shape
	_combat.loadout(pid).active = SLOT
	_combat.events.append({"type": "jo", "fx": "postura", "hand": p.stance, "pos": _pos(pid), "player": pid})


## A forma que já vale, ou "".
static func form(p: Dictionary) -> String:
	return p.shape if p.get("power", "") == POWER and not RacePowers.form(p).is_empty() else ""


# --- Uma vez por quadro


func tick(pid: String, p: Dictionary, dt: float) -> void:
	p.decoy_rest = maxf(0.0, p.decoy_rest - dt)
	if form(p) == "papel" and not p.down:
		_storm(pid, p, dt)
	if p.decoy != NEVER:
		p.decoy_left -= dt
		if p.decoy_left <= 0.0 or p.down:
			_combat.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": p.decoy, "player": pid})
			p.decoy = NEVER
	if not owns(_sheet(pid)):
		p.stance = ""
		p.stance_on = false
		return
	if p.next_hand == "":
		p.next_hand = _draw("")
	p.stance_on = p.stance != "" and p.power == "" and int(_combat.loadout(pid).active) == SLOT
	p.far = p.stance_on and p.stance == "papel" and not _anyone_near(pid, float(rules().near_px) + (NEAR_SLACK if not p.far else 0.0))
	if p.stance_on and p.stance == "papel" and p.decoy_rest <= 0.0 and _world().is_dodging(pid):
		p.decoy = _pos(pid)
		p.decoy_left = float(rules().decoy_s)
		p.decoy_rest = float(rules().decoy_rest_s)
		_combat.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": p.decoy, "player": pid})


## Soma da postura, só com a arma dela na mão.
static func stance_mod(p: Dictionary, key: String) -> float:
	return float(rules().stances[p.stance].get(key, 0.0)) if p.get("stance_on", false) else 0.0


# --- Armas


## A arma da forma ou da postura no lugar da que está na mão. A força acompanha a
## arma comum que ele carrega: o dano por segundo das duas é parecido.
func weapon(pid: String, w: Dictionary) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	var id := form(p)
	if id != "":
		id = "forma_" + id
	elif p.get("stance_on", false):
		id = "papel_longe" if p.far else str(p.stance)
	else:
		return w
	return _own(pid, id)


func _own(pid: String, id: String) -> Dictionary:
	var own: Dictionary = rules().weapons[id]
	var out: Dictionary = DataRegistry.get_def("weapons", "punhos").merged(own, true)
	var base := _common(pid)
	var power: float = own.get("power", 1.0)
	var pace := power * float(own.interval) * int(base.pellets) / float(base.interval)
	out.merge({"id": PREFIX + id, "sprite": PREFIX + str(own.get("icon", id)), "stat": base.stat, "specialties": base.specialties, "min_level": 1,
		"damage": maxf(float(rules().least_per_s) * power * float(own.interval), float(base.damage) * pace),
		"strength": float(base.strength) * pace, "jo": true}, true)
	return out


## Mais um papel do especial no ar: um a cada `boom_every` explode ao acertar.
## A bomba tem id próprio para o amigo também ver qual é.
func paper(pid: String, w: Dictionary) -> Dictionary:
	if w.get("id", "") != PREFIX + "forma_papel":
		return w
	var p: Dictionary = _combat.player(pid)
	p.thrown = (int(p.thrown) + 1) % int(rules().boom_every)
	return w.merged({"id": BOMB, "area": float(rules().boom_px)}, true) if p.thrown == 0 else w


func boomed(pid: String, at: Vector2) -> void:
	_combat.events.append({"type": "jo", "fx": "estouro", "hand": "papel", "pos": at, "size": float(rules().boom_px), "player": pid})


# --- Tempestade de Folhas


## Corta quem está dentro da roda de folhas e rasga um tiro de cada vez.
func _storm(pid: String, p: Dictionary, dt: float) -> void:
	var storm: Dictionary = rules().storm
	var at := _pos(pid)
	p.storm_rest -= dt
	p.tear_rest = maxf(0.0, p.tear_rest - dt)
	if p.storm_rest <= 0.0:
		p.storm_rest += float(storm.every)
		_cut(pid, at, float(storm.px), float(storm.part) * float(storm.every), 0.0)
	if p.tear_rest > 0.0:
		return
	for s: Dictionary in _combat.shots:
		if s.owner == "" and not s.has("syn_owner") and s.pos.distance_to(at) <= float(storm.px):
			_combat.shots.erase(s)
			p.tear_rest = float(storm.tear_s)
			_combat.events.append({"type": "jo", "fx": "rasga", "hand": "papel", "pos": s.pos, "player": pid})
			return


func _burst(pid: String, at: Vector2, radius: float, seconds: float) -> void:
	_combat.events.append({"type": "jo", "fx": "estouro", "hand": "papel", "pos": at, "size": radius, "player": pid})
	_cut(pid, at, radius, seconds, 12.0)


## Dano em volta de um ponto. `seconds` diz quantos segundos de ataque ele vale.
func _cut(pid: String, at: Vector2, radius: float, seconds: float, push: float) -> void:
	var w := _own(pid, "forma_papel")
	var raw: float = _combat.raw_damage(pid, w) * seconds / float(w.interval)
	for e: Dictionary in _combat.enemies.values():
		if e.state == _combat.State.DEFEATED or e.get("mood", "") == "fora" or _combat.SynIce.locked(e):
			continue
		if at.distance_to(e.pos) <= radius + _combat._radius(e) and _world().map.has_sight(at, e.pos):
			_combat.strike(e, pid, {"raw": raw, "crit": false, "element": "", "push": at.direction_to(e.pos) * push,
				"stun": 0.0, "category": w.category, "weight": 0})


func _anyone_near(pid: String, reach: float) -> bool:
	var at := _pos(pid)
	return _combat.enemies.values().any(func(e: Dictionary) -> bool:
		return e.state != _combat.State.DEFEATED and not EnemyProfiles.is_hidden(e) and at.distance_to(e.pos) <= reach + _combat._radius(e))


## A arma comum do primeiro espaço, ou os punhos. As que chamam ajudantes não têm
## dano por golpe para comparar.
func _common(pid: String) -> Dictionary:
	var forge: GameModule = _combat._forge()
	var fists: Dictionary = DataRegistry.get_def("weapons", "punhos")
	var owned: Dictionary = forge.find(pid, _combat.loadout(pid).weapons[1 - SLOT]) if not _combat.loadout(pid).is_empty() else {}
	if owned.is_empty():
		return fists
	var out: Dictionary = forge.stats(owned)
	return fists if out.has("summon") or float(out.interval) <= 0.0 else out


## Rasante da Tesoura: atravessa e corta todo mundo na linha, uma vez cada.
func dash(pid: String, w: Dictionary, dir: Vector2, strength: float) -> void:
	var from := _pos(pid)
	_combat.player(pid).grace = maxf(_combat.player(pid).grace, float(rules().dash_grace_s))
	_world().shove(pid, dir * float(w.dash))
	var to := _pos(pid)
	_combat.events.append({"type": "jo", "fx": "rasante", "hand": "tesoura", "pos": from, "to": to, "dir": dir, "player": pid})
	for e: Dictionary in _combat.enemies.values():
		if e.state != _combat.State.DEFEATED and Geometry2D.get_closest_point_to_segment(e.pos, from, to).distance_to(e.pos) <= float(w.range) + _combat._radius(e):
			_combat._hit_enemy(e, pid, w, dir, strength)
	for i in 5:
		_combat.crates.swing(from.lerp(to, i / 4.0), dir, float(w.range), 360.0)


# --- Defesa


## Um golpe chegou. true se ele só pegou papel: o Jô se desfaz e volta longe dali.
func slips(pid: String, p: Dictionary) -> bool:
	if p.paper <= 0 or form(p) != "papel":
		return false
	p.paper -= 1
	var from := _pos(pid)
	var to := safe_spot(pid, from)
	_combat.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": from, "player": pid})
	_burst(pid, from, float(rules().slip_boom_px), float(rules().slip_boom_s))
	_world().actor(pid).position = to
	_combat.events.append({"type": "jo", "fx": "refaz", "hand": "papel", "pos": to, "player": pid})
	return true


## Pontos que cada golpe tira a mais, e que nenhuma defesa segura.
static func extra_hurt(p: Dictionary) -> int:
	var id := form(p)
	return int(rules().extra_hurt.get(id, 0)) if id != "" else 0


## Um ponto ao acaso entre os mais seguros: longe das criaturas e fora dos avisos.
func safe_spot(pid: String, from: Vector2) -> Vector2:
	var found: Array = []
	var turn: float = _combat.rng.randf() * TAU
	for i in 16:
		var reach: float = _combat.rng.randf_range(0.55, 1.0) * float(rules().slip_px)
		var at: Vector2 = _world().slide(from, Vector2.from_angle(turn + TAU * i / 16.0) * reach)
		found.append([at, _danger(at), i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))
	return found[_combat.rng.randi_range(0, 3)][0]


func _danger(at: Vector2) -> float:
	var out := 0.0
	for e: Dictionary in _combat.enemies.values():
		if e.state != _combat.State.DEFEATED:
			out += 60.0 / maxf(8.0, at.distance_to(e.pos))
	for h: Dictionary in _combat.brain.combat.hazards:
		if at.distance_to(h.pos) <= h.radius + 8.0:
			out += 10.0
	return out


## A cópia de papel engana quem está perto dela, no formato de _nearest_player.
## Chefes não se enganam.
func decoy_for(e: Dictionary) -> Dictionary:
	if e.def.behavior == "chefe":
		return {}
	for pid: String in _combat._players:
		var at: Vector2 = _combat._players[pid].decoy
		if at != NEVER and e.pos.distance_to(at) <= float(rules().decoy_sight):
			return {"id": pid, "pos": at, "distance": e.pos.distance_to(at), "decoy": true}
	return {}


# --- Rede


static func pack(p: Dictionary) -> Array:
	return [p.next_hand, p.stance, p.stance_on, p.paper, p.decoy, p.far]


static func unpack(n: Array) -> Dictionary:
	return {"next_hand": n[0], "stance": n[1], "stance_on": n[2], "paper": n[3], "decoy": n[4], "far": n[5]}


func _sheet(pid: String) -> Dictionary:
	return _combat._character().sheet(pid)


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
