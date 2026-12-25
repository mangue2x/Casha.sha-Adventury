extends RefCounted
## Peste Negra, o domínio do Ratão. Quatro ratos rodeiam o dono, levam os golpes por
## ele e atacam junto. O Poder vira um Rodízio: cada aperto traz o poder do próximo
## personagem, na versão do domínio dele. A Ratoeira, a Enxurrada e a Carroça saem do
## relógio. Quem decide sala, duração e disputa é scrap_domain.gd. Só o anfitrião
## simula; o que depende apenas do relógio cada aparelho calcula sozinho.
const Wild := preload("res://scripts/combat/wild.gd")
const Judgment := preload("res://scripts/combat/judgment.gd")
const Inferno := preload("res://scripts/combat/inferno.gd")
const Spirits := preload("res://scripts/combat/spirits.gd")

# Todos os números abaixo são provisórios.
const TURN := 10.0           # segundos entre um poder e o próximo
const TURNS := ["mendigo", "peludinho", "mariapolus", "taroba", "crianca", "clt"]
const BORROWED := 0.7        # força do que ele copia
const BORROWED_HITS := ["sucata", "matilha", "garra", "serafim", "giz"]
const LIGHT_AT := 4.0        # segundos dentro da vez de cada um
const SWORDS_AT := 5.0
const SWORDS_WARN := 1.0
const SACK_AT := [2.0, 8.0]

const RATS := 4
const RAT_BACK := 10.0       # um por vez
const RAT_SPEED := 170.0
const RUSH_SPEED := 280.0
const RUSH_TIME := 0.7
const RUSH_REACH := 170.0
const RING := Vector2(27, 14)
const SPIN := 2.0

const STAGE := 10.0          # segundos até a peste piorar
const WEAK := [0.1, 0.2, 0.3]  # defesa, velocidade e dano a menos
const DRAIN := 0.01          # da vida atual, por segundo
const CONTACT := 24.0
const CONTACT_PERIOD := 1.0
const BURST_REACH := 60.0
const BURST_MOST := 2

const TRAP_AT := [15.0, 45.0]
const TRAP_TIME := 10.0      # se ninguém acabar com o queijo, ela desarma assim mesmo
const TRAP_REACH := 74.0
const TRAP_SPEED := 95.0
const TRAP_SEAT := Vector2(56, 18)
const BITE_PERIOD := 1.0
const BITE := 0.04
const BOSS_BITE := 0.2       # um chefe sozinho fica preso no máximo cinco segundos
const SNAP := {"common": 0.1, "elite": 0.05, "chefe": 0.03}

const WAVE_AT := 30.0
const WAVE_TIME := 2.2       # de uma parede à outra
const WAVE := 0.06
const WAVE_BOSS := 0.02
const WAVE_STUN := 0.6

const CART_AT := 56.0        # chega antes, para acabar junto com o domínio
const CART_READY := 57.2
const CART_DONE := 59.6
const FLIGHT := 0.8
const GRAB_GAP := 0.3

const EFFECT_TIME := 0.7
const EFFECTS := ["contagio", "some", "estalo", "tremor", "luz"]
const OWN := ["rato", "peste", "ratoeira", "enxurrada", "carroca"]
const CLOCK_EPSILON := 0.0001

var turn := -1               # vez do Rodízio, sem voltar para zero
var age := TURN              # segundos desde o último aperto
var spots := PackedVector2Array()
var alive := 0               # um bit por rato
var back := 0.0              # tempo até o próximo rato voltar
var sick := {}               # criatura -> segundos com a peste
var trap := {}               # {pos, hp, left}
var wave := -1.0             # segundos da Enxurrada, ou -1
var grabs: Array = []        # {id, type, pos, at}: quem a Carroça puxa
var effects: Array = []      # {kind, pos, left}: seguem depois do fim do domínio
var _who := ""
var _heat := {}
var _contact := 0.0
var _prey := ""              # em quem os ratos avançam
var _rush := 0.0
var _bitten := 0
var _seats := {}             # criatura -> {place, wait, route}
var _caught := {}
var _last := 0.0
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func clear() -> void:
	_drop_power()
	turn = -1
	age = TURN
	spots.clear()
	alive = 0
	back = 0.0
	sick.clear()
	_heat.clear()
	trap = {}
	wave = -1.0
	grabs.clear()
	_seats.clear()
	_caught.clear()
	_prey = ""
	_rush = 0.0
	_last = 0.0
	_who = ""


func deploy(pid: String, pos: Vector2) -> void:
	clear()
	_who = pid
	var p: Dictionary = _combat.player(pid)
	p.pick = []
	if p.power != "":
		_combat._powers.finish(pid)
	_no_hangover(p)
	alive = (1 << RATS) - 1
	for i in RATS:
		spots.append(pos + _orbit(i, 0.0))


## O domínio acabou no meio de um poder copiado: ele sai junto.
func _drop_power() -> void:
	if turn < 0:
		return
	var p: Dictionary = _combat.player(_who)
	if not p.is_empty() and p.power != "":
		_combat._powers.finish(_who)
		_no_hangover(p)
	_end_turn()


## Fadiga e Ressaca não valem aqui: travariam o Rodízio.
func _no_hangover(p: Dictionary) -> void:
	p.after = ""
	p.after_left = 0.0
	p.after_better = false
	p.power_rest = maxf(0.0, TURN - age) if turn >= 0 else 0.0


func _end_turn() -> void:
	var domain = _combat.domain
	domain.bots.clear()
	domain.rain.clear()
	domain.wild.clear()
	domain.judgment.clear()
	domain.mother.clear()


# --- Rodízio


## O personagem copiado agora, ou "".
func copying() -> String:
	return TURNS[turn % TURNS.size()] if turn >= 0 and age < TURN else ""


## Quem vem no próximo aperto.
func next_up() -> String:
	return TURNS[(turn + 1) % TURNS.size()]


func press(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.down:
		return Intent.fail("down")
	if age < TURN:
		return Intent.fail("cooldown")
	if p.power != "":
		_combat._powers.finish(pid)
	_end_turn()
	turn += 1
	age = 0.0
	_no_hangover(p)
	var id := copying()
	var power: String = DataRegistry.get_def("lineages", id).power
	# Ele mesmo como fonte: um aliado que use o poder agora não troca a vez.
	var result: Dictionary = _combat._powers._begin(pid, power, pid, true)
	p.power_time = TURN
	p.power_left = TURN
	var pos: Vector2 = _combat._world().actor(pid).position
	var domain = _combat.domain
	match id:
		"mendigo":
			domain.call_bots(pos)
		"peludinho":
			p.shape = "lobisomem"
			domain.wild.deploy(pos)
			domain.wild.roar(_combat.domain.targets(domain.room))
		"mariapolus":
			domain.judgment.deploy(pos)
		"crianca":
			domain.mother.deploy()
	return result


func _juggle(before: float, dt: float, pid: String, live: Array) -> void:
	var domain = _combat.domain
	match copying():
		"mendigo":
			domain.scrap(dt, live)
		"peludinho":
			domain.wild.simulate(age, dt, pid, live)
		"mariapolus":
			domain.judgment.seraphs.simulate(dt, pid, live)
			if before < LIGHT_AT and age >= LIGHT_AT:
				for foe: Dictionary in live.filter(_up):
					_show("luz", foe.pos)
					_combat.domain_hit(foe, pid, ceili(foe.max_hp * Wild.share(foe, Judgment.JUDGE) * BORROWED), "trombeta")
		"taroba":
			if before < SWORDS_AT and age >= SWORDS_AT:
				for foe: Dictionary in live.filter(_up):
					domain.inferno.impacts.append({"pos": foe.pos, "kind": "espada", "left": Inferno.IMPACT_TIME})
					_combat.domain_hit(foe, pid, ceili(foe.max_hp * float(Inferno.rules(foe).sword) * BORROWED), "espada_infernal")
		"crianca":
			domain.mother.simulate(dt, pid, live, domain.room)
		"clt":
			for at: float in SACK_AT:
				if before < at and age >= at:
					domain.office.sack(pid, live)


# --- Ratos


static func _orbit(i: int, clock: float) -> Vector2:
	return Vector2.from_angle(TAU * i / RATS + clock * SPIN) * RING


func lives(i: int) -> bool:
	return alive & (1 << i) != 0


## O golpe ia no dono: um rato entra na frente e cai. Retorna false sem ratos.
func guard() -> bool:
	for i in RATS:
		if lives(i):
			alive &= ~(1 << i)
			_show("some", spots[i])
			if back <= 0.0:
				back = RAT_BACK
			return true
	return false


func _run_rats(clock: float, dt: float, pid: String, live: Array) -> void:
	var pos: Vector2 = _combat._world().actor(pid).position
	if back > 0.0:
		back -= dt
		if back <= 0.0:
			for i in RATS:
				if not lives(i):
					alive |= 1 << i
					spots[i] = pos
					_show("some", pos)
					break
			back = RAT_BACK if alive != (1 << RATS) - 1 else 0.0
	_rush -= dt
	if _rush <= 0.0:
		_prey = ""
		if _combat.player(pid).since_attack <= dt:
			_prey = _pick(pid, pos, live)
			_rush = RUSH_TIME
			_bitten = 0
	var foe: Dictionary = _combat.enemies.get(_prey, {})
	if foe.is_empty() or not _up(foe):
		_prey = ""
	for i in RATS:
		if not lives(i):
			continue
		var bite := _prey != "" and _bitten & (1 << i) == 0
		var goal: Vector2 = foe.pos if bite else pos + _orbit(i, clock)
		spots[i] = spots[i].move_toward(goal, (RUSH_SPEED if bite else RAT_SPEED) * dt)
		if bite and spots[i].distance_to(foe.pos) <= _combat._radius(foe) + 6.0:
			_bitten |= 1 << i
			infect(foe)
			_combat.strike(foe, pid, {"raw": Spirits.damage(int(_combat.domain.players[pid].level)) * 0.5, "crit": false,
				"element": "", "category": "rato", "push": Vector2.ZERO, "stun": 0.0})


## O inimigo que o dono está atacando: na direção do golpe e perto dele.
func _pick(pid: String, pos: Vector2, live: Array) -> String:
	var way: Vector2 = _combat.player(pid).attack_dir
	var best := ""
	var least := INF
	for foe: Dictionary in live.filter(_up):
		var away: float = pos.distance_to(foe.pos)
		if away > RUSH_REACH:
			continue
		var score := away * (1.5 - way.dot(pos.direction_to(foe.pos)))
		if score < least:
			least = score
			best = foe.id
	return best


# --- Peste


func infect(foe: Dictionary) -> void:
	if not sick.has(foe.id) and float(foe.get("fades", 0.0)) <= 0.0 and foe.def.behavior != Training.DUMMY:
		sick[foe.id] = 0.0


## 0 verde, 1 amarela e 2 vermelha; -1 sem a peste. Chefe para na amarela.
func stage(foe: Dictionary) -> int:
	if not sick.has(foe.id):
		return -1
	return mini(floori((sick[foe.id] + CLOCK_EPSILON) / STAGE), 1 if Wild.is_boss(foe) else 2)


func weak(foe: Dictionary) -> float:
	var now := stage(foe)
	return 0.0 if now < 0 else WEAK[now]


## Quem morre doente estoura e passa a peste para os vizinhos.
func defeated(foe: Dictionary, live: Array) -> void:
	if not sick.has(foe.id):
		return
	sick.erase(foe.id)
	if grabs.any(func(g: Dictionary) -> bool: return g.id == foe.id):
		return
	_show("contagio", foe.pos)
	var near := live.filter(func(other: Dictionary) -> bool:
		return _up(other) and other.id != foe.id and not sick.has(other.id) and other.pos.distance_to(foe.pos) <= BURST_REACH)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.pos.distance_squared_to(foe.pos) < b.pos.distance_squared_to(foe.pos))
	for other: Dictionary in near.slice(0, BURST_MOST):
		infect(other)


func _spread(dt: float, pid: String, live: Array) -> void:
	for id: String in sick.keys():
		var foe: Dictionary = _combat.enemies.get(id, {})
		if foe.is_empty() or not _up(foe):
			sick.erase(id)
			continue
		sick[id] += dt
		var heat: float = float(_heat.get(id, 0.0)) + foe.hp * DRAIN * dt
		_heat[id] = heat - floorf(heat)
		_combat.domain_hit(foe, pid, floori(heat), "peste")
	_contact += dt
	if _contact < CONTACT_PERIOD:
		return
	_contact = 0.0
	var carriers := live.filter(func(foe: Dictionary) -> bool: return _up(foe) and sick.has(foe.id))
	for foe: Dictionary in live.filter(_up):
		if not sick.has(foe.id) and carriers.any(func(c: Dictionary) -> bool: return c.pos.distance_to(foe.pos) <= CONTACT):
			infect(foe)


# --- Ratoeira


func _set_trap(room: Rect2i) -> void:
	var middle := (Vector2(room.position) + Vector2(room.size) / 2.0) * VillageMap.TILE
	var spot: Vector2 = _combat.domain.office._free_spot(middle)
	trap = {"pos": spot if spot.is_finite() else middle, "hp": 1.0, "left": TRAP_TIME}
	_seats.clear()
	_combat.notice(trap.pos, "Ratoeira!")


func _tick_trap(dt: float, pid: String, live: Array) -> void:
	if trap.is_empty():
		return
	trap.left -= dt
	if trap.hp > 0.0 and trap.left > 0.0:
		return
	_show("estalo", trap.pos)
	for foe: Dictionary in live.filter(_up):
		if trap.pos.distance_to(foe.pos) <= TRAP_REACH:
			_combat.domain_hit(foe, pid, ceili(foe.max_hp * Wild.share(foe, SNAP)), "ratoeira")
	trap = {}


## Todos largam o dono e vão morder o queijo de perto, até quem luta de longe. Quem
## já armou um golpe termina antes.
func _lure(foe: Dictionary, dt: float) -> bool:
	if trap.is_empty() or trap.hp <= 0.0 or foe.held > 0.0 or foe.def.behavior == Training.DUMMY \
			or foe.state in [_combat.State.PREPARE, _combat.State.ATTACK, _combat.State.STUNNED]:
		return false
	if foe.state != _combat.State.CHASE:
		_combat._set_state(foe, _combat.State.CHASE)
	if not _seats.has(foe.id):
		_seats[foe.id] = {"place": _seats.size(), "wait": 0.3, "route": []}
	var seat: Dictionary = _seats[foe.id]
	# Meia-lua na frente do queijo: ninguém some atrás dele.
	var goal: Vector2 = trap.pos + Vector2(0, 6) + Vector2.from_angle(PI * fposmod(0.08 + seat.place * 0.382, 1.0)) * TRAP_SEAT
	foe.dir = foe.pos.direction_to(trap.pos)
	if foe.pos.distance_to(goal) > 3.0:
		var from: Vector2 = foe.pos
		var way: Vector2 = goal if seat.route.is_empty() else VillageMap.center_of(seat.route[0])
		var step := (way - from).limit_length(maxf(TRAP_SPEED, _combat._speed(foe)) * dt)
		foe.pos = _combat._world().slide(from, step)
		if not seat.route.is_empty():
			if foe.pos.distance_to(way) < 5.0:
				seat.route.pop_front()
		elif foe.pos.distance_to(from) < step.length() * 0.3 and _combat._map is DungeonMap and from.distance_to(trap.pos) > TRAP_REACH:
			seat.route = _combat._map.route(VillageMap.cell_of(from), VillageMap.cell_of(trap.pos))  # uma caixa no caminho
	if foe.pos.distance_to(trap.pos) <= TRAP_REACH:
		seat.wait -= dt
		if seat.wait <= 0.0:
			seat.wait = BITE_PERIOD
			trap.hp = maxf(0.0, trap.hp - (BOSS_BITE if Wild.is_steady(foe) else BITE))
			infect(foe)
	return true


# --- Enxurrada


## Frente da onda no mapa.
func front(room: Rect2i) -> float:
	return (room.position.x + room.size.x * clampf(wave / WAVE_TIME, 0.0, 1.0)) * VillageMap.TILE


func _flood(dt: float, pid: String, live: Array, room: Rect2i) -> void:
	wave += dt
	var x := front(room)
	for foe: Dictionary in live.filter(_up):
		if foe.pos.x > x + 8.0:
			continue
		var steady := Wild.is_steady(foe)
		if not _caught.has(foe.id):
			_caught[foe.id] = true
			infect(foe)
			if steady:
				_combat.domain_hit(foe, pid, ceili(foe.max_hp * WAVE_BOSS), "enxurrada")
		if not steady and foe.def.behavior != Training.DUMMY:
			var from: Vector2 = foe.pos
			foe.pos = _combat._world().slide(from, Vector2(x + 8.0 - from.x, 0))
			if foe.pos.x - from.x < 0.5 and wave < WAVE_TIME:  # uma caixa no caminho: a onda passa pelo lado
				var side := signf(room.get_center().y * VillageMap.TILE - from.y + 0.5)
				foe.pos = _combat._world().slide(from, Vector2(0, side * RUSH_SPEED * dt))
	if wave < WAVE_TIME:
		return
	for foe: Dictionary in live.filter(_up):
		if _caught.has(foe.id) and not Wild.is_steady(foe):
			_show("tremor", foe.pos)
			_combat.domain_hit(foe, pid, ceili(foe.max_hp * WAVE), "enxurrada")
			if _up(foe):
				_combat.daze(foe, WAVE_STUN)
	wave = -1.0
	_caught.clear()


# --- Carroça


## Chefe e mini chefe nunca vão embora na Carroça.
static func stays(foe: Dictionary) -> bool:
	return Wild.is_steady(foe) or DungeonScaling.rank_of(foe.def, foe.get("rank", "")) in ["boss", "subboss"]


func _choose(live: Array) -> void:
	for foe: Dictionary in live.filter(_up):
		if not sick.has(foe.id):
			continue
		if stays(foe):
			_combat.notice(foe.pos, "Resistiu!")
		else:
			grabs.append({"id": foe.id, "type": foe.type, "pos": foe.pos, "at": 0.0})
	var gap := minf(GRAB_GAP, (CART_DONE - FLIGHT - CART_READY) / maxf(1.0, grabs.size() - 1))
	for i in grabs.size():
		grabs[i].at = CART_READY + i * gap


## Este inimigo já saiu do chão: quem desenha o voo é plague_view.gd.
func flying(id: String, clock: float) -> bool:
	return grabs.any(func(g: Dictionary) -> bool: return g.id == id and clock >= g.at)


## Alguém está no ar agora.
func flying_now(clock: float) -> bool:
	return grabs.any(func(g: Dictionary) -> bool: return clock >= g.at and clock < g.at + FLIGHT)


func _haul(before: float, clock: float, pid: String) -> void:
	for grab: Dictionary in grabs:
		var there: float = grab.at + FLIGHT
		var foe: Dictionary = _combat.enemies.get(grab.id, {})
		if before < there and clock >= there and not foe.is_empty() and _up(foe):
			_combat.domain_hit(foe, pid, int(foe.hp), "carroca")


# --- Todo quadro


func _up(foe: Dictionary) -> bool:
	return foe.hp > 0 and foe.state != _combat.State.DEFEATED


## A criatura está mordendo o queijo, na onda ou na corrente, e não age.
func holds(foe: Dictionary, dt: float) -> bool:
	if grabs.any(func(g: Dictionary) -> bool: return g.id == foe.id):
		return true
	if _caught.has(foe.id) and not Wild.is_steady(foe):
		return true
	return _lure(foe, dt)


func _show(kind: String, pos: Vector2) -> void:
	if effects.size() < 16:
		effects.append({"kind": kind, "pos": pos.round(), "left": EFFECT_TIME})


func fade(dt: float) -> void:
	for effect: Dictionary in effects:
		effect.left -= dt
	effects = effects.filter(func(e: Dictionary) -> bool: return e.left > 0.0)


func simulate(clock: float, dt: float, pid: String, live: Array, room: Rect2i) -> void:
	var before := _last
	_last = clock
	var reached := func(at: float) -> bool: return before < at and clock >= at
	var p: Dictionary = _combat.player(pid)
	if turn >= 0:
		var was := age
		age += dt
		_no_hangover(p)
		if was < TURN and age >= TURN:
			_end_turn()
		_juggle(was, dt, pid, live)
	_run_rats(clock, dt, pid, live)
	_spread(dt, pid, live)
	if TRAP_AT.any(reached):
		_set_trap(room)
	_tick_trap(dt, pid, live)
	if reached.call(WAVE_AT):
		wave = 0.0
		_caught.clear()
		_combat.notice(_combat._world().actor(pid).position, "Enxurrada!")
	if wave >= 0.0:
		_flood(dt, pid, live, room)
	if reached.call(CART_AT):
		_combat.notice(_combat._world().actor(pid).position, "Carroça da Peste!")
	if reached.call(CART_READY):
		_choose(live)
	_haul(before, clock, pid)


# --- Rede


## O estado divide um pacote com o resto do jogo: vai só o que o amigo desenha. Os
## doentes vão separados pela cor, sem os segundos de cada um.
func snapshot() -> Dictionary:
	var out := {}
	if not spots.is_empty():
		var flat := spots.duplicate()
		for i in flat.size():
			flat[i] = flat[i].round()
		var ill := [[], [], []]
		for id: String in sick:
			if _combat.enemies.has(id):
				ill[stage(_combat.enemies[id])].append(id)
		out = {"n": turn, "a": snappedf(age, 0.01), "r": flat, "v": alive, "b": snappedf(back, 0.1), "s": ill}
	if not trap.is_empty():
		out["q"] = [Vector2i(trap.pos), snappedf(trap.hp, 0.01), snappedf(trap.left, 0.1)]
	if wave >= 0.0:
		out["w"] = snappedf(wave, 0.01)
	if not grabs.is_empty():
		out["g"] = grabs.map(func(g: Dictionary) -> Array: return [g.id, g.type, Vector2i(g.pos), snappedf(g.at, 0.01)])
	if not effects.is_empty():
		out["e"] = effects.map(func(e: Dictionary) -> Array: return [EFFECTS.find(e.kind), Vector2i(e.pos), snappedf(e.left, 0.01)])
	return out


func apply(data: Dictionary) -> void:
	turn = data.get("n", -1)
	age = data.get("a", TURN)
	spots = data.get("r", PackedVector2Array())
	alive = data.get("v", 0)
	back = data.get("b", 0.0)
	sick.clear()
	var ill: Array = data.get("s", [])
	for i in ill.size():
		for id: String in ill[i]:
			sick[id] = i * STAGE
	var cheese: Array = data.get("q", [])
	trap = {} if cheese.is_empty() else {"pos": Vector2(cheese[0]), "hp": cheese[1], "left": cheese[2]}
	wave = data.get("w", -1.0)
	grabs = data.get("g", []).map(func(g: Array) -> Dictionary: return {"id": g[0], "type": g[1], "pos": Vector2(g[2]), "at": g[3]})
	effects = data.get("e", []).map(func(e: Array) -> Dictionary: return {"kind": EFFECTS[e[0]], "pos": Vector2(e[1]), "left": e[2]})
