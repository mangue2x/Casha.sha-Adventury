extends GameModule
## Módulo 04 — Pesca.
## O host guarda a linha de cada jogador e sorteia o peixe; o jogador só pede
## para lançar e para puxar. As espécies ficam em data/fish.json e o registro de
## cada um em journal.fish, {id: quantidade}.
##
## Fases: lancar, esperar, beliscar (engana), fisgar (é a hora de puxar),
## recolher, mostrar e escapou.

const ROD := "vara_de_pesca"
const SPOT_RANGE := 14.0
const TIMES := {"lancar": 0.4, "beliscar": 0.4, "recolher": 0.7, "mostrar": 1.6, "escapou": 0.7}
const WAIT := Vector2(1.6, 4.5)
const TEASE_CHANCE := 0.45
const NET_GRACE := 0.2  # o amigo vê a boia afundar um pouco depois do host

var rng := RandomNumberGenerator.new()
## player_id -> {phase, left, spot, fish, fresh, kept, from}
var casts: Dictionary = {}

var _map: VillageMap = null


func _init() -> void:
	id = "fishing"
	agent = 4
	title = "Pesca"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("fishing.cast", _on_cast)
	GameSession.register_handler("fishing.pull", _on_pull)


func has_rod(player_id: String) -> bool:
	return _alchemy().count(player_id, ROD) > 0


## Espécies que o jogador já pescou: {id: quantidade}.
func record(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("journal", {}).get("fish", {})


## Ponto de pesca ao alcance, ou -1.
func near_spot(player_id: String) -> int:
	var actor: Dictionary = _world().actor(player_id)
	var best := -1
	var best_distance := SPOT_RANGE
	if actor.is_empty() or _world().map == null:
		return best
	for i: int in _world().map.fishing.size():
		var distance: float = actor.position.distance_to(VillageMap.center_of(_world().map.fishing[i][0]))
		if distance <= best_distance:
			best = i
			best_distance = distance
	return best


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	if _world().map != _map:
		_map = _world().map
		casts.clear()
	for pid: String in casts.keys():
		var c: Dictionary = casts[pid]
		var a: Dictionary = _world().actor(pid)
		# Andar, esquivar ou cair larga a vara.
		if a.is_empty() or a.frozen or a.dir != Vector2.ZERO or a.position.distance_to(c.from) > 2.0:
			casts.erase(pid)
			continue
		c.left -= maxf(delta, 0.0)
		if c.left <= 0.0:
			_next_phase(pid, c)


func _next_phase(pid: String, c: Dictionary) -> void:
	match c.phase:
		"lancar":
			_set_phase(c, "esperar", rng.randf_range(WAIT.x, WAIT.y))
			c.tease = rng.randf() < TEASE_CHANCE
		"esperar":
			if c.tease:
				c.tease = false
				_set_phase(c, "beliscar", TIMES.beliscar)
			else:
				c.fish = roll(rng.randf())
				_set_phase(c, "fisgar", float(DataRegistry.get_def("fish", c.fish).window_s)
					+ (0.0 if pid == GameSession.local_player_id else NET_GRACE))
		"beliscar":
			_set_phase(c, "esperar", rng.randf_range(0.8, 2.0))
		"fisgar":
			c.fish = ""
			_set_phase(c, "escapou", TIMES.escapou)
		"recolher":
			_set_phase(c, "mostrar", TIMES.mostrar)
		_:
			casts.erase(pid)


func _set_phase(c: Dictionary, phase: String, time: float) -> void:
	c.phase = phase
	c.left = time


## Espécie sorteada por um número de 0 a 1, conforme o peso de cada uma.
static func roll(at: float) -> String:
	var fish := DataRegistry.list_defs("fish")
	var total := 0.0
	for f: Dictionary in fish:
		total += float(f.weight)
	at *= total
	for f: Dictionary in fish:
		at -= float(f.weight)
		if at < 0.0:
			return f.id
	return fish[0].id


func _on_cast(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var a: Dictionary = _world().actor(pid)
	if a.is_empty():
		return Intent.fail("not_in_world")
	if a.frozen:
		return Intent.fail("down")
	if casts.has(pid):
		return Intent.fail("already_fishing")
	var spot := near_spot(pid)
	if spot < 0:
		return Intent.fail("too_far")
	if not has_rod(pid):
		return Intent.fail("no_rod")
	for other: Dictionary in casts.values():
		if other.spot == spot:
			return Intent.fail("busy")
	a.dir = Vector2.ZERO
	a.facing = "right" if _world().map.fishing[spot][1].x > _world().map.fishing[spot][0].x else "left"
	casts[pid] = {"phase": "lancar", "left": TIMES.lancar, "spot": spot, "fish": "", "fresh": false, "kept": true,
		"tease": false, "from": a.position}
	return Intent.ok({"player_id": pid, "spot": spot})


func _on_pull(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not casts.has(pid):
		return Intent.fail("not_fishing")
	var c: Dictionary = casts[pid]
	if c.phase in ["recolher", "mostrar", "escapou"]:
		return Intent.fail("not_now")
	if c.phase != "fisgar":
		c.fish = ""
		_set_phase(c, "escapou", TIMES.escapou)
		return Intent.ok({"player_id": pid, "fish": ""})
	# O peixe já é do jogador aqui; o resto é só animação.
	var journal: Dictionary = _character().sheet(pid).journal
	if not journal.has("fish"):
		journal["fish"] = {}
	c.fresh = not journal.fish.has(c.fish)
	journal.fish[c.fish] = int(journal.fish.get(c.fish, 0)) + 1
	c.kept = _alchemy().add_item(pid, c.fish, 1) > 0
	_set_phase(c, "recolher", TIMES.recolher)
	EventBus.fish_caught.emit(pid, c.fish)
	return Intent.ok({"player_id": pid, "fish": c.fish})


func net_state() -> Dictionary:
	var out := {}
	for pid: String in casts:
		var c: Dictionary = casts[pid]
		# A espécie só aparece depois da captura.
		out[pid] = [c.phase, c.left, c.spot, c.fish if c.phase in ["recolher", "mostrar"] else "", c.fresh, c.kept]
	return out


func net_apply(state: Dictionary) -> void:
	casts.clear()
	for pid: String in state:
		var s: Array = state[pid]
		casts[pid] = {"phase": s[0], "left": s[1], "spot": s[2], "fish": s[3], "fresh": s[4], "kept": s[5]}


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for f in DataRegistry.list_defs("fish"):
		if float(f.weight) <= 0.0 or float(f.window_s) < 0.3 or int(f.price) < 1:
			errs.append("peixe %s com números inválidos" % f.id)
	if not DataRegistry.has_def("tools", ROD):
		errs.append("vara de pesca sem definição")
	return errs
