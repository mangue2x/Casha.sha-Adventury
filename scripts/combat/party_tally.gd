class_name PartyTally
extends RefCounted
## Módulo 06 — o que cada jogador fez desde que o grupo saiu da vila, para a tela
## de derrota coletiva. Dano e cura em pontos: dois por coração.

var time := 0.0
var _by: Dictionary = {}  # player_id -> {damage, healed, kills, falls, revives}


func reset() -> void:
	time = 0.0
	_by.clear()


func of(pid: String) -> Dictionary:
	return _by.get_or_add(pid, {"damage": 0.0, "healed": 0.0, "kills": 0, "falls": 0, "revives": 0})


func hit(pid: String, amount: float) -> void:
	of(pid).damage += amount


func healed(pid: String, amount: float) -> void:
	of(pid).healed += maxf(0.0, amount)


func killed(pid: String) -> void:
	of(pid).kills += 1


func fell(pid: String) -> void:
	of(pid).falls += 1


func revived(by: String, hp: float) -> void:
	of(by).revives += 1
	healed(by, hp)


func summary(pids: Array, rooms: int) -> Dictionary:
	var total := {"damage": 0.0, "healed": 0.0, "kills": 0, "falls": 0, "revives": 0}
	for pid: String in pids:
		for key: String in total:
			total[key] += of(pid)[key]
	var rows: Array = pids.map(func(pid: String) -> Dictionary:
		return of(pid).merged({"player": pid, "rank": DungeonRun.rank_of(_own_score(of(pid), total.damage, pids.size()))}))
	return {"time": time, "total": total, "rank": DungeonRun.rank_of(_group_score(total, rooms)), "players": rows}


static func _rules() -> Dictionary:
	return DataRegistry.get_def("revive", "nota_derrota")


static func _part(rules: Dictionary, key: String, amount: float) -> float:
	return minf(float(rules[key + "_max"]), amount * float(rules[key + "_points"]))


static func _group_score(total: Dictionary, rooms: int) -> float:
	var r := _rules()
	return _part(r, "room", rooms) + _part(r, "kill", total.kills) + _part(r, "group_revive", total.revives)


## O dano conta pela parte de cada um: 1,0 é a parte igual.
static func _own_score(s: Dictionary, team_damage: float, size: int) -> float:
	var r := _rules()
	var share: float = s.damage / team_damage * size if team_damage > 0.0 else 0.0
	return maxf(0.0, _part(r, "damage", share) + _part(r, "heal", s.healed / 2.0) + _part(r, "revive", s.revives)
		- s.falls * float(r.fall_points))
