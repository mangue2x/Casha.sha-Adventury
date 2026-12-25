extends RefCounted
## Juízo Final, o domínio da Mariapolus. Três serafins lutam sozinhos, o grupo
## recupera um coração a cada dez segundos e uma trombeta castiga a sala a cada oito.
## Quem decide sala, duração e disputa é scrap_domain.gd. Só o anfitrião simula; as
## trombetas saem do relógio, e cada aparelho sabe sozinho qual está valendo.
const Wild := preload("res://scripts/combat/wild.gd")
const Spirits := preload("res://scripts/combat/spirits.gd")
const SERAPHS := 3
const SERAPH_SPEED := 95.0
const PERIOD := 8.0
const TRUMPETS := ["granizo", "fogo", "agua", "escuridao", "gafanhotos", "trovao", "juizo"]
const NAMES := ["Granizo", "Fogo do Céu", "Água Amarga", "Escuridão", "Gafanhotos", "Trovão", "Juízo"]
const LAST := {"granizo": 4.0, "fogo": 5.0, "agua": 5.0, "escuridao": 6.0, "gafanhotos": 8.0, "trovao": 2.0, "juizo": 1.0}
const HAIL := 0.04
const HAIL_PACE := 0.7
const BURN := 0.01          # da vida máxima, por segundo: fogo e água amarga
const DROUGHT := 8.0        # sem cura depois da água amarga
const MISS := 0.5
const LOCUST_TAKEN := 1.25
const THUNDER := 0.04
const THUNDER_STUN := 2.0
const THUNDER_BOSS := 0.5
const JUDGE := {"common": 0.15, "elite": 0.08, "chefe": 0.04}
const REST := 10.0          # segundos entre uma cura e outra
const HEART := 2.0
const FAITH := 2.0          # escudo dourado de cada pessoa
const CLOCK_EPSILON := 0.0001

var seraphs: RefCounted
var faith := {}             # jogador -> pontos de escudo dourado
var _played := 0
var _rests := 0
var _ticks := 0
var _heat := {}             # criatura -> fração de ponto acumulada
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat
	seraphs = Spirits.new(combat, "serafim", SERAPH_SPEED, 12.0)


func clear() -> void:
	seraphs.clear()
	faith.clear()
	_heat.clear()
	_played = 0
	_rests = 0
	_ticks = 0


func deploy(pos: Vector2) -> void:
	clear()
	seraphs.call_in(SERAPHS, pos)


## Trombetas que já tocaram neste ponto do domínio.
static func played(clock: float) -> int:
	return clampi(floori((clock + CLOCK_EPSILON) / PERIOD), 0, TRUMPETS.size())


## O castigo que está valendo, ou "".
static func plague(clock: float) -> String:
	var count := played(clock)
	if count == 0:
		return ""
	var id: String = TRUMPETS[count - 1]
	return id if clock + CLOCK_EPSILON < count * PERIOD + LAST[id] else ""


func pace(clock: float) -> float:
	return HAIL_PACE if plague(clock) == "granizo" else 1.0


func taken_mult(clock: float) -> float:
	return LOCUST_TAKEN if plague(clock) == "gafanhotos" else 1.0


## Depois da água amarga, nenhuma criatura da sala se cura.
static func dry(clock: float) -> bool:
	var since := clock + CLOCK_EPSILON - 3.0 * PERIOD
	return since >= 0.0 and since < DROUGHT


## Na escuridão, o golpe do inimigo erra metade das vezes.
func misses(clock: float) -> bool:
	return plague(clock) == "escuridao" and _combat.rng.randf() < MISS


## Cura que sobrou com a vida cheia.
func spill(pid: String, amount: float) -> void:
	faith[pid] = minf(FAITH, float(faith.get(pid, 0.0)) + amount)


## O escudo dourado segura antes dos outros. Retorna o dano que passou.
func absorb(pid: String, amount: float) -> float:
	var held := minf(floorf(float(faith.get(pid, 0.0))), amount)
	if held > 0.0:
		faith[pid] -= held
	return amount - held


func simulate(clock: float, dt: float, pid: String, live: Array) -> void:
	var rests := floori((clock + CLOCK_EPSILON) / REST)
	if rests > _rests:
		_rests = rests
		if rests < 6:
			_bless(pid)
	var count := played(clock)
	if count > _played:
		_played = count
		_ticks = 0
		_heat.clear()
		_combat.notice(_combat._world().actor(pid).position, NAMES[count - 1] + "!")
		_sound(TRUMPETS[count - 1], pid, live)
	elif count in [2, 3]:
		_scorch(clock - count * PERIOD, pid, live)
	seraphs.simulate(dt, pid, live)


func _sound(id: String, pid: String, live: Array) -> void:
	for foe: Dictionary in live:
		if foe.hp <= 0:
			continue
		match id:
			"granizo":
				_hurt(foe, pid, HAIL)
			"trovao":
				_hurt(foe, pid, THUNDER)
				if foe.hp > 0:
					_combat.daze(foe, THUNDER_BOSS if Wild.is_boss(foe) else THUNDER_STUN)
			"juizo":
				_hurt(foe, pid, Wild.share(foe, JUDGE))


func _hurt(foe: Dictionary, pid: String, part: float) -> void:
	_combat.domain_hit(foe, pid, ceili(foe.max_hp * part), "trombeta")


## Fogo e água tiram 1% por segundo, cinco vezes. A fração que sobra se junta.
func _scorch(since: float, pid: String, live: Array) -> void:
	var due := mini(5, floori(since + CLOCK_EPSILON))
	while _ticks < due:
		_ticks += 1
		for foe: Dictionary in live:
			if foe.hp <= 0:
				continue
			var heat: float = float(_heat.get(foe.id, 0.0)) + foe.max_hp * BURN
			_heat[foe.id] = heat - floorf(heat)
			_combat.domain_hit(foe, pid, floori(heat), "trombeta")


## Um coração para cada um do grupo; quem está caído levanta com um. O espectador
## só volta num altar.
func _bless(pid: String) -> void:
	for other: String in _combat._world().player_ids():
		var p: Dictionary = _combat.player(other)
		if p.is_empty() or p.get("out", false):
			continue
		if not p.down:
			_combat.heal(other, HEART, pid)
		elif _combat.downed.rise(other, pid, true):
			p.hp = minf(p.max_hp, HEART)


func snapshot() -> Dictionary:
	return {} if seraphs.spots.is_empty() else {"s": seraphs.snapshot(), "f": faith}


func apply(data: Dictionary) -> void:
	seraphs.spots = data.get("s", PackedVector2Array())
	faith = data.get("f", {})
