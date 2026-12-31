class_name MapMarkers
extends RefCounted
## Módulo 09 — decide o que aparece por cima do mapa. Só lê o mundo, o combate e
## as missões; nunca muda nada.
##
## Lugares: {kind, cell, label}, e {now, icon} nos de missão. Pessoas: {kind, position, facing}.

## Áreas ligadas entre si. Região nova: acrescente aqui as áreas dela.
const LINKS := {"vila": ["arredores"], "arredores": ["vila", "masmorra"], "masmorra": ["arredores"]}
const TITLES := {"vila": "Vila", "arredores": "Arredores", "masmorra": "Ruínas"}
const CITIES: Array[String] = ["jangamarelo"]  # a área principal se chama Cidade


static func title_of(map: VillageMap, other := "") -> String:
	return "Cidade" if map.area == "vila" and map.region_id in CITIES else TITLES.get(map.area, other)

## Saída -> [ícone, nome]. Uma saída sem linha aqui usa o ícone comum.
const EXITS := {"salao": ["portal", "Portal do salão"], "arredores": ["saida", "Saída para os arredores"],
	"vila": ["saida", "Caminho da vila"], "masmorra": ["masmorra", "Entrada das ruínas"],
	"atalho": ["atalho", "Atalho para fora"], "descer": ["escada", "Escada para baixo"],
	"retorno": ["portal", "Portal para a vila"]}
const ISLAND_EXITS := {"arredores": "Trilha da mata", "masmorra": "Entrada da masmorra"}
const FEATURES := {"bau": "Baú fechado", "bau_trancado": "Baú trancado", "fonte": "Sala de descanso", "altar": "Altar da ressurreição", "moto": "José Delivery", "cativo": "Alguém preso"}
## Sala de luta -> [ícone, nome].
const FIGHTS := {"elite": ["elite", "Inimigo de elite"], "subchefe": ["chefe", "Sala do subchefe"], "chefe": ["chefe", "Sala do chefe"]}
const QUEST_KINDS := ["disponivel", "objetivo", "entrega", "secundaria"]
const CURRENT := "atual"  # ícone da missão atual, qualquer que seja o tipo dela
const CALLS_MAX := 3  # com mais lugares que isso, só o mais perto ganha o sinal
const GIVER_AREA := "vila"
const HOME := "vila_inicial"  # parada das missões sem o campo stop


## Lugares descobertos e, por último, os marcadores de missão do jogador.
static func fixed(player_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var map: VillageMap = _mod("world").map
	if map == null:
		return out
	var explored: int = _mod("world").explored
	for id: String in map.exits:
		var look: Array = EXITS.get(id, ["saida", id.capitalize()])
		if map is DungeonMap and id == "arredores":
			look = ["entrada", "Entrada das ruínas"]
		elif map is IslandMap:
			look = [look[0], ISLAND_EXITS.get(id, look[1])]
		out.append(_marker(look[0], map.exits[id], look[1]))
	for id: String in map.npcs:
		var npc := DataRegistry.get_def("npcs", id)
		out.append(_marker(npc_kind(npc), map.npcs[id], npc.name))
	if map.places.has(BarSite.PLACE):
		out.append(_marker("bar", map.places[BarSite.PLACE], "Bora Bora"))
	for cell: Vector2i in map.landmarks:
		out.append(_marker("ponto", cell, map.landmarks[cell]))
	for cell: Vector2i in map.features:
		var feature: Dictionary = map.features[cell]
		if feature.kind == "altar" and not _mod("combat").downed.party():
			continue  # sozinho, não há quem chamar de volta
		if FEATURES.has(feature.kind) and not feature.used:
			out.append(_marker("bau" if feature.kind == "bau_trancado" else feature.kind, cell, FEATURES[feature.kind]))
	if map is DungeonMap:
		for room in (map as DungeonMap).rooms:
			if FIGHTS.has(room.kind) and not room.cleared:
				out.append(_marker(FIGHTS[room.kind][0], room.rect.get_center(), FIGHTS[room.kind][1]))
	out.assign(out.filter(func(m: Dictionary) -> bool: return MapDiscovery.is_seen(map, explored, m.cell)))
	for id: String in map.places:  # a entrada de uma masmorra aparece mesmo antes de ser vista
		if DataRegistry.get_def("places", id).get("kind", "") == IslandMap.GATE:
			out.append(_marker("masmorra", map.places[id], DataRegistry.get_def("places", id).label))
	for entry: Dictionary in _mod("quests").tracked(player_id):
		var quest := DataRegistry.get_def("quests", entry.quest)
		for cell: Vector2i in _quest_cells(entry, quest, player_id):
			out.append(_marker(quest_kind(entry), cell, quest.name).merged({"now": entry.now, "icon": quest_icon(entry)}))
	return out


## Sinais sobre o mundo: {kind, cell, npc}. A missão atual é marcada onde estiver;
## as outras, só em quem espera uma conversa. Um sinal por célula, e a atual vence.
static func calls(player_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var map: VillageMap = _mod("world").map
	var taken := {}
	for entry: Dictionary in _mod("quests").tracked(player_id):
		var cells := _quest_cells(entry, DataRegistry.get_def("quests", entry.quest), player_id)
		if entry.now:
			if cells.size() > CALLS_MAX:
				var me: Vector2 = _mod("world").actor(player_id).get("position", Vector2.ZERO)
				cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
					return me.distance_squared_to(VillageMap.center_of(a)) < me.distance_squared_to(VillageMap.center_of(b)))
				cells = cells.slice(0, 1)
		elif waiting(entry).all(_is_away):
			continue
		for cell: Vector2i in cells:
			if taken.has(cell) or (not entry.now and (cell in map.exits.values() or cell in _terminal_cells(map))):
				continue
			taken[cell] = true
			var who: Variant = map.npcs.find_key(cell)
			out.append({"kind": quest_icon(entry), "cell": cell, "npc": who if who != null else ""})
	return out


## Pessoas com quem esta missão pede uma conversa agora.
static func waiting(entry: Dictionary) -> Array:
	var step: Dictionary = entry.step
	if entry.state != "ativa" or step.kind == "palco":
		return [DataRegistry.get_def("quests", entry.quest).giver]
	match step.kind:
		"conversar":
			return step.targets.filter(func(id: String) -> bool: return id not in entry.seen)
		"apurar":
			return step.targets.filter(func(c: String) -> bool: return c not in entry.seen and DataRegistry.has_def("npcs", step.get("at", {}).get(c, ""))) \
				.map(func(c: String) -> String: return step.at[c])
		"curva":
			return [step.at]
	return []


## De madrugada, parte dos fregueses do bar vai para casa.
static func _is_away(npc: String) -> bool:
	return _mod("patrons").who.get(npc, {}).get("gone", false)


## Pessoa -> ícone da missão que a espera, para os cômodos.
static func faces(player_id: String) -> Dictionary:
	var out := {}
	for entry: Dictionary in _mod("quests").tracked(player_id):
		for npc: String in waiting(entry):
			if not out.has(npc):
				out[npc] = quest_icon(entry)
	return out


## Jogadores do mapa. O dono do mapa vem por último, para ficar por cima.
static func people(player_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var world := _mod("world")
	for pid: String in world.player_ids():
		var a: Dictionary = world.actor(pid)
		var mine: bool = pid == player_id
		var kind := "jogador" if mine else "aliado"
		var p: Dictionary = _mod("combat").player(pid)
		if not mine and p.get("down", false):
			if p.get("out", false):
				continue  # o espectador anda com quem ele acompanha
			kind = "caido"
		var entry := {"kind": kind, "position": a.position, "facing": a.get("facing", "down") if kind != "caido" else "up",
			"urgent": kind == "caido" and DownedView.is_urgent(p)}
		if mine:
			out.append(entry)
		else:
			out.push_front(entry)
	return out


static func npc_kind(npc: Dictionary) -> String:
	if MapArt.ICONS.has(npc.get("person", "")):
		return npc.person  # quem tem missões pessoais tem um ícone só dele
	return "comerciante" if npc.get("role", "") == "comerciante" else "morador"


static func quest_kind(entry: Dictionary) -> String:
	match entry.state:
		"disponivel":
			return "disponivel"
		"pronta":
			return "entrega"
	return "objetivo" if entry.main else "secundaria"


## O ícone que aparece: a missão atual tem um só dela.
static func quest_icon(entry: Dictionary) -> String:
	if entry.get("now", false):
		return CURRENT
	return "disponivel" if entry.state == "ativa" and not waiting(entry).is_empty() else quest_kind(entry)


## Próxima área no caminho entre duas, ou "" se não houver caminho.
static func next_area(from: String, to: String) -> String:
	var first := {}  # área -> primeiro passo que leva a ela
	var queue: Array = [from]
	while not queue.is_empty():
		var area: String = queue.pop_front()
		for next: String in LINKS.get(area, []):
			if next != from and not first.has(next):
				first[next] = first.get(area, next)
				queue.append(next)
	return first.get(to, "")


## Células a destacar no mapa atual: o próprio objetivo ou as saídas até ele.
static func _quest_cells(entry: Dictionary, quest: Dictionary, player_id: String) -> Array:
	var world := _mod("world")
	var map: VillageMap = world.map
	var area := _quest_area(entry, player_id)
	var home := str(quest.get("stop", HOME)) if entry.step.get("kind", "") == "viajar" else quest_stop(entry)
	var local: bool = entry.state != "ativa" or entry.step.kind in ["falar", "visitar", "conversar", "apurar", "sino", "palco", "curva"] or entry.step.has("where")
	var here := map.region_id if IslandMap.exists(map.region_id) else HOME
	# Colher e derrotar bichos comuns também vale perto de casa; o resto é de ônibus.
	if home != here and (local or here != HOME or area == "masmorra"):
		if map.area == "vila":
			return _terminal_cells(map)
		area = "vila"
	if area == "masmorra" and map is IslandMap:
		return _gate_cells(map, quest_place(entry)) if map.area == "vila" else [map.exits.vila]
	if area != map.area:
		var next := next_area(map.area, area)
		return map.exits.keys().filter(func(id: String) -> bool: return world.EXIT_AREAS.get(id, id) == next) \
			.map(func(id: String) -> Vector2i: return map.exits[id])
	if entry.state != "ativa":
		return _person_cells(map, quest.giver)
	var step: Dictionary = entry.step
	match step.kind:
		"visitar":
			return step.targets.filter(func(id: String) -> bool: return id not in entry.seen and map.places.has(id)) \
				.map(func(id: String) -> Vector2i: return map.places[id])
		"conversar":
			return step.targets.filter(func(id: String) -> bool: return id not in entry.seen and map.npcs.has(id)) \
				.map(func(id: String) -> Vector2i: return map.npcs[id])
		"apurar":
			var out := []
			for clue: String in step.targets:
				if clue not in entry.seen:
					out.append_array(_clue_cells(map, clue, step.get("at", {}).get(clue, "")))
			return out
		"palco":
			return _person_cells(map, quest.giver)
		"curva":
			return _person_cells(map, step.at)
		"pescar":
			return _fishing_cells(map)
		"viajar":
			return _terminal_cells(map)
		"entregar":
			if DataRegistry.has_def("fish", step.item):
				return _fishing_cells(map)
			return map.resources.keys().filter(func(cell: Vector2i) -> bool:
				return map.resources[cell] == step.item and _mod("alchemy").is_grown(cell))
		"sino":
			if step.has("spot"):
				var base: Array = DataRegistry.get_def("spots", step.spot).base
				return [Vector2i(Vector2(base[0], base[1]) / VillageMap.TILE)]
			if step.has("place"):
				return [map.places[step.place]] if map.places.has(step.place) else []
			return _boss_cells(map as DungeonMap, step.target) if map is DungeonMap else []
		"derrotar":
			if map.marks.has(step.get("lair", "")):
				return [map.marks[step.lair]]
			return _boss_cells(map as DungeonMap, step.target) if map is DungeonMap else []
		"achar":
			return _drink_cells(map, player_id)
		"bater_ponto":
			return map.features.keys().filter(func(cell: Vector2i) -> bool: return map.features[cell].kind == "leitor")
		"vincular":
			return _spirit_cells(map, step.species)
	return []


## Porta da vila da ilha que leva a uma expedição, ou todas quando qualquer uma serve.
static func _gate_cells(map: VillageMap, expedition: String) -> Array:
	var doors := map.places.keys().filter(func(id: String) -> bool: return DataRegistry.get_def("places", id).get("kind", "") == IslandMap.GATE)
	var own := IslandMap.gate_of(map.region_id, expedition)
	return (doors if own == "" else [own]).map(func(id: String) -> Vector2i: return map.places[id])


## Barris, caixotes e isopores que o jogador ainda não abriu.
static func _drink_cells(map: VillageMap, player_id: String) -> Array:
	return map.features.keys().filter(func(cell: Vector2i) -> bool:
		return map.features[cell].kind == DrinkFinds.KIND and player_id not in map.features[cell].taken)


## Quem mora dentro de um lugar é apontado pela porta da rua.
static func _indoor_cells(map: VillageMap, npc: String) -> Array:
	for room in DataRegistry.list_defs("rooms"):
		var place := str(room.get("place", room.id))
		if map.places.has(place) and room.items.any(func(i: Dictionary) -> bool: return i.get("npc", "") == npc and i.has("talk")):
			return [map.places[place]]
	return []


## Parada do mapa-múndi em que a missão continua.
static func quest_stop(entry: Dictionary) -> String:
	if entry.step.get("kind", "") == "viajar":
		return entry.step.stop
	return str(entry.step.get("stop", DataRegistry.get_def("quests", entry.quest).get("stop", HOME)))


## Lugar do mapa da ilha em que a missão continua.
static func quest_place(entry: Dictionary) -> String:
	if entry.step.get("kind", "") == "viajar":
		return "vila"
	var area := _quest_area(entry, "")
	if area != "masmorra":
		return area
	for def in DataRegistry.list_defs("expeditions"):
		if def.boss == entry.step.get("target", ""):
			return def.id
	return "ruinas_antigas"


## Onde a pessoa está neste mapa. Quem vive no salão se acha pela porta do bar.
static func _person_cells(map: VillageMap, npc: String) -> Array:
	if map.npcs.has(npc):
		return [map.npcs[npc]]
	if DataRegistry.has_def("patrons", npc) and map.places.has(BarSite.PLACE):
		return [map.places[BarSite.PLACE]]
	return _indoor_cells(map, npc)


## Uma pista está num ponto do chão ou com `at`: uma pessoa ou um lugar.
static func _clue_cells(map: VillageMap, clue: String, at: String) -> Array:
	if map.marks.has(clue):
		return [map.marks[clue]]
	if at == "":
		return [VillageMap.cell_of(Vector2(DataRegistry.get_def("spots", clue).base[0], DataRegistry.get_def("spots", clue).base[1]))]
	return [map.places[at]] if map.places.has(at) else _person_cells(map, at)


static func _terminal_cells(map: VillageMap) -> Array:
	return map.places.keys().filter(func(id: String) -> bool: return DataRegistry.get_def("places", id).kind == "terminal") \
		.map(func(id: String) -> Vector2i: return map.places[id])


static func _quest_area(entry: Dictionary, player_id: String) -> String:
	if entry.state != "ativa":
		return GIVER_AREA
	var step: Dictionary = entry.step
	if step.kind in ["visitar", "apurar"]:
		return step.get("area", "vila")
	if step.kind in ["conversar", "pescar", "palco", "curva"] or (step.kind == "entregar" and DataRegistry.has_def("fish", step.item)):
		return "vila"
	if step.kind == "sino":
		return step.get("area", "vila")
	if step.kind == "chegar":
		return step.area
	if step.kind == "viajar":  # primeiro as expedições, depois o ônibus
		return "vila" if _mod("transport").missing(player_id, step.stop).is_empty() else "masmorra"
	if step.kind in ["usar_poder", "vencer_com_poder", "bater_ponto"]:
		return "masmorra"
	if step.kind == "beber" or (step.kind == "achar" and not _drink_cells(_mod("world").map, player_id).is_empty()):
		return _mod("world").map.area  # vale onde a pessoa estiver
	if step.kind == "achar":
		return "vila"
	if step.has("arena"):
		return "arredores"  # o pentagrama fica escondido por lá
	if step.kind == "derrotar" and DataRegistry.get_def("enemies", step.target).behavior == "chefe":
		return "masmorra"
	var map: VillageMap = _mod("world").map
	if step.kind == "vincular" and not _spirit_cells(map, step.species).is_empty():
		return map.area
	return "arredores"


static func _fishing_cells(map: VillageMap) -> Array:
	return map.fishing.map(func(spot: Array) -> Vector2i: return spot[0])


## O Primordial só entra no mapa depois que o módulo dele o coloca lá.
static func _spirit_cells(map: VillageMap, species: String) -> Array:
	return map.features.keys().filter(func(cell: Vector2i) -> bool:
		var feature: Dictionary = map.features[cell]
		return feature.kind == "primordial" and feature.species == species and not feature.used)


## A sala do chefe só é apontada na masmorra dele e quando o grupo já conhece a
## porta dela. Sem expedição, a masmorra é a das Ruínas Antigas.
static func _boss_cells(map: DungeonMap, target: String) -> Array:
	if map.definition().get("boss", "obelisco") != target:
		return []
	for i in map.rooms.size():
		if map.rooms[i].kind == "chefe" and not map.rooms[i].cleared \
				and MapDiscovery.room_state(map, _mod("world").explored, i) != MapDiscovery.HIDDEN:
			return [map.rooms[i].rect.get_center()]
	return []


static func _marker(kind: String, cell: Vector2i, label: String) -> Dictionary:
	return {"kind": kind, "cell": cell, "label": label}


static func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)
