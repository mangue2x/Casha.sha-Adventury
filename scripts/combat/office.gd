extends RefCounted
## Salário Mínimo, Esforço Máximo, o domínio do CLT. A cada dez segundos o relógio
## de ponto apita e a Demissão em Massa elimina juntos os inimigos comuns com pouca
## vida. Além dela: o Poder chama estagiários, os boletos vencem, o café acelera e a
## Rescisão Geral fecha o expediente. No palco da missão, só a Demissão vale.
## Quem decide sala, duração e disputa é scrap_domain.gd. Só o anfitrião decide aqui.
const Inferno := preload("res://scripts/combat/inferno.gd")
const PERIOD := 10.0        # segundos entre uma rodada e outra (provisório)
const FIRE_BELOW := 20      # % da vida máxima (provisório)
const WHISTLE := 1.0        # o apito vem este tempo antes do carimbo
const STAMP_TIME := 1.0
const CLOCK_EPSILON := 0.0001

# Todos os números abaixo são provisórios.
const INTERN_TIME := 5.0
const INTERN_LIMIT := 2
const INTERN_SHOT := 0.6    # segundos entre um papel e outro
const INTERN_REACH := 150.0
const INTERN_PCT := 0.25    # parte do dano da arma do CLT em cada papel
const PAPER_FLIGHT := 0.3
const BYE := 1.6            # nos últimos segundos ele avisa que vai embora

const BILL_AT := [14.0, 34.0, 54.0]
const BILL_TIME := 4.0
const BILL_LIMIT := 3
const BILL_RADIUS := 44.0
const BILL_PCT := {"enemy": 10.0, "elite": 5.0, "subboss": 5.0, "boss": 3.0}
const BILL_VALUE := 10      # dobra a cada segundo
const ALONE := 3            # um inimigo só na sala: dano e valor em triplo
const BLAST_TIME := 0.8

const COFFEE_AT := [12.0, 24.0, 36.0, 48.0]
const COFFEE_LIMIT := 3
const COFFEE_PCT := 10.0    # de velocidade de ataque e de movimento, por café
const COFFEE_REACH := 14.0

const FINAL_PCT := {"enemy": 15.0, "elite": 8.0, "subboss": 8.0, "boss": 4.0}
const FINAL_TIME := 1.6

var stamps: Array = []      # {pos, left}: carimbos ainda na tela
var interns: Array = []     # {pos, left, wait, side}
var papers: Array = []      # {from, aim, left, foe}
var bills: Array = []       # {foe, pos, left}
var blasts: Array = []      # {pos, left, value}
var cup := Vector2.INF      # café esperando no chão
var coffees := 0
var final := {}             # {pos, left}: a marca da Rescisão Geral
var _round := 0
var _last := 0.0
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


## Os carimbos ficam: o último costuma esvaziar a sala e acabar com o domínio.
func deploy() -> void:
	close()
	_round = 0
	_last = 0.0


## O domínio acabou ou mudou de dono: só o que já explodiu termina de aparecer.
func close() -> void:
	interns.clear()
	papers.clear()
	bills.clear()
	cup = Vector2.INF
	coffees = 0


func clear() -> void:
	close()
	_round = 0
	stamps.clear()
	blasts.clear()
	final = {}


## Elites, subchefes e chefes nunca são demitidos.
static func fires(foe: Dictionary) -> bool:
	return foe.hp > 0 and Inferno.is_common(foe) and int(foe.hp) * 100 < int(foe.max_hp) * FIRE_BELOW


## Rodadas que já passaram neste ponto do domínio.
static func rounds(clock: float) -> int:
	return floori((clock + CLOCK_EPSILON) / PERIOD)


## Segundos até a próxima rodada. A dos 60 s não existe: o domínio acaba antes.
static func until_next(clock: float, duration: float) -> float:
	var next := (rounds(clock) + 1) * PERIOD
	return INF if next >= duration else next - clock


func age(dt: float) -> void:
	for stamp: Dictionary in stamps:
		stamp.left -= dt
	stamps = stamps.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	for blast: Dictionary in blasts:
		blast.left -= dt
	blasts = blasts.filter(func(b: Dictionary) -> bool: return b.left > 0.0)
	if not final.is_empty():
		final.left -= dt
		if final.left <= 0.0:
			final = {}


func simulate(clock: float, pid: String, live: Array) -> void:
	if not _combat.training.on():
		_work(clock, maxf(0.0, clock - _last), pid)
	_last = clock
	_fire(clock, pid, live)


func _fire(clock: float, pid: String, live: Array) -> void:
	if rounds(clock) <= _round:
		return
	_round = rounds(clock)
	sack(pid, live)


func sack(pid: String, live: Array) -> void:
	# A lista sai antes do primeiro carimbo, para todos caírem na mesma rodada.
	for foe: Dictionary in live.filter(func(f: Dictionary) -> bool: return fires(f)):
		stamps.append({"pos": foe.pos, "left": STAMP_TIME})
		_combat.domain_hit(foe, pid, int(foe.hp), "demissao")


func _work(clock: float, dt: float, pid: String) -> void:
	_tick_interns(dt, pid)
	_tick_papers(dt, pid)
	if _reached(BILL_AT, clock):
		_send_bills()
	_tick_bills(dt, pid)
	if _reached(COFFEE_AT, clock) and coffees < COFFEE_LIMIT and not cup.is_finite():
		cup = _free_spot(_combat._world().actor(pid).position)
	if cup.is_finite() and _combat._world().actor(pid).position.distance_to(cup) <= COFFEE_REACH:
		cup = Vector2.INF
		coffees += 1
		_combat.notice(_combat._world().actor(pid).position, "Café!" if coffees < COFFEE_LIMIT else "CAFEÍNA!")


## O relógio do domínio passou por um destes horários neste quadro.
func _reached(times: Array, clock: float) -> bool:
	return times.any(func(t: float) -> bool: return _last < t - CLOCK_EPSILON and clock >= t - CLOCK_EPSILON)


func _alive() -> Array:
	return _combat.domain.targets(_combat.domain.room)


## Cada aperto do Poder chama um estagiário para o lado do CLT, mesmo com a Hora
## Extra em uso ou recarregando. Retorna true se veio alguém.
func call_intern(pid: String) -> bool:
	var domain = _combat.domain
	if domain.kind(pid) != "clt" or not domain.active(pid) or domain.frozen() or _combat.training.on() \
			or interns.size() >= INTERN_LIMIT or _combat.player(pid).get("down", true):
		return false
	var side := -1.0 if not interns.is_empty() and interns[0].side > 0.0 else 1.0
	var pos: Vector2 = _combat._world().actor(pid).position
	interns.append({"pos": _combat._world().slide(pos, Vector2(side * 18.0, 2.0)), "left": INTERN_TIME, "wait": 0.35, "side": side})
	return true


func _tick_interns(dt: float, pid: String) -> void:
	var foes := _alive()
	for intern: Dictionary in interns:
		intern.left -= dt
		intern.wait -= dt
		if intern.wait > 0.0 or foes.is_empty():
			continue
		foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return intern.pos.distance_squared_to(a.pos) < intern.pos.distance_squared_to(b.pos))
		if intern.pos.distance_to(foes[0].pos) > INTERN_REACH:
			continue
		intern.wait = INTERN_SHOT
		papers.append({"from": intern.pos + Vector2(0, -8), "aim": foes[0].pos, "left": PAPER_FLIGHT, "foe": foes[0].id})
	interns = interns.filter(func(i: Dictionary) -> bool: return i.left > 0.0)


func _tick_papers(dt: float, pid: String) -> void:
	for paper: Dictionary in papers:
		var foe: Dictionary = _combat.enemies.get(paper.foe, {})
		if not foe.is_empty() and foe.hp > 0:
			paper.aim = foe.pos
		paper.left -= dt
		if paper.left <= 0.0 and not foe.is_empty() and foe.hp > 0:
			_combat.strike(foe, pid, {"raw": maxf(1.0, _combat.raw_damage(pid, _combat.weapon(pid)) * INTERN_PCT), "crit": false,
				"element": "", "category": "estagiario", "push": Vector2.ZERO, "stun": 0.0})
	papers = papers.filter(func(p: Dictionary) -> bool: return p.left > 0.0)


func _send_bills() -> void:
	var foes := _alive()
	foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hp > b.hp)
	for foe: Dictionary in foes.slice(0, BILL_LIMIT):
		bills.append({"foe": foe.id, "pos": foe.pos, "left": BILL_TIME})


## Sozinho na sala, o devedor paga por três.
static func share(alive: int) -> int:
	return ALONE if alive == 1 else 1


## Valor escrito no boleto: 10, 20, 40 e 80 reais.
static func value(left: float, alive: int) -> int:
	return BILL_VALUE * int(pow(2, clampi(floori(BILL_TIME - left), 0, 3))) * share(alive)


func _tick_bills(dt: float, pid: String) -> void:
	var foes := _alive()
	var due := []
	for bill: Dictionary in bills:
		var foe: Dictionary = _combat.enemies.get(bill.foe, {})
		if not foe.is_empty() and foe.hp > 0:
			bill.pos = foe.pos
		bill.left -= dt
		if bill.left <= 0.0:
			due.append(bill)
	if due.is_empty():
		return
	bills = bills.filter(func(b: Dictionary) -> bool: return b.left > 0.0)
	for bill: Dictionary in due:
		blasts.append({"pos": bill.pos, "left": BLAST_TIME, "value": value(0.0, foes.size())})
	for foe: Dictionary in foes:  # vários boletos juntos cobram de cada um só uma vez
		if due.any(func(b: Dictionary) -> bool: return b.foe == foe.id or b.pos.distance_to(foe.pos) <= BILL_RADIUS + _combat._radius(foe)):
			_combat.domain_hit(foe, pid, _part(foe, BILL_PCT) * share(foes.size()), "boleto")


static func _part(foe: Dictionary, table: Dictionary) -> int:
	return maxi(1, roundi(foe.max_hp * float(table[DungeonScaling.rank_of(foe.def, foe.get("rank", ""))]) / 100.0))


## Velocidade a mais, em %, para o dono do domínio.
func haste() -> float:
	return coffees * COFFEE_PCT


## Lugar livre da sala, perto do CLT mas não em cima dele.
func _free_spot(from: Vector2) -> Vector2:
	var map: VillageMap = _combat._world().map
	var inner: Rect2i = _combat.domain.room.grow(-1)
	var near := []
	var any := []
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var cell := Vector2i(x, y)
			var pos := VillageMap.center_of(cell)
			if not map.is_free(cell) or map.features.has(cell) or pos.distance_to(from) < 32.0:
				continue
			any.append(pos)
			if pos.distance_to(from) <= 96.0:
				near.append(pos)
	var spots: Array = near if not near.is_empty() else any
	return Vector2.INF if spots.is_empty() else spots[_combat.rng.randi_range(0, spots.size() - 1)]


## Deu 18h00: o carimbo gigante cai no meio da sala e acerta todo mundo.
func rescind(pid: String, live: Array) -> void:
	if _combat.training.on():
		return
	final = {"pos": (Vector2(_combat.domain.room.position) + Vector2(_combat.domain.room.size) / 2.0) * VillageMap.TILE, "left": FINAL_TIME}
	for foe: Dictionary in live:
		_combat.domain_hit(foe, pid, _part(foe, FINAL_PCT), "rescisao")


func snapshot() -> Dictionary:
	var out := {}
	for key: String in ["stamps", "interns", "papers", "bills", "blasts", "final"]:
		if not get(key).is_empty():
			out[key] = get(key).duplicate(true)
	if cup.is_finite():
		out["cup"] = cup
	if coffees > 0:
		out["coffees"] = coffees
	return out


func apply(data: Dictionary) -> void:
	for key: String in ["stamps", "interns", "papers", "bills", "blasts"]:
		set(key, data.get(key, []))
	final = data.get("final", {})
	cup = data.get("cup", Vector2.INF)
	coffees = data.get("coffees", 0)
