extends GameModule
## Módulo 04 — interações do cenário das vilas: sentar, deitar na rede, lampiões,
## frutas, poços, placas e coisas escondidas. Pontos em data/spots.json. A ficha
## guarda em sheet.secrets o que o personagem já achou.

const RESTING := ["banco", "rede"]
const SNORE_S := 2.4

## Tudo que o host decide e o amigo vê.
var poses: Dictionary = {}  # player_id -> {spot, time}
var dark: Dictionary = {}   # lampião apagado -> true
var picked: Dictionary = {} # fruteira -> segundos até dar de novo
var inside: Dictionary = {} # player_id -> {room, at, facing, lying, game}: quem está num cômodo

var _map: VillageMap = null
var _knocks: Array[Vector2] = []  # portas batidas, que soam no próximo quadro


func _init() -> void:
	id = "scenery"
	agent = 4
	title = "Interações do cenário"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy"]


func setup() -> void:
	GameSession.register_handler("scenery.use", _on_use)
	GameSession.register_handler("scenery.knock", _on_knock)
	GameSession.register_handler("scenery.room", _on_room)


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "scenery")


static func def(spot: String) -> Dictionary:
	return DataRegistry.get_def("spots", spot)


static func base_of(spot: Dictionary) -> Vector2:
	return Vector2(spot.base[0], spot.base[1])


func clear() -> void:
	poses.clear()
	dark.clear()
	picked.clear()
	inside.clear()


func found(player_id: String, spot: String) -> bool:
	return spot in _character().sheet(player_id).get("secrets", [])


## Pontos da rua no mapa atual.
func spots() -> Array:
	if _world().map == null or _world().map.area == "masmorra":
		return []
	return VillageMap.spots_of(_world().map.region_id, _world().map.area).filter(func(s: Dictionary) -> bool: return not s.has("room"))


## Ponto mais próximo que ainda serve para algo, ou {}.
func near(player_id: String, reach := float(rules().range)) -> Dictionary:
	var actor: Dictionary = _world().actor(player_id)
	var best := {}
	if actor.is_empty():
		return best
	if poses.has(player_id):
		return def(poses[player_id].spot)
	for spot: Dictionary in spots():
		var distance: float = actor.position.distance_to(base_of(spot))
		if distance <= reach and is_ready(player_id, spot):
			best = spot
			reach = distance
	return best


func is_ready(player_id: String, spot: Dictionary) -> bool:
	match spot.kind:
		"segredo":
			return not found(player_id, spot.id)
		"fruta":
			return not picked.has(spot.id)
		"banco", "rede":
			return not poses.values().any(func(p: Dictionary) -> bool: return p.spot == spot.id)
	return true


func label(player_id: String, spot: Dictionary) -> String:
	if poses.has(player_id):
		return "Levantar"
	if spot.kind == "lampiao":
		return ("Acender o " if dark.has(spot.id) else "Apagar o ") + str(spot.label)
	return spot.label


func tick(delta: float) -> void:
	if _world().map != _map:
		_map = _world().map
		clear()
	if not GameSession.is_authority():
		return
	for door in _knocks:
		_combat().notice(door, "Toc, toc!")
	_knocks.clear()
	for pid: String in inside.keys():  # saiu da porta ou da sala de jogo
		if _world().near_place(pid) != inside[pid].room:
			inside.erase(pid)
	for spot: String in picked.keys():
		picked[spot] -= delta
		if picked[spot] <= 0.0:
			picked.erase(spot)
	for pid: String in poses.keys():
		var actor: Dictionary = _world().actor(pid)
		var pose: Dictionary = poses[pid]
		# Andar, esquivar ou ser levado a outro lugar levanta.
		if actor.is_empty() or actor.dir != Vector2.ZERO or actor.dodge_left > 0.0 or actor.position != pose.at:
			poses.erase(pid)
			continue
		var before := int(pose.time / SNORE_S)
		pose.time += delta
		if def(pose.spot).kind == "rede" and int(pose.time / SNORE_S) > before:
			_combat().notice(base_of(def(pose.spot)) + Vector2(-10, -14), "Zzz")


func _on_use(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var spot := def(str(intent.payload.get("spot", "")))
	if spot.is_empty() or not _character().has_character(pid):
		return Intent.fail("bad_spot")
	if poses.has(pid):
		poses.erase(pid)
		return Intent.ok({"kind": "levantar", "spot": spot.id})
	if spot.has("room"):
		if _world().near_place(pid) != spot.room:
			return Intent.fail("too_far")
	elif spot not in spots() or _world().actor(pid).get("position", Vector2.INF).distance_to(base_of(spot)) > float(rules().range):
		return Intent.fail("too_far")
	if not is_ready(pid, spot):
		return Intent.fail("not_ready")
	var changes := {"kind": spot.kind, "spot": spot.id}
	match spot.kind:
		"banco", "rede":
			poses[pid] = {"spot": spot.id, "time": 0.0, "at": _world().actor(pid).position}
		"lampiao":
			if not dark.erase(spot.id):
				dark[spot.id] = true
		"fruta":
			var amount: int = _alchemy().add_item(pid, spot.item, int(rules().fruit_amount))
			if amount <= 0:
				return Intent.fail("full")
			picked[spot.id] = float(rules().fruit_s)
			changes.merge({"item": spot.item, "amount": amount})
		"segredo":
			_character().sheet(pid).get_or_add("secrets", []).append(spot.id)
			_character().add_coins(pid, int(spot.coins))
			changes.coins = int(spot.coins)
	return Intent.ok(changes)


## Onde o jogador está dentro de um cômodo (data/rooms.json). room "" sai.
func _on_room(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var p: Dictionary = intent.payload
	var room := str(p.get("room", ""))
	if room == "":
		inside.erase(pid)
		return Intent.ok()
	if not DataRegistry.has_def("rooms", room):
		return Intent.fail("bad_room")
	if _world().near_place(pid) != room:
		return Intent.fail("too_far")
	for key: String in ["x", "y"]:
		if (p.get(key) is not float and p.get(key) is not int) or not is_finite(p[key]):
			return Intent.fail("bad_position")
	var game := str(p.get("game", ""))
	inside[pid] = {"room": room, "at": clamp_to_floor(room, Vector2(p.x, p.y)),
		"facing": p.facing if p.get("facing") in ["up", "down", "left", "right"] else "down",
		"lying": p.get("lying") is bool and p.lying, "game": game if DataRegistry.has_def("arcade_games", game) else ""}
	return Intent.ok()


static func clamp_to_floor(room: String, point: Vector2) -> Vector2:
	var f: Array = DataRegistry.get_def("rooms", room).floor
	return point.clamp(Vector2(f[0], f[1]), Vector2(f[0] + f[2], f[1] + f[3]))


## Os outros jogadores que estão no mesmo cômodo.
func guests(player_id: String, room: String) -> Array:
	return inside.keys().filter(func(pid: String) -> bool: return pid != player_id and inside[pid].room == room)


## Bater numa porta fechada: todos ouvem.
func _on_knock(intent: Dictionary) -> Dictionary:
	var place: String = _world().near_place(intent.player_id)
	if place == "":
		return Intent.fail("too_far")
	_knocks.append(VillageMap.center_of(_world().map.places[place]) + Vector2(0, -22))
	return Intent.ok({"place": place})


func net_state() -> Dictionary:
	var sitting := {}
	for pid: String in poses:
		sitting[pid] = poses[pid].spot
	return {"poses": sitting, "dark": dark.keys(), "picked": picked.keys(), "inside": inside.duplicate(true)}


func net_apply(state: Dictionary) -> void:
	clear()
	for pid: String in state.get("poses", {}):
		poses[pid] = {"spot": state.poses[pid], "time": 0.0}
	inside = state.get("inside", {})
	for spot: String in state.get("dark", []):
		dark[spot] = true
	for spot: String in state.get("picked", []):
		picked[spot] = 1.0


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for spot in DataRegistry.list_defs("spots"):
		if spot.kind == "fruta" and not DataRegistry.has_def("ingredients", spot.item):
			errs.append("fruteira %s dá um item que não existe" % spot.id)
		if spot.has("room") and not DataRegistry.has_def("rooms", spot.room):
			errs.append("ponto %s num cômodo que não existe" % spot.id)
	for room in DataRegistry.list_defs("rooms"):
		if not DataRegistry.has_def("places", room.id):
			errs.append("cômodo sem lugar: %s" % room.id)
		for item: Dictionary in room.items:
			if item.has("game") and not DataRegistry.has_def("arcade_games", item.game):
				errs.append("máquina sem jogo em %s" % room.id)
			if item.has("secret") and not DataRegistry.has_def("spots", item.secret):
				errs.append("gaveta com segredo que não existe em %s" % room.id)
	return errs
