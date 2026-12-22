extends RefCounted
## Estado de uma expedição. O anfitrião fornece dano efetivo e tempo de simulação.
signal penalty(pid: String, lost_clash: bool)
signal started(pid: String)
signal pulse(pid: String, second: int)

var players := {}
var owner := ""
var challenger := ""
var left := 0.0
var clash := 0.0
var intro := 0.0
var taps := {}
var round_id := 0
var elapsed_seconds := 0


func register(pid: String, level: int, unlocked: bool) -> void:
	if pid.is_empty() or players.has(pid):
		return
	players[pid] = {"level": level, "unlocked": unlocked, "charge": 0.0, "cool": 0.0, "fatigue": 0.0}


func frozen() -> bool:
	return intro > 0 or clash > 0


func damage(pid: String, amount: float, gain_per_point: float) -> void:
	if frozen() or pid == owner or not players.has(pid) or amount <= 0 or gain_per_point <= 0:
		return
	var p: Dictionary = players[pid]
	if p.unlocked and p.level >= 10:
		p.charge = minf(100.0, p.charge + amount * gain_per_point)


func activate(pid: String, room_has_enemies: bool) -> bool:
	if not room_has_enemies or frozen() or pid == owner or not players.has(pid):
		return false
	var p: Dictionary = players[pid]
	if not p.unlocked or p.level < 10 or p.charge < 100 or p.cool > 0:
		return false
	p.charge = 0.0
	if owner.is_empty():
		owner = pid
		intro = 2.0
	else:
		challenger = pid
		round_id += 1
		taps = {owner: 0, challenger: 0}
		clash = 5.0
	return true


func tap(pid: String, request_round: int) -> void:
	if clash > 0 and request_round == round_id and taps.has(pid):
		taps[pid] += 1


func defender_percent() -> float:
	var a := int(taps.get(owner, 0))
	var b := int(taps.get(challenger, 0))
	return 50.0 if a + b == 0 else 100.0 * a / (a + b)


func _begin() -> void:
	left = 60.0
	elapsed_seconds = 0
	started.emit(owner)


func _end(pid: String, lost: bool) -> void:
	var p: Dictionary = players[pid]
	p.cool = clampf(120.0 - 1.5 * (p.level - 10), 60.0, 120.0)
	p.fatigue = 20.0
	penalty.emit(pid, lost)


func clear_room() -> void:
	var old := owner
	var rival := challenger
	owner = ""
	challenger = ""
	intro = 0
	left = 0
	clash = 0
	taps.clear()
	if not old.is_empty():
		_end(old, false)
	if not rival.is_empty():
		_end(rival, false)


func finish_trip() -> void:
	clear_room()
	for p: Dictionary in players.values():
		p.charge = 0.0


func modifiers(pid: String) -> Dictionary:
	var active := pid == owner and left > 0
	var fatigue := float(players.get(pid, {}).get("fatigue", 0))
	return {"attributes_pct": 50 if active else (-30 if fatigue > 0 else 0),
		"locked": fatigue > 10, "infinite": active, "guaranteed": active}


static func alcohol_after(balance: float, lost: bool) -> float:
	return maxf(0, balance - 50) if lost else 10.0


func tick(dt: float) -> void:
	if dt <= 0:
		return
	if intro > 0:
		intro = maxf(0, intro - dt)
		if intro == 0:
			_begin()
		return
	if clash > 0:
		clash = maxf(0, clash - dt)
		if clash == 0:
			var takeover: bool = taps[challenger] > taps[owner]
			var loser := owner if takeover else challenger
			if takeover:
				owner = challenger
			challenger = ""
			taps.clear()
			_end(loser, true)
			if takeover:
				_begin()
		return
	for p: Dictionary in players.values():
		p.cool = maxf(0, p.cool - dt)
		p.fatigue = maxf(0, p.fatigue - dt)
	if owner.is_empty():
		return
	left = maxf(0, left - dt)
	while not owner.is_empty() and elapsed_seconds < floori(60.0 - left):
		elapsed_seconds += 1
		pulse.emit(owner, elapsed_seconds)
	if left == 0 and not owner.is_empty():
		clear_room()
