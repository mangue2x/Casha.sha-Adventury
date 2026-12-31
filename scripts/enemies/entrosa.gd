class_name Entrosa
extends RefCounted
## Módulo 06 — o Entrosa, último chefe de Igarasselva (docs/design/INIMIGOS.md). Ele só
## quer ser amigo. Seis golpes, sorteados sem repetir até sair o último:
##   pedido    Solicitação de Amizade: aceitar cura, mas ele gruda; recusar faz ele chorar.
##   time      Sou do Seu Time!: vira aliado, e só a garrafada mirada no jogador acerta ele.
##   toca      Toca Aqui!: atacar na hora em que a mão chega joga ele longe.
##   junto     Tamo Junto e Segura Que Vem: preso pela pulseira; puxe ele para a poça.
##   empresta  Me Empresta Aí?: usa a arma do jogador, que volta depois de uns socos.
##   rodinha   Selfie da Rodinha: a roda fecha, e a saída é a brecha, antes do flash.
## Só o host decide; os números ficam em balance.json, em `entrosa`. Vão pela rede `hand`
## (o amigo da vez) e `pose` (o que o corpo mostra e o que ele fala).

const TYPE := "entrosa"
const ACTS := ["pedido", "time", "toca", "junto", "empresta", "rodinha"]
const NAMES := {"pedido": "Solicitação de Amizade!", "time": "Sou do Seu Time!", "toca": "Toca Aqui!",
	"junto": "Tamo Junto!", "empresta": "Me Empresta Aí?", "rodinha": "Selfie da Rodinha!"}
const PUDDLE := "vomito"
const DOOR := Vector2(-206, -12)   # por onde ele entra, a partir do meio da pista
const SULK := Vector2(100, 12)   # onde o Olorff fica emburrado
const FLAT := 0.62   # a roda é vista de cima, achatada
const WALL := 9.0    # meia espessura da roda

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", TYPE)


static func is_one(e: Dictionary) -> bool:
	return e.get("type", "") == TYPE


## A luta inteira dele passa por aqui. false enquanto ainda não viu ninguém.
func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	if not is_one(e):
		return false
	if e.has("guest"):  # a cena do roubo manda nele
		return true
	if not e.has("bro"):
		if not sees:
			return false
		e["bro"] = {"act": "", "time": 0.0, "end": 0.0, "queue": [], "bag": [], "last": "", "mark": {}, "hits": 0, "sour": ""}
		e.cooldown = 1.0
		_module._set_state(e, _module.State.CHASE)
	if e.state == _module.State.STUNNED:
		if e.timer <= 0.0:
			_module._set_state(e, _module.State.CHASE)
		return true
	if foe.is_empty() or foe.has("decoy"):
		foe = _module._nearest_player(e.pos)
	var b: Dictionary = e.bro
	if foe.is_empty():
		if b.act != "":
			_rest(e, 0.0)
		return true
	if b.act != "":
		_play(e, foe, dt)
		return true
	if e.open_left > 0.0:
		e.pose = b.sour
		return true
	e.pose = ""
	_walk(e, foe.pos, float(e.def.speed), 34.0, dt)
	e.target = foe.id
	if e.cooldown <= 0.0 and _module.director.allows_special():
		_begin(e, foe, _pick(e, foe.id))
	return true


## Cada golpe sai uma vez antes de algum voltar.
func _pick(e: Dictionary, pid: String) -> String:
	var b: Dictionary = e.bro
	if b.bag.is_empty():
		b.bag = ACTS.filter(func(act: String) -> bool: return act != b.last)
	var fits: Array = b.bag.filter(func(act: String) -> bool: return act != "empresta" or _can_borrow(pid))
	if fits.is_empty():
		fits = ["toca"]
	var act: String = fits[_module.rng.randi_range(0, fits.size() - 1)]
	b.bag.erase(act)
	b.last = act
	return act


## Punho não se empresta, nem a arma que vem de um poder.
func _can_borrow(pid: String) -> bool:
	return _module.held(pid).get("def_id", "punhos") != "punhos" and not _module.has_sword(pid) \
		and not Jokenpo.owns(_module._character().sheet(pid))


## Ninguém bate em quem acabou de chegar.
func untouchable(e: Dictionary) -> bool:
	return is_one(e) and e.has("guest")


## A cena acabou: a luta agora é dele.
func take_over(e: Dictionary) -> void:
	if e.is_empty():
		return
	e.erase("guest")
	e.pose = ""
	e.attack = ""
	e.cooldown = 1.2
	_module._set_state(e, _module.State.CHASE)


## Na festa dele, a tela mostra o pedido e a regra de cada golpe.
func at_party() -> bool:
	var map: Variant = _world().map
	return map is DungeonMap and str(map.definition().get("hall", "")) == "festa"


static func party_middle() -> Vector2:
	return Vector2(DungeonMap.PARTY.position) * 16.0 + DungeonMap.PARTY_MIDDLE


func _pace() -> float:
	return _module.difficulty().windup


func _begin(e: Dictionary, foe: Dictionary, act: String) -> void:
	var s: Dictionary = rules()[act]
	var pace := _pace()
	var queue: Array = []
	var end := 1.0
	e.hand = foe.id
	e.dir = e.pos.direction_to(foe.pos)
	e.pose = "chama"
	match act:
		"pedido":
			queue = [[0.3, "botoes", 0], [0.3 + float(s.wait), "resposta", 0]]
			end = 0.3 + float(s.wait) + float(s.cling) + float(s.warn) * pace + 0.1
		"time":
			for i in int(s.times):
				queue.append([0.8 + i * float(s.every), "mira", i])
				queue.append([0.8 + i * float(s.every) + float(s.warn) * pace, "cai", i])
			end = 0.8 + (int(s.times) - 1) * float(s.every) + float(s.warn) * pace + 0.5
		"toca":
			queue = [[0.3, "mao", 0]]
			end = 0.3 + float(s.warn) * pace + 0.5
		"junto":
			var spray := float(s.sick) + 0.5
			queue = [[0.5, "enjoo", 0]]
			for i in int(s.jets):
				queue.append([spray + float(s.spray) * i / int(s.jets), "jato", i])
			queue.append([spray + float(s.spray) + 0.5, "zerado", 0])
			end = spray + float(s.spray) + 0.5 + float(s.pull)
		"empresta":
			queue = [[float(s.ask), "pega", 0]]
			var at := float(s.ask) + 0.9
			while at < float(s.ask) + float(s.seconds) - 0.8:
				queue.append([at, "giro", 0])
				at += float(s.every)
			end = float(s.ask) + float(s.seconds)
		"rodinha":
			queue = [[0.3, "roda", 0], [0.3 + float(s.wait) * pace, "flash", 0]]
			end = 0.3 + float(s.wait) * pace + 0.5
	if not at_party():  # lá a faixa já diz
		_module.notice(e.pos + Vector2(0, 24), NAMES[act])  # em cima fica o balão
	e.bro.merge({"act": act, "time": 0.0, "end": end, "queue": queue, "mark": {}, "hits": 0, "early": {}}, true)
	_module._set_state(e, _module.State.PREPARE, end)
	e.attack = act


func _play(e: Dictionary, foe: Dictionary, dt: float) -> void:
	var b: Dictionary = e.bro
	b.time += dt
	while b.act != "" and not b.queue.is_empty() and float(b.queue[0][0]) <= b.time:
		_step(e, foe, b.queue.pop_front())
	match b.act:
		"pedido": _cling(e, dt)
		"time": _walk(e, _at(e.hand, foe.pos), float(rules().time.speed), 22.0, dt)
		"toca": _high_five(e)
		"junto": _rope(e, dt)
		"empresta":
			if e.pose == "danca":
				_walk(e, _at(e.hand, foe.pos), float(rules().empresta.speed), 14.0, dt)
				for h: Dictionary in _module.brain.combat.hazards:
					if h.kind == "giro" and h.get("king", "") == e.id and h.delay > 0.0:
						h.pos = e.pos  # o giro vai com ele
		"rodinha": _close_in(e)
	if b.act != "" and b.time >= b.end:
		_rest(e, float(rules().tired_s[b.act]))


func _step(e: Dictionary, foe: Dictionary, step: Array) -> void:
	var s: Dictionary = rules()[e.bro.act]
	match step[1]:
		"botoes":
			e.bro.mark = {}
			var center := _at(e.hand, foe.pos)
			if at_party():
				center = party_middle() + Vector2(0, 14)  # os dois botões ficam na pista
			for side: String in ["aceitar", "recusar"]:
				var spot: Vector2 = _world().slide(center, Vector2(-float(s.apart) if side == "aceitar" else float(s.apart), 0))
				if spot.distance_to(center) < float(s.radius) + 14.0:  # parede: o botão sobe ou desce
					spot = _world().slide(center, Vector2(0, -float(s.apart)))
					if spot.distance_to(center) < float(s.radius) + 14.0:
						spot = _world().slide(center, Vector2(0, float(s.apart)))
				e.bro.mark[side] = spot
				_drop(e, side, spot, float(s.radius), float(s.wait), 0.0)
		"resposta":
			_answer(e)
		"mira":
			e.pose = "aliado"
			e.bro.mark = _drop(e, "garrafada", _at(e.hand, foe.pos), float(s.radius), float(s.warn) * _pace(), float(s.mult))
			e.bro.mark.merge({"follow": e.hand, "stop": float(s.stop), "flat": FLAT})
		"cai":
			if _reach(e.pos - e.bro.mark.pos) <= float(s.radius) + 4.0:
				_betrayed(e)
		"mao":
			e.pose = "toca"
			e.bro.mark = _drop(e, "maozona", _at(e.hand, foe.pos), float(s.radius), float(s.warn) * _pace(), float(s.mult))
			e.bro.mark.merge({"follow": e.hand, "stop": float(s.stop), "flat": FLAT})
		"enjoo":
			e.pose = "enjoo"
		"jato":
			_spray(e, foe, step[2])
		"zerado":
			e.pose = "zerado"
		"pega":
			if not _can_borrow(e.hand):
				e.bro.end = 0.0
				return
			e.pose = "danca"
			_module.events.append({"type": "jo", "fx": "parte", "hand": "", "pos": _at(e.hand, foe.pos), "player": e.hand})
		"giro":
			_drop(e, "giro", e.pos, float(s.radius), float(s.warn) * _pace(), float(s.mult))["flat"] = FLAT
		"roda":
			_circle(e)
		"flash":
			_flash(e)


## O golpe acabou: ele larga tudo e fica aberto por um tempo.
func _rest(e: Dictionary, tired: float, sour := "triste") -> void:
	var b: Dictionary = e.bro
	b.act = ""
	b.queue = []
	b.sour = sour
	e.hand = ""
	e.pose = sour if tired > 0.0 else ""
	_module._set_state(e, _module.State.CHASE)
	e.cooldown = float(rules().pause_s) * (float(rules().hurry) if e.hp <= e.max_hp * float(rules().hurry_at) else 1.0)
	if tired > 0.0:
		_module.bosses.tire(e, tired)


func _walk(e: Dictionary, goal: Vector2, pace: float, keep: float, dt: float) -> void:
	if e.pos.distance_to(goal) > 2.0:
		e.dir = e.pos.direction_to(goal)
	if e.held <= 0.0 and e.pos.distance_to(goal) > keep:
		e.pos = _world().slide(e.pos, e.dir * minf(pace * (0.6 if e.slow > 0.0 else 1.0) * dt, e.pos.distance_to(goal) - keep))


func _at(pid: String, otherwise: Vector2) -> Vector2:
	return _world().actor(pid).get("position", otherwise)


func _up(pid: String) -> bool:
	return pid in _module.bosses.standing()


func _drop(e: Dictionary, kind: String, pos: Vector2, radius: float, delay: float, mult: float, left := 0.4, way := Vector2.ZERO) -> Dictionary:
	var h: Dictionary = _module.brain.combat._hazard(kind, pos, radius, delay, left, _module._enemy_damage(e) * mult, e)
	h["king"] = e.id
	if way != Vector2.ZERO:
		h["way"] = way
	_module.brain.combat.hazards.append(h)
	return h


## Tira do chão o que ainda não caiu.
func _lift(e: Dictionary, kinds: Array) -> void:
	var floor_: EnemyCombat = _module.brain.combat
	floor_.hazards = floor_.hazards.filter(func(h: Dictionary) -> bool: return h.get("king", "") != e.id or h.kind not in kinds)


# --- Solicitação de Amizade


func _answer(e: Dictionary) -> void:
	var s: Dictionary = rules().pedido
	var said := {"aceitar": [], "recusar": []}
	for pid: String in _module.bosses.standing():
		for side: String in said:
			if _module.touches(pid, e.bro.mark[side], float(s.radius)):
				said[side].append(pid)
	if not said.aceitar.is_empty():
		for pid: String in said.aceitar:
			_module.heal(pid, _module.player(pid).max_hp * float(s.heal_pct) / 100.0)
			_module.events.append({"type": "mend", "pos": _at(pid, e.pos), "amount": 1})
		e.hand = said.aceitar[0]
		e.pose = "grude"
	elif not said.recusar.is_empty():
		for i in int(s.tears):
			var way := Vector2.from_angle(TAU * i / int(s.tears))
			_module.shots.append({"pos": e.pos, "vel": way * float(s.tear_speed), "left": 200.0, "flown": 0.0, "hold": _module.shot_hold(e.pos), "owner": "",
				"weapon": {}, "damage": _module._enemy_damage(e) * float(s.tear_mult), "element": "agua", "level": e.level, "ailment": ""})
		_rest(e, float(s.cry_s), "chora")
		return
	else:
		e.pose = "vacuo"
	e.bro["hug"] = e.bro.time + float(s.cling)


## Grudado: atrapalha o passo do amigo e termina num abraço que esmaga.
func _cling(e: Dictionary, dt: float) -> void:
	if e.pose not in ["grude", "vacuo"]:
		return
	var s: Dictionary = rules().pedido
	var at := _at(e.hand, e.pos)
	if not _up(e.hand):
		_rest(e, float(rules().tired_s.pedido))
		return
	if e.bro.time < e.bro.hug:
		_walk(e, at, float(s.speed), 13.0, dt)
		if e.pose == "grude" and e.pos.distance_to(at) < 20.0:
			_module.player(e.hand).snare = maxf(_module.player(e.hand).snare, 0.15)
	elif e.bro.hug > 0.0:
		e.bro.hug = -1.0
		e.pose = "abraco"
		_drop(e, "abraco", e.pos, float(s.hug), float(s.warn) * _pace(), float(s.mult))["flat"] = FLAT


# --- Sou do Seu Time!


## Aliado não apanha de quem é do time dele.
func allied(e: Dictionary) -> bool:
	return is_one(e) and e.has("bro") and e.bro.act == "time" and e.pose == "aliado"


## A garrafada que mirava no jogador pegou nele. Nunca derruba: o fim é do jogador.
func _betrayed(e: Dictionary) -> void:
	var friend: String = e.hand
	var amount := mini(int(e.hp) - 1, maxi(1, roundi(e.max_hp * float(rules().time.hurt_pct) / 100.0)))
	_rest(e, float(rules().time.open_s), "traido")
	if amount > 0 and _up(friend):
		_module.domain_hit(e, friend, amount, "amizade")


# --- Toca Aqui!


## Quem ataca com a mão já em cima devolve o cumprimento. Bater sem parar não vale: um
## golpe pouco antes da hora queima a chance.
func _high_five(e: Dictionary) -> void:
	var h: Dictionary = e.bro.mark
	if h.is_empty() or h.delay <= 0.0:
		return
	var s: Dictionary = rules().toca
	for pid: String in _module.bosses.standing():
		var since: float = _module.player(pid).since_attack
		if h.delay > float(s.window):
			if since < 0.1 and h.delay <= float(s.window) + float(s.early):
				e.bro.early[pid] = true
			continue
		if since < 0.1 and not e.bro.early.has(pid) and _module.touches(pid, _module.brain.combat._nearest(h, pid), float(s.radius)):
			_lift(e, ["maozona"])
			_module.events.append({"type": "jo", "fx": "palma", "hand": "", "pos": h.pos, "player": pid})
			e.pos = _world().slide(e.pos, Vector2(-1.0 if e.pos.x < h.pos.x - 4.0 else 1.0, 0.3).normalized() * float(s.knock))
			_rest(e, float(s.open_s), "caido")
			return


# --- Tamo Junto e Segura Que Vem


func _rope(e: Dictionary, dt: float) -> void:
	var s: Dictionary = rules().junto
	if not _up(e.hand):
		_rest(e, float(rules().tired_s.junto))
		return
	var at := _at(e.hand, e.pos)
	var over: float = e.pos.distance_to(at) - float(s.rope)
	if e.pose != "zerado":
		if over > 0.0:
			_world().shove(e.hand, at.direction_to(e.pos) * minf(over, 160.0 * dt))
		return
	if over > 0.0:  # de barriga vazia, quem é puxado é ele
		e.pos = _world().slide(e.pos, e.pos.direction_to(at) * minf(over, 160.0 * dt))
	for h: Dictionary in _module.brain.combat.hazards:
		if h.kind == PUDDLE and h.get("king", "") == e.id and h.delay <= 0.0 and h.pos.distance_to(e.pos) < h.radius - 3.0:
			_module.events.append({"type": "slam", "pos": e.pos, "radius": 20.0, "element": ""})
			_rest(e, float(s.open_s), "caido")
			return


## O jato varre a sala em volta dele e deixa poças; começa de um lado do amigo e passa por ele.
func _spray(e: Dictionary, foe: Dictionary, i: int) -> void:
	var s: Dictionary = rules().junto
	e.pose = "vomita"
	if i == 0:
		e.bro["way"] = 1.0 if _module.rng.randf() < 0.5 else -1.0
		e.bro["from"] = e.pos.angle_to_point(_at(e.hand, foe.pos)) - deg_to_rad(float(s.sweep_deg)) * 0.35 * e.bro.way
	var dir := Vector2.from_angle(e.bro.from + e.bro.way * deg_to_rad(float(s.sweep_deg)) * i / maxf(1.0, int(s.jets) - 1))
	var length := 14.0
	while length < float(s.length) and _world().map.has_sight(e.pos, e.pos + dir * (length + 8.0)):
		length += 8.0
	e.dir = dir
	_drop(e, "jato", e.pos + dir * (length + 14.0) / 2.0, float(s.width), float(s.warn) * _pace(), float(s.mult), 0.25, dir * (length - 14.0) / 2.0 + dir)
	if length >= float(s.puddle_at):
		_drop(e, PUDDLE, e.pos + dir * minf(length, float(s.puddle_at)), float(s.puddle), float(s.warn) * _pace(), 0.0, float(s.puddle_s))


# --- Me Empresta Aí?


## Com quem está a arma deste jogador? Enquanto ele a usa, sobra o soco.
func borrows(pid: String) -> bool:
	for e: Dictionary in _module.enemies.values():
		if is_one(e) and e.attack == "empresta" and e.pose == "danca" and e.hand == pid and e.state != _module.State.DEFEATED:
			return true
	return false


## Cada acerto conta: no último, ele devolve.
func struck(e: Dictionary) -> void:
	if not is_one(e) or not e.has("bro") or e.bro.act != "empresta" or e.pose != "danca":
		return
	e.bro.hits += 1
	if e.bro.hits >= int(rules().empresta.hits):
		_lift(e, ["giro"])
		_rest(e, float(rules().empresta.open_s), "devolve")


# --- Selfie da Rodinha


func _circle(e: Dictionary) -> void:
	var s: Dictionary = rules().rodinha
	e.pose = "selfie"
	_module.events.append({"type": "puff", "pos": e.pos})
	var room: Dictionary = _module.room_of(e.id)
	if not room.is_empty():
		e.pos = party_middle() if at_party() else VillageMap.center_of(room.rect.get_center())
	for pid: String in _module.bosses.standing():  # todo mundo entra na foto
		var gap: Vector2 = _at(pid, e.pos) - e.pos
		if _reach(gap) > float(s.from) - WALL * 2.0:
			_world().place(pid, _world().slide(e.pos, gap.normalized() * 40.0))
	e.bro["from"] = _module.rng.randf() * TAU
	e.bro["way"] = 1.0 if _module.rng.randf() < 0.5 else -1.0
	var wait := float(s.wait) * _pace()
	e.bro.mark = _drop(e, "roda", e.pos, 1.0, wait, 0.0, 0.4, Vector2.from_angle(e.bro.from) * float(s.from))
	_drop(e, "flash", e.pos, float(s.to), wait, 0.0)


## Distância no chão achatado da roda.
static func _reach(gap: Vector2) -> float:
	return Vector2(gap.x, gap.y / FLAT).length()


## A roda fecha e gira; quem encosta é levado junto, menos na brecha.
func _close_in(e: Dictionary) -> void:
	var h: Dictionary = e.bro.mark
	if h.is_empty() or h.delay <= 0.0:
		return
	var s: Dictionary = rules().rodinha
	var part: float = 1.0 - h.delay / h.warn
	var ring := lerpf(float(s.from), float(s.to), part)
	var hole: float = e.bro.from + e.bro.way * part * float(s.turn)
	h.way = Vector2.from_angle(hole) * ring
	for pid: String in _module.bosses.standing():
		var gap: Vector2 = _at(pid, e.pos) - e.pos
		var far := _reach(gap)
		var angle := Vector2(gap.x, gap.y / FLAT).angle()
		if absf(far - ring) >= WALL or absf(angle_difference(angle, hole)) < float(s.gap):
			continue
		var goal := ring - WALL if far <= ring else ring + WALL
		_world().shove(pid, gap * (goal / maxf(1.0, far) - 1.0))


func _flash(e: Dictionary) -> void:
	var s: Dictionary = rules().rodinha
	var caught := false
	_module.events.append({"type": "jo", "fx": "foto", "hand": "", "pos": e.pos, "player": ""})
	for pid: String in _module.bosses.standing():
		if _reach(_at(pid, e.pos) - e.pos) <= float(s.to) + WALL:
			caught = true
			if not _world().is_dodging(pid):
				_module.player(pid).snare = maxf(_module.player(pid).snare, float(s.dazzle))
			_module._hurt_player(pid, e.level, _module._enemy_damage(e) * float(s.mult), "")
	if not caught:
		_rest(e, float(s.open_s), "cade")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
