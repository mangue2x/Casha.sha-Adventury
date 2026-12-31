extends GameModule
## Módulo 04 — Mundo procedural.
## O jogador só envia a direção desejada; o host simula o movimento em tick(),
## com colisão e esquiva. A cena lê actor() para desenhar.

const WALK_SPEED := 62.0
const RUN_SPEED := 96.0
const DODGE_SPEED := 230.0
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.8
const MAX_DT := 0.1
const MAX_STEP := 4.0        # maior avanço por checagem, para não atravessar paredes
const BODY := Vector2(5, 3)  # metade da caixa de colisão, nos pés
const TALK_RANGE := 30.0
## Meia largura e meia altura do que não se atravessa, em volta do ponto dos pés de
## quem anda. Só vale para jogadores.
const PORTAL_BASE := Vector2(21, 7)
const SOLID_FEATURES := {DungeonMap.STATUE: Vector2(17, 7), "bau": Vector2(12, 7), "bau_trancado": Vector2(12, 7), "fonte": Vector2(15, 8),
	"moto": Vector2(15, 7), DrinkFinds.KIND: Vector2(8, 5)}
const DOOR_RANGE := 20.0
const NOWHERE := Vector2i(-1, -1)
const SAFE_CHECKPOINT := "vila"
## Tempo que o grupo espera, já carregado, por quem ainda não chegou à área.
const FRIEND_WAIT := 15.0
## Saídas que levam a um lugar com outro nome.
const ACCESS := "acesso"
const EDITION_KEY := "mapa"  # junto das descobertas: em qual desenho elas foram feitas
const EXIT_AREAS := {"atalho": "arredores", "retorno": "vila"}

var map: VillageMap = null
var _actors: Dictionary = {}
var _seed := 0
## Semente do mapa atual. Com região e área, basta para refazê-lo igual.
var map_seed := 0
## O que o grupo já descobriu do mapa atual (ver MapDiscovery).
var explored := 0
var _known: Dictionary = {}  # região -> {área: descobertas}; a masmorra não entra
## Semente da expedição em curso; a de cada andar sai dela.
var expedition_seed := 0
## Segundos jogados na expedição em curso e lutas vencidas nos andares anteriores.
var trip_time := 0.0
var rooms_before := 0
## Resumo da expedição que o grupo acabou de abandonar pelo menu (ver trip()).
## Vale até a próxima mudança de mapa.
var interrupted: Dictionary = {}
const UNSTICK_WAIT := 10.0  # segundos entre dois pedidos de "Estou preso"
var _loading: Dictionary = {}  # host: quem ainda carrega a área atual
var _held := false             # cliente: o anfitrião ainda espera alguém
var _waited := 0.0
## Dificuldade em curso, combinação em grupo e recordes.
var difficulty := DifficultyManager.new(self)
## Escolha do caminho na escada.
var paths := PathChoice.new(self)


func _init() -> void:
	id = "world"
	agent = 4
	title = "Mundo procedural"
	version = "0.30.0"
	status = Status.WIP
	dependencies = ["core", "character"]


func setup() -> void:
	GameSession.register_handler("world.input", _on_input)
	GameSession.register_handler("world.dodge", _on_dodge)
	GameSession.register_handler("world.unstick", _on_unstick)
	GameSession.register_handler("world.travel", _on_travel)
	GameSession.register_handler("world.path", _on_path)
	GameSession.register_handler("world.expedition", _on_expedition)
	GameSession.register_handler("world.access", _on_access)
	GameSession.register_handler("world.ready", _on_ready_answer)
	GameSession.register_handler("world.abandon", _on_abandon)
	GameSession.register_handler("world.enter", _on_enter)
	GameSession.register_handler("world.exit", _on_exit)
	GameSession.register_handler("world.trophy", func(intent: Dictionary) -> Dictionary:
		var err := Trophies.wear(intent.player_id, intent.payload.get("id"), intent.payload.get("kind"), intent.payload.get("on"))
		return Intent.ok() if err == "" else Intent.fail(err))
	GameSession.register_handler("world.insignia", func(intent: Dictionary) -> Dictionary:
		var err := Insignias.wear(intent.player_id, intent.payload.get("id"))
		return Intent.ok() if err == "" else Intent.fail(err))


func enter_village(player_id: String, region_id: String, world_seed: int) -> void:
	difficulty.choose("")
	difficulty.proposal = {}
	_seed = world_seed
	map_seed = world_seed
	map = _generate(region_id, "vila", map_seed)
	explored = _known_of(region_id, "vila")
	_begin_trip()
	_actors.clear()
	add_actor(player_id)
	_welcome([player_id])
	_expect_all()
	EventBus.region_entered.emit(player_id, region_id)


## Leva todos os jogadores da sessão para a vila, os arredores ou uma
## masmorra nova.
func travel_to(area: String, mode := "", by_ruins := false) -> void:
	difficulty.choose(mode)
	store_locations()
	var region := map.region_id
	var from_dungeon := map.area == "masmorra"
	# Quem sai de uma masmorra de ilha volta à vila, na porta por onde entrou.
	var gate := IslandMap.gate_of(region, (map as DungeonMap).expedition) if from_dungeon else ""
	if gate != "" and area == "arredores":
		area = SAFE_CHECKPOINT
	map_seed = randi() if area == "masmorra" else _seed
	map = _generate(region, area, map_seed, _party())
	explored = _known_of(region, area)
	_begin_trip()
	if gate != "" and area == SAFE_CHECKPOINT:
		map.spawn = map.places[gate]
	elif area == "arredores" and (from_dungeon or by_ruins):
		map.spawn = map.beside_ruins(2.0 if from_dungeon else 1.0)
	_arrive()


## Leva o grupo de ônibus até a vila de outra região. Todos descem no terminal.
func travel_region(region: String) -> void:
	difficulty.choose("")
	store_locations()
	map_seed = _seed
	map = _generate(region, SAFE_CHECKPOINT, map_seed)
	explored = _known_of(region, SAFE_CHECKPOINT)
	_begin_trip()
	for id: String in map.places:
		if DataRegistry.get_def("places", id).kind == "terminal":
			map.spawn = map.places[id]
	_arrive()


## Leva o grupo ao primeiro andar de uma expedição. A mesma semente refaz os
## mesmos andares.
func start_expedition(id: String, from_seed := randi(), mode := "") -> void:
	difficulty.choose(mode)
	expedition_seed = from_seed
	_begin_trip()
	_open_floor(id, 1)


## Abre a masmorra já combinada, na dificuldade escolhida. Só o host chama.
func open_expedition(id: String, mode: String) -> void:
	if difficulty.waiting():
		difficulty.proposal["state"] = "partiu"
	if DataRegistry.get_def("expeditions", id).get("classic", false):
		travel_to("masmorra", mode)
	else:
		start_expedition(id, randi(), mode)


func _open_floor(id: String, number: int, path := "") -> void:
	store_locations()
	if number > 1:
		rooms_before = trip().get("rooms", 0)
	map_seed = floor_seed(expedition_seed, number)
	map = DungeonMap.generate_floor(map.region_id, id, number, map_seed, _party(), path)
	explored = 0  # cada andar começa por explorar
	_arrive()


## Desce a escada pelo caminho que o grupo escolheu. Só o host chama.
func descend(path: String) -> void:
	var dungeon := map as DungeonMap
	_open_floor(dungeon.expedition, dungeon.floor_number + 1, path)


## Tamanho do grupo para as salas. Sem dificuldade, a masmorra é sempre a do solo.
func _party() -> int:
	return DungeonScaling.size_of(_actors.size()) if difficulty.current.id != "" else 1


func _begin_trip() -> void:
	trip_time = 0.0
	rooms_before = 0
	interrupted = {}


## Resumo da expedição em curso, para o menu e o resultado. Vazio fora dela.
func trip() -> Dictionary:
	var dungeon := map as DungeonMap
	if dungeon == null:
		return {}
	var won := dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.cleared).size()
	var def := dungeon.definition()
	return {"name": def.get("name", "Ruínas de " + str(DataRegistry.get_def("regions", map.region_id).get("name", map.region_id))),
		"floor": dungeon.floor_number, "floors": int(def.get("floors", 1)), "time": trip_time,
		"rooms": rooms_before + won, "done": dungeon.is_cleared("chefe") or Training.is_field(map), "training": Training.is_field(map), "difficulty": difficulty.current.id}


static func floor_seed(from_seed: int, number: int) -> int:
	return hash("andar|%d|%d" % [from_seed, number])


func _arrive() -> void:
	_training().end()  # quem vinha do treino recebe a ficha de volta
	_welcome(_actors.keys())
	for pid: String in _actors.keys():
		add_actor(pid)
		EventBus.region_entered.emit(pid, map.region_id)
	_expect_all()


## Moradores que só aparecem para quem já os encontrou.
func _welcome(pids: Array) -> void:
	if map.area == SAFE_CHECKPOINT and not map is IslandMap:
		map.welcome(VillageMap.GUEST_CELLS.keys().filter(func(id: String) -> bool:
			return pids.any(func(pid: String) -> bool: return Unlocks.met(_character().sheet(pid), id))))


## Todos precisam avisar, com world.enter, que carregaram a área nova.
func _expect_all() -> void:
	_waited = 0.0
	_loading.clear()
	for pid: String in _actors:
		_loading[pid] = true


## true enquanto alguém do grupo ainda carrega a área. A cena não simula o
## mundo nesse tempo.
func waiting() -> bool:
	return not _loading.is_empty() if GameSession.is_authority() else _held


## O anfitrião não espera para sempre. Quem demora demais sai do mundo, para
## não apanhar parado, e volta quando terminar de carregar.
func wait_friends(delta: float) -> void:
	if not GameSession.is_authority() or _loading.is_empty() or _loading.has(GameSession.local_player_id):
		return
	_waited += delta
	if _waited > FRIEND_WAIT:
		for pid: String in _loading.keys():
			remove_actor(pid)


## Ninguém começa dentro de uma parede: quem não cabe onde está vai para a
## entrada ou para o chão livre mais próximo dela. Só o host chama.
func check_spawns() -> void:
	for pid: String in _actors:
		var a: Dictionary = _actors[pid]
		if a.position.is_finite() and _fits(a.position):
			continue
		GameLog.warn("world", "Posição inicial inválida: %s" % a.position)
		a.position = _free_point_near(map.spawn)


func _free_point_near(cell: Vector2i) -> Vector2:
	for ring in 64:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var point := VillageMap.center_of(cell + Vector2i(x, y))
				if maxi(absi(x), absi(y)) == ring and _fits(point):
					return point
	return VillageMap.center_of(cell)


static func _generate(region: String, area: String, from_seed: int, players := 1) -> VillageMap:
	if area == "arredores" and IslandMap.exists(region) and not IslandMap.has_trail(region):
		area = SAFE_CHECKPOINT  # a cidade sem trilha é uma área só
	match area:
		"masmorra":
			return DungeonMap.generate(region, from_seed, players)
		"arredores":
			return IslandMap.generate_trail(region, from_seed) if IslandMap.exists(region) else WildMap.generate(region, from_seed)
	if IslandMap.exists(region):
		return IslandMap.generate(region, from_seed)
	return VillageMap.generate(region, from_seed)


## Na vila, coloca o jogador no último ponto salvo; fora dela, na entrada.
func add_actor(player_id: String) -> void:
	var sheet: Dictionary = _character().sheet(player_id)
	var pos := VillageMap.center_of(map.spawn)
	var saved: Dictionary = sheet.get("location", {})
	if map.area == SAFE_CHECKPOINT and saved.get("region_id", "") == map.region_id and saved.get("checkpoint_id", "") == SAFE_CHECKPOINT:
		var point := Vector2(float(saved.position[0]), float(saved.position[1]))
		if map is IslandMap and int(saved.get("map", 1)) < IslandMap.EDITION:
			point += Vector2(IslandMap.CORE * VillageMap.TILE)
		if point.is_finite() and _fits(point) and map.reachable_from(map.spawn).has(VillageMap.cell_of(point)):
			pos = point
	elif _actors.size() > 1:
		pos = _beside(pos, _actors.keys().find(player_id) if _actors.has(player_id) else _actors.size())
	var stats: Dictionary = _character().stats(player_id)
	_actors[player_id] = {
		"position": pos, "dir": Vector2.ZERO, "run": false, "facing": "down",
		"dodge_dir": Vector2.ZERO, "dodge_left": 0.0, "dodge_cooldown": 0.0, "stiff": false,
		"frozen": false, "crawl": 0.0, "carried": false, "boost": 1.0, "body": BODY,
		"speed_factor": stats.speed, "dodge_wait": stats.dodge_wait,
	}


## Do terceiro em diante, cada um chega ao lado da entrada: cinco no mesmo ponto
## escondem uns aos outros, e os nomes também.
func _beside(pos: Vector2, turn: int) -> Vector2:
	if turn < 2:
		return pos
	var step: Vector2 = [Vector2(-18, 0), Vector2(18, 0), Vector2(0, 18)][mini(turn - 2, 2)]
	return pos + step if _fits(pos + step) else pos


## Tira um jogador do mundo sem mexer nos outros.
func remove_actor(player_id: String) -> void:
	store_locations()
	_training().release(player_id)
	_actors.erase(player_id)
	_loading.erase(player_id)


func leave() -> void:
	store_locations()
	_training().end()
	_actors.clear()
	_loading.clear()
	map = null
	interrupted = {}
	difficulty.choose("")
	difficulty.proposal = {}
	paths.ballot = {}


## Estado do jogador no mundo. A interface só lê.
func actor(player_id: String) -> Dictionary:
	return _actors.get(player_id, {})


func player_ids() -> Array:
	return _actors.keys()


func is_dodging(player_id: String) -> bool:
	return actor(player_id).get("dodge_left", 0.0) > 0.0


## Um jogador caído não corre nem esquiva; só rasteja a `crawl` do passo normal.
## `carried` é o espectador, que acompanha o grupo. Só o host chama.
func set_frozen(player_id: String, frozen: bool, crawl := 0.0, carried := false) -> void:
	if _actors.has(player_id):
		_actors[player_id].merge({"frozen": frozen, "crawl": crawl, "carried": carried}, true)


## Metade da caixa de colisão de uma forma maior; zero volta ao normal. Sem
## espaço, o corpo segue pequeno até caber, e ninguém fica preso. Só o host chama.
func set_body(player_id: String, half: Vector2) -> void:
	if _actors.has(player_id):
		var a: Dictionary = _actors[player_id]
		a.body = half if half != Vector2.ZERO and _fits(a.position, half) else BODY


## Multiplicador temporário de velocidade, vindo dos elixires. Só o host chama.
## O total, com a Agilidade, para no teto de balance.json.
func set_boost(player_id: String, factor: float) -> void:
	if _actors.has(player_id):
		var a: Dictionary = _actors[player_id]
		a.boost = clampf(factor, 0.1, (1.0 + float(CharacterRules.balance().speed_bonus_max) / 100.0) / a.speed_factor)


## Refaz os valores que dependem dos atributos. Só o host chama.
func refresh_stats(player_id: String) -> void:
	if _actors.has(player_id):
		var stats: Dictionary = _character().stats(player_id)
		_actors[player_id].speed_factor = stats.speed
		_actors[player_id].dodge_wait = stats.dodge_wait


## Copia a posição atual para as fichas antes de salvar. Só a vila é ponto
## seguro: quem fecha o jogo nos arredores volta para a vila.
func store_locations() -> void:
	if map == null or map.area != SAFE_CHECKPOINT:
		return
	for pid: String in _actors:
		var sheet: Dictionary = _character().sheet(pid)
		if not sheet.is_empty():
			var p: Vector2 = _actors[pid].position
			sheet.location = {"region_id": map.region_id, "position": [p.x, p.y], "checkpoint_id": SAFE_CHECKPOINT}
			if map is IslandMap:
				sheet.location["map"] = IslandMap.EDITION


func tick(delta: float) -> void:
	if map == null or not GameSession.is_authority():
		return
	var dt := clampf(delta, 0.0, MAX_DT)
	if map.area == "masmorra":
		trip_time += dt
	for a: Dictionary in _actors.values():
		a.dodge_cooldown = maxf(0.0, a.dodge_cooldown - dt)
		if a.frozen:
			a.dodge_left = 0.0
			_move(a, a.dir * WALK_SPEED * a.speed_factor * a.crawl * dt)
			continue
		var walk := dt
		if a.dodge_left > 0.0:
			var dodge := minf(dt, a.dodge_left)
			a.dodge_left -= dodge
			walk = dt - dodge
			_move(a, a.dodge_dir * DODGE_SPEED * dodge)
		if walk > 0.0 and a.dir != Vector2.ZERO:
			var speed := RUN_SPEED if a.run else WALK_SPEED
			_move(a, a.dir * speed * a.speed_factor * a.boost * walk)
	_explore()
	difficulty.tick(dt)
	paths.tick(dt)


# --- Descobertas


func _explore() -> void:
	var before := explored
	for a: Dictionary in _actors.values():
		explored = MapDiscovery.reveal(map, explored, a.position)
	if explored != before and map.area != "masmorra":
		if not _known.has(map.region_id):
			_known[map.region_id] = {}
		_known[map.region_id][map.area] = explored


func _known_of(region: String, area: String) -> int:
	return _known.get(region, {}).get(area, 0)


## Quanto da vila e dos arredores de uma região o grupo já viu, de 0 a 100. O
## cliente só conhece o mapa em que está.
func explored_pct(region: String) -> int:
	var sizes := {"vila": VillageMap.VILLAGE_SIZE, "arredores": VillageMap.SIZE}
	if IslandMap.exists(region):
		sizes = {"vila": IslandMap.size_of(region, "vila")}
		if IslandMap.has_trail(region):
			sizes["arredores"] = IslandMap.size_of(region, "arredores")
	var seen := 0
	var total := 0
	for area: String in sizes:
		var parts := MapDiscovery.parts_of(sizes[area])
		total += parts
		for i in parts:
			seen += (_known_of(region, area) >> i) & 1
	return floori(100.0 * seen / total)


## Lê as regiões descobertas de uma campanha. Campanhas antigas não têm nada
## guardado, e o que não for número é ignorado.
func load_discoveries(regions: Variant) -> void:
	_known.clear()
	if typeof(regions) != TYPE_DICTIONARY:
		return
	for region: String in regions:
		var saved: Variant = regions[region].get("explored") if regions[region] is Dictionary else null
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		_known[region] = {}
		for area: String in saved:
			if typeof(saved[area]) in [TYPE_INT, TYPE_FLOAT]:
				_known[region][area] = int(saved[area])
		_widen(region)


## Campanhas de antes do mapa ampliado conheciam só o núcleo da vila de ilha. Ele
## continua conhecido, no lugar novo, e o resto fica por descobrir.
func _widen(region: String) -> void:
	if not IslandMap.exists(region):
		return
	var known: Dictionary = _known[region]
	if known.get("vila", 0) != 0 and int(known.get(EDITION_KEY, 1)) < IslandMap.EDITION:
		known.vila = MapDiscovery.parts_in(IslandMap.size_of(region, "vila"), Rect2i(IslandMap.CORE, IslandMap.CORE_SIZE))
	known[EDITION_KEY] = IslandMap.EDITION


## Copia as descobertas para a campanha antes de salvar.
func store_discoveries(regions: Dictionary) -> void:
	for region: String in _known:
		if not regions.get(region) is Dictionary:
			regions[region] = {}
		regions[region]["explored"] = _known[region].duplicate()
		if IslandMap.exists(region):
			regions[region].explored[EDITION_KEY] = IslandMap.EDITION


func is_near_npc(player_id: String, npc_id: String) -> bool:
	if map == null:
		return false
	if map.npcs.has(npc_id):
		return _is_near(player_id, map.npcs[npc_id]) and map.in_reach(VillageMap.cell_of(_actors[player_id].position), map.npcs[npc_id])
	return ModuleRegistry.get_module("scenery").beside(player_id, npc_id)


## Porta de estabelecimento mais próxima do jogador, ou "".
func near_place(player_id: String) -> String:
	var best := ""
	var best_distance := DOOR_RANGE
	if map != null and _actors.has(player_id):
		for id: String in map.places:
			var distance: float = _actors[player_id].position.distance_to(VillageMap.center_of(map.places[id]))
			if distance <= best_distance:
				best = id
				best_distance = distance
	return best


## Saída ao alcance do jogador ("salao", "arredores", "vila") ou "".
func near_exit(player_id: String) -> String:
	if map != null:
		for id: String in map.exits:
			if _is_near(player_id, map.exits[id]) and not _fighting_at(id):
				return id
	return ""


## A saída da primeira masmorra fica numa sala de luta: com a sala fechada, ela não
## atende, para ninguém ir embora sem querer ao bater perto dela.
func _fighting_at(exit: String) -> bool:
	return exit == "arredores" and map is DungeonMap and (map as DungeonMap).rooms[0].closed


## Baú, fonte, Primordial ou item no chão mais próximo do jogador, ao alcance e
## ainda não usado por ele. Vazio se não houver.
func near_feature(player_id: String) -> Dictionary:
	var cell := near_feature_cell(player_id)
	return {} if cell == NOWHERE else map.features[cell]


func near_feature_cell(player_id: String) -> Vector2i:
	var best := NOWHERE
	if map == null or not _actors.has(player_id):
		return best
	var best_distance := INF
	var lost: bool = _actors.keys().any(func(other: String) -> bool: return other != player_id and _actors[other].frozen)
	for cell: Vector2i in map.features:
		if map.features[cell].kind == "altar" and not lost:
			continue  # só serve para trazer um aliado de volta
		var distance: float = _actors[player_id].position.distance_to(VillageMap.center_of(cell))
		if distance > TALK_RANGE or not is_available(map.features[cell], player_id) \
				or not map.in_reach(VillageMap.cell_of(_actors[player_id].position), cell):
			continue
		if map.features[cell].has("instance"):
			distance += TALK_RANGE  # a arma que a pessoa largou não passa na frente do resto
		if distance < best_distance:
			best = cell
			best_distance = distance
	return best


func _training() -> Training:
	return ModuleRegistry.get_module("combat").training


## O que cai no chão é de cada um: `taken` guarda quem já pegou a sua parte, e
## `owner`, o dono de uma arma trocada, que só ele vê.
static func is_available(feature: Dictionary, player_id: String) -> bool:
	return not feature.used and player_id not in feature.get("taken", []) and feature.get("owner", player_id) == player_id


## Célula livre mais perto do jogador para uma arma ficar no chão, ou NOWHERE.
func drop_spot(player_id: String) -> Vector2i:
	if map == null or not _actors.has(player_id):
		return NOWHERE
	var from := VillageMap.cell_of(_actors[player_id].position)
	for ring in 6:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) == ring and _can_hold(from, from + Vector2i(x, y)):
					return from + Vector2i(x, y)
	return NOWHERE


## Deixa no chão uma arma com dono. É a própria instância, uma só para a sala.
func drop(player_id: String, cell: Vector2i, weapon: Dictionary) -> void:
	map.features[cell] = {"kind": "arma", "weapon": weapon.def_id, "instance": weapon, "owner": player_id, "used": false,
		"taken": [], "from": VillageMap.cell_of(_actors[player_id].position)}


func _can_hold(from: Vector2i, cell: Vector2i) -> bool:
	return _fits(VillageMap.center_of(cell)) and not map.features.has(cell) and cell not in map.exits.values() \
		and map.has_sight(VillageMap.center_of(from), VillageMap.center_of(cell))


## Espalha itens no chão em volta de uma célula. Some tudo com o mapa: trocar de
## andar ou sair da masmorra deixa para trás o que ninguém pegou. Só o host chama.
func scatter(from: Vector2i, loot: Array) -> void:
	var spots := _free_around(from, loot.size())
	for i in spots.size():
		map.features[spots[i]] = {"used": false, "taken": [], "from": from}.merged(loot[i])


## Células livres em volta, primeiro as que deixam um vão entre os itens.
func _free_around(from: Vector2i, amount: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cells: Array[Vector2i] = []
	cells.assign([Vector2i(0, 2), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-2, -1), Vector2i(2, -1), Vector2i(0, -2)])
	for ring in range(1, 6):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) == ring and Vector2i(x, y) not in cells:
					cells.append(Vector2i(x, y))
	for offset in cells:
		if out.size() < amount and _can_hold(from, from + offset):
			out.append(from + offset)
	return out


## Leva um jogador a outro ponto do mapa. Só o host chama.
func place(player_id: String, point: Vector2) -> void:
	if _actors.has(player_id) and _fits(point):
		_actors[player_id].position = point


func _is_near(player_id: String, cell: Vector2i) -> bool:
	if map == null or not _actors.has(player_id):
		return false
	var pos: Vector2 = _actors[player_id].position
	return pos.distance_to(VillageMap.center_of(cell)) <= TALK_RANGE


func _on_input(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var raw: Variant = intent.payload.get("dir")
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() != 2 \
			or typeof(raw[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(raw[1]) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_dir")
	var dir := Vector2(raw[0], raw[1])
	if not dir.is_finite() or dir.length() > 1.01:
		return Intent.fail("dir_too_long")
	var run: Variant = intent.payload.get("run", false)
	var a: Dictionary = _actors[intent.player_id]
	a.dir = dir
	a.run = typeof(run) == TYPE_BOOL and run
	a.facing = CharacterSpriteBuilder.direction_from_vector(dir, a.facing)
	return Intent.ok()


func _on_dodge(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var a: Dictionary = _actors[intent.player_id]
	if a.frozen:
		return Intent.fail("down")
	if a.stiff:
		return Intent.fail("helpless")  # o Hexu saiu do corpo
	if a.dodge_cooldown > 0.0:
		return Intent.fail("cooldown")
	var ahead: Vector2 = {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}[a.facing]
	a.dodge_dir = a.dir.normalized() if a.dir != Vector2.ZERO else ahead
	a.dodge_left = DODGE_TIME
	a.dodge_cooldown = DODGE_COOLDOWN * a.dodge_wait
	return Intent.ok()


## "Estou preso". Na vila, volta para a entrada. Fora dela, vai só até o chão livre
## mais próximo, sem sair de uma sala trancada: não serve para fugir nem cortar caminho.
func _on_unstick(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var a: Dictionary = _actors[intent.player_id]
	if a.frozen:
		return Intent.fail("down")
	var now := Time.get_ticks_msec()
	if now < int(a.get("unstick_at", 0)):
		return Intent.fail("cooldown")
	var spot := _free_point_near(map.spawn) if map.area == SAFE_CHECKPOINT else _way_out(a.position)
	if not spot.is_finite():
		return Intent.fail("no_room")
	a.unstick_at = now + int(UNSTICK_WAIT * 1000.0)
	a.position = spot
	a.dir = Vector2.ZERO
	a.dodge_left = 0.0
	return Intent.ok()


func _way_out(from: Vector2) -> Vector2:
	var start: Vector2i = map.spawn
	var inside := Rect2i()
	var dungeon := map as DungeonMap
	if dungeon != null:
		for room in dungeon.rooms:
			if room.closed and room.rect.has_point(VillageMap.cell_of(from)):
				inside = room.rect
				start = VillageMap.cell_of(_free_point_near(inside.get_center()))
	var best := Vector2.INF
	for cell: Vector2i in map.reachable_from(start):
		var point := VillageMap.center_of(cell)
		var far := from.distance_to(point)
		if far >= VillageMap.TILE * 0.75 and far < from.distance_to(best) \
				and (not inside.has_area() or inside.has_point(cell)) and _fits(point):
			best = point
	return best


func _on_travel(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	if _actors[intent.player_id].frozen:
		return Intent.fail("down")
	var to := str(intent.payload.get("to", ""))
	if to in ["", "salao"] or near_exit(intent.player_id) != to:
		return Intent.fail("too_far")
	if map is DungeonMap and (map as DungeonMap).asleep():
		ModuleRegistry.get_module("combat").wake_statue(intent.player_id)
		return Intent.fail("statue_awake")
	if to == "masmorra":
		return Intent.fail("no_difficulty")  # a entrada pede uma dificuldade: world.expedition
	if to == "descer":
		# Quem caiu precisa ser levantado antes: ninguém desce carregado.
		if _actors.values().any(func(a: Dictionary) -> bool: return a.frozen and not a.carried):
			return Intent.fail("ally_down")
		var path: Variant = intent.payload.get("path", "")
		if not PathChoice.is_valid(path):
			return Intent.fail("bad_path")
		paths.vote(intent.player_id, path)
	else:
		travel_to(EXIT_AREAS.get(to, to))
	return Intent.ok({"area": map.area})


## Voto de quem não está na escada. Só vale com a votação aberta.
func _on_path(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	if not paths.voting() or intent.payload.get("id") is not int or intent.payload.id != paths.ballot.id:
		return Intent.fail("no_vote")
	var path: Variant = intent.payload.get("path")
	if not PathChoice.is_valid(path):
		return Intent.fail("bad_path")
	paths.vote(intent.player_id, path)
	return Intent.ok()


## Expedições da entrada desta região. As sem o campo region são da Vila Inicial.
func expeditions_here() -> Array:
	var own: String = map.region_id if map != null and IslandMap.exists(map.region_id) else ""
	return DataRegistry.list_defs("expeditions").filter(func(d: Dictionary) -> bool: return d.get("region", "") == own and (not d.get("arena", false) or d.get("hall", false)))


## Expedições da entrada em que o jogador está: as da porta, nas ilhas, ou todas as
## da região, no fim dos arredores. Vazio longe de uma entrada.
func expeditions_at(player_id: String) -> Array:
	var door := DataRegistry.get_def("places", near_place(player_id))
	if door.get("kind", "") == IslandMap.GATE:
		return door.expeditions.map(func(id: String) -> Dictionary: return DataRegistry.get_def("expeditions", id))
	return expeditions_here() if near_exit(player_id) == "masmorra" else []


## Nomes das masmorras que ainda faltam vencer para esta abrir.
func missing_wins(pid: String, def: Dictionary) -> Array:
	return def.get("needs", []).filter(func(id: String) -> bool: return ModuleRegistry.get_module("quests").expeditions_done(pid, id) == 0) \
		.map(func(id: String) -> String: return DataRegistry.get_def("expeditions", id).name)


## Começa uma expedição na entrada das ruínas, sempre com uma dificuldade. A
## semente é do host. Em grupo, vira uma proposta que todos precisam confirmar.
func _on_expedition(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	if _actors[intent.player_id].frozen:
		return Intent.fail("down")
	var def := DataRegistry.get_def("expeditions", str(intent.payload.get("id", "")))
	if def.is_empty() or def not in expeditions_here():
		return Intent.fail("unknown_expedition")
	if def not in expeditions_at(intent.player_id):
		return Intent.fail("too_far")
	if not missing_wins(intent.player_id, def).is_empty():
		return Intent.fail("locked")
	var mode := str(intent.payload.get("difficulty", ""))
	if not DungeonDifficulty.exists(mode):
		return Intent.fail("no_difficulty")
	if _actors.size() > 1 and intent.player_id != GameSession.local_player_id:
		return Intent.fail("host_only")
	if difficulty.waiting():
		return Intent.fail("busy")
	if difficulty.propose(intent.player_id, def.id, mode):
		open_expedition(def.id, mode)
	return Intent.ok({"id": def.id, "difficulty": mode, "waiting": difficulty.waiting()})


## Um jogador confirma, ou não, a expedição proposta pelo anfitrião.
func _on_ready_answer(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var error := difficulty.answer(intent.player_id, intent.payload.get("id"), intent.payload.get("yes"))
	return Intent.ok() if error == "" else Intent.fail(error)


## Acesso temático da vila: leva o grupo até a entrada das ruínas, onde a escolha
## da expedição continua igual.
func _on_access(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	if _actors[intent.player_id].frozen:
		return Intent.fail("down")
	var place := DataRegistry.get_def("places", near_place(intent.player_id))
	if place.get("kind", "") != ACCESS or place.expedition != intent.payload.get("id"):
		return Intent.fail("too_far")
	travel_to("arredores", "", true)
	return Intent.ok({"area": map.area, "id": place.expedition})


## Encerra a expedição pelo menu. Vale a regra da saída das ruínas: o grupo sai
## junto e as perks se perdem. A semente evita que um pedido atrasado derrube a
## expedição seguinte.
func _on_abandon(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	if not map is DungeonMap:
		return Intent.fail("not_in_dungeon")
	if intent.payload.get("seed") is not int or intent.payload.seed != map_seed:
		return Intent.fail("old_area")
	if _actors[intent.player_id].frozen:
		return Intent.fail("down")
	var summary := trip()
	travel_to(SAFE_CHECKPOINT)
	interrupted = {} if summary.done else summary
	return Intent.ok()


## Um jogador terminou de carregar a área. Um amigo que ainda não está no mundo
## entra nela. O aviso de uma área que já ficou para trás não vale.
func _on_enter(intent: Dictionary) -> Dictionary:
	if map == null:
		return Intent.fail("no_world")
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	if intent.payload.get("area", map.area) != map.area or intent.payload.get("seed", map_seed) != map_seed:
		return Intent.fail("old_area")
	_loading.erase(intent.player_id)
	if not _actors.has(intent.player_id):
		add_actor(intent.player_id)
	return Intent.ok()


func _on_exit(intent: Dictionary) -> Dictionary:
	remove_actor(intent.player_id)
	return Intent.ok()


# --- Rede: o host copia, o cliente aplica


## Tudo que o cliente precisa para refazer o mapa. Vazio fora do mundo.
func net_area() -> Dictionary:
	if map == null:
		return {}
	var rooms: Array = []
	var dungeon := map as DungeonMap
	if dungeon != null:
		for room in dungeon.rooms:
			rooms.append([room.closed, room.cleared, room.found])
	return {"expedition": dungeon.expedition if dungeon != null else "", "floor": dungeon.floor_number if dungeon != null else 0,
		"path": dungeon.path if dungeon != null else "",
		"region": map.region_id, "area": map.area, "seed": map_seed, "rooms": rooms,
		"crates": dungeon.crates.duplicate() if dungeon != null else {},
		"features": map.features.duplicate(true), "exits": map.exits.duplicate(), "explored": explored,
		"guests": map.guests(),
		"party": dungeon.party if dungeon != null else 1, "rooms_before": rooms_before, "interrupted": interrupted, "difficulty": difficulty.current.id}


## Retorna true quando o mapa mudou.
func apply_area(data: Dictionary) -> bool:
	if data.is_empty():
		map = null
		interrupted = {}
		difficulty.choose("")
		difficulty.proposal = {}
		paths.ballot = {}
		_actors.clear()
		_loading.clear()
		_held = false
		return true
	var fresh: bool = map == null or map.region_id != data.region or map.area != data.area or map_seed != data.seed
	if fresh:
		map_seed = data.seed
		map = _generate(data.region, data.area, map_seed, data.party) if data.expedition == "" \
			else DungeonMap.generate_floor(data.region, data.expedition, data.floor, map_seed, data.party, data.path)
		_actors.clear()
		_held = true  # até o anfitrião dizer que todos chegaram
	map.welcome(data.get("guests", []))
	map.features = data.features
	map.exits = data.exits
	explored = data.explored
	rooms_before = data.rooms_before
	interrupted = data.interrupted
	difficulty.choose(data.difficulty)
	if map is DungeonMap:
		(map as DungeonMap).apply_crates(data.crates)
	for i: int in data.rooms.size():
		var room: Dictionary = (map as DungeonMap).rooms[i]
		room.closed = data.rooms[i][0]
		room.cleared = data.rooms[i][1]
		if data.rooms[i][2] and not room.found:
			(map as DungeonMap).reveal_room(room)
		for cell: Vector2i in room.doors:
			if room.closed:
				map.blocked[cell] = true
			else:
				map.blocked.erase(cell)
	return fresh


func net_state() -> Dictionary:
	var out := {}
	for pid: String in _actors:
		var a: Dictionary = _actors[pid]
		out[pid] = [a.position, a.dir, a.run, a.facing, a.dodge_left, a.dodge_cooldown, a.frozen]
	return out


func net_apply(state: Dictionary) -> void:
	for pid: String in _actors.keys():
		if not state.has(pid):
			_actors.erase(pid)
	for pid: String in state:
		var s: Array = state[pid]
		if not _actors.has(pid):
			_actors[pid] = {"position": s[0], "frozen": false}
		_actors[pid].merge({"net_position": s[0], "dir": s[1], "run": s[2], "facing": s[3],
			"dodge_left": s[4], "dodge_cooldown": s[5], "frozen": s[6]}, true)


func net_hold(value: bool) -> void:
	_held = value


## Suaviza o caminho entre dois estados recebidos.
func net_advance(delta: float) -> void:
	for a: Dictionary in _actors.values():
		a.position = net_glide(a.position, a.net_position, delta)


## Aproxima um ponto do valor do host. Distâncias grandes são saltos de verdade.
static func net_glide(from: Vector2, to: Vector2, delta: float) -> Vector2:
	return to if from.distance_to(to) > 48.0 else from.lerp(to, 1.0 - exp(-20.0 * delta))


## Empurrão de um golpe pesado. Só o host chama.
func shove(player_id: String, motion: Vector2) -> void:
	if _actors.has(player_id) and not _actors[player_id].frozen:
		_move(_actors[player_id], motion * (1.0 + Armor.bonus(_character().sheet(player_id)).push_pct / 100.0))


func _move(a: Dictionary, motion: Vector2) -> void:
	a.position = slide(a.position, motion, a.body, obstacles())


## Portais, baús, fontes e outros objetos que se usa pelo botão, de fora. O portão da
## vila e os arcos das ilhas já são tratados pelas células do mapa.
func obstacles() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if map == null:
		return out
	if map is not IslandMap:
		for id: String in map.exits:
			if id != "arredores" or map.area != "vila":
				out.append(Rect2(VillageMap.center_of(map.exits[id]) - PORTAL_BASE - Vector2(0, 3), PORTAL_BASE * 2.0))
	for cell: Vector2i in map.features:
		var half: Vector2 = SOLID_FEATURES.get(map.features[cell].kind, Vector2.ZERO)
		if half != Vector2.ZERO:
			out.append(Rect2(VillageMap.center_of(cell) - half, half * 2.0))
	return out


## Só segura quem chega mais perto do meio: quem nasceu ou foi salvo encostado num
## objeto sempre consegue sair.
static func _runs_into(solids: Array[Rect2], from: Vector2, to: Vector2) -> bool:
	return solids.any(func(r: Rect2) -> bool:
		return r.has_point(to) and to.distance_squared_to(r.get_center()) < from.distance_squared_to(r.get_center()))


## Anda um eixo por vez, para deslizar ao longo das paredes. Retorna onde parou.
func slide(from: Vector2, motion: Vector2, body := BODY, solids: Array[Rect2] = []) -> Vector2:
	var steps := maxi(1, ceili(motion.length() / MAX_STEP))
	var part := motion / steps
	for i in steps:
		var x := from + Vector2(part.x, 0)
		if _fits(x, body) and not _runs_into(solids, from, x):
			from = x
		var y := from + Vector2(0, part.y)
		if _fits(y, body) and not _runs_into(solids, from, y):
			from = y
	return from


## Os pontos do meio evitam que uma forma larga passe por cima de uma célula.
func _fits(point: Vector2, body := BODY) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
		if not map.is_free(VillageMap.cell_of(point + corner * body)):
			return false
	return true


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
