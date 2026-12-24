class_name CoopGoals
extends RefCounted
## Módulo 06 — os objetivos feitos para jogar em grupo: dois selos, travessia do
## cristal, espelhos, correntes e pacto. RoomGoals sorteia, começa e paga; aqui fica
## só o que cada um tem de próprio. Todos se resolvem com um jogador só, e nenhum
## prende quem ficou de pé quando o aliado cai ou sai da partida.

const KINDS := ["selos", "travessia", "espelhos", "correntes", "pacto"]
const MIRROR := "reflexo"
const MIRROR_MOOD := "reflexo:"  # seguido do id do jogador copiado

var _goals: RoomGoals
var _module: GameModule


func _init(goals: RoomGoals, module: GameModule) -> void:
	_goals = goals
	_module = module


func start(id: String, p: Dictionary, entry: Vector2) -> void:
	var now := _goals.now
	var view := _goals.view
	match id:
		"selos":
			_goals._marks("selo", _far_pair())
			view.total = 2
		"travessia":
			var spots := _goals._spots(12, 20.0)
			spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(entry) < b.distance_to(entry))
			_goals._marks("fardo", [spots[0], spots[-1]])
			view.marks[1].kind = "pedestal"
			view.marks[0].part = 1.0
			now.carrier = ""
			now.next = float(p.wave_s)
		"espelhos":
			var here := _goals._standing()
			for pid: String in here:
				var e: Dictionary = _module.arrive(now.room, MIRROR, _module._spot_in(now.room), now.level)
				e.mood = MIRROR_MOOD + pid
				e.cooldown = _module.ROOM_GRACE
			view.total = here.size()
		"correntes":
			now.strain = 0.0
			_follow_chain()
		"pacto":
			_goals._marks("pacto", [_goals._center()])
			view.left = float(p.time_s)


func tick(id: String, p: Dictionary, dt: float) -> void:
	var view := _goals.view
	match id:
		"selos":
			_seals(p, dt)
			if view.count == view.total and _goals._spent():
				_goals._finish()
		"travessia":
			_carry(p, dt)
		"espelhos":
			view.count = view.total - mini(view.total, _goals._alive().size())
			if _goals._spent():
				_goals._finish()
		"correntes":
			_pull(p, dt)
			if _goals._spent():
				_goals._finish()
		"pacto":
			_decide(p, dt)
			if _goals._spent():
				_goals._finish()


# --- Dois selos


## Os dois lugares livres mais afastados da sala.
func _far_pair() -> Array:
	var spots := _goals._spots(14, 20.0)
	var best: Array = [spots[0], spots[-1]]
	for a: Vector2 in spots:
		for b: Vector2 in spots:
			if a.distance_to(b) > best[0].distance_to(best[1]):
				best = [a, b]
	return best


## Em grupo, um selo aceso apaga devagar quando ninguém fica nele, e os dois
## precisam estar acesos juntos. Com um só de pé, cada um fica aceso: um por vez.
func _seals(p: Dictionary, dt: float) -> void:
	var view := _goals.view
	if view.count == view.total:
		return
	var here := _goals._standing()
	for m: Dictionary in view.marks:
		var near := here.any(func(pid: String) -> bool: return _goals._at(pid).distance_to(m.pos) <= RoomGoals.TOUCH)
		if near:
			m.part = minf(1.0, m.part + dt / float(p.hold_s))
			m.on = m.on or m.part >= 1.0
		elif not m.on:
			m.part = maxf(0.0, m.part - dt / float(p.hold_s) * 0.5)
		elif here.size() > 1:
			m.part = maxf(0.0, m.part - dt / float(p.linger_s))
			m.on = m.part > 0.0
	view.count = view.marks.filter(func(m: Dictionary) -> bool: return m.on).size()
	if view.count == view.total:
		for m: Dictionary in view.marks:
			m.part = 1.0
			_module.events.append({"type": "puff", "pos": m.pos})
		_module.notice(_goals._center(), "Os dois selos acenderam!")


# --- Travessia


## Quem encosta no cristal carrega. Ele anda mais devagar, atrai as criaturas, e
## cada golpe que leva trinca o cristal. Se cair ou sair, o cristal fica no chão.
func _carry(p: Dictionary, dt: float) -> void:
	var now := _goals.now
	var view := _goals.view
	if now.lost:
		if _goals._alive().is_empty():
			_goals._finish()
		return
	var gem: Dictionary = view.marks[0]
	var here := _goals._standing()
	if now.carrier not in here:
		now.carrier = ""
		for pid: String in here:
			if now.carrier == "" and _goals._at(pid).distance_to(gem.pos) <= RoomGoals.PLATE:
				now.carrier = pid
				_module.notice(gem.pos, "Leve até o pedestal!")
	view.count = int(now.carrier != "")
	if now.carrier != "":
		gem.pos = _goals._at(now.carrier)
		if gem.pos.distance_to(view.marks[1].pos) <= RoomGoals.TOUCH:
			gem.pos = view.marks[1].pos
			gem.on = true
			view.marks[1].on = true
			view.count = 0
			_goals._finish(true)
			return
	now.next -= dt
	if now.next <= 0.0:
		now.next = float(p.wave_s)
		_goals.reinforce(int(p.alive))


func hurt(pid: String) -> void:
	if not carries(pid) or _goals.now.lost:
		return
	var gem: Dictionary = _goals.view.marks[0]
	gem.part = maxf(0.0, gem.part - 1.0 / float(_goals.now.def.params.hits))
	if gem.part <= 0.001:
		_goals.now.lost = true
		_goals.now.carrier = ""
		_goals.view.count = 0
		_module.notice(gem.pos, "O cristal quebrou! Derrote quem sobrou.")


func carries(pid: String) -> bool:
	return _on("travessia") and _goals.now.carrier == pid


# --- Correntes


## A corrente liga cada um ao seguinte. Com um só de pé, prende a um poste no meio.
func _follow_chain() -> void:
	var here := _goals._standing()
	var points: Array = here.map(_goals._at)
	if points.size() == 1:
		points.push_front(_goals._center())
	_goals._marks("elo", points)
	for m: Dictionary in _goals.view.marks:
		m.part = _goals.now.strain
		m.on = here.size() > 1  # sem parceiro, o primeiro elo é o poste


func _pull(p: Dictionary, dt: float) -> void:
	_follow_chain()
	var now := _goals.now
	var marks: Array = _goals.view.marks
	var reach := float(p.reach if _goals._standing().size() > 1 else p.post_reach)
	var far := 0.0
	for i in maxi(0, marks.size() - 1):
		far = maxf(far, marks[i].pos.distance_to(marks[i + 1].pos))
	# O aperto cresce fora do alcance e afrouxa depressa dentro dele.
	now.strain = clampf(now.strain + (dt / float(p.hurt_s) if far > reach else -dt * 2.0), 0.0, 1.0)
	if now.strain >= 1.0:
		now.strain = 0.0
		for pid: String in _goals._standing():
			_module._hurt_player(pid, 1, float(p.damage), "")
		_module.notice(_goals._center(), "A corrente apertou! Fiquem perto." if marks[0].on else "A corrente apertou! Volte para o poste.")


# --- Pacto


## Todos de pé no altar, juntos, aceitam. Quem não quer só espera ou luta.
func _decide(p: Dictionary, dt: float) -> void:
	var view := _goals.view
	if view.marks.is_empty() or view.marks[0].on:
		return
	var m: Dictionary = view.marks[0]
	var here := _goals._standing()
	var near := here.filter(func(pid: String) -> bool: return _goals._at(pid).distance_to(m.pos) <= RoomGoals.TOUCH).size()
	view.count = near
	view.total = here.size()
	m.part = clampf(m.part + (dt if near > 0 and near == here.size() else -dt) / float(p.hold_s), 0.0, 1.0)
	if m.part >= 1.0:
		m.on = true
		view.left = 0.0
		_goals.now.bonus = float(p.prize)
		_module.notice(m.pos, "Pacto feito!")
		return
	view.left = maxf(0.0, view.left - dt)
	if view.left <= 0.0:
		view.marks = []
		_module.notice(m.pos, "O altar se apagou.")


# --- O que muda para o jogador


func _on(id: String) -> bool:
	return not _goals.now.is_empty() and not _goals.now.done and _goals.now.def.id == id


## Dano a mais que todos levam depois do pacto.
func taken_mult() -> float:
	return 1.0 + float(_goals.now.def.params.taken_pct) / 100.0 if _on("pacto") and _goals.now.has("bonus") else 1.0


## Dano a mais de quem luta ligado a um parceiro, com a corrente frouxa.
func damage_pct() -> float:
	return float(_goals.now.def.params.damage_pct) if _on("correntes") and _goals.now.strain <= 0.0 and _goals._standing().size() > 1 else 0.0


func speed_pct(pid: String) -> float:
	return -float(_goals.now.def.params.slow_pct) if carries(pid) else 0.0


## Quanto mais perto este jogador parece para uma criatura.
func lure(pid: String) -> float:
	return float(_goals.now.def.params.lure) if carries(pid) else 0.0
