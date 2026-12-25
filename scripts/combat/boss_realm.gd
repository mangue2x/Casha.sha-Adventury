extends RefCounted
## O que os domínios de chefe têm em comum: o relógio, a ordem dos poderes, o dano,
## o chefe preso ao golpe e os corpos de mentira. `acts` guarda o estado de cada
## poder valendo e vai inteiro pela rede; a tela desenha só a partir dele.
const PROP := "cena"     # `mood` dos corpos de mentira, que a tela do domínio desenha
const AWAY := "fora"     # `mood` do chefe escondido
const EDGE := 8.0        # distância que tudo guarda da parede

var time := 0.0
var open_left := 0.0     # segundos de dano cheio
var acts := {}           # poder -> estado
var area := Rect2()
var room := Rect2i()
var rules := {}
var lead := {}           # o chefe; só no anfitrião
var _step := 0
var _props := {}         # criatura -> para que serve
var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func start(e: Dictionary, bounds: Rect2i) -> void:
	lead = e
	rules = DataRegistry.get_def("boss_domains", e.type)
	_place(bounds)


func _place(bounds: Rect2i) -> void:
	room = bounds
	area = Rect2(bounds.position * VillageMap.TILE, bounds.size * VillageMap.TILE)


## Tudo que o domínio pôs na sala vai embora.
func finish() -> void:
	acts.clear()
	open_left = 0.0
	drop_props()
	if lead.get("mood", "") == AWAY:
		lead.mood = ""


func simulate(clock: float, dt: float) -> void:
	time = clock
	open_left = maxf(0.0, open_left - dt)
	while _step < rules.plan.size() and time >= float(rules.plan[_step][0]):
		begin(rules.plan[_step][1])
		_step += 1
	for id: String in _props.keys():
		if not _props.has(id):
			continue  # o que caiu antes já desfez os outros
		var body: Dictionary = _combat.enemies.get(id, {})
		if body.is_empty() or body.state == _combat.State.DEFEATED:
			var role: String = _props[id]
			_props.erase(id)
			fell(role, id, body)
	for power: String in acts.keys():
		if acts.has(power):
			step(power, acts[power], dt)


# --- Cada domínio diz o seu


func begin(_power: String) -> void:
	pass


func step(_power: String, _act: Dictionary, _dt: float) -> void:
	pass


## Um corpo de mentira caiu. `body.hurt_by` diz quem bateu.
func fell(_role: String, _id: String, _body: Dictionary) -> void:
	pass


## O chefe está preso a um golpe.
func casting() -> bool:
	return false


func slow_pct() -> float:
	return 0.0


# --- Peças


func holds(id: String) -> bool:
	return _props.has(id) or (id == lead.get("id", "") and casting())


func taken_mult() -> float:
	return 1.0 if open_left > 0.0 else float(rules.closed_mult)


## Acharam a brecha: dano cheio por alguns segundos.
func open(text: String) -> void:
	open_left = float(rules.open_s)
	_combat.notice(lead.pos + Vector2(0, -20), text)


## Larga o que estava fazendo e vai para o lugar do golpe.
func grip(pos: Vector2) -> void:
	if pos.distance_to(lead.pos) > 20.0:
		_combat.events.append({"type": "puff", "pos": lead.pos})
		_combat.events.append({"type": "puff", "pos": pos})
	lead.pos = pos
	lead.cooldown = maxf(lead.cooldown, 1.2)
	if lead.state != _combat.State.STUNNED:
		_combat._set_state(lead, _combat.State.CHASE)


func say(power: String) -> void:
	_combat.notice(lead.pos + Vector2(0, -20), rules.titles[power])


func warning(seconds: float) -> float:
	return _combat.bosses._warning(seconds)


func by_mode(table: Dictionary) -> int:
	return int(table.get(_combat.difficulty().id, table[""]))


func fighters() -> Array:
	return _combat.bosses.standing().filter(func(pid: String) -> bool: return area.has_point(at(pid)))


func at(pid: String) -> Vector2:
	return _combat._world().actor(pid).get("position", Vector2.INF)


## Corações certos, como na regra do poder: só a dificuldade e o tamanho do grupo
## mudam a conta, não o nível do chefe.
func hurt(pid: String, hearts: float, by := {}) -> void:
	if _combat._players.has(pid):
		_combat._hurt_player(pid, 1, _combat._enemy_damage(lead) * hearts / 2.0, lead.def.element, by)


## O jogador mais perto de um ponto, ou "".
func nearest(pos: Vector2, among: Array) -> String:
	var best := ""
	var gap := INF
	for pid: String in among:
		if at(pid).distance_to(pos) < gap:
			gap = at(pid).distance_to(pos)
			best = pid
	return best


## Meio do grupo.
func crowd() -> Vector2:
	var all := fighters()
	if all.is_empty():
		return area.get_center()
	var sum := Vector2.ZERO
	for pid: String in all:
		sum += at(pid)
	return sum / all.size()


func inside(pos: Vector2, edge := EDGE) -> Vector2:
	return pos.clamp(area.position + Vector2.ONE * edge, area.end - Vector2.ONE * edge)


## O lugar livre mais perto, fora de caixas e pilares.
func free_near(pos: Vector2) -> Vector2:
	var map: VillageMap = _combat._map
	var home := VillageMap.cell_of(inside(pos, 24.0))
	for reach in 6:
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var cell := home + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == reach and room.grow(-1).has_point(cell) and map.is_free(cell):
					return pos if reach == 0 else VillageMap.center_of(cell)
	return VillageMap.center_of(home)


## Um corpo de mentira, que cai no primeiro golpe e não vale prêmio. Usa a ficha do
## chefe para não virar uma criatura nova no jogo.
func prop(role: String, pos: Vector2, radius: float) -> String:
	var id: String = _combat.spawn_enemy(lead.type, pos, lead.level)
	var body: Dictionary = _combat.enemies[id]
	body.def = body.def.duplicate(true)
	body.def.radius = radius
	body.merge({"hp": 1, "max_hp": 1, "fades": 9999.0, "mood": PROP}, true)
	_combat._set_state(body, _combat.State.CHASE)
	_props[id] = role
	return id


func drop_props(role := "") -> void:
	for id: String in _props.keys():
		if role != "" and _props[id] != role:
			continue
		_props.erase(id)
		if _combat.enemies.has(id) and _combat.enemies[id].state != _combat.State.DEFEATED:
			_combat.elites.vanish(_combat.enemies[id])


func snapshot() -> Dictionary:
	return {"kind": get("KIND"), "time": time, "open": open_left, "acts": acts}


func apply(data: Dictionary, bounds: Rect2i) -> void:
	time = data.time
	open_left = data.open
	acts = data.acts
	rules = DataRegistry.get_def("boss_domains", data.kind)
	_place(bounds)
