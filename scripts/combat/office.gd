extends RefCounted
## Salário Mínimo, Esforço Máximo, o domínio do CLT. A cada dez segundos o relógio
## de ponto apita e a Demissão em Massa elimina juntos os inimigos comuns com pouca
## vida. Quem decide sala, duração e disputa é scrap_domain.gd. Só o anfitrião demite.
const Inferno := preload("res://scripts/combat/inferno.gd")
const PERIOD := 10.0        # segundos entre uma rodada e outra (provisório)
const FIRE_BELOW := 20      # % da vida máxima (provisório)
const WHISTLE := 1.0        # o apito vem este tempo antes do carimbo
const STAMP_TIME := 1.0
const CLOCK_EPSILON := 0.0001

var stamps: Array = []      # {pos, left}: carimbos ainda na tela
var _round := 0
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


## Os carimbos ficam: o último costuma esvaziar a sala e acabar com o domínio.
func deploy() -> void:
	_round = 0


func clear() -> void:
	_round = 0
	stamps.clear()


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


func simulate(clock: float, pid: String, live: Array) -> void:
	if rounds(clock) <= _round:
		return
	_round = rounds(clock)
	# A lista sai antes do primeiro carimbo, para todos caírem na mesma rodada.
	for foe: Dictionary in live.filter(func(f: Dictionary) -> bool: return fires(f)):
		stamps.append({"pos": foe.pos, "left": STAMP_TIME})
		_combat.domain_hit(foe, pid, int(foe.hp), "demissao")


func snapshot() -> Dictionary:
	return {} if stamps.is_empty() else {"stamps": stamps.duplicate(true)}


func apply(data: Dictionary) -> void:
	stamps = data.get("stamps", [])
