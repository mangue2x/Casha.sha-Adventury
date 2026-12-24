extends GameModule
## Módulo 04 — interações do cenário das vilas: sentar, deitar na rede, lampiões,
## frutas, poços, placas e coisas escondidas. Pontos em data/spots.json. A ficha
## guarda em sheet.secrets o que o personagem já achou.

const RESTING := ["banco", "rede"]
const SNORE_S := 2.4
const HALF_BODY := 5.0    # meia largura de quem anda: o ombro também não entra no móvel
const TALK_REACH := 56.0  # de quem passeia pela sala, com folga para a mesa

## Tudo que o host decide e o amigo vê.
var poses: Dictionary = {}  # player_id -> {spot, time}
var dark: Dictionary = {}   # lampião apagado -> true
var picked: Dictionary = {} # fruteira -> segundos até dar de novo
var inside: Dictionary = {} # player_id -> {room, at, facing, lying, game}: quem está num cômodo

var _map: VillageMap = null
var _lamps_at := -1  # 1 com os lampiões da noite, 0 com os do dia, -1 por decidir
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


## Os da trilha dos arredores mudam com o mapa.
static func base_of(spot: Dictionary) -> Vector2:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	if map != null and map.marks.has(spot.get("id", "")):
		return VillageMap.center_of(map.marks[spot.id])
	return Vector2(spot.base[0], spot.base[1])


func clear() -> void:
	poses.clear()
	dark.clear()
	picked.clear()
	inside.clear()
	_lamps_at = -1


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
		"pista":  # só quem procura vê: uma missão ou um rumor por conferir
			return _quests().wants(player_id, spot.id) != "" or _rumors().is_waiting(player_id, spot.id)
		"fruta":
			return not picked.has(spot.id)
		"banco", "rede":
			return not poses.values().any(func(p: Dictionary) -> bool: return p.spot == spot.id)
		"pessoa":
			return ModuleRegistry.get_module("bell").shows(player_id, spot)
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
	_tend_lamps()
	for door in _knocks:
		_combat().notice(door, "Toc, toc!")
	_knocks.clear()
	for pid: String in inside.keys():  # saiu da porta ou da sala de jogo
		if _world().near_place(pid) != place_of(inside[pid].room):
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


## Os lampiões acendem ao anoitecer e apagam de manhã. Quem mexe num deles muda só
## aquele, até a próxima virada.
func _tend_lamps() -> void:
	var sky := ModuleRegistry.get_module("sky")
	var now := int(sky.darkness(sky.hour()) > 0.0)
	if now == _lamps_at:
		return
	_lamps_at = now
	dark.clear()
	if now == 0:
		for spot: Dictionary in spots():
			if spot.kind == "lampiao":
				dark[spot.id] = true


## O que se lê neste ponto agora: à noite e na chuva alguns mudam.
func text_of(spot: Dictionary) -> String:
	var sky := ModuleRegistry.get_module("sky")
	var lines: Array = spot.get("lines", [spot.get("text", "")])
	if spot.has("rain") and float(sky.weather_def().rain) > 0.0:
		lines = spot.rain
	elif spot.has("night") and sky.is_night():
		lines = spot.night
	return lines.pick_random()


func _on_use(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var spot := def(str(intent.payload.get("spot", "")))
	if spot.is_empty() or not _character().has_character(pid):
		return Intent.fail("bad_spot")
	if poses.has(pid):
		poses.erase(pid)
		return Intent.ok({"kind": "levantar", "spot": spot.id})
	if spot.has("room"):
		if _world().near_place(pid) != place_of(spot.room):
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
		"pista":
			_quests().learn(pid, spot.id)
	_rumors().check(pid, "ponto", spot.id)
	return Intent.ok(changes)


## Onde o jogador está dentro de um cômodo (data/rooms.json). room "" sai.
func _on_room(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var p: Dictionary = intent.payload
	var room := str(p.get("room", ""))
	if room == "":
		inside.erase(pid)
		_homes().remember_room(pid, "")
		return Intent.ok()
	if not DataRegistry.has_def("rooms", room):
		return Intent.fail("bad_room")
	if _world().near_place(pid) != place_of(room):
		return Intent.fail("too_far")
	# Um cômodo de dentro só se alcança pela porta interna, ou voltando ao jogo nele.
	var from: String = inside.get(pid, {}).get("room", "")
	if room != place_of(room) and from != room and not linked(from, room) and _homes().room_to_resume(pid) != room:
		return Intent.fail("closed_door")
	if from != room and not ModuleRegistry.get_module("bell").is_open(pid, room):
		return Intent.fail("locked_door")
	for key: String in ["x", "y"]:
		if (p.get(key) is not float and p.get(key) is not int) or not is_finite(p[key]):
			return Intent.fail("bad_position")
	var game := str(p.get("game", ""))
	inside[pid] = {"room": room, "at": clamp_to_floor(room, Vector2(p.x, p.y)),
		"facing": p.facing if p.get("facing") in ["up", "down", "left", "right"] else "down",
		"lying": p.get("lying") == true and not guests(pid, room).any(func(other: String) -> bool: return inside[other].lying), "game": game if DataRegistry.has_def("arcade_games", game) else ""}
	_homes().remember_room(pid, room)
	return Intent.ok()


## O jogador está ao lado desta pessoa, numa sala ou num ponto da rua? Quem muda
## de lugar durante a missão só conta onde este jogador o vê.
func beside(player_id: String, npc: String) -> bool:
	var here: Dictionary = inside.get(player_id, {})
	if here.is_empty():
		var me: Vector2 = _world().actor(player_id).get("position", Vector2.INF)
		return spots().any(func(s: Dictionary) -> bool:
			return s.get("npc", "") == npc and is_ready(player_id, s) and me.distance_to(base_of(s)) <= TALK_REACH)
	return pieces(here.room, player_id).any(func(i: Dictionary) -> bool:
		if i.get("npc", "") != npc:
			return false
		var at: Vector2 = ModuleRegistry.get_module("patrons").place_of(npc) if i.kind == "fregues" else Vector2(i.at[0], i.at[1])
		return here.at.distance_to(at) <= TALK_REACH)


## Lugar da vila a que o cômodo pertence: ele mesmo, se não for um anexo.
static func place_of(room: String) -> String:
	return str(DataRegistry.get_def("rooms", room).get("place", room))


## Peças do cômodo neste mapa. `only` limita a peça às vilas natais ("vila"),
## `region`, a uma região (e `only`, então, a uma área dela), `quest`, a quem já
## aceitou a missão, e when/until, à hora de O Sino sem Corda.
func pieces(room: String, player_id := "") -> Array:
	return DataRegistry.get_def("rooms", room).get("items", []).filter(func(i: Dictionary) -> bool:
		if i.has("prologue") and ModuleRegistry.get_module("prologue").step(player_id) != "casa":
			return false
		if i.has("quest") and not (_character().has_character(player_id) and _quests().has_started(player_id, i.quest)):
			return false
		if player_id != "" and not ModuleRegistry.get_module("bell").shows(player_id, i):
			return false
		return _belongs(i))


## Os móveis sem uso do cômodo neste mapa.
func decor(room: String) -> Array:
	return DataRegistry.get_def("rooms", room).get("decor", []).filter(_belongs)


func _belongs(i: Dictionary) -> bool:
	if not i.has("only") and not i.has("region"):
		return true
	var map: VillageMap = _world().map
	if map == null or map.area != i.get("only", map.area):
		return false
	return map.region_id == i.region if i.has("region") else not IslandMap.exists(map.region_id)


## Há uma porta interna de um cômodo para o outro?
func linked(from: String, to: String) -> bool:
	return pieces(from).any(func(i: Dictionary) -> bool: return i.get("to", "") == to)


## Retângulos por onde se anda: `zones` ou, sem elas, `floor`.
static func zones(room: String) -> Array:
	var def_room := DataRegistry.get_def("rooms", room)
	return def_room.get("zones", [def_room.floor]).map(func(z: Array) -> Rect2: return Rect2(z[0], z[1], z[2], z[3]))


## O que os móveis ocupam no chão.
static func solids(room: String) -> Array:
	var def_room := DataRegistry.get_def("rooms", room)
	return (def_room.items + def_room.get("decor", [])).filter(func(i: Dictionary) -> bool: return i.has("solid")).map(func(i: Dictionary) -> Rect2:
		return Rect2(i.at[0] - i.solid[0] / 2.0, i.at[1] - i.solid[1], i.solid[0], i.solid[1]))


## O mesmo, com a folga do corpo: onde o ponto dos pés de quem anda não entra.
static func _barriers(room: String) -> Array:
	return solids(room).map(func(r: Rect2) -> Rect2: return r.grow_individual(HALF_BODY, 0.0, HALF_BODY, 0.0))


## Dá para pisar neste ponto?
static func is_free(room: String, point: Vector2) -> bool:
	return _nearest(zones(room), point) == point and not _covered(_barriers(room), point)


## Ponto livre mais perto de `point`: dentro de uma zona e fora dos móveis.
static func clamp_to_floor(room: String, point: Vector2) -> Vector2:
	var areas := zones(room)
	var best := _nearest(areas, point)
	var blocks := _barriers(room)
	if not _covered(blocks, best):
		return best
	var out := Vector2.INF
	for b: Rect2 in blocks:
		for edge: Vector2 in [Vector2(best.x, b.end.y), Vector2(best.x, b.position.y), Vector2(b.position.x, best.y), Vector2(b.end.x, best.y),
				b.position, b.end, Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.position.y)]:
			if _nearest(areas, edge) == edge and not _covered(blocks, edge) and edge.distance_to(best) < out.distance_to(best):
				out = edge
	return best if out == Vector2.INF else out


static func _nearest(areas: Array, point: Vector2) -> Vector2:
	var best := Vector2.INF
	for a: Rect2 in areas:
		var spot := point.clamp(a.position, a.end)
		if best == Vector2.INF or spot.distance_to(point) < best.distance_to(point):
			best = spot
	return best


static func _covered(blocks: Array, point: Vector2) -> bool:
	return blocks.any(func(b: Rect2) -> bool:
		return point.x > b.position.x and point.x < b.end.x and point.y > b.position.y and point.y < b.end.y)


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
	return {"poses": sitting, "dark": dark.keys(), "picked": picked.keys(), "inside": inside.duplicate(true),
		"bell": ModuleRegistry.get_module("bell").net_state()}


func net_apply(state: Dictionary) -> void:
	clear()
	for pid: String in state.get("poses", {}):
		poses[pid] = {"spot": state.poses[pid], "time": 0.0}
	inside = state.get("inside", {})
	ModuleRegistry.get_module("bell").net_apply(state.get("bell", {}))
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


func _homes() -> GameModule:
	return ModuleRegistry.get_module("homes")


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func _rumors() -> GameModule:
	return ModuleRegistry.get_module("rumors")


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
		if not DataRegistry.has_def("places", place_of(room.id)):
			errs.append("cômodo sem lugar: %s" % room.id)
		for item: Dictionary in room.items:
			if item.has("game") and not DataRegistry.has_def("arcade_games", item.game):
				errs.append("máquina sem jogo em %s" % room.id)
			if item.has("secret") and not DataRegistry.has_def("spots", item.secret):
				errs.append("gaveta com segredo que não existe em %s" % room.id)
			if item.has("to") and (not DataRegistry.has_def("rooms", item.to) or place_of(item.to) != place_of(room.id)):
				errs.append("porta de %s para um cômodo que não é da casa" % room.id)
			elif item.has("to") and not DataRegistry.get_def("rooms", item.to).items.any(func(i: Dictionary) -> bool: return i.get("to", "") == room.id):
				errs.append("porta de %s sem volta em %s" % [room.id, item.to])
	return errs
