class_name Olorff
extends RefCounted
## Módulo 06 — Comandante Olorff, primeiro chefe de Igarasselva, e Orlof, o Verdadeiro,
## a bebida que usava a armadura (docs/design/INIMIGOS.md). Cada golpe é uma lista de
## passos [pose, segundos]; a pose vai pela rede em `pose` e o andamento dela sai de
## `timer` e `span`, então o desenho e o dano contam o mesmo tempo.
##   bote      quatro saltos; a sombra persegue, o ritmo muda e o último é curto.
##   saideira  desce, sobe, desce, finta e giro, colado no jogador.
##   rolha     voa no jato da garrafa entre cinco pontos; o rastro pega fogo azul.
##   guarda    quatro estátuas tomam a frente; ele só abre quando todas caírem.
##   dose, mesa, rodada   os três do Orlof. Tiro passa por ele, menos depois de cada um.
## Só o host decide; os números ficam em balance.json, em `olorff`.

const TYPE := "olorff"
const STATUE := "estatua_olorff"
const HALL := "salao_olorff"
const FIRE := "ol_fogo"
const NAMES := {"bote": "Bote do Comandante", "saideira": "Mais Uma, Saideira!", "rolha": "Rolha Estourada",
	"guarda": "Guarda de Pedra", "dose": "Dose Dupla", "mesa": "Por Baixo da Mesa", "rodada": "Rodada por Minha Conta"}
const FIRST := ["bote", "saideira", "rolha"]
const SECOND := ["dose", "mesa", "rodada"]
const FLAT := 0.55      # os golpes no chão são vistos de cima, achatados
const TAIL := 0.2       # o que sobra de um corte depois de acertar
const BESIDE := 38.0    # distância de quem ele corta
const REACH := 62.0     # distância de quem o Orlof soca
const SPILL := Vector2(17, 13)  # da estátua até a poça
const SLEEP := ["desperta", "quebra"]
const COMEBACK := ["vazio", "escurece", "nasce", "titulo", "promessa"]                      # a volta dele, com duas garrafas
const THEFT := ["toc", "porta", "oi", "nega", "show", "abraco", "risca", "nome", "festa", "minha", "sai"]  # o Entrosa rouba a luta
const CHANGE := ["fala", "abre", "despeja", "gota", "inverte", "ergue", "urro"]
## Pedestais do salão, em pixels a partir do canto da sala: meio e pés de cada estátua.
const PEDESTALS := [Vector2(48, 76), Vector2(144, 76), Vector2(384, 76), Vector2(480, 76),
	Vector2(48, 156), Vector2(144, 156), Vector2(384, 156), Vector2(480, 156),
	Vector2(48, 236), Vector2(144, 236), Vector2(384, 236), Vector2(480, 236)]

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", TYPE)


static func is_one(e: Dictionary) -> bool:
	return e.get("type", "") == TYPE


static func is_statue(e: Dictionary) -> bool:
	return e.get("type", "") == STATUE


## Quanto do passo atual já foi, de 0 a 1.
static func part(e: Dictionary) -> float:
	return clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)


## Ângulo dos braços na Rodada, em graus. O dano e o desenho usam a mesma conta.
static func swing_angle(k: float) -> float:
	return 200.0 + 1180.0 * pow(k, 1.5)


## Corpo denso: aberto depois de um golpe pesado, quando os tiros pegam.
static func dense(e: Dictionary) -> bool:
	return is_one(e) and e.get("raged", false) and str(e.get("pose", "")).begins_with("denso")


static func liquid(e: Dictionary) -> bool:
	return is_one(e) and e.get("raged", false)


## Na revanche ele luta com duas garrafas, e a luta não termina com ele.
static func twin(e: Dictionary) -> bool:
	return is_one(e) and at_rematch()


static func at_rematch() -> bool:
	var map: Variant = ModuleRegistry.get_module("world").map
	return map is DungeonMap and str(map.definition().get("hall", "")) == "festa"


## Em que passo do roubo ele está, ou "" fora dele.
static func theft(e: Dictionary) -> String:
	return e.pose if is_one(e) and e.get("attack", "") == "roubo" else ""


# --- O que chega nele


## Nada pega: acordando, virando bebida, no alto do salto ou atrás das estátuas.
func untouchable(e: Dictionary) -> bool:
	if is_statue(e):
		return e.pose in ["desce", "sobe_terra"]
	if not is_one(e):
		return false
	if not e.has("ol") and e.pose == "" and not e.raged and _module._map is DungeonMap and _module._map.expedition == HALL:
		return true  # ainda nem abriu os olhos
	var k := part(e)
	return e.pose in SLEEP or e.pose in CHANGE or e.pose in COMEBACK or theft(e) != "" or (not e.has("ol") and at_rematch()) or e.pose in ["ordem", "ajoelha"] or (e.pose == "voa" and k > 0.12 and k < 0.9)


## O tiro atravessa o corpo de bebida. Dentro do domínio de um jogador, tudo acerta.
func lets_through(e: Dictionary, shot: Dictionary) -> bool:
	if not liquid(e) or dense(e) or _module.domain.active(shot.owner):
		return false
	var struck: Dictionary = shot.get_or_add("struck", {})
	struck[e.id] = true
	_module.events.append({"type": "jo", "fx": "ol_furo", "hand": e.id, "pos": Vector2(-3.0 if shot.vel.x > 0.0 else 3.0, clampf(shot.pos.y - e.pos.y - 8.0, -52.0, -18.0)), "player": shot.owner})
	if shot.element == "gelo" and e.get("cold", 0.0) <= 0.0:
		e["cold"] = 6.0
		_module.events.append({"type": "jo", "fx": "ol_gelo", "hand": e.id, "pos": e.pos, "player": shot.owner})
	return true


## O comandante não cai: com um fio de vida ele abre a última dose.
func spares(e: Dictionary) -> bool:
	return is_one(e) and not e.raged


func struck(e: Dictionary) -> void:
	if twin(e):
		if e.has("ol") and e.ol.act != "roubo" and e.hp <= e.max_hp * float(rules().revanche.until):
			_steal(e)
		return
	if spares(e) and e.has("ol") and e.hp <= 1 and e.ol.act != "dose_final":
		_change(e)


# --- A vez dele


func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	if is_statue(e):
		_guard(e, foe, dt)
		return true
	if not is_one(e):
		return false
	if not e.has("ol"):
		if not sees:
			return false
		e["ol"] = {"act": "", "steps": [], "bag": [], "last": "", "since": 0, "mark": {}, "hit": {}, "from": e.pos, "legs": []}
		var map := _module._map as DungeonMap
		if map != null and map.expedition == HALL:  # no campo de treino ele já chega acordado
			_play(e, "acorda", [["desperta", 1.5], ["quebra", 2.6]])
		elif at_rematch():
			_come_back(e)
	e["cold"] = maxf(0.0, e.get("cold", 0.0) - dt)
	if e.raged:
		e.merge({"slow": 0.0, "held": 0.0}, true)  # bebida não se segura
	if e.state == _module.State.STUNNED:
		if e.timer > 0.0:
			return true
		e.ol.act = ""
		_module._set_state(e, _module.State.CHASE)
	if foe.is_empty() or foe.has("decoy"):
		foe = _module._nearest_player(e.pos)
	var o: Dictionary = e.ol
	if foe.is_empty():
		if o.act not in ["", "acorda", "dose_final", "guarda", "revanche", "roubo"]:
			o.act = ""
			e.pose = ""
			_module._set_state(e, _module.State.CHASE)
		if o.act == "":
			return true
		foe = {"id": "", "pos": e.pos + e.dir * 40.0, "distance": 40.0}
	if o.act != "":
		_during(e, foe, dt)
		if e.timer <= 0.0 and o.act != "":
			_next(e, foe)
		return true
	if e.open_left > 0.0:
		return true
	e.pose = ""
	_face(e, foe.pos)
	_walk(e, foe.pos, float(rules().speed[int(e.raged)]), BESIDE if not e.raged else REACH, dt)
	e.target = foe.id
	if e.cooldown <= 0.0 and _module.director.allows_special():
		_begin(e, foe, _pick(e))
	return true


func _pick(e: Dictionary) -> String:
	var o: Dictionary = e.ol
	if not e.raged and not twin(e) and e.hp <= e.max_hp * float(rules().guarda.at) and o.since <= 0:
		o.since = int(rules().guarda.every)
		return "guarda"
	o.since -= 1
	if o.bag.is_empty():
		o.bag = (SECOND if e.raged else FIRST).filter(func(act: String) -> bool: return act != o.last)
	var act: String = o.bag[_module.rng.randi_range(0, o.bag.size() - 1)]
	o.bag.erase(act)
	o.last = act
	return act


func _begin(e: Dictionary, foe: Dictionary, act: String) -> void:
	var s: Dictionary = rules()[act]
	var pace: float = _module.difficulty().windup
	var steps: Array = []
	match act:
		"bote":
			for i in s.air.size():
				steps += [["agacha", float(s.crouch[i])], ["voa", float(s.air[i]) * pace], ["crava", 0.24]]
		"saideira":
			var cut := float(s.warn) * pace + TAIL
			steps = [["corre", float(s.dash)], ["corta_desce", cut], ["corta_sobe", cut], ["corta_desce", cut],
				["finta", float(s.feint) * pace], ["giro", float(s.spin)]]
		"rolha":
			steps = [["agita", float(s.shake) * pace]]
			for i in int(s.legs):
				steps.append(["jato", float(s.leg)])
			steps.append(["crava", 0.6])
		"guarda":
			steps = [["ordem", 0.6], ["ajoelha", 60.0]]
		"dose":
			steps = [["chega", 0.45], ["soco1", float(s.warn) * pace + 0.25], ["soco2", float(s.warn) * pace * 0.9 + 0.25],
				["ergue_punhos", float(s.raise) * pace], ["martelo", 0.18]]
		"mesa":
			steps = [["derrete", 0.4], ["poca", float(s.chase[0])], ["mira", float(s.warn[0]) * pace], ["gancho", 0.6],
				["afunda", 0.28], ["poca", float(s.chase[1])], ["mira", float(s.warn[1]) * pace], ["gancho", 0.6]]
		"rodada":
			steps = [["abre_bracos", float(s.warn) * pace], ["rodada", float(s.seconds)], ["para", 0.25]]
	_module.notice(e.pos + Vector2(0, 26), NAMES[act])
	_face(e, foe.pos)
	e.ol.merge({"mark": {}, "hit": {}, "from": e.pos, "n": -1}, true)
	_play(e, act, steps)
	_enter(e, foe)


func _play(e: Dictionary, act: String, steps: Array) -> void:
	e.ol.act = act
	e.ol.steps = steps
	e.attack = act
	_step(e)


func _step(e: Dictionary) -> void:
	var step: Array = e.ol.steps.pop_front()
	e.pose = step[0]
	_module._set_state(e, _module.State.PREPARE, step[1])


func _next(e: Dictionary, foe: Dictionary) -> void:
	var late: float = e.timer
	_leave(e, foe)
	if e.ol.act == "":
		return
	if e.ol.steps.is_empty():
		_end(e)
		return
	_step(e)
	e.timer += maxf(late, -0.1)
	_enter(e, foe)


## Começo de um passo.
func _enter(e: Dictionary, foe: Dictionary) -> void:
	var o: Dictionary = e.ol
	var s: Dictionary = rules().get(o.act, {})
	match e.pose:
		"agacha":
			_face(e, foe.pos)
		"voa":
			o.n += 1
			o.from = e.pos
			e.side = 0 if o.n < s.air.size() - 1 else 1  # o último é um pulo curto
			e.hand = str(o.n)
			o.mark = _drop(e, "ol_bote", foe.pos, float(s.radius), e.timer, 0.3, float(s.mult))
			o.mark.merge({"follow": foe.id, "stop": e.span * (0.2 if e.side == 0 else 0.45)})
			_shout("ol_salto", e.pos)
		"crava":
			if o.act == "rolha":
				_shout("ol_bote", e.pos)
				_shout("ol_fogo", e.pos)
		"corre":
			_face(e, foe.pos)
			_shout("ol_salto", e.pos)
		"corta_desce", "corta_sobe":
			o.mark = _drop(e, "ol_corte", e.pos, float(s.radius), e.timer - TAIL, 0.16, float(s.mult))
			o.mark["way"] = Vector2(float(s.half), 0)
			_aim_cut(e, foe)
		"finta":
			_drop(e, "ol_giro", e.pos, float(s.wide), e.timer + 0.08, 0.5, float(s.spin_mult))
		"giro":
			_shout("ol_giro", e.pos)
		"agita":
			_plan(e, foe, s)
			_shout("ol_agita", e.pos)
		"jato":
			o.n += 1
			o.from = o.legs[o.n]
			_face(e, o.legs[o.n + 1])
			_shout("ol_poc" if o.n == 0 else "ol_jato", e.pos)
		"ordem":
			_shout("ol_ordem", e.pos)
		"soco1", "soco2":
			o.mark = _drop(e, "ol_soco", foe.pos, float(s.radius), e.timer - 0.25, 0.25, float(s.mult))
		"ergue_punhos":
			o.mark = _drop(e, "ol_martelo", e.pos + Vector2(signf(e.dir.x) * 20.0, 6), float(s.slam), e.timer, 0.4, float(s.slam_mult))
		"poca":
			o.n += 1
			_shout("ol_poca", e.pos)
		"mira":
			_drop(e, "ol_gancho", e.pos, float(s.radius), e.timer, 0.35, float(s.mult))
		"rodada":
			o.hit = {}
			_shout("ol_giro", e.pos)
		"fala":
			_shout("ol_fala", e.pos)
		"abre":
			_shout("ol_poc", e.pos)
		"despeja":
			_shout("ol_despeja", e.pos)
		"gota":
			_shout("ol_gota", e.pos)
		"inverte":
			e.raged = true
			_shout("ol_inverte", e.pos)
		"ergue":
			e.pos = _world().slide(e.pos, SPILL * Vector2(1.0 if e.dir.x >= 0.0 else -1.0, 1.0))
			_shout("ol_ergue", e.pos)
		"urro":
			_shout("ol_urro", e.pos)
		"escurece", "titulo":
			_shout("ol_inverte" if e.pose == "escurece" else "ol_bote", e.pos)
	if o.act == "roubo":
		_scene(e)


func _leave(e: Dictionary, _foe: Dictionary) -> void:
	match e.pose:
		"quebra":
			e.cooldown = 0.5
		"ordem":
			_raise(e)
		"voa", "jato":
			e.pos = _off_stone(e.pos)


func _during(e: Dictionary, foe: Dictionary, dt: float) -> void:
	var o: Dictionary = e.ol
	var s: Dictionary = rules().get(o.act, {})
	var k := part(e)
	match e.pose:
		"quebra":
			_face(e, foe.pos)
		"voa":
			var goal: Vector2 = o.mark.pos
			var side := 1.0 if goal.x >= o.from.x else -1.0
			e.dir = Vector2(side, 0)
			e.pos = _inside(o.from.lerp(goal - Vector2(side * 17.0, 0), smoothstep(0.0, 1.0, minf(1.0, k * 1.25))))
		"corre":
			_glue(e, foe, BESIDE, 260.0, dt)
		"corta_desce", "corta_sobe":
			if k < float(s.track):
				_glue(e, foe, BESIDE, 230.0, dt)
				_aim_cut(e, foe)
		"jato":
			if o.n >= 0:
				e.pos = o.legs[o.n].lerp(o.legs[o.n + 1], k)
		"ajoelha":
			if _statues(e).is_empty():
				_open(e, float(s.open_s), "aberto")
				_shout("ol_sem_escudo", e.pos)
		"chega":
			_glue(e, foe, REACH, 240.0, dt)
		"soco1", "soco2":
			if k < float(s.track):
				_glue(e, foe, REACH, 150.0, dt)
				o.mark.pos = _reach(e, foe.pos)
				e.spot = o.mark.pos
		"poca":
			var stray: Vector2 = foe.pos - e.pos
			e.pos = _world().slide(e.pos, stray.limit_length(float(s.speed[mini(o.n, 1)]) * dt))
		"rodada":
			_sweep(e, s, k, dt)
		"toc":
			e.pos = (o.from as Vector2).lerp(Entrosa.party_middle(), smoothstep(0.0, 0.6, k))
			if o.n < 3 and k > [0.12, 0.34, 0.56][o.n]:
				o.n += 1
				_shout("en_toc", Entrosa.party_middle() + Entrosa.DOOR)
		"porta":
			var guest := _thief()
			if not guest.is_empty():
				guest.pos = Entrosa.party_middle() + Entrosa.DOOR + Vector2(26.0 * smoothstep(0.0, 1.0, k), 0)
		"abraco", "sai":
			_stroll(e, k)
		"urro":
			e.hp = maxi(int(e.hp), roundi(e.max_hp * clampf((k - 0.1) / 0.5, 0.0, 1.0)))


func _end(e: Dictionary) -> void:
	var act: String = e.ol.act
	match act:
		"saideira": _open(e, float(rules().saideira.open_s), "cansado")
		"dose": _open(e, float(rules().dose.open_s), "denso_martelo")
		"mesa": _open(e, float(rules().mesa.open_s), "denso_gancho")
		"rodada": _open(e, float(rules().rodada.open_s), "denso_rodada")
		"dose_final":
			e.hp = e.max_hp
			e.cooldown = 0.8
			e.ol.bag = []
			_module.shots.assign(_module.shots.filter(func(shot: Dictionary) -> bool: return shot.owner != ""))
			_rest(e)
		"revanche":
			_rest(e)
			e.cooldown = 0.4
		"roubo":
			_module.friend.take_over(_thief())
			_module.elites.vanish(e)
		_:
			e.cooldown = float(rules().pause_s)
			_rest(e)


func _rest(e: Dictionary) -> void:
	e.ol.act = ""
	e.attack = ""
	e.pose = ""
	_module._set_state(e, _module.State.CHASE)


func _open(e: Dictionary, seconds: float, pose: String) -> void:
	_rest(e)
	e.pose = pose
	_module._set_state(e, _module.State.RECOVERY, seconds)
	_module.bosses.tire(e, seconds)
	e.cooldown += float(rules().pause_s) * 0.5
	if e.raged:
		_shout("ol_denso", e.pos)


# --- Movimento e perigos


func _world() -> GameModule:
	return _module._world()


func _shout(fx: String, pos: Vector2) -> void:
	_module.events.append({"type": "jo", "fx": fx, "hand": "", "pos": pos, "player": ""})


func _face(e: Dictionary, at: Vector2) -> void:
	if absf(at.x - e.pos.x) > 2.0:
		e.dir = Vector2(signf(at.x - e.pos.x), 0)


func _walk(e: Dictionary, goal: Vector2, speed: float, keep: float, dt: float) -> void:
	var gap: Vector2 = goal - e.pos
	if gap.length() > keep:
		e.pos = _world().slide(e.pos, gap.normalized() * speed * dt * (0.5 if e.slow > 0.0 else 1.0))


## Fica ao lado do jogador, na mesma altura, do lado em que já estava.
func _glue(e: Dictionary, foe: Dictionary, apart: float, speed: float, dt: float) -> void:
	_face(e, foe.pos)
	var goal: Vector2 = foe.pos - Vector2(e.dir.x * apart, 0)
	if not _module._map.is_free(VillageMap.cell_of(goal)):
		goal = foe.pos + Vector2(e.dir.x * apart, 0)
	e.pos = _world().slide(e.pos, (goal - e.pos).limit_length(speed * dt))


## Um salto passa por cima de tudo, mas cai no chão da sala.
func _inside(at: Vector2) -> Vector2:
	var room: Dictionary = _module.room_of(_boss_id())
	if room.is_empty():
		return at
	var box := Rect2(Vector2(room.rect.position) * 16.0, Vector2(room.rect.size) * 16.0).grow_individual(-20, -14, -20, -8)
	return at.clamp(box.position, box.end)


## Ninguém pousa em cima de um pedestal: desce para a frente dele.
func _off_stone(at: Vector2) -> Vector2:
	var cell := VillageMap.cell_of(at)
	return at if _module._map.is_free(cell) else Vector2(at.x, (cell.y + 1) * 16.0 + 6.0)


func _boss_id() -> String:
	for e: Dictionary in _module.enemies.values():
		if is_one(e) and e.state != _module.State.DEFEATED:
			return e.id
	return ""


func _reach(e: Dictionary, at: Vector2) -> Vector2:
	var gap: Vector2 = at - e.pos
	return e.pos + Vector2(clampf(gap.x, -72.0, 72.0), clampf(gap.y, -26.0, 14.0))


func _aim_cut(e: Dictionary, foe: Dictionary) -> void:
	e.ol.mark.pos = e.pos + Vector2(e.dir.x * 34.0, clampf(foe.pos.y - e.pos.y, -8.0, 8.0))


func _drop(e: Dictionary, kind: String, pos: Vector2, radius: float, delay: float, left: float, mult: float) -> Dictionary:
	var h: Dictionary = _module.brain.combat._hazard(kind, pos, radius, maxf(0.05, delay), left, _module._enemy_damage(e) * mult, e)
	h["king"] = e.id
	h["flat"] = FLAT
	_module.brain.combat.hazards.append(h)
	return h


## Cinco trechos: o primeiro passa pelo jogador, os outros cruzam a sala perto dele.
func _plan(e: Dictionary, foe: Dictionary, s: Dictionary) -> void:
	var legs: Array = [e.pos]
	for i in int(s.legs):
		var last: Vector2 = legs[-1]
		var by: Vector2 = foe.pos + Vector2.from_angle(_module.rng.randf() * TAU) * (0.0 if i % 2 == 0 else 34.0)
		var way := last.direction_to(by) if last.distance_to(by) > 4.0 else Vector2.from_angle(_module.rng.randf() * TAU)
		var goal := _inside(last + way * maxf(float(s.least), last.distance_to(by) + 46.0))
		if goal.distance_to(last) < 60.0:
			goal = _inside(last - way * float(s.least))
		legs.append(goal)
	e.ol.legs = legs
	var begin: float = e.timer
	var burn: float = begin + int(s.legs) * float(s.leg) + 0.3
	for i in int(s.legs):
		var line := _drop(e, "ol_jato", (legs[i] + legs[i + 1]) / 2.0, float(s.radius), begin + (i + 0.5) * float(s.leg), burn - begin - (i + 0.5) * float(s.leg), float(s.mult))
		line["way"] = (legs[i + 1] - legs[i]) / 2.0
		line["ailment"] = ""
		var fire := _drop(e, FIRE, line.pos, float(s.fire), burn, float(s.fire_s), float(s.fire_mult))
		fire["way"] = line.way


## Os braços varrem a sala; colado nele não pega.
func _sweep(e: Dictionary, s: Dictionary, k: float, dt: float) -> void:
	var before := swing_angle(maxf(0.0, k - dt / e.span))
	var now := swing_angle(k)
	var hit: Dictionary = e.ol.hit
	for pid: String in _module._players:
		hit[pid] = maxf(0.0, hit.get(pid, 0.0) - dt)
		var gap: Vector2 = (_world().actor(pid).get("position", Vector2.INF) - e.pos) / Vector2(1.0, 0.45)
		if hit[pid] > 0.0 or k < 0.08 or gap.length() < float(s.safe) or gap.length() > float(s.reach) or not _module.brain.combat._can_hit(pid):
			continue
		var at := fposmod(rad_to_deg(gap.angle()) - before + 12.0, 180.0)
		if at <= now - before + 24.0:
			hit[pid] = 0.7
			_module.brain.combat._hurt(pid, e.level, _module._enemy_damage(e) * float(s.mult), e.def.element, {})


# --- Guarda de Pedra


func _statues(e: Dictionary) -> Array:
	return _module.enemies.values().filter(func(o: Dictionary) -> bool:
		return is_statue(o) and o.state != _module.State.DEFEATED and o.id != e.id)


## As quatro mais perto saem dos pedestais. No domínio de um jogador não há salão em
## volta, e elas sobem do chão.
func _raise(e: Dictionary) -> void:
	var room: Dictionary = _module.room_of(e.id)
	if room.is_empty():
		return
	var used: Array = _module.enemies.values().filter(is_statue).map(func(o: Dictionary) -> String: return o.hand)
	var corner := Vector2(room.rect.position) * 16.0
	var slots: Array = range(PEDESTALS.size()).filter(func(i: int) -> bool: return str(i) not in used)
	slots.sort_custom(func(a: int, b: int) -> bool:
		return e.pos.distance_squared_to(corner + PEDESTALS[a]) < e.pos.distance_squared_to(corner + PEDESTALS[b]))
	var owner: String = _module.domain.owner
	var buried: bool = owner != "" and owner != _module.domain.boss_id and _module.domain.active(owner)
	for i in 4:
		var spot := _inside(e.pos + [Vector2(-34, -4), Vector2(34, -4), Vector2(-21, 19), Vector2(21, 19)][i])
		var one: Dictionary = _module.enemies[_module.spawn_enemy(STATUE, spot, e.level)]
		_module.join_room(one.id, e.id)
		one.hand = str(slots[i]) if i < slots.size() else "x"
		one.dir = Vector2(-1 if i % 2 == 0 else 1, 0)
		one["ol"] = {"mark": {}}
		one.pose = "sobe_terra" if buried else "desce"
		_module._set_state(one, _module.State.SPAWN, (0.8 if buried else 0.5) + i * 0.12)
		_shout("ol_pedra", spot)


func _guard(e: Dictionary, foe: Dictionary, dt: float) -> void:
	if not e.has("ol"):
		e["ol"] = {"mark": {}}
	var s: Dictionary = rules().guarda
	if e.state == _module.State.STUNNED and e.timer > 0.0:
		return
	if foe.is_empty():
		foe = _module._nearest_player(e.pos)
	match e.pose:
		"desce", "sobe_terra":
			if e.timer <= 0.0:
				e.pose = "pedra"
				_module._set_state(e, _module.State.SPAWN, float(s.wake))
		"pedra":
			if e.timer <= 0.0:
				_shout("ol_pedra", e.pos)
				e.pose = "anda"
				e.cooldown = float(s.first) + (hash(e.id) % 10) * 0.12
				_module._set_state(e, _module.State.CHASE)
		"corta":
			if e.timer <= 0.0:
				e.pose = "anda"
				e.cooldown = float(s.pause)
				_module._set_state(e, _module.State.CHASE)
		_:
			e.pose = "anda"
			if e.state == _module.State.STUNNED:
				_module._set_state(e, _module.State.CHASE)
			if foe.is_empty():
				return
			_face(e, foe.pos)
			var goal: Vector2 = foe.pos - Vector2(e.dir.x * 32.0, 0)
			e.pos = _world().slide(e.pos, (goal - e.pos).limit_length(float(e.def.speed) * dt))
			if e.cooldown <= 0.0 and absf(foe.pos.x - e.pos.x) < 48.0 and absf(foe.pos.y - e.pos.y) < 20.0 and _module.director.allows_special():
				e.pose = "corta"
				var warn: float = float(s.warn) * _module.difficulty().windup
				_module._set_state(e, _module.State.PREPARE, warn + TAIL)
				var h := _drop(e, "ol_corte", e.pos + Vector2(e.dir.x * 34.0, 0), 15.0, warn, 0.16, 1.0)
				h["way"] = Vector2(20, 0)


# --- A última dose


func _change(e: Dictionary) -> void:
	for one: Dictionary in _statues(e):
		_module.elites.vanish(one)
	_module.brain.combat.hazards.assign(_module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return not h.has("king")))
	_module.shots.assign(_module.shots.filter(func(shot: Dictionary) -> bool: return shot.owner != ""))
	if _module.domain.owner != "":
		_module.domain.stop()  # o mundo dele toma o lugar de qualquer outro
	e.open_left = 0.0
	e.mood = ""
	e.merge({"slow": 0.0, "held": 0.0, "blind": 0.0, "weak": 0.0, "flash": 0.0}, true)
	e.wounds.clear()
	e.pos = _off_stone(_inside(e.pos))
	_play(e, "dose_final", [["fala", 1.6], ["abre", 0.8], ["despeja", 2.6], ["gota", 0.6], ["inverte", 1.2], ["ergue", 2.2], ["urro", 2.7]])
	_enter(e, {"id": "", "pos": e.pos})


# --- A revanche, e o roubo dela


## A sala comum escurece, e ele nasce no meio com duas garrafas. Quem já viu a cena, nesta
## partida ou numa vitória, vê a versão curta.
func _come_back(e: Dictionary) -> void:
	e.pos = Entrosa.party_middle()
	_play(e, "revanche", _timed(rules().revanche.back, COMEBACK))
	_enter(e, {"id": "", "pos": e.pos})


func _timed(times: Array, names: Array) -> Array:
	var quick: bool = _module.seen_theft or _module._players.keys().any(func(pid: String) -> bool:
		return ModuleRegistry.get_module("quests").expeditions_done(pid, (_module._map as DungeonMap).expedition) > 0)
	var steps: Array = []
	for i in names.size():
		steps.append([names[i], float(times[i]) * (float(rules().revanche.quick) if quick else 1.0)])
	return steps


## Batem na porta: a luta para, e ele não apanha mais.
func _steal(e: Dictionary) -> void:
	_module.brain.combat.hazards.assign(_module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.get("king", "") != e.id))
	_module.shots.assign(_module.shots.filter(func(shot: Dictionary) -> bool: return shot.owner != ""))
	if _module.domain.owner != "":
		_module.domain.stop()  # a cena é na sala, não no domínio de alguém
	e.open_left = 0.0
	e.mood = ""
	e.merge({"slow": 0.0, "held": 0.0, "blind": 0.0, "weak": 0.0, "flash": 0.0}, true)
	e.wounds.clear()
	e.ol.from = e.pos
	_play(e, "roubo", _timed(rules().revanche.theft, THEFT))
	_module.seen_theft = true
	_enter(e, {"id": "", "pos": e.pos})


func _thief() -> Dictionary:
	for one: Dictionary in _module.enemies.values():
		if Entrosa.is_one(one) and one.state != _module.State.DEFEATED:
			return one
	return {}


## O que muda em cada passo do roubo. O Entrosa só obedece à cena até ela acabar.
func _scene(e: Dictionary) -> void:
	var middle := Entrosa.party_middle()
	var guest := _thief()
	match e.pose:
		"toc":
			e.dir = Vector2.LEFT
			e.ol.n = 0
		"porta":
			guest = _module.enemies[_module.spawn_enemy(Entrosa.TYPE, middle + Entrosa.DOOR, e.level)]
			guest["guest"] = true
			guest.rank = "chefe"
			_module.join_room(guest.id, e.id)
			_shout("en_porta", guest.pos)
		"risca":
			_shout("en_risca", e.pos)
		"nome":
			_shout("en_risca", e.pos)
		"festa":
			_shout("en_festa", e.pos)
	if guest.is_empty():
		return
	guest.dir = Vector2.RIGHT
	guest.pose = {"porta": "entra", "oi": "chama", "nega": "convida", "show": "chama", "abraco": "corre", "risca": "abraco", "nome": "abraco"}.get(e.pose, "danca")
	_module._set_state(guest, _module.State.PREPARE, e.span)
	guest.attack = "convite"


## O Olorff vai para o meio enquanto batem; depois sai para o lado, e o Entrosa fica com a pista.
func _stroll(e: Dictionary, k: float) -> void:
	var middle := Entrosa.party_middle()
	var guest := _thief()
	var beside := middle + Vector2(-17, 3)
	if e.pose == "abraco":
		if not guest.is_empty():
			guest.pos = (middle + Entrosa.DOOR + Vector2(26, 0)).lerp(beside, minf(1.0, k * 1.1))
		return
	e.dir = Vector2.RIGHT if k < 0.8 else Vector2.LEFT
	e.pos = middle.lerp(middle + Entrosa.SULK, smoothstep(0.0, 0.8, k))
	if not guest.is_empty():
		guest.pos = beside.lerp(middle, smoothstep(0.1, 0.6, k))
