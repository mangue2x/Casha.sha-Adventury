class_name DungeonRun
extends RefCounted
## Módulo 06 — desempenho de cada jogador na expedição em curso e a nota final.
## O rank mede como se jogou, não a dificuldade: ela muda o tamanho do prêmio.
## Os pesos ficam em balance.json, em `ranque`.

var _combat: GameModule
var _stats: Dictionary = {}  # player_id -> {lost, falls, earned}


func _init(combat: GameModule) -> void:
	_combat = combat


func reset() -> void:
	_stats.clear()


func hurt(pid: String, amount: float) -> void:
	_of(pid).lost += amount


## Moedas ganhas na expedição, para o resultado.
func earned(pid: String, coins: int) -> void:
	_of(pid).earned += coins


func fell(pid: String) -> void:
	_of(pid).falls += 1


func _of(pid: String) -> Dictionary:
	return _stats.get_or_add(pid, {"lost": 0.0, "falls": 0, "earned": 0})


## De 0 a 100: perde pontos com a vida perdida, as quedas e o tempo além do esperado.
static func score(lost_part: float, falls: int, time: float, floors: int) -> float:
	var rules := _rules()
	var late := maxf(0.0, time - float(rules.par_s) * floors)
	return maxf(0.0, 100.0 - minf(float(rules.hurt_max), lost_part * float(rules.hurt_points))
		- minf(float(rules.fall_max), falls * float(rules.fall_points)) - minf(float(rules.late_max), late / float(rules.late_s)))


static func rank_of(points: float) -> String:
	var goals: Dictionary = _rules().goals
	for rank: String in ["S", "A", "B", "C"]:
		if points >= float(goals[rank]):
			return rank
	return "D"


## Fecha a expedição para um jogador: rank, recorde e prêmio. O resumo vai em
## events para a tela de resultado, também na do amigo.
func finish(pid: String, expedition: String) -> void:
	var world: GameModule = ModuleRegistry.get_module("world")
	var trip: Dictionary = world.trip()
	var mode: DungeonDifficulty = world.difficulty.current
	var s := _of(pid)
	var rank := rank_of(score(s.lost / _combat.player(pid).max_hp, s.falls, trip.time, trip.floors))
	var known := Trophies.all(pid)
	var fresh: bool = world.difficulty.save_record(pid, expedition, mode.id, rank, trip.time)
	var won := Trophies.all(pid).filter(func(id: String) -> bool: return id not in known)
	Trophies.award(pid, won)
	var coins: int = 0
	if mode.id != "":
		coins = _combat.perks.give_coins(pid, float(_rules().coins) * trip.floors * float(_rules().prize[rank]) * mode.coins, false)
	_combat.chronicle.trip_won(pid, rank, s.falls, s.earned)
	EventBus.expedition_ranked.emit(pid, expedition, rank)
	_combat.events.append({"type": "result", "player": pid, "pos": world.actor(pid).position, "amount": 0, "crit": false, "element": "",
		"name": trip.name, "difficulty": mode.id, "rank": rank, "time": trip.time, "rooms": trip.rooms,
		"falls": s.falls, "coins": coins, "earned": s.earned, "record": fresh, "trophies": won})


static func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "ranque")
