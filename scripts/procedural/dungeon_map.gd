class_name DungeonMap
extends VillageMap
## Módulo 04 — masmorra: salas ligadas por corredores numa grade de 4 x 3.
## Tudo que não é chão bloqueia. Salas de luta fecham as passagens até o fim
## do combate. Mesma região e semente geram sempre a mesma masmorra.
## Uma expedição tem três andares, e cada andar é um mapa destes.

const GRID := Vector2i(4, 3)
const GAP := Vector2i(2, 2)      # folga de cada bloco além da maior sala dele, para os corredores
const BORDER := Vector2i(2, 2)
const ARENA := "chefe_aberta"
const ARENA_EDGE := Vector2i(4, 4)
const HALL := Rect2i(4, 5, 33, 18)       # o salão do Comandante Olorff
const PARTY := Rect2i(4, 8, 28, 11)      # a festa do Entrosa
const PARTY_MIDDLE := Vector2(224, 70)   # o meio da pista, a partir do canto da sala
const PARTY_TABLES := [Vector2(-125, -34), Vector2(-135, 42), Vector2(125, -34), Vector2(135, 42), Vector2(-196, 4), Vector2(196, 4)]
const HALL_STATUE := Vector2i(16, 7)     # a estátua vermelha, a partir do canto dele
const STATUE := "estatua"
const LARGE_PCT := 35.0          # salas de luta comuns que saem do grupo grande
const SMALL_PCT := 18.0          # e do pequeno, para nem toda luta ser longa
## Formatos de cada tipo de sala, em data/room_shapes.json. O resto é "comum".
const SHAPE_GROUPS := {"entrada": "pequena", "descanso": "pequena", "secreta": "pequena", "tesouro": "pequena",
	"elite": "elite", "subchefe": "subchefe", "chefe": "chefe"}
## Muda quando a mesma semente passa a dar outra masmorra. Fica separada de
## Schema.GENERATOR_VERSION, que mudaria também vilas e arredores.
const ROOMS_VERSION := 5
const CRATE_HITS := 2
const CRATE_EDGE := 2  # faixa livre junto às paredes e entre dois grupos de caixas
## Grupos de caixas por tipo de sala. A do chefe tem poucos, para sobrar arena.
const CRATE_GROUPS := {"combate": 6, "elite": 5, "tesouro": 2, "subchefe": 4, "chefe": 4}
const CRATE_SHAPES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]
## A primeira masmorra, das Ruínas Antigas: cinco salas em fila, sempre nesta ordem.
## A primeira já é de luta, e quem chega espera na beirada, ao lado da saída.
const FIRST_ROOMS := ["combate", "tesouro", "combate", "descanso", "chefe"]
const FIRST_PATH: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0)]
const MIN_BOSS_DEPTH := 3
const FIGHTS := ["combate", "elite", "subchefe", "chefe"]
const FLOOR_NAMES := ["Exploração", "Desafio", "Confronto final"]
## Salas de cada andar, além da entrada. "last" fica sempre no fim do caminho, e
## "extra" sorteia uma sala a mais. No último andar, a sala antes do chefe é de
## descanso.
const FLOORS: Array[Dictionary] = [
	{"last": "combate", "rooms": ["tesouro", "combate", "combate", "combate"], "extra": ["tesouro", "descanso"]},
	{"last": "subchefe", "rooms": ["tesouro", "descanso", "elite", "combate", "combate"], "extra": ["tesouro", "descanso"]},
	{"last": "chefe", "rooms": ["tesouro", "elite", "combate", "combate"], "extra": []},
]
## Salas de luta comuns com objetivo: 35 de cada 75, somando objetivos, eventos e enigmas.
const GOAL_PCT := 46.0
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## Cada sala: {grid, rect, kind, depth, links, doors, closed, cleared, enemies,
## last, found, cells, block, shape, holes, goal}. `goal` é o id em
## room_goals.json, ou "" numa luta comum. `block` é o pedaço da grade em que ela
## cabe, e `holes` são as paredes dentro de `rect`, conforme o formato. Só a sala secreta começa com found falso: até lá ela é
## parede, e `cells` guarda o chão dela e do corredor.
var rooms: Array[Dictionary] = []
## Id em expeditions.json. Vazio na masmorra de um andar da campanha.
var expedition := ""
var floor_number := 1
var path := ""  # caminho escolhido na escada (floor_paths.json), vazio no primeiro andar
var party := 1  # tamanho do grupo quando o andar abriu: as salas de luta crescem com ele
var crates := {}  # Vector2i -> golpes que a caixa ainda aguenta


static func generate(region: String, world_seed: int, players := 1) -> VillageMap:
	var m := DungeonMap.new()
	m.party = DungeonScaling.size_of(players)
	m.region_id = region
	m.area = "masmorra"
	m.npcs = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("masmorra|%s|%d|%d" % [region, world_seed, ROOMS_VERSION])
	m._build(rng, m._plan)
	m._furnish()
	m._place_crates(rng)
	return m


## Um andar de uma expedição. Não depende da região em que o grupo está.
static func generate_floor(region: String, id: String, number: int, floor_seed: int, players := 1, path := "") -> DungeonMap:
	var m := DungeonMap.new()
	m.party = DungeonScaling.size_of(players)
	m.region_id = region
	m.area = "masmorra"
	m.npcs = {}
	m.expedition = id
	m.floor_number = number
	m.path = path
	if m.definition().get("arena", false):
		m._build_arena()
		return m
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("expedicao|%s|%d|%d|%d" % [id, number, floor_seed, ROOMS_VERSION])
	m._build(rng, m._plan_floor.bind(FLOORS[number - 1]))
	m._furnish()
	m._place_crates(rng)
	m._set_goals(rng)
	return m


## Sorteia até ter um andar em que se chega a todo lugar.
func _build(rng: RandomNumberGenerator, plan: Callable) -> void:
	while true:
		while not plan.call(rng):
			pass
		_carve(rng)
		if reachable_from(rooms[0].rect.get_center()).size() == plaza.size():
			return


## Definição da expedição, ou vazio na masmorra da campanha.
func definition() -> Dictionary:
	return {} if expedition == "" else DataRegistry.get_def("stages" if DataRegistry.has_def("stages", expedition) else "expeditions", expedition)


## true se este andar continua a expedição do mapa anterior.
func follows(before: VillageMap) -> bool:
	var above := before as DungeonMap
	return above != null and expedition != "" and above.expedition == expedition and floor_number == above.floor_number + 1


## Caminho mais curto a pé entre duas células, sem a de partida. Vazio se não há.
func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var before := {to: to}  # do fim para o começo, para já sair na ordem certa
	var queue: Array[Vector2i] = [to]
	var at := 0
	while at < queue.size() and not before.has(from):
		var cell := queue[at]
		at += 1
		for step in STEPS:
			if not before.has(cell + step) and is_free(cell + step):
				before[cell + step] = cell
				queue.append(cell + step)
	var out: Array[Vector2i] = []
	if before.has(from):
		while from != to:
			from = before[from]
			out.append(from)
	return out


## Um golpe na caixa. A última pancada libera a célula.
func hit_crate(cell: Vector2i) -> void:
	crates[cell] -= 1
	if crates[cell] <= 0:
		crates.erase(cell)
		blocked.erase(cell)


## Cópia das caixas do host. Elas só somem, nunca aparecem.
func apply_crates(left: Dictionary) -> void:
	for cell: Vector2i in crates:
		if not left.has(cell):
			blocked.erase(cell)
	crates = left.duplicate()


func is_cleared(kind: String) -> bool:
	return rooms.any(func(r: Dictionary) -> bool: return r.kind == kind and r.cleared)


func close_room(room: Dictionary) -> void:
	room.closed = true
	for cell: Vector2i in room.doors:
		blocked[cell] = true


## Sala vencida. A do chefe ganha um baú e uma saída direta; a última dos outros
## andares, a escada.
func open_room(room: Dictionary) -> void:
	room.closed = false
	room.cleared = true
	for cell: Vector2i in room.doors:
		blocked.erase(cell)
	if room.kind == "chefe":
		exits["atalho" if expedition == "" else "retorno"] = room.rect.position + Vector2i(1, 1)
		if expedition == "":  # nas Ruínas Antigas, o baú bom é o do chefe, de frente para a porta
			features[Vector2i(room.rect.get_center().x, room.rect.position.y)] = {"kind": "bau", "used": false, "good": true}
		else:
			features[room.rect.end - Vector2i(2, 2)] = {"kind": "bau", "used": false}
	elif room.last:
		exits["descer"] = room.rect.get_center()


## Sorteia as salas e as ligações. Retorna a sala sem saída mais funda, ou -1
## se todas ficarem perto demais da entrada.
func _layout(rng: RandomNumberGenerator, amount: int) -> int:
	rooms.clear()
	var at := {}
	_add_room(at, Vector2i(0, rng.randi_range(0, GRID.y - 1)))
	while rooms.size() < amount:
		var from := rng.randi_range(0, rooms.size() - 1)
		var spot: Vector2i = rooms[from].grid + STEPS[rng.randi_range(0, 3)]
		if Rect2i(Vector2i.ZERO, GRID).has_point(spot) and not at.has(spot):
			_add_room(at, spot)
			_link(from, rooms.size() - 1)
	# Uma ligação a mais cria um caminho alternativo.
	for i in 12:
		var a := rng.randi_range(1, rooms.size() - 1)
		var spot: Vector2i = rooms[a].grid + STEPS[rng.randi_range(0, 3)]
		var b: int = at.get(spot, 0)
		if b > 0 and b not in rooms[a].links:
			_link(a, b)
			break
	_measure()
	var boss := -1
	for i in rooms.size():
		if rooms[i].links.size() == 1 and rooms[i].depth >= MIN_BOSS_DEPTH and (boss < 0 or rooms[i].depth > rooms[boss].depth):
			boss = i
	if boss >= 0:
		rooms[0].kind = "entrada"
		rooms[boss].last = true
	return boss


## Uma sala só, com o chefe no meio e o grupo entrando por baixo. A saída aparece
## com a vitória; antes dela, dá para abandonar pelo menu.
func _build_arena() -> void:
	if definition().has("plan"):
		_build_plan(definition())
		return
	if definition().get("hall", false):
		_build_hall()
		return
	var extent := DungeonScaling.extent(VillageMap.to_cell(DataRegistry.get_def("room_shapes", ARENA).size), party)
	size = extent + ARENA_EDGE * 2
	_add_room({}, Vector2i.ZERO)
	rooms[0].kind = "chefe"
	rooms[0].last = true
	rooms[0].rect = Rect2i(ARENA_EDGE, extent)
	_fill(plaza, rooms[0].rect)
	for y in size.y:
		for x in size.x:
			if not plaza.has(Vector2i(x, y)):
				blocked[Vector2i(x, y)] = true
	var center: Vector2i = rooms[0].rect.get_center()
	spawn = center + Vector2i(0, 5)
	if Training.is_field(self):  # sem prêmio nem caixas, e a saída já aberta
		rooms[0].kind = "treino"
		exits = {"retorno": rooms[0].rect.position + Vector2i(1, 1)}
		return
	for side: Vector2i in [Vector2i(-8, -4), Vector2i(8, -4), Vector2i(-8, 4), Vector2i(8, 4)]:
		var cell := center + side
		blocked[cell] = true
		crates[cell] = CRATE_HITS
	exits = {}


## Salão grande que parece vazio: fileiras de estátuas, uma vermelha no meio e a saída
## aberta. A luta só começa quando mexem na estátua ou tentam ir embora.
func _build_hall() -> void:
	var party: bool = str(definition().hall) == "festa"
	var area := PARTY if party else HALL
	size = area.end + Vector2i(4, 4)
	_add_room({}, Vector2i.ZERO)
	rooms[0].kind = "chefe"
	rooms[0].last = true
	rooms[0].rect = area
	_fill(plaza, area)
	for y in size.y:
		for x in size.x:
			if not plaza.has(Vector2i(x, y)):
				blocked[Vector2i(x, y)] = true
	if party:
		for spot: Vector2 in PARTY_TABLES:
			for side: float in [-10.0, 10.0]:
				blocked[area.position + Vector2i(((PARTY_MIDDLE + spot + Vector2(side, 2)) / 16.0).floor())] = true
		spawn = area.position + Vector2i(14, 9)
		exits = {}  # só se sai com a vitória, ou desistindo pelo menu
		return
	for foot: Vector2 in Olorff.PEDESTALS:
		var cell := HALL.position + Vector2i((foot / 16.0).floor())
		blocked[cell] = true
		blocked[cell + Vector2i.LEFT] = true
	spawn = HALL.position + Vector2i(16, 14)
	features[HALL.position + HALL_STATUE] = {"kind": STATUE, "used": false}
	exits = {"retorno": HALL.position + Vector2i(16, 17)}


## A estátua vermelha ainda não abriu os olhos.
func asleep() -> bool:
	return features.values().any(func(f: Dictionary) -> bool: return f.kind == STATUE)


## O desenho do palco: escrito na ficha dele ou, quando vários usam o mesmo lugar,
## o nome de um arquivo de assets/missoes.
static func plan_of(def: Dictionary) -> Array:
	return def.plan if def.plan is Array else JSON.parse_string(FileAccess.get_file_as_string("res://assets/missoes/%s.json" % def.plan))


## Palco ao ar livre, com o chão já pintado: `plan` diz, linha por linha, onde se
## pisa (".") e `spawn`, contado do centro, onde o grupo começa.
func _build_plan(def: Dictionary) -> void:
	var plan: Array = plan_of(def)
	size = Vector2i(str(plan[0]).length(), plan.size())
	_add_room({}, Vector2i.ZERO)
	rooms[0].kind = "treino"
	rooms[0].last = true
	rooms[0].rect = Rect2i(Vector2i.ONE, size - Vector2i(2, 2))
	for y in size.y:
		for x in size.x:
			(plaza if plan[y][x] == "." else blocked)[Vector2i(x, y)] = true
	spawn = rooms[0].rect.get_center() + to_cell(def.spawn)
	var open := reachable_from(spawn)
	for cell: Vector2i in plaza.keys():
		if not open.has(cell):  # canto fechado: ninguém nasce lá
			plaza.erase(cell)
			blocked[cell] = true
	exits = {"retorno": rooms[0].rect.get_center() + to_cell(def.exit)}


func _plan(_rng: RandomNumberGenerator) -> bool:
	rooms.clear()
	for i in FIRST_ROOMS.size():
		_add_room({}, FIRST_PATH[i])
		rooms[i].kind = FIRST_ROOMS[i]
		if i > 0:
			_link(i - 1, i)
	_measure()
	rooms[-1].last = true
	return true


func _plan_floor(rng: RandomNumberGenerator, plan: Dictionary) -> bool:
	var kinds: Array = plan.rooms.duplicate()
	if not plan.extra.is_empty():
		kinds.push_front(plan.extra[rng.randi_range(0, plan.extra.size() - 1)])
	kinds = PathChoice.apply(kinds, path)
	var ready: bool = plan.last == "chefe"
	var hosts: bool = definition().has("subbosses")  # um subchefe em cada andar
	if hosts and ready:
		kinds[kinds.find("elite")] = "subchefe"
	var last := _layout(rng, kinds.size() + (3 if ready else 2))
	if last < 0:
		return false
	rooms[last].kind = plan.last if ready or not hosts else "subchefe"
	var before: int = rooms[last].links[0] if ready else last
	if ready:
		rooms[before].kind = "descanso"
	var others := _by_dead_end(func(i: int) -> bool: return i != last and i != before)
	for kind: String in kinds:
		rooms[others.pop_front()].kind = kind
	return _hide_room(rng)


## Sorteia os objetivos das lutas comuns. Um andar nunca repete um objetivo, e
## nunca há três lutas sem objetivo em seguida.
func _set_goals(rng: RandomNumberGenerator) -> void:
	var fights: Array = range(rooms.size()).filter(func(i: int) -> bool: return rooms[i].kind == "combate")
	var free := DataRegistry.list_defs("room_goals").filter(func(g: Dictionary) -> bool: return int(g.floor) <= floor_number)
	for i: int in fights:
		if rng.randf() * 100.0 < GOAL_PCT:
			rooms[i].goal = _draw_goal(rng, free)
	for i: int in fights:
		var plain: Array = rooms[i].links.filter(func(j: int) -> bool: return rooms[j].kind == "combate" and rooms[j].goal == "")
		if rooms[i].goal == "" and plain.size() >= 2:
			rooms[i].goal = _draw_goal(rng, free)


## Tira de `free` um objetivo, conforme o peso, ou "" se já acabaram.
func _draw_goal(rng: RandomNumberGenerator, free: Array) -> String:
	var total := 0.0
	for g: Dictionary in free:
		total += float(g.weight)
	var pick := rng.randf() * total
	for g: Dictionary in free:
		pick -= float(g.weight)
		if pick <= 0.0:
			free.erase(g)
			return g.id
	return ""


## Põe a sala secreta num bloco vazio ao lado de qualquer sala, menos a última.
## Prefere ficar acima, onde a parede rachada aparece de frente.
func _hide_room(rng: RandomNumberGenerator) -> bool:
	var taken := rooms.map(func(r: Dictionary) -> Vector2i: return r.grid)
	var above: Array = []
	var beside: Array = []
	for i in rooms.size():
		for step in STEPS:
			var spot: Vector2i = rooms[i].grid + step
			if not rooms[i].last and spot not in taken and Rect2i(Vector2i.ZERO, GRID).has_point(spot):
				(above if step == Vector2i.UP else beside).append([i, spot])
	var options := beside if above.is_empty() else above
	if options.is_empty():
		return false
	var pick: Array = options[rng.randi_range(0, options.size() - 1)]
	_add_room({}, pick[1])
	_link(rooms.size() - 1, pick[0])
	rooms[-1].merge({"kind": "secreta", "found": false, "depth": rooms[pick[0]].depth + 1}, true)
	return true


## Abre a passagem da sala secreta para sempre.
func reveal_room(room: Dictionary) -> void:
	room.found = true
	for cell: Vector2i in room.cells:
		plaza[cell] = true
		blocked.erase(cell)


## Índices das salas aceitas, fora a entrada, com as de menos ligações antes.
func _by_dead_end(accepts: Callable) -> Array:
	var out: Array = range(1, rooms.size()).filter(accepts)
	out.sort_custom(func(a: int, b: int) -> bool:
		return a < b if rooms[a].links.size() == rooms[b].links.size() else rooms[a].links.size() < rooms[b].links.size())
	return out


func _add_room(at: Dictionary, spot: Vector2i) -> void:
	at[spot] = rooms.size()
	rooms.append({"grid": spot, "rect": Rect2i(), "kind": "combate", "depth": 0, "links": [],
		"doors": [], "closed": false, "cleared": false, "enemies": [], "last": false, "found": true, "cells": {},
		"block": Rect2i(), "shape": "", "holes": {}, "goal": ""})


func _link(a: int, b: int) -> void:
	rooms[a].links.append(b)
	rooms[b].links.append(a)


func _measure() -> void:
	var seen := {0: true}
	var queue: Array[int] = [0]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for j: int in rooms[i].links:
			if not seen.has(j):
				seen[j] = true
				rooms[j].depth = rooms[i].depth + 1
				queue.append(j)


func _carve(rng: RandomNumberGenerator) -> void:
	plaza.clear()
	blocked.clear()
	_measure_blocks(rng)
	for room in rooms:
		var shape := DataRegistry.get_def("room_shapes", room.shape)
		var extent := _extent(room, shape)
		var slack: Vector2i = room.block.size - extent - Vector2i(1, 1)
		room.rect = Rect2i(room.block.position + Vector2i(rng.randi_range(1, slack.x), rng.randi_range(1, slack.y) + 1), extent)
		if room.found:
			_fill(plaza, room.rect)
			for cut: Array in shape.cut:
				var hole := DungeonScaling.cut(Rect2i(int(cut[0]), int(cut[1]), int(cut[2]), int(cut[3])), _party_of(room))
				_fill(room.holes, Rect2i(room.rect.position + hole.position, hole.size))
			for cell: Vector2i in room.holes:
				plaza.erase(cell)
	for a in rooms.size():
		for b: int in rooms[a].links:
			if a < b and rooms[a].found and rooms[b].found:
				_corridor(rooms[a], rooms[b])
	for room in rooms:  # o corredor atravessa a parede do formato
		for cell: Vector2i in room.holes.keys():
			if plaza.has(cell):
				room.holes.erase(cell)
	for y in size.y:
		for x in size.x:
			if not plaza.has(Vector2i(x, y)):
				blocked[Vector2i(x, y)] = true
	for room in rooms:
		if not room.found:
			_fill(room.cells, room.rect)
			for part in corridor(rooms[room.links[0]], room):
				_fill(room.cells, part)
			for cell: Vector2i in room.cells.keys():
				if plaza.has(cell):
					room.cells.erase(cell)
			continue
		var around: Rect2i = room.rect.grow(1)
		for y in range(around.position.y, around.end.y):
			for x in range(around.position.x, around.end.x):
				var cell := Vector2i(x, y)
				if plaza.has(cell) and not room.rect.has_point(cell):
					room.doors.append(cell)


## Escolhe o formato de cada sala e o tamanho das colunas e linhas da grade, que é
## o da maior sala de cada uma. O mapa todo cabe no minimapa.
func _measure_blocks(rng: RandomNumberGenerator) -> void:
	var wide: Array[int] = []
	var tall: Array[int] = []
	wide.resize(GRID.x)
	tall.resize(GRID.y)
	for room in rooms:
		var draw := rng.randf() * 100.0
		var group: String = SHAPE_GROUPS.get(room.kind, "grande" if draw < LARGE_PCT else ("pequena" if draw >= 100.0 - SMALL_PCT else "comum"))
		var options := DataRegistry.list_defs("room_shapes").filter(func(s: Dictionary) -> bool: return s.group == group)
		var pick: Dictionary = options[rng.randi_range(0, options.size() - 1)]
		room.shape = pick.id
		var extent := _extent(room, pick)
		wide[room.grid.x] = maxi(wide[room.grid.x], extent.x + GAP.x)
		tall[room.grid.y] = maxi(tall[room.grid.y], extent.y + GAP.y)
	for room in rooms:
		var corner := Vector2i(_sum(wide.slice(0, room.grid.x)), _sum(tall.slice(0, room.grid.y)))
		room.block = Rect2i(corner, Vector2i(wide[room.grid.x], tall[room.grid.y]))
	size = Vector2i(_sum(wide), _sum(tall)) + BORDER


## Descanso, tesouro e segredo não crescem com o grupo.
func _party_of(room: Dictionary) -> int:
	return party if room.kind in FIGHTS else 1


func _extent(room: Dictionary, shape: Dictionary) -> Vector2i:
	return DungeonScaling.extent(VillageMap.to_cell(shape.size), _party_of(room))


static func _sum(numbers: Array) -> int:
	return numbers.reduce(func(total: int, n: int) -> int: return total + n, 0)


func _corridor(a: Dictionary, b: Dictionary) -> void:
	for part in corridor(a, b):
		_fill(plaza, part)


## Corredor de duas células que dobra na divisa entre os dois blocos.
static func corridor(a: Dictionary, b: Dictionary) -> Array[Rect2i]:
	var from: Vector2i = a.rect.get_center()
	var to: Vector2i = b.rect.get_center()
	var edge: Vector2i = a.block.position.max(b.block.position)
	if a.grid.y == b.grid.y:
		var x := edge.x - 1
		return [_strip(from, Vector2i(x, from.y)), _strip(Vector2i(x, from.y), Vector2i(x, to.y)),
			_strip(Vector2i(x, to.y), to)]
	return [_strip(from, Vector2i(from.x, edge.y)), _strip(Vector2i(from.x, edge.y), Vector2i(to.x, edge.y)),
		_strip(Vector2i(to.x, edge.y), to)]


static func _strip(from: Vector2i, to: Vector2i) -> Rect2i:
	var low := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var high := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	return Rect2i(low, high - low + Vector2i(2, 2))


func _furnish() -> void:
	var start: Rect2i = rooms[0].rect
	exits = {"arredores": start.position + Vector2i(1, 1)}
	spawn = start.position + Vector2i(5, 3)
	if rooms[0].kind in FIGHTS:  # a luta só começa quando alguém sai da beirada
		spawn = Vector2i(start.get_center().x, start.end.y - 1)
		exits = {"arredores": spawn + Vector2i(-3, 0)}
	for room in rooms:
		if room.kind == "tesouro":
			features[room.rect.get_center()] = {"kind": "bau", "used": false}
			if expedition == "":
				features[room.rect.get_center()]["good"] = false  # sempre comum: o bom vem depois do chefe
		elif room.kind == "descanso":
			features[room.rect.get_center()] = {"kind": "fonte", "used": false}
		elif room.kind == "secreta":
			_crack_wall(room)
	if expedition != "" or party > 1:  # sozinho, não há quem chamar de volta
		_place_altar()


## Um altar por andar, num canto da sala de descanso ou, sem ela, da do tesouro.
func _place_altar() -> void:
	for kind: String in ["descanso", "tesouro"]:
		for room in rooms.filter(func(r: Dictionary) -> bool: return r.kind == kind):
			var far: Vector2i = room.rect.end - Vector2i(2, 2)
			var near: Vector2i = room.rect.position + Vector2i(1, 1)
			for cell: Vector2i in [far, Vector2i(near.x, far.y), Vector2i(far.x, near.y), near]:
				if is_free(cell) and not features.has(cell):
					features[cell] = {"kind": "altar", "used": false}
					return


## A parede rachada fica onde o corredor escondido encosta na sala vizinha. O
## objeto ocupa o chão em frente, e `wall` diz qual parede desenhar rachada.
func _crack_wall(room: Dictionary) -> void:
	var beside: Rect2i = rooms[room.links[0]].rect
	for cell: Vector2i in room.cells:
		for step in STEPS:
			if beside.has_point(cell + step):
				features[cell + step] = {"kind": "rachadura", "used": false, "wall": cell, "room": rooms.find(room)}
				return


## Grupos pequenos no miolo das salas. A faixa livre em volta de cada um deixa
## toda a sala alcançável, e o centro fica para o baú, a escada ou o chefe.
func _place_crates(rng: RandomNumberGenerator) -> void:
	for room in rooms:
		var inner: Rect2i = room.rect.grow(-CRATE_EDGE)
		var center := Rect2i(room.rect.get_center() - Vector2i.ONE, Vector2i(3, 3))
		var groups: Array[Rect2i] = []
		for i in 40:
			if groups.size() >= int(CRATE_GROUPS.get(room.kind, 0)):
				break
			var shape: Vector2i = CRATE_SHAPES[rng.randi_range(0, CRATE_SHAPES.size() - 1)]
			var group := Rect2i(inner.position + Vector2i(rng.randi_range(0, inner.size.x - shape.x),
				rng.randi_range(0, inner.size.y - shape.y)), shape)
			if group.intersects(center) or room.holes.keys().any(func(cell: Vector2i) -> bool: return group.grow(CRATE_EDGE).has_point(cell)) \
					or groups.any(func(g: Rect2i) -> bool: return g.grow(CRATE_EDGE).intersects(group)):
				continue
			groups.append(group)
			_fill(blocked, group)
			for y in range(group.position.y, group.end.y):
				for x in range(group.position.x, group.end.x):
					crates[Vector2i(x, y)] = CRATE_HITS
