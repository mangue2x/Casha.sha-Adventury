extends GameModule
## Módulo 05 — Bora Bora: remessas e vendas dos selos. O host guarda o estoque na
## campanha (world_changes.bora) e decide distância, preço, saldo e espaço; o
## cliente só diz qual rótulo quer. O dia do jogo é o número de expedições
## concluídas: o relógio do aparelho nunca conta.

const CHARGES := 3          # cada unidade vendida enche um atalho
const REACH := 46.0         # do vendedor até o cliente
const NOWHERE := Vector2i(-1, -1)
const REQUESTS_KEPT := 64
const DELIVERY := "jose_delivery"
const STOP := "moto"     # o objeto do mapa em que José para a moto
const DANGER := 160.0       # criatura mais perto que isto: José não abre a caixa

## Quem está sendo atendido: player_id -> {id, seller, key, goods: [[selo, quantos restam]]}.
var visits: Dictionary = {}
var _seen: Dictionary = {}   # player_id -> pedidos já atendidos
var _loose: Dictionary = {"day": 0, "shelves": {}}  # estoque de uma sessão sem campanha aberta
var _last_trip := 0
var _served: DungeonMap      # andar em que José já chegou


func _init() -> void:
	id = "bora"
	agent = 5
	title = "Bora Bora"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "alchemy", "scenery"]


func setup() -> void:
	GameSession.register_handler("bora.visit", _on_visit)
	GameSession.register_handler("bora.buy", _on_buy)
	GameSession.register_handler("bora.leave", func(intent: Dictionary) -> Dictionary:
		visits.erase(intent.player_id)
		return Intent.ok())
	EventBus.expedition_completed.connect(_on_expedition)
	EventBus.player_left.connect(func(pid: String) -> void:
		visits.erase(pid)
		_seen.erase(pid))


# --- Remessas


## Estoque guardado: {day, shelves: {balcão: {day, left: {selo: unidades}}}}.
func store() -> Dictionary:
	var campaign: Dictionary = _save().campaign
	if campaign.is_empty():
		return _loose
	if not campaign.get("world_changes") is Dictionary:
		campaign["world_changes"] = {}
	if not campaign.world_changes.get("bora") is Dictionary:
		campaign.world_changes["bora"] = {"day": 0, "shelves": {}}
	return campaign.world_changes.bora


func day() -> int:
	return int(store().day)


## Uma expedição concluída vale um dia, mesmo com dois jogadores.
func _on_expedition(_player_id: String, _expedition: String) -> void:
	if not GameSession.is_authority() or _world().map_seed == _last_trip:
		return
	_last_trip = _world().map_seed
	store().day = day() + 1


## Rótulos de uma remessa. Cada grupo tem uma fila embaralhada só dele, e o dia diz
## de onde a remessa começa: a fila inteira passa antes de um rótulo voltar.
static func pick(offers: Array, queue_id: String, turn: int) -> Array:
	var out: Array = []
	for offer: Array in offers:
		var line := queue(offer[0], offer[1], queue_id)
		for i in mini(int(offer[2]), line.size()):
			out.append(line[posmod(turn * int(offer[2]) + i, line.size())])
	return out


static func queue(rarity: String, collection: String, queue_id: String) -> Array:
	var line: Array = DataRegistry.list_defs("seals").filter(func(s: Dictionary) -> bool:
		return s.rarity == rarity and collection in ["", s.collection]).map(func(s: Dictionary) -> String: return s.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s" % [queue_id, rarity, collection])
	for i in range(line.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: String = line[i]
		line[i] = line[j]
		line[j] = kept
	return line


## Balcão de um vendedor no lugar em que o grupo está.
func key_of(seller: String) -> String:
	var map: VillageMap = _world().map
	if seller == DELIVERY:
		return "%s|%d|%d" % [seller, _trip(), (map as DungeonMap).floor_number]
	return "%s|%s|%s" % [seller, map.region_id, map.area]


## Seed da expedição, ou da masmorra de um andar só.
func _trip() -> int:
	return _world().expedition_seed if (_world().map as DungeonMap).expedition != "" else _world().map_seed


## O que resta no balcão: {selo: unidades}. Abrir, sair e voltar não repõe nada.
func shelf(seller: String) -> Dictionary:
	var shelves: Dictionary = store().shelves
	var key := key_of(seller)
	if seller == DELIVERY:  # os andares das expedições passadas não voltam
		for old: String in shelves.keys():
			if old.begins_with(DELIVERY) and not old.begins_with("%s|%d|" % [DELIVERY, _trip()]):
				shelves.erase(old)
	elif shelves.has(key) and int(shelves[key].day) != day():
		shelves.erase(key)
	if not shelves.has(key):
		var def := DataRegistry.get_def("sellers", seller)
		var left := {}
		for seal_id: String in pick(_offers(def), _queue_id(seller), _turn(seller)):
			left[seal_id] = int(def.stock[Seals.def(seal_id).rarity])
		shelves[key] = {"day": day(), "left": left}
	return shelves[key].left


func _offers(def: Dictionary) -> Array:
	return def.offers if def.offers is Array else def.offers.get(_world().difficulty.current.id, def.offers.cerveja)


func _queue_id(seller: String) -> String:
	var world_seed := int(_save().campaign.get("seed", 0))
	if seller == DELIVERY:
		return "%d|%s|%d" % [world_seed, seller, _trip()]
	return "%d|%s" % [world_seed, key_of(seller)]


func _turn(seller: String) -> int:
	return (_world().map as DungeonMap).floor_number - 1 if seller == DELIVERY else day()


## [[selo, quantos restam]], do mais barato para o mais caro e depois pelo ID.
func goods(seller: String) -> Array:
	var left := shelf(seller)
	var out: Array = left.keys().map(func(seal_id: String) -> Array: return [seal_id, int(left[seal_id])])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var x := int(Seals.def(a[0]).price)
		var y := int(Seals.def(b[0]).price)
		return a[0] < b[0] if x == y else x < y)
	return out


# --- Atendimento


## Vazio quando o vendedor atende este jogador agora; senão, o motivo.
func refusal(player_id: String, seller: String) -> String:
	if not DataRegistry.has_def("sellers", seller):
		return "unknown_seller"
	if _world().map == null or _world().actor(player_id).is_empty() or not _character().has_character(player_id):
		return "not_in_world"
	if _combat().player(player_id).get("down", false):
		return "down"
	if seller == DELIVERY:
		return _delivery_refusal(player_id)
	var here: Dictionary = _scenery().inside.get(player_id, {})
	if here.get("room", "") != BarSite.PLACE:
		return "too_far"
	return "" if here.at.distance_to(counter_of(seller)) <= REACH else "too_far"


func _delivery_refusal(player_id: String) -> String:
	var dungeon := _world().map as DungeonMap
	var at: Vector2 = _world().actor(player_id).position
	if dungeon == null or stop_of(dungeon) == NOWHERE or at.distance_to(VillageMap.center_of(stop_of(dungeon))) > REACH:
		return "too_far"
	if dungeon.rooms.any(func(r: Dictionary) -> bool: return r.closed):
		return "busy"
	for e: Dictionary in _combat().enemies.values():
		if e.state != _combat().State.DEFEATED and e.pos.distance_to(at) < DANGER:
			return "busy"
	return ""


## Onde José parou neste andar, ou NOWHERE.
static func stop_of(map: VillageMap) -> Vector2i:
	for cell: Vector2i in map.features:
		if map.features[cell].kind == STOP:
			return cell
	return NOWHERE


## José chega depois da primeira luta vencida, uma vez por andar. Fica na sala
## dela; se ela leva ao próximo andar ou ao chefe, fica no descanso ou na entrada.
func _deliver() -> void:
	var dungeon := _world().map as DungeonMap
	if dungeon == null or dungeon == _served:
		return
	var won := dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.cleared and r.kind in DungeonMap.FIGHTS)
	if won.is_empty():
		return
	_served = dungeon
	if stop_of(dungeon) != NOWHERE:
		return
	var rooms := won.filter(func(r: Dictionary) -> bool: return not r.last and r.kind != "chefe")
	rooms += dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "descanso")
	rooms.append(dungeon.rooms[0])
	for room: Dictionary in rooms:
		var cell := _parking(dungeon, room)
		if cell != NOWHERE:
			dungeon.features[cell] = {"kind": STOP, "used": false}
			_combat().notice(VillageMap.center_of(cell), "José Delivery chegou!")
			return
	GameLog.error("bora", "José não achou onde parar no andar %d" % dungeon.floor_number)


## Vaga da moto: longe das portas e do que já está no chão, sem tapar passagem.
static func _parking(map: DungeonMap, room: Dictionary) -> Vector2i:
	var best := NOWHERE
	var space := 1.9
	var inner: Rect2i = room.rect.grow(-1)
	var reach := map.reachable_from(map.spawn)  # caixa ou parede no meio não serve de vaga
	var taken: Array = map.features.keys() + map.exits.values() + room.doors + map.crates.keys() + [map.spawn, room.rect.get_center()]
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var cell := Vector2i(x, y)
			if not reach.has(cell):
				continue
			var nearest := INF
			for other: Vector2i in taken:
				nearest = minf(nearest, cell.distance_to(other))
			if nearest > space:
				space = nearest
				best = cell
	return best


## Onde o cliente para diante do vendedor.
func counter_of(seller: String) -> Vector2:
	for item: Dictionary in DataRegistry.get_def("rooms", BarSite.PLACE).items:
		if item.get("seller", "") == seller:
			return _scenery().clamp_to_floor(BarSite.PLACE, Vector2(item.at[0], item.at[1]))
	return Vector2.INF


## O balcão fecha para quem cai, se afasta ou muda de lugar. Ninguém mais para.
func tick(_delta: float) -> void:
	if not GameSession.is_authority():
		return
	_deliver()
	for pid: String in visits.keys():
		if refusal(pid, visits[pid].seller) != "" or visits[pid].key != key_of(visits[pid].seller):
			visits.erase(pid)
		else:
			visits[pid].goods = goods(visits[pid].seller)


func _on_visit(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var seller := str(intent.payload.get("seller", ""))
	var why := refusal(pid, seller)
	if why != "":
		return Intent.fail(why)
	visits[pid] = {"id": Crypto.new().generate_random_bytes(8).hex_encode(), "seller": seller, "key": key_of(seller), "goods": goods(seller)}
	ModuleRegistry.get_module("rumors").check(pid, "vendedor", seller)
	return Intent.ok(visits[pid].duplicate(true))


## Confere tudo antes de mexer em qualquer coisa: ou a compra inteira acontece, ou
## nada muda. De dois pedidos pela última unidade, só o primeiro paga.
func _on_buy(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var p: Dictionary = intent.payload
	var visit: Dictionary = visits.get(pid, {})
	if visit.is_empty() or not p.get("visit") is String or p.visit != visit.id:
		return Intent.fail("closed")
	var why := refusal(pid, visit.seller)
	if why != "":
		return Intent.fail(why)
	if not p.get("request") is String or p.request.length() not in range(1, 65):
		return Intent.fail("bad_request")
	if p.request in _seen.get(pid, []):
		return Intent.fail("repeated")
	if not p.get("amount") is int or p.amount < 1 or p.amount > 99:
		return Intent.fail("bad_amount")
	var seal_id := str(p.get("seal", ""))
	var left := shelf(visit.seller)
	if not left.has(seal_id):
		return Intent.fail("not_sold_here")
	if int(left[seal_id]) < p.amount:
		return Intent.fail("sold_out")
	if room_for(pid, seal_id) < p.amount:
		return Intent.fail("full")
	var price: int = int(Seals.def(seal_id).price) * p.amount
	if not _character().spend_coins(pid, price):
		return Intent.fail("not_enough_coins")
	left[seal_id] = int(left[seal_id]) - p.amount
	_alchemy().add_item(pid, seal_id, p.amount * CHARGES)
	var fresh: bool = _alchemy().register(pid, seal_id)
	var seen: Array = _seen.get_or_add(pid, [])
	seen.append(p.request)
	if seen.size() > REQUESTS_KEPT:
		seen.pop_front()
	visit.goods = goods(visit.seller)
	_save().checkpoint()
	return Intent.ok({"seal": seal_id, "amount": p.amount, "coins": price, "fresh": fresh})


## Quantas unidades deste selo ainda cabem na bolsa.
func room_for(player_id: String, seal_id: String) -> int:
	return floori((_alchemy().stack_limit(player_id, seal_id) - _alchemy().count(player_id, seal_id)) / float(CHARGES))


# --- Rede


func net_state() -> Dictionary:
	return visits.duplicate(true)


func net_apply(state: Dictionary) -> void:
	visits = state


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("sellers"):
		for offers: Array in ([def.offers] if def.offers is Array else def.offers.values()):
			for offer: Array in offers:
				var line := queue(offer[0], offer[1], "")
				if line.size() < int(offer[2]):
					errs.append("%s não tem rótulos para %s" % [def.id, offer])
				if not def.stock.has(offer[0]):
					errs.append("%s sem estoque para %s" % [def.id, offer[0]])
				for seal_id: String in line:
					if def.name not in Seals.def(seal_id).sellers:
						errs.append("%s não pode vender %s" % [def.id, seal_id])
	return errs
