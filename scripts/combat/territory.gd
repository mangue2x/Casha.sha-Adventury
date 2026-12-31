extends RefCounted
## Estado de uma expedição. O anfitrião fornece dano efetivo e tempo de simulação.
signal penalty(pid: String, lost_clash: bool)
signal started(pid: String)
signal pulse(pid: String, second: int)

const DURATION := 60.0
const INTRO := 2.0
const TAP_LIMIT := 15
const BOSS_THRESHOLD := 0.25
const BOSS_STUN := 5.0
const CLASH_SECONDS := 5.0

var players := {}
var early := {}  # quem abre o domínio antes do nível: na missão, ou por já ter podido. Só o host usa
var boss_id := ""
var boss_used := false
var boss_stun := 0.0
var _tap_times := {}
var owner := ""
var challenger := ""
var left := 0.0
var clash := 0.0
var intro := 0.0
var taps := {}
var round_id := 0
var elapsed_seconds := 0


func register(pid: String, level: int, unlocked: bool) -> void:
	if pid.is_empty() or pid == boss_id:
		return
	if players.has(pid):
		players[pid].level = level
		players[pid].unlocked = unlocked
		players[pid].connected = true
		return
	players[pid] = {"level": level, "unlocked": unlocked, "connected": true, "charge": 0.0, "cool": 0.0, "fatigue": 0.0}


func frozen() -> bool:
	return intro > 0 or clash > 0


## Tem o nível que o domínio pede, ou pode abrir antes dele (ver `early`).
func has_level(pid: String) -> bool:
	return players[pid].level >= Unlocks.domain_level() or early.get(pid, false)


func damage(pid: String, amount: float, gain_per_point: float) -> void:
	if frozen() or pid == owner or not players.has(pid) or amount <= 0 or gain_per_point <= 0:
		return
	var p: Dictionary = players[pid]
	if p.connected and pid != boss_id and p.unlocked and has_level(pid):
		p.charge = minf(100.0, p.charge + amount * gain_per_point)


func activate(pid: String, room_has_enemies: bool) -> bool:
	if not room_has_enemies or frozen() or pid == owner or not players.has(pid):
		return false
	var p: Dictionary = players[pid]
	if pid == boss_id or not p.connected or not p.unlocked or not has_level(pid) or p.charge < 100 or p.cool > 0:
		return false
	p.charge = 0.0
	_start(pid)
	return true


## Acaba a espera do domínio. A barra continua como estava.
func end_rest(pid: String) -> void:
	if players.has(pid):
		players[pid].cool = 0.0


func _start(pid: String) -> void:
	if owner.is_empty():
		owner = pid
		intro = INTRO
	else:
		challenger = pid
		round_id += 1
		taps = {owner: 0, challenger: 0}
		_tap_times = {owner: [], challenger: []}
		clash = CLASH_SECONDS


func tap(pid: String, request_round: int) -> void:
	if clash <= 0 or request_round != round_id or not taps.has(pid):
		return
	# Janela móvel de um segundo do relógio da disputa, sem depender do FPS.
	var now := CLASH_SECONDS - clash
	var times: Array = _tap_times[pid]
	while not times.is_empty() and now - float(times[0]) >= 1.0 - 1e-9:
		times.pop_front()
	if times.size() < TAP_LIMIT:
		times.append(now)
		taps[pid] += 1


func defender_percent() -> float:
	var a := int(taps.get(owner, 0))
	var b := int(taps.get(challenger, 0))
	return 50.0 if a + b == 0 else 100.0 * a / (a + b)


func _begin() -> void:
	left = DURATION
	elapsed_seconds = 0
	started.emit(owner)
	if owner != boss_id:
		_try_boss(true)


func _end(pid: String, lost: bool) -> void:
	var p: Dictionary = players[pid]
	p.cool = clampf(120.0 - 1.5 * (p.level - 10), 60.0, 120.0)
	p.fatigue = 20.0
	if lost and pid == boss_id:
		boss_stun = BOSS_STUN
	penalty.emit(pid, lost)


func _close_clash() -> void:
	challenger = ""
	clash = 0.0
	taps.clear()
	_tap_times.clear()


func clear_room() -> void:
	var old := owner
	if challenger != "" and challenger != boss_id:
		players[challenger].charge = 100.0
	_close_clash()
	owner = ""
	intro = 0.0
	left = 0.0
	elapsed_seconds = 0
	if old != "":
		_end(old, false)


## Mantém a ficha até o fim da partida. register() reconecta o mesmo ID.
func player_left(pid: String) -> void:
	if not players.has(pid) or pid == boss_id or not players[pid].connected:
		return
	players[pid].connected = false
	if pid != owner and pid != challenger:
		return
	players[pid].charge = 0.0
	var takeover := pid == owner and challenger != ""
	if pid == owner:
		owner = challenger
		left = 0.0
		intro = 0.0
		elapsed_seconds = 0
	var disputed := clash > 0
	_close_clash()
	_end(pid, disputed)
	if takeover:
		_begin()


## Chamado uma vez no início de cada batalha elegível, antes do primeiro domínio.
func register_boss(pid: String, level: int) -> bool:
	if pid.is_empty() or boss_id != "" or players.has(pid) or owner != "":
		return false
	register(pid, level, true)
	boss_id = pid
	boss_used = false
	boss_stun = 0.0
	return true


func end_battle() -> void:
	clear_room()
	players.erase(boss_id)
	boss_id = ""
	boss_used = false
	boss_stun = 0.0


func boss_health(hp: float, maximum: float) -> bool:
	if hp <= 0 or maximum <= 0 or hp > maximum * BOSS_THRESHOLD:
		return false
	return _try_boss(false)


func _try_boss(response: bool) -> bool:
	if boss_id.is_empty() or boss_used or frozen() or (not response and owner != ""):
		return false
	boss_used = true
	_start(boss_id)
	return true


func finish_trip() -> void:
	end_battle()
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
			_close_clash()
			_end(loser, true)
			if takeover:
				_begin()
		return
	boss_stun = maxf(0.0, boss_stun - dt)
	for p: Dictionary in players.values():
		p.cool = maxf(0, p.cool - dt)
		p.fatigue = maxf(0, p.fatigue - dt)
	if owner.is_empty():
		return
	left = maxf(0, left - dt)
	while not owner.is_empty() and elapsed_seconds < floori(DURATION - left):
		elapsed_seconds += 1
		pulse.emit(owner, elapsed_seconds)
	if left == 0 and not owner.is_empty():
		clear_room()
