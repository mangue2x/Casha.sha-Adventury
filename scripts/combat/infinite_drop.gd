extends "res://scripts/combat/boss_realm.gd"
## Drop Infinito, o domínio do Mago: Zero ou Um, Desfile dos Manequins, Provador,
## Cascata de Código e Buraco do Zero. Achar o Mago no provador é a brecha dele.
const KIND := "mago"
const FLASH := 0.6         # o tabuleiro mostra o resultado
const DOLL := 9.0          # tamanho do manequim para os golpes
const BOOTH := 15.0
const POUR := 0.35         # a coluna de código fica caindo
const CRUSH := 1.2         # os números caídos ficam no chão
const GAPS := [3, 5, 4]    # manequim que falta em cada fila


func begin(power: String) -> void:
	say(power)
	match power:
		"zero_um":
			grip(_stage())
			acts[power] = _board(int(rules.zero_um.rounds))
		"desfile":
			acts[power] = _parade()
		"provador":
			_hide()
		"cascata":
			grip(_stage())
			acts[power] = _pour()
		"buraco":
			grip(_stage())
			acts[power] = {"at": time, "warn": warning(rules.buraco.warn), "pos": _hole(), "done": false}


func casting() -> bool:
	return acts.has("zero_um") or acts.has("desfile") or acts.has("provador") or acts.has("cascata") or acts.has("buraco")


func step(power: String, act: Dictionary, _dt: float) -> void:
	match power:
		"zero_um":
			_judge(act)
		"desfile":
			_march(act)
		"provador":
			_shuffle(act)
		"cascata":
			_drench(act)
		"buraco":
			_crush(act)


func fell(role: String, id: String, body: Dictionary) -> void:
	if role != "provador" or not acts.has("provador"):
		return
	var act: Dictionary = acts.provador
	var which: int = act.ids.find(id)
	act.ids[which] = ""
	if which != act.real:
		hurt(body.get("hurt_by", ""), rules.provador.hearts)
		return
	_come_out(act)
	open("Achou! Dano cheio!")
	_combat._set_state(lead, _combat.State.STUNNED, float(rules.open_s))
	lead.poise = float(rules.open_s) + 1.0


## O lugar dele, no alto da passarela.
func _stage() -> Vector2:
	return free_near(Vector2(area.get_center().x, area.position.y + 34.0))


# --- Zero ou Um


## Quantos quadrados cabem, e o número de cada um. Todo quadrado encosta num do
## outro número, então sempre dá tempo.
func _board(rounds: int) -> Dictionary:
	var grid := Vector2i((area.size / float(rules.zero_um.cell)).round())
	var bits := PackedByteArray()
	for i in grid.x * grid.y:
		bits.append(_combat.rng.randi_range(0, 1))
	for i in bits.size():
		var spot := Vector2i(i % grid.x, floori(float(i) / grid.x))
		var twins := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(side: Vector2i) -> bool:
			var next := spot + side
			return next.x < 0 or next.y < 0 or next.x >= grid.x or next.y >= grid.y or bits[next.y * grid.x + next.x] == bits[i])
		if twins:
			bits[i] = 1 - bits[i]
	return {"at": time, "warn": warning(rules.zero_um.warn), "grid": grid, "bits": bits, "want": _combat.rng.randi_range(0, 1), "left": rounds, "done": false}


func square(act: Dictionary, i: int) -> Rect2:
	var side: Vector2 = area.size / Vector2(act.grid)
	return Rect2(area.position + side * Vector2(i % act.grid.x, floori(float(i) / act.grid.x)), side)


func bit_at(act: Dictionary, pos: Vector2) -> int:
	var spot := Vector2i(((pos - area.position) / (area.size / Vector2(act.grid))).floor()).clamp(Vector2i.ZERO, act.grid - Vector2i.ONE)
	return act.bits[spot.y * act.grid.x + spot.x]


func _judge(act: Dictionary) -> void:
	var due: float = act.at + float(rules.zero_um.show) + act.warn
	if not act.done and time >= due:
		act.done = true
		_combat.events.append({"type": "slam", "pos": area.get_center(), "radius": 40.0, "element": "eletricidade"})
		for pid: String in fighters():
			if bit_at(act, at(pid)) != act.want:
				hurt(pid, rules.zero_um.hearts, {"ailment": "queimadura"})
	elif act.done and time >= due + FLASH:
		acts.erase("zero_um")
		if act.left > 1:
			acts["zero_um"] = _board(act.left - 1)


# --- Desfile dos Manequins


## Três filas em volta da altura do grupo, uma para cada lado.
func _parade() -> Dictionary:
	var row := float(rules.desfile.row)
	var middle := clampf(crowd().y, area.position.y + row * 1.5 + 6.0, area.end.y - row * 1.5 - 6.0)
	return {"at": time, "warn": warning(rules.desfile.warn), "y": middle - row, "flip": _combat.rng.randi_range(0, 1)}


## Onde está o manequim `i` da fila `line`, ou INF fora da sala e na falha.
func doll(act: Dictionary, line: int, i: int) -> Vector2:
	if i == GAPS[line]:
		return Vector2.INF
	var run: float = (time - act.at - act.warn) * float(rules.desfile.speed) - i * float(rules.desfile.step) - line * 14.0
	if run < 0.0 or run > area.size.x:
		return Vector2.INF
	var y: float = act.y + line * float(rules.desfile.row)
	return Vector2(area.position.x + run if rightward(act, line) else area.end.x - run, y)


func rightward(act: Dictionary, line: int) -> bool:
	return (line + act.flip) % 2 == 0


func _march(act: Dictionary) -> void:
	var length: float = area.size.x + int(rules.desfile.count) * float(rules.desfile.step) + 28.0
	if time >= act.at + act.warn + length / float(rules.desfile.speed):
		acts.erase("desfile")
		return
	for pid: String in fighters():
		for line in GAPS.size():
			for i in int(rules.desfile.count):
				var spot := doll(act, line, i)
				if spot.is_finite() and _combat.touches(pid, spot, DOLL) and _combat.player(pid).grace <= 0.0:
					var clear: bool = _combat._world().is_dodging(pid)
					hurt(pid, rules.desfile.hearts)
					if not clear:
						_combat._world().shove(pid, Vector2.RIGHT * float(rules.desfile.push) * (1.0 if rightward(act, line) else -1.0))


# --- Provador


func _hide() -> void:
	var apart := minf(float(rules.provador.apart), area.size.x / 3.6)
	var middle := area.get_center()
	var swaps: Array = []
	for i in by_mode(rules.provador.swaps):
		swaps.append([[0, 1], [1, 2], [0, 2]][_combat.rng.randi_range(0, 2)])
	acts["provador"] = {"at": time, "from": middle - Vector2(apart, -6.0), "apart": apart, "real": _combat.rng.randi_range(0, 2), "swaps": swaps, "ids": ["", "", ""], "shut": false}
	grip(booth(acts.provador, acts.provador.real))
	lead.mood = AWAY


## Segundos de trocas já passados; negativo enquanto ele ainda está entrando.
func shuffled(act: Dictionary) -> float:
	return (time - act.at - float(rules.provador.show)) / float(rules.provador.swap_s)


func mixing(act: Dictionary) -> bool:
	return shuffled(act) > 0.0 and shuffled(act) < act.swaps.size()


## Onde está o provador `which` agora. Quem troca passa um por trás do outro.
func booth(act: Dictionary, which: int) -> Vector2:
	var place := which
	var from: Vector2 = act.from + Vector2(place * act.apart, 0)
	var run := shuffled(act)
	for i in act.swaps.size():
		if run <= i:
			break
		var pair: Array = act.swaps[i]
		if place in pair:
			var next: int = pair[1] if place == pair[0] else pair[0]
			var goal: Vector2 = act.from + Vector2(next * act.apart, 0)
			var part := smoothstep(0.0, 1.0, minf(1.0, (run - i) / 0.85))
			from = from.lerp(goal, part) + Vector2(0, sin(part * PI) * 16.0 * (1.0 if next > place else -1.0))
			place = next
	return from


func _shuffle(act: Dictionary) -> void:
	lead.pos = booth(act, act.real)
	if shuffled(act) < act.swaps.size():
		return
	if not act.shut:
		act.shut = true
		for i in 3:
			act.ids[i] = prop("provador", booth(act, i), BOOTH)
	elif time >= act.at + float(rules.provador.show) + act.swaps.size() * float(rules.provador.swap_s) + float(rules.provador.limit):
		_combat.notice(lead.pos + Vector2(0, -20), "Provou e não gostou.")
		_come_out(act)


func _come_out(act: Dictionary) -> void:
	lead.pos = free_near(booth(act, act.real))
	lead.mood = ""
	lead.cooldown = 1.2
	acts.erase("provador")
	drop_props("provador")


# --- Cascata de Código


## A faixa livre nunca pula mais de duas de cada vez.
func _pour() -> Dictionary:
	var lanes := maxi(4, roundi(area.size.x / float(rules.cascata.lane)))
	var spot := clampi(floori((crowd().x - area.position.x) / area.size.x * lanes), 0, lanes - 1)
	var safe := PackedByteArray()
	for i in int(rules.cascata.falls):
		var near := range(maxi(0, spot - 2), mini(lanes, spot + 3)).filter(func(l: int) -> bool: return l != spot and _walkable(l, lanes))
		if not near.is_empty():
			spot = near[_combat.rng.randi_range(0, near.size() - 1)]
		safe.append(spot)
	return {"at": time, "first": warning(rules.cascata.first), "warn": warning(rules.cascata.warn), "lanes": lanes, "safe": safe, "done": 0}


## A faixa não está tomada por caixas.
func _walkable(lane: int, lanes: int) -> bool:
	var x := area.position.x + area.size.x * (lane + 0.5) / lanes
	var free := 0
	for y in room.size.y:
		free += int(_combat._map.is_free(VillageMap.cell_of(Vector2(x, area.position.y + y * VillageMap.TILE + 8.0))))
	return free * 3 >= room.size.y * 2


## Hora em que a queda `i` acerta.
func pour_at(act: Dictionary, i: int) -> float:
	return act.at + act.first + i * float(rules.cascata.gap)


func lane_of(act: Dictionary, pos: Vector2) -> int:
	return clampi(floori((pos.x - area.position.x) / area.size.x * act.lanes), 0, act.lanes - 1)


func _drench(act: Dictionary) -> void:
	if act.done >= act.safe.size():
		if time >= pour_at(act, act.safe.size() - 1) + POUR:
			acts.erase("cascata")
		return
	if time < pour_at(act, act.done):
		return
	for pid: String in fighters():
		if lane_of(act, at(pid)) != act.safe[act.done]:
			hurt(pid, rules.cascata.hearts, {"ailment": "queimadura"})
	_combat.events.append({"type": "slam", "pos": area.get_center(), "radius": 40.0, "element": "eletricidade"})
	act.done += 1


# --- Buraco do Zero


## Perto do grupo, longe da parede e onde menos caixas tomam o buraco.
func _hole() -> Vector2:
	var turn: float = _combat.rng.randf() * TAU
	var best := Vector2.ZERO
	var most := -1
	for i in 12:
		var goal := crowd() + Vector2.from_angle(turn + TAU * i / 12.0) * 70.0
		var spot := free_near(goal.clamp(area.position + Vector2(60, 60), area.end - Vector2(60, 40)))
		var room_for := free_cells(spot)
		if room_for > most:
			best = spot
			most = room_for
	return best


## Quantos dos nove pontos do buraco são chão livre.
func free_cells(spot: Vector2) -> int:
	var amount := 0
	for x: float in [-0.8, 0.0, 0.8]:
		for y: float in [-0.8, 0.0, 0.8]:
			if _combat._map.is_free(VillageMap.cell_of(spot + Vector2(rules.buraco.hole[0] * x, rules.buraco.hole[1] * y))):
				amount += 1
	return amount


## Metade do buraco. Com mais gente, o zero cai maior.
func hole(act: Dictionary) -> Vector2:
	return Vector2(rules.buraco.hole[0], rules.buraco.hole[1]) * (1.0 + 0.12 * maxi(0, _combat._players.size() - 1)) if act.has("pos") else Vector2.ZERO


func fits(act: Dictionary, pos: Vector2) -> bool:
	return ((pos - act.pos) / hole(act)).length() <= 1.0


func _crush(act: Dictionary) -> void:
	if act.done:
		if time >= act.at + act.warn + CRUSH:
			acts.erase("buraco")
		return
	if time < act.at + act.warn:
		return
	act.done = true
	_combat.events.append({"type": "slam", "pos": act.pos, "radius": 90.0, "element": "eletricidade"})
	for pid: String in fighters():
		if not fits(act, at(pid)):
			hurt(pid, rules.buraco.hearts, {"ailment": "queimadura", "pierce": 0.5})
