extends "res://scripts/combat/territory.gd"
## Domínios em jogo: sala, ativação e disputa valem para todos; os efeitos mudam
## com o personagem. Feijão com Farinha (Mendigo) fica aqui; Inferno Baiano
## (Taroba), em inferno.gd; Eu Vou Contar Pra Minha Mãe (Criança), em mother.gd;
## Salário Mínimo, Esforço Máximo (CLT), em office.gd; O Bicho Vai Pegar (Cachorro
## Ouvido), em wild.gd; Juízo Final (Mariapolus), em judgment.gd; e Peste Negra
## (Ratão), em plague.gd. Os dos chefes ficam em boss_domain.gd.
## O anfitrião é o único que escolhe alvos e aplica dano.
const NAMES := {"mendigo": "Feijão com Farinha", "taroba": "Inferno Baiano", "crianca": "Eu Vou Contar\nPra Minha Mãe",
	"clt": "Salário Mínimo,\nEsforço Máximo", "peludinho": "O Bicho\nVai Pegar", "mariapolus": "Juízo Final", "ratao": "Peste Negra",
	"renato": "Reino da Fumaça", "mago": "Drop Infinito"}
const Effects := preload("res://scripts/combat/territory_effects.gd")
const ROBOT_PERIOD := 1.2
const RAIN_PERIOD := 4.0
const RADIUS := 38.0
var room := Rect2i()
var bots: Array = []
var rain: Array = []
var _next_rain := 0.0
var inferno: RefCounted
var mother: RefCounted
var office: RefCounted
var boss: RefCounted
var wild: RefCounted
var judgment: RefCounted
var plague: RefCounted
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat
	inferno = preload("res://scripts/combat/inferno.gd").new(combat)
	mother = preload("res://scripts/combat/mother.gd").new(combat)
	office = preload("res://scripts/combat/office.gd").new(combat)
	boss = preload("res://scripts/combat/boss_domain.gd").new(combat, self)
	wild = preload("res://scripts/combat/wild.gd").new(combat)
	judgment = preload("res://scripts/combat/judgment.gd").new(combat)
	plague = preload("res://scripts/combat/plague.gd").new(combat)
	penalty.connect(_penalty)
	started.connect(_deploy)


func _penalty(pid: String, lost: bool) -> void:
	if pid == boss_id:
		if lost:
			boss.lost_clash()
		return
	var p: Dictionary = _combat.player(pid)
	if not p.is_empty():
		p.alcoholism = alcohol_after(p.alcoholism, lost)


func clear_effects(keep_impacts := false) -> void:
	bots.clear()
	rain.clear()
	inferno.clear(keep_impacts)
	mother.clear()
	office.close()
	boss.clear()
	plague.clear()  # antes dos outros: ele devolve o que copiou
	wild.clear()
	judgment.clear()
	room = Rect2i()


func stop() -> void:
	clear_room()
	clear_effects()


func reset_trip() -> void:
	stop()
	boss.forget()
	office.clear()
	players.clear()


func active(pid: String) -> bool:
	return pid != "" and owner == pid and left > 0.0


## Qual domínio este jogador abre, ou "".
func kind(pid: String) -> String:
	return players.get(pid, {}).get("kind", "")


## O Inferno Baiano está valendo e é deste jogador.
func infernal(pid: String) -> bool:
	return active(pid) and kind(pid) == "taroba"


## A Espada do Inferno está na mão. Ela ocupa um dos dois espaços, e trocar de
## arma passa para o outro.
func has_sword(pid: String) -> bool:
	return infernal(pid) and int(_combat.loadout(pid).get("active", -1)) == inferno.slot


## Carga por ferir uma criatura: a parte da vida dela que o golpe tirou, vezes o
## que uma igual vale inteira (balance.json, "territorio"). Assim, arma forte,
## nível e dificuldade não enchem a barra mais depressa por criatura.
func struck(pid: String, foe: Dictionary, amount: float, hit := {}) -> void:
	if feral(pid) and not hit.get("wound", false) and hit.has("category"):
		wild.landed(foe, pid, hit.category, clock())
	elif copies(pid, "peludinho") and not hit.get("wound", false) and hit.get("category", "") not in plague.OWN and hit.has("category"):
		wild.landed(foe, pid, hit.category, plague.age)
	if float(foe.get("fades", 0.0)) > 0.0:
		return  # cópias não valem carga
	var rank := DungeonScaling.rank_of(foe.def, foe.get("rank", ""))
	_charge(pid, minf(foe.hp, amount) / maxf(1.0, foe.max_hp) * float(foe.get("share", 1.0)), rank)


## Carga por apanhar, pela parte da própria vida, contando o que o escudo segurou.
func suffered(pid: String, amount: float) -> void:
	_charge(pid, amount / maxf(1.0, _combat.player(pid).max_hp), "taken")


## Com o poder de raça ativo, a carga entra reduzida.
func _charge(pid: String, part: float, worth: String) -> void:
	var rules := DataRegistry.get_def("balance", "territorio")
	var pace := float(rules.power_pct) / 100.0 if _combat.player(pid).get("power", "") != "" else 1.0
	damage(pid, part * float(rules[worth]), pace)


func defeated(foe: Dictionary, category: String) -> void:
	if infernal(owner) and room.has_point(VillageMap.cell_of(foe.pos)):
		inferno.defeated(foe, category)
	elif infested(owner):
		plague.defeated(foe, targets(room))


func enemy_bound(id: String) -> bool:
	return (infernal(owner) and inferno.bound(id)) or boss.holds(id)


## Segundos que o domínio já durou.
func clock() -> float:
	return DURATION - left


## O Bicho Vai Pegar está valendo e é deste jogador: ele está numa das três formas.
func feral(pid: String) -> bool:
	return active(pid) and kind(pid) == "peludinho"


## Forma que o domínio dá a este jogador, ou "".
func shape_of(pid: String) -> String:
	return wild.shape_at(clock()) if feral(pid) else ""


## Peste Negra está valendo e é deste jogador: o Poder dele é o Rodízio.
func infested(pid: String) -> bool:
	return active(pid) and kind(pid) == "ratao"


## O Rodízio deste jogador está na vez deste personagem.
func copies(pid: String, lineage: String) -> bool:
	return infested(pid) and plague.copying() == lineage


## O Hexu deste jogador é o demônio.
func demonic(pid: String) -> bool:
	return infernal(pid) or copies(pid, "taroba")


## Força dos golpes que o Rodízio copia.
func borrowed(category: String) -> float:
	return plague.BORROWED if infested(owner) and category in plague.BORROWED_HITS else 1.0


## Os ratos levam o golpe no lugar do dono.
func shielded(pid: String) -> bool:
	return infested(pid) and plague.guard()


## Esta criatura está voando para a Carroça da Peste, ou já foi.
func carted(id: String) -> bool:
	return infested(owner) and plague.flying(id, clock())


## Dano das criaturas da sala.
func foe_damage(foe: Dictionary) -> float:
	return 1.0 - plague.weak(foe) if infested(owner) else 1.0


## Juízo Final valendo.
func judging() -> bool:
	return active(owner) and kind(owner) == "mariapolus"


## A criatura foge ou está presa na língua, e não age neste quadro.
func holds(foe: Dictionary, dt: float) -> bool:
	if infested(owner):
		return plague.holds(foe, dt) or (copies(owner, "peludinho") and wild.holds(foe, dt))
	return feral(owner) and wild.holds(foe, dt)


## Velocidade das criaturas da sala.
func pace(foe: Dictionary) -> float:
	if feral(owner):
		return wild.pace(foe)
	if infested(owner):
		return wild.pace(foe) * (1.0 - plague.weak(foe))
	return judgment.pace(clock()) if judging() and _inside(foe) else 1.0


func taken_mult(foe: Dictionary) -> float:
	if feral(owner):
		return wild.taken_mult(foe)
	if infested(owner):
		return wild.taken_mult(foe) * (1.0 + plague.weak(foe))
	return judgment.taken_mult(clock()) if judging() and _inside(foe) else 1.0


## A criatura não pode se curar agora.
func dry(foe: Dictionary) -> bool:
	return judging() and judgment.dry(clock()) and _inside(foe)


func _inside(foe: Dictionary) -> bool:
	return room.has_point(VillageMap.cell_of(foe.pos))


func locked(pid: String) -> bool:
	return frozen() or float(players.get(pid, {}).get("fatigue", 0)) > 10.0


func bonus(pid: String) -> float:
	if active(pid):
		return 50.0
	return -30.0 if float(players.get(pid, {}).get("fatigue", 0)) > 0 else 0.0


## Velocidade de ataque e de movimento a mais, em %: o Café da Firma.
func haste(pid: String) -> float:
	return office.haste() if active(pid) and kind(pid) == "clt" else 0.0


func bind_player(pid: String) -> void:
	if not _combat._map is DungeonMap:
		return
	var lent: String = _combat.training.stage.domain_of(pid)
	var own: String = lent if lent != "" else ModuleRegistry.get_module("quests").domain_of(pid)
	if own == "":
		players.erase(pid)
		return
	var sheet: Dictionary = _combat._character().sheet(pid)
	var level := int(sheet.progression.level)
	early[pid] = lent != "" or Unlocks.has_early_domain(sheet)  # na missão ele já abre, em qualquer nível
	if lent != "":
		level = maxi(level, StoryStage.DOMAIN_LEVEL)
	register(pid, level, true)
	players[pid].level = level
	players[pid].kind = own


## Onde está quem abriu o domínio, jogador ou chefe.
func spot_of(pid: String, other := Vector2.ZERO) -> Vector2:
	return _combat.enemies.get(pid, {}).get("pos", _combat._world().actor(pid).get("position", other))


func _standing(pid: String) -> bool:
	if pid == boss_id:
		return boss.standing()
	var actor: Dictionary = _combat._world().actor(pid)
	return not actor.is_empty() and not _combat.player(pid).get("down", true)


func request(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var map := _combat._world().map as DungeonMap
	if map == null or map != _combat._map or not _standing(pid):
		return Intent.fail("outside_dungeon")
	bind_player(pid)
	if not players.has(pid):
		return Intent.fail("domain_locked")
	if intent.payload.has("round"):
		if clash <= 0 or intent.payload.round != round_id or not taps.has(pid):
			return Intent.fail("invalid_round")
		tap(pid, round_id)
		return Intent.ok()
	var cell := VillageMap.cell_of(_combat._world().actor(pid).position)
	for fight in map.rooms:
		if not fight.closed or not fight.rect.has_point(cell):
			continue
		if not owner.is_empty() and fight.rect != room:
			continue
		if not activate(pid, not targets(fight.rect).is_empty()):
			return Intent.fail("domain_not_ready")
		room = fight.rect
		return Intent.ok()
	return Intent.fail("outside_fight")


func targets(bounds: Rect2i) -> Array:
	var out := []
	for foe: Dictionary in _combat.enemies.values():
		if foe.hp > 0 and foe.state != _combat.State.DEFEATED and bounds.has_point(VillageMap.cell_of(foe.pos)):
			out.append(foe)
	return out


func _deploy(pid: String) -> void:
	bots.clear()
	rain.clear()
	var ashes: Array = inferno.allies.map(func(a: Dictionary) -> Dictionary:
		return {"pos": a.pos, "kind": "cinzas_aliado", "left": inferno.IMPACT_TIME})
	inferno.clear()
	mother.clear()
	office.close()
	boss.clear()
	plague.clear()
	wild.clear()
	judgment.clear()
	if pid == boss_id:
		boss.deploy()
		return
	if kind(pid) == "taroba":
		inferno.deploy(pid, targets(room))
		inferno.impacts.assign(ashes)
		return
	inferno.impacts.assign(ashes)
	if kind(pid) == "crianca":
		mother.deploy()
		return
	if kind(pid) == "clt":
		office.deploy()
		return
	var pos: Vector2 = _combat._world().actor(pid).position
	if kind(pid) == "peludinho":
		wild.deploy(pos)
		return
	if kind(pid) == "mariapolus":
		judgment.deploy(pos)
		return
	if kind(pid) == "ratao":
		plague.deploy(pid, pos)
		return
	call_bots(pos)


func call_bots(pos: Vector2) -> void:
	_next_rain = 2.0
	for i in int(Effects.events("mendigo", 0).robots):
		bots.append({"pos": pos + Vector2.RIGHT.rotated(i * TAU / 3) * 14, "delay": 0.35 * i, "beam": 0.0, "aim": pos})


func _hit(foe: Dictionary, amount: float) -> void:
	_combat.strike(foe, owner, {"raw": amount, "crit": false, "element": "", "category": "sucata",
		"push": Vector2.ZERO, "stun": 0.0})


func simulate(dt: float) -> void:
	boss.watch(dt)
	if not owner.is_empty() and (not _standing(owner) or (challenger != "" and not _standing(challenger))):
		stop()
	if not frozen():
		office.age(dt)
		plague.fade(dt)
	if not frozen() and not infernal(owner):
		inferno.age_impacts(dt)
	if infernal(owner) and not frozen():
		var live := targets(room)
		if live.is_empty():
			stop()
		else:
			var step := minf(dt, left)
			var ending := step >= left
			inferno.simulate(DURATION - left, step, owner, live, (Vector2(room.position) + Vector2(room.size) * 0.5) * 16.0)
			tick(dt)
			if owner.is_empty():
				clear_effects(ending)
			elif targets(room).is_empty():
				clear_room()
				clear_effects(true)
		return
	if active(owner) and not frozen() and left <= dt and kind(owner) == "clt":
		office.rescind(owner, targets(room))
	tick(dt)
	if owner.is_empty():
		if room.has_area():
			clear_effects()
		return
	var live := targets(room)
	if live.is_empty():
		stop()
		return
	if frozen():
		return
	if owner == boss_id:
		boss.simulate(DURATION - left, dt)
		return
	if kind(owner) == "taroba":
		return
	if kind(owner) == "crianca":
		mother.simulate(dt, owner, live, room)
		return
	if kind(owner) == "clt":
		office.simulate(DURATION - left, owner, live)
		return
	if kind(owner) == "peludinho":
		wild.simulate(clock(), dt, owner, live)
		return
	if kind(owner) == "mariapolus":
		judgment.simulate(clock(), dt, owner, live)
		return
	if kind(owner) == "ratao":
		plague.simulate(clock(), dt, owner, live, room)
		return
	scrap(dt, live)


## Os robôs atiram e o entulho cai.
func scrap(dt: float, live: Array) -> void:
	var level := int(players[owner].level)
	for i in bots.size():
		var robot: Dictionary = bots[i]
		var foe: Dictionary = live[i % live.size()]
		if foe.hp <= 0:
			continue
		var goal: Vector2 = foe.pos + Vector2.RIGHT.rotated(i * TAU / 3.0 + left * 0.7) * 18
		goal = goal.clamp(Vector2(room.position * 16) + Vector2.ONE * 7, Vector2(room.end * 16) - Vector2.ONE * 7)
		robot.pos = robot.pos.move_toward(goal, dt * 78.0)
		robot.delay -= dt
		robot.beam = maxf(0, robot.beam - dt)
		if robot.delay <= 0 and robot.pos.distance_to(foe.pos) <= 56 and foe.hp > 0:
			robot.delay = ROBOT_PERIOD
			robot.aim = foe.pos
			robot.beam = 0.16
			_hit(foe, 1.0 + level * 0.12)
	_next_rain -= dt
	if _next_rain <= 0:
		_next_rain += RAIN_PERIOD
		for foe: Dictionary in live.slice(0, 3):
			rain.append({"pos": foe.pos, "delay": 0.65})
	for drop: Dictionary in rain:
		var before := float(drop.delay)
		drop.delay -= dt
		if before > 0 and drop.delay <= 0:
			for foe: Dictionary in live:
				if foe.hp > 0 and drop.pos.distance_to(foe.pos) <= RADIUS:
					_hit(foe, 4.0 + 0.3 * level)
	rain = rain.filter(func(d: Dictionary) -> bool: return d.delay > -0.32)


func snapshot() -> Dictionary:
	return {"players": players, "owner": owner, "left": left, "intro": intro, "bots": bots,
		"rain": rain, "room": room, "clash": clash, "challenger": challenger, "round_id": round_id, "taps": taps,
		"inferno": inferno.snapshot(), "mother": mother.snapshot(), "office": office.snapshot(),
		"boss": boss.snapshot(), "wild": wild.snapshot(), "judgment": judgment.snapshot(),
		"plague": plague.snapshot()}.duplicate(true)


func apply(data: Dictionary) -> void:
	players = data.get("players", {})
	owner = data.get("owner", "")
	left = data.get("left", 0.0)
	intro = data.get("intro", 0.0)
	bots = data.get("bots", [])
	rain = data.get("rain", [])
	room = data.get("room", Rect2i())
	clash = data.get("clash", 0.0)
	challenger = data.get("challenger", "")
	round_id = data.get("round_id", 0)
	taps = data.get("taps", {})
	inferno.apply(data.get("inferno", {}))
	mother.apply(data.get("mother", {}))
	office.apply(data.get("office", {}))
	boss.apply(data.get("boss", {}))
	wild.apply(data.get("wild", {}))
	judgment.apply(data.get("judgment", {}))
	plague.apply(data.get("plague", {}))
