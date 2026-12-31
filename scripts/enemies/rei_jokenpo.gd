class_name ReiJokenpo
extends RefCounted
## Módulo 06 — o Rei do Jokenpô (docs/design/INIMIGOS.md). A cada rodada ele tira
## uma mão e vira outra coisa, sem repetir a anterior:
##   pedra    Calçamento (fileiras de rocha) e Meteoro (o punho cai do céu).
##   tesoura  Picote (cortes que atravessam a sala) e Retalho (corta tudo em volta).
##            Corta Geral: três cortes que tomam a sala e só a esquiva salva; depois ele
##            cai em cima do jogador e risca o chão.
##   papel    Dobradura (quatro cópias, só uma com sombra) e Revoada (aviõezinhos).
## Com 25% da vida, Tirou os Três: tudo de uma vez, e depois fica sem fôlego.
## A mão que ganha da dele, tirada pelo Jô, quebra a forma na hora.
## Todo golpe avisa antes e cansa o Rei depois. Só o host decide; os números ficam em
## balance.json, em `rei_jokenpo`. Vão pela rede `hand` (a mão da rodada, ou "tres") e
## `pose` (o que o corpo mostra).

const TYPE := "rei_jokenpo"
const SKILLS := {"pedra": ["calcamento", "meteoro"], "tesoura": ["picote", "retalho", "geral"], "papel": ["dobradura", "revoada"]}
const NAMES := {"calcamento": "Calçamento!", "meteoro": "Meteoro!", "picote": "Picote!", "retalho": "Retalho!", "geral": "Corta Geral!",
	"dobradura": "Dobradura!", "revoada": "Revoada!", "tres": "Tirou os Três!"}
const PLANE := "aviao"     # tiro desenhado como aviãozinho
const FOLD_TELL := 0.38
## A esquiva vale contra o Corta Geral se estiver valendo em algum momento entre estes
## segundos antes e depois do corte: a folga cobre o toque na tela e o atraso da rede.
const DODGE_EARLY := 0.1
const DODGE_LATE := 0.12

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func blank() -> Dictionary:
	return {"hand": "", "pose": ""}


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", TYPE)


static func is_king(e: Dictionary) -> bool:
	return e.type == TYPE


static func is_copy(e: Dictionary) -> bool:
	return e.type == TYPE and e.fades > 0.0


## A luta inteira dele passa por aqui. false enquanto ainda não viu ninguém.
func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	if not is_king(e):
		return false
	if e.fades > 0.0:
		_tick_copy(e, foe)
		return true
	if not e.has("king"):
		if not sees:
			return false
		e["king"] = {"act": "", "time": 0.0, "end": 0.0, "queue": [], "round": 0.0, "last": "", "turn": 0, "tres": -1}
		_joken(e)
		return true
	_judge(e)
	if e.state == _module.State.STUNNED:
		if e.timer <= 0.0:
			_module._set_state(e, _module.State.CHASE)
		return true
	if foe.is_empty() or foe.has("decoy"):
		foe = _module._nearest_player(e.pos)
	if foe.is_empty():
		e.pose = ""
		return true
	var k: Dictionary = e.king
	k.round -= dt
	k.time += dt
	while not k.queue.is_empty() and float(k.queue[0][0]) <= k.time:
		_step(e, foe, k.queue.pop_front())
	if k.act != "":
		if k.time >= k.end:
			_rest(e)
		return true
	if e.open_left > 0.0:
		e.pose = "cansado"
		return true
	e.pose = ""
	if _wants_three(e):
		_begin(e, foe, "tres")
	elif k.round <= 0.0:
		_joken(e)
	else:
		_walk(e, foe, dt)
		if e.cooldown <= 0.0 and _module.director.allows_special():
			_begin(e, foe, _pick(e))
	return true


func _pace() -> float:
	return _module.difficulty().windup


## A regra pode mudar com a dificuldade: {"cerveja": 2, ...} ou um número só.
func _num(value: Variant) -> float:
	return float((value as Dictionary).get(_module.difficulty().id, value.chicletinho)) if value is Dictionary else float(value)


# --- Jokenpô


func _act(e: Dictionary, act: String, seconds: float, queue: Array, state: int) -> void:
	e.king.merge({"act": act, "time": 0.0, "end": seconds, "queue": queue}, true)
	_module._set_state(e, state, seconds)
	e.attack = act


## Jo, ken, pô: a mão nova aparece no fim. A anterior nunca volta em seguida.
func _joken(e: Dictionary) -> void:
	var left := Jokenpo.HANDS.filter(func(h: String) -> bool: return h != e.king.last)
	var hand: String = left[_module.rng.randi_range(0, left.size() - 1)]
	e.hand = ""
	e.pose = "joken"
	_drop_copies(e)
	_act(e, "joken", float(rules().joken_s), [[float(rules().joken_s) * 0.7, "mao", hand]], _module.State.CHASE)
	_module.notice(e.pos + Vector2(0, -20), "Jo... ken...")


func _wants_three(e: Dictionary) -> bool:
	var k: Dictionary = e.king
	if e.hp > e.max_hp * float(rules().three_at):
		return false
	return k.tres < 0 or k.turn - k.tres >= int(rules().three_every)


func _pick(e: Dictionary) -> String:
	var two: Array = SKILLS[e.hand]
	e.king.turn += 1
	return two[int(e.king.turn) % two.size()]


## Pedra quebra Tesoura, Tesoura corta Papel, Papel embrulha Pedra: só a forma de um
## jogador vale, não a postura.
func struck(e: Dictionary, pid: String) -> void:
	if not is_king(e) or e.hp <= 0:
		return
	if is_copy(e):
		return
	if e.has("king") and e.king.act == "dobradura":
		_found(e)
	var p: Dictionary = _module.player(pid)
	var hand := Jokenpo.form(p) if not p.is_empty() else ""
	if hand == "" or not e.has("king") or e.get("hand", "") == "" or Jokenpo.BEATS[hand] != e.hand:
		return
	_module.notice(e.pos + Vector2(0, -24), "Quebrou!")
	_module.events.append({"type": "jo", "fx": "quebrou", "hand": e.hand, "pos": e.pos, "player": pid})
	clear(e)
	e.hand = ""
	e.king.merge({"act": "", "queue": [], "round": 0.0}, true)
	_module._set_state(e, _module.State.CHASE)
	_module.bosses.tire(e, float(rules().break_s))


## O que ainda não caiu some junto com a forma.
func clear(e: Dictionary) -> void:
	_drop_copies(e)
	var hazards: EnemyCombat = _module.brain.combat
	if e.has("king"):
		e.king.erase("sweep")
		e.king.erase("fall")
	hazards.hazards = hazards.hazards.filter(func(h: Dictionary) -> bool: return h.get("king", "") != e.id)


## O golpe acabou: ele cansa, e quem lutava parte para cima.
func _rest(e: Dictionary) -> void:
	var act: String = e.king.act
	e.king.act = ""
	e.pose = ""
	_drop_copies(e)
	_module._set_state(e, _module.State.CHASE)
	e.cooldown = _num(rules().pause_s)
	if act == "joken":
		e.cooldown = 0.6
		return
	if act == "tres":
		e.king.tres = e.king.turn
		e.hand = ""
		e.king.round = 0.0
	var tired := float(rules().tired_s.get(act, 0.0))
	if tired > 0.0:
		_module.bosses.tire(e, tired)


func _walk(e: Dictionary, foe: Dictionary, dt: float) -> void:
	var dir: Vector2 = e.pos.direction_to(foe.pos)
	e.dir = dir
	e.target = foe.id
	var pace := float(rules().speed.get(e.hand, 30))
	var gap: float = foe.distance
	var keep := float(rules().keep.get(e.hand, 40))
	if absf(gap - keep) < 6.0 or e.held > 0.0:
		return
	e.pos = _world().slide(e.pos, dir * (1.0 if gap > keep else -0.7) * pace * (0.6 if e.slow > 0.0 else 1.0) * dt)


# --- Golpes


func _begin(e: Dictionary, foe: Dictionary, act: String) -> void:
	e.dir = e.pos.direction_to(foe.pos)
	var pace := _pace()
	var queue: Array = []
	var end := 1.0
	var s: Dictionary = rules()[act]
	match act:
		"calcamento":
			for i in int(_num(s.times)):
				queue.append([0.35 + i * float(s.every) * pace, "fileiras", i])
			end = 0.35 + (int(_num(s.times)) - 1) * float(s.every) * pace + float(s.warn) * pace + 0.7
		"meteoro":
			for i in int(_num(s.times)):
				queue.append([0.3 + i * float(s.every) * pace, "meteoro", i])
			end = 0.3 + (int(_num(s.times)) - 1) * float(s.every) * pace + float(s.warn) * pace + 0.3
		"picote":
			for i in int(_num(s.times)):
				queue.append([0.3 + i * float(s.every) * pace, "corte", i])
			end = 0.3 + (int(_num(s.times)) - 1) * float(s.every) * pace + float(s.warn) * pace + 0.4
		"retalho":
			queue = [[0.35, "chega", 0], [0.6, "teia", 0]]
			end = 0.6 + float(s.warn) * pace + 0.3
		"geral":
			var warn := maxf(0.9, float(s.warn) * pace)
			var every := _dodge_gap(float(s.every))
			for i in int(s.times):
				queue.append([0.7 + i * every, "geral", i])
			var after := 0.7 + (int(s.times) - 1) * every + warn + float(s.breath)
			queue.append([after, "some", 0])
			after += float(s.land)
			queue.append([after, "cai", 0])
			for i in int(s.volleys):
				queue.append([after + 0.25 + i * float(s.volley_every), "estrela", i])
			end = after + 0.25 + (int(s.volleys) - 1) * float(s.volley_every) + maxf(0.6, float(s.star_warn) * pace) + 0.5
			_cage(e, after)
		"dobradura":
			queue = [[0.4, "copias", 0]]
			for i in int(s.volleys):
				queue.append([1.6 - FOLD_TELL + i * float(s.every), "atira", 0])
			end = float(s.seconds)
		"revoada":
			for i in int(_num(s.times)):
				queue.append([0.3 + i * float(s.every) * pace, "avisa", i])
				queue.append([0.3 + i * float(s.every) * pace + float(s.warn) * pace, "voa", i])
			end = 0.3 + int(_num(s.times)) * float(s.every) * pace + 0.6
		"tres":
			_drop_copies(e)
			e.hand = "tres"
			queue = [[1.0, "meteoro", 0], [1.9, "meteoro", 1], [3.4, "corte", 0], [3.8, "corte", 1], [4.2, "corte", 2], [5.6, "roda", 0], [6.7, "roda", 1]]
			end = 8.0
	e.pose = "prepara"
	_module.notice(e.pos + Vector2(0, -20), NAMES[act])
	_act(e, act, end, queue, _module.State.PREPARE)


func _step(e: Dictionary, foe: Dictionary, step: Array) -> void:
	var i: int = step[2] if step[2] is int else 0
	if step[1] != "mao":
		e.dir = e.pos.direction_to(foe.pos)
	match step[1]:
		"mao":
			e.hand = step[2]
			e.king.last = step[2]
			e.king.round = float(rules().round_s)
			_module.notice(e.pos + Vector2(0, -20), "Pô! " + str(step[2]).capitalize() + "!")
			_module.events.append({"type": "jo", "fx": "rei_mao", "hand": step[2], "pos": e.pos, "player": ""})
		"fileiras":
			_rows(e, i)
		"meteoro":
			var s: Dictionary = rules().meteoro
			for target: Vector2 in _targets(foe):
				_drop(e, "meteoro", target, float(s.radius), float(s.warn) * _pace(), float(s.mult))
		"corte":
			_cut(e, foe, i)
		"chega":
			var jump: Vector2 = (foe.pos - e.pos).limit_length(float(rules().retalho.jump))
			_module.events.append({"type": "puff", "pos": e.pos})
			e.pos = _world().slide(e.pos, jump * maxf(0.0, 1.0 - 26.0 / maxf(26.0, jump.length())))
		"teia":
			e.pose = "preso"
			_drop(e, "retalho", e.pos, float(rules().retalho.radius), float(rules().retalho.warn) * _pace(), float(rules().retalho.mult))
			return
		"geral":
			e.pose = "prepara"
			_sweep(e, foe, i)
			return
		"some":  # a sombra segue o jogador e para um instante antes da queda
			var s: Dictionary = rules().geral
			_module.events.append({"type": "puff", "pos": e.pos})
			_drop(e, "vulto", foe.pos, 16.0, float(s.land), 0.0, 0.1)
			e.king["fall"] = _module.brain.combat.hazards.back()
			e.king.fall.merge({"follow": foe.id, "stop": float(s.land_stop)})
		"cai":
			_module.events.append({"type": "puff", "pos": e.pos})
			e.pos = e.king.fall.pos  # chão onde o jogador estava, sempre livre
			e.king.erase("fall")
		"estrela":
			_star(e, foe, i)
		"copias":
			_fold(e)
		"atira":
			for one: Dictionary in _copies(e) + [e]:
				_plane(e, one.pos, one.pos.direction_to(foe.pos), float(rules().dobradura.mult), 230.0, FOLD_TELL)
		"avisa":
			_lanes(e, i)
		"voa":
			_fly(e, i)
		"roda":
			_wheel(e, foe, i)
	if step[1] not in ["mao", "avisa", "copias"]:
		e.pose = "golpe"


## Um golpe em cada jogador de pé, começando pelo alvo.
func _targets(foe: Dictionary) -> Array:
	var out: Array = [foe.pos]
	for pid: String in _module.bosses.standing():
		var at: Vector2 = _world().actor(pid).position
		if at.distance_to(foe.pos) > 40.0:
			out.append(at)
	return out


func _drop(e: Dictionary, kind: String, pos: Vector2, radius: float, delay: float, mult: float, left := 0.6, way := Vector2.ZERO) -> void:
	var h: Dictionary = _module.brain.combat._hazard(kind, pos, radius, delay, left, _module._enemy_damage(e) * mult, e)
	h["king"] = e.id
	if way != Vector2.ZERO:
		h["way"] = way
	_module.brain.combat.hazards.append(h)


## Rocha saindo do chão em raios; a segunda vez sai nos vãos da primeira.
func _rows(e: Dictionary, turn: int) -> void:
	var s: Dictionary = rules().calcamento
	var lines := int(s.lines)
	for n in lines:
		var dir: Vector2 = e.dir.rotated(TAU * (n + 0.5 * (turn % 2)) / lines)
		for i in int(s.length):
			var spot: Vector2 = e.pos + dir * (22.0 + float(s.step) * i)
			if not _world().map.has_sight(e.pos, spot):
				break
			_drop(e, "rocha", spot, float(s.radius), float(s.warn) * _pace() + i * 0.05, float(s.mult))


## Um corte que atravessa a sala inteira. Os pares passam pelo alvo; os ímpares, por
## um ponto qualquer perto dele.
func _cut(e: Dictionary, foe: Dictionary, turn: int) -> void:
	var s: Dictionary = rules().picote
	var targets := _targets(foe)
	var at: Vector2 = targets[turn % targets.size()]
	if turn % 2 == 1:
		at += Vector2.from_angle(_module.rng.randf() * TAU) * 34.0
	var way := Vector2.from_angle(_module.rng.randf_range(0.25, 1.1) + (PI / 2.0 if turn % 2 == 1 else 0.0))
	var ends: Array = []
	for side: float in [-1.0, 1.0]:
		var length := 0.0
		while length < 260.0 and _world().map.has_sight(at, at + way * side * (length + 8.0)):
			length += 8.0
		ends.append(at + way * side * length)
	_drop(e, "corte", (ends[0] + ends[1]) / 2.0, float(s.width), float(s.warn) * _pace(), float(s.mult), 0.5, (ends[1] - ends[0]) / 2.0)


## Intervalo entre dois cortes gigantes: sempre maior que a recarga da esquiva mais
## lenta entre os jogadores de pé, com folga.
func _dodge_gap(least: float) -> float:
	for pid: String in _module.bosses.standing():
		least = maxf(least, _world().DODGE_COOLDOWN * float(_world().actor(pid).get("dodge_wait", 1.0)) + 0.4)
	return least


## Fios vermelhos nas quatro paredes: a sala fechou. A porta já está trancada na luta.
func _cage(e: Dictionary, seconds: float) -> void:
	var area := _floor(e)
	for side: Array in [[Vector2(0.5, 0.0), Vector2(area.size.x / 2.0, 0)], [Vector2(0.5, 1.0), Vector2(-area.size.x / 2.0, 0)],
			[Vector2(0.0, 0.5), Vector2(0, -area.size.y / 2.0)], [Vector2(1.0, 0.5), Vector2(0, area.size.y / 2.0)]]:
		_drop(e, "cerca", area.position + area.size * side[0], 6.0, seconds, 0.0, 0.05, side[1])


func _floor(e: Dictionary) -> Rect2:
	var area := _area(e)
	return Rect2(Vector2(area.position) * VillageMap.TILE, Vector2(area.size) * VillageMap.TILE)


## Um corte do tamanho da sala, passando pelo alvo. Ninguém escapa andando: quem decide
## é `_judge`. A direção muda a cada vez.
func _sweep(e: Dictionary, foe: Dictionary, turn: int) -> void:
	var s: Dictionary = rules().geral
	var way := Vector2.from_angle([-0.5, 0.5, 0.0][turn % 3] + _module.rng.randf_range(-0.12, 0.12))
	_drop(e, "geral", foe.pos, float(s.radius), maxf(0.9, float(s.warn) * _pace()), 0.0, 0.5, way * 210.0)
	e.king["sweep"] = {"mark": _module.brain.combat.hazards.back(), "safe": {}, "damage": _module._enemy_damage(e) * float(s.mult)}
	if turn == 0:
		for pid: String in _module.bosses.standing():
			_module.notice(_world().actor(pid).position + Vector2(0, -16), "Esquiva!")


func _judge(e: Dictionary) -> void:
	if not e.king.has("sweep"):
		return
	var sweep: Dictionary = e.king.sweep
	var h: Dictionary = sweep.mark
	if h.delay > DODGE_EARLY:
		return
	var inside := _floor(e).grow(VillageMap.TILE)
	var there: Array = _module.bosses.standing().filter(func(pid: String) -> bool: return inside.has_point(_world().actor(pid).position))
	for pid: String in there:
		if _world().is_dodging(pid) and not sweep.safe.has(pid):
			sweep.safe[pid] = true
			_module._hurt_player(pid, e.level, sweep.damage, "", {})  # conta a esquiva, e a perfeita
	if h.delay > 0.0:
		return
	e.pose = "golpe"
	if h.span - h.left < DODGE_LATE:
		return
	e.king.erase("sweep")
	for pid: String in there:
		if not sweep.safe.has(pid) and _module.brain.combat._can_hit(pid):
			_module._hurt_player(pid, e.level, sweep.damage, "", {})


## Riscos que saem dele em estrela; a segunda vez nasce onde o jogador está. Entre dois
## riscos é seguro.
func _star(e: Dictionary, foe: Dictionary, turn: int) -> void:
	var s: Dictionary = rules().geral
	var at: Vector2 = e.pos if turn == 0 else foe.pos
	var lines := int(_num(s.lines))
	var tilt: float = _module.rng.randf() * PI
	for i in lines:
		var way := Vector2.from_angle(tilt + PI * i / lines) * float(s.reach)
		_drop(e, "corte", at, float(s.width), maxf(0.6, float(s.star_warn) * _pace()), float(s.mult), 0.5, way)


## Cópias em volta do meio da sala. O verdadeiro é o único com sombra (KingArt).
func _fold(e: Dictionary) -> void:
	var s: Dictionary = rules().dobradura
	var center := VillageMap.center_of(_area(e).get_center())
	var spots: Array = []
	var turn: float = _module.rng.randf() * TAU
	for i in int(s.count) + 1:
		spots.append(_world().slide(center, Vector2.from_angle(turn + TAU * i / (int(s.count) + 1)) * Vector2(80, 50)))
	var mine: int = _module.rng.randi_range(0, spots.size() - 1)
	_module.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": e.pos, "player": ""})
	e.pos = spots.pop_at(mine)
	for spot: Vector2 in spots:
		var copy: Dictionary = _module.enemies[_module.spawn_enemy(TYPE, spot, e.level)]
		copy.merge({"max_hp": 1, "hp": 1, "fades": float(s.seconds) + 1.0, "hand": "papel", "pose": "", "maker": e.id}, true)
		_module._set_state(copy, _module.State.CHASE)
		_module.join_room(copy.id, e.id)
	for at: Vector2 in spots + [e.pos]:
		_module.events.append({"type": "jo", "fx": "refaz", "hand": "papel", "pos": at, "player": ""})


func _copies(e: Dictionary) -> Array:
	return _module.enemies.values().filter(func(o: Dictionary) -> bool:
		return is_copy(o) and o.get("maker", "") == e.id and o.state != _module.State.DEFEATED)


func _tick_copy(e: Dictionary, foe: Dictionary) -> void:
	if not foe.is_empty():
		e.dir = e.pos.direction_to(foe.pos)


## Bateu numa cópia: ela explode em folhas que cortam.
func fell(e: Dictionary) -> void:
	if not is_copy(e):
		return
	var s: Dictionary = rules().dobradura
	_module.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": e.pos, "player": ""})
	for i in int(s.leaves):
		_plane(e, e.pos, Vector2.from_angle(TAU * i / int(s.leaves)), float(s.mult), 90.0)


## Achou o verdadeiro: as cópias caem e ele fica aberto.
func _found(e: Dictionary) -> void:
	_module.notice(e.pos + Vector2(0, -24), "Achou!")
	e.king.queue = []
	e.king.end = 0.0


func _drop_copies(e: Dictionary) -> void:
	for copy: Dictionary in _copies(e):
		_module.events.append({"type": "jo", "fx": "folhas", "hand": "papel", "pos": copy.pos, "player": ""})
		_module.elites.vanish(copy)


func _plane(e: Dictionary, pos: Vector2, dir: Vector2, mult: float, left := 230.0, warning := 0.0) -> void:
	_module.shots.append({"pos": pos, "vel": dir * float(rules().plane_speed), "left": left, "flown": 0.0, "hold": warning + _module.shot_hold(pos),
		"owner": "", "weapon": {"id": PLANE}, "damage": _module._enemy_damage(e) * mult, "element": "", "level": e.level, "ailment": ""})


func _area(e: Dictionary) -> Rect2i:
	var room: Dictionary = _module.room_of(e.id)
	return room.rect.grow(-1) if not room.is_empty() else Rect2i(VillageMap.cell_of(e.pos) - Vector2i(6, 4), Vector2i(13, 9))


## Filas de aviõezinhos de um lado ao outro, com um vão que muda a cada vez.
func _lanes(e: Dictionary, turn: int) -> void:
	var area := _area(e)
	var rows := area.size.y
	var gap: int = _module.rng.randi_range(0, rows - 2)
	if turn > 0 and absi(gap - int(e.king.get("gap", 0))) < 2:
		gap = (int(e.king.gap) + 3) % maxi(1, rows - 1)
	e.king["gap"] = gap
	var warn := float(rules().revoada.warn) * _pace()
	for row in rows:
		if row == gap or row == gap + 1:
			continue
		var middle := Vector2(area.position.x + area.size.x / 2.0, area.position.y + row + 0.5) * VillageMap.TILE
		_drop(e, "fila", middle, 6.0, warn, 0.0, 0.05, Vector2(area.size.x * VillageMap.TILE / 2.0, 0))


func _fly(e: Dictionary, turn: int) -> void:
	var area := _area(e)
	var right := turn % 2 == 0
	for row in area.size.y:
		if row == int(e.king.gap) or row == int(e.king.gap) + 1:
			continue
		var x := area.position.x + 0.5 if right else area.end.x - 0.5
		var at := Vector2(x, area.position.y + row + 0.5) * VillageMap.TILE
		_plane(e, at, Vector2.RIGHT if right else Vector2.LEFT, float(rules().revoada.mult), area.size.x * VillageMap.TILE)


## No Tirou os Três, os aviões abrem em roda, com vãos na direção de cada jogador.
func _wheel(e: Dictionary, foe: Dictionary, turn: int) -> void:
	var s: Dictionary = rules().tres
	for i in int(s.planes):
		var dir := Vector2.from_angle(TAU * i / int(s.planes) + turn * 0.2)
		if absf(dir.angle_to(e.pos.direction_to(foe.pos).rotated(0.5 if turn == 0 else -0.5))) > float(s.gap):
			_plane(e, e.pos, dir, float(s.mult))


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
