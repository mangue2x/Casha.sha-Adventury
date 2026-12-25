class_name Routines
extends RefCounted
## Módulo 04 — onde cada morador da Vila Inicial fica em cada hora.
## `routine`, em data/npcs.json: [{from, to, cell, dry}], com as horas do mundo e
## a célula. dry: só sai com tempo seco. Fora dessas horas, a pessoa fica no lugar
## de VillageMap.NPC_CELLS. O host e o amigo chegam ao mesmo lugar pela mesma hora.

const RAIN: Array[String] = ["chuva", "tempestade"]
const ROOM := 20.0  # ninguém para em cima de um jogador


static func cell_for(npc_id: String, sky: GameModule) -> Vector2i:
	for part: Dictionary in DataRegistry.get_def("npcs", npc_id).get("routine", []):
		if sky.between(float(part.from), float(part.to)) and not (part.get("dry", false) and sky.weather() in RAIN):
			return Vector2i(int(part.cell[0]), int(part.cell[1]))
	return VillageMap.NPC_CELLS.get(npc_id, VillageMap.GUEST_CELLS.get(npc_id))


## Muda de célula quem já devia estar em outro lugar. Quem está no meio de uma
## conversa espera, e um lugar ocupado também.
static func follow(map: VillageMap, sky: GameModule) -> void:
	if map == null or map.area != "vila" or IslandMap.exists(map.region_id):
		return
	for npc_id: String in map.npcs:
		var from: Vector2i = map.npcs[npc_id]
		var to := cell_for(npc_id, sky)
		if to == from or not map.is_free(to) or _busy(npc_id, to):
			continue
		if map.npcs.is_read_only():
			map.npcs = map.npcs.duplicate()  # o lugar do dia é uma constante
		map.npcs[npc_id] = to
		map.blocked.erase(from)
		map.blocked[to] = true


static func _busy(npc_id: String, to: Vector2i) -> bool:
	var world := ModuleRegistry.get_module("world")
	return ModuleRegistry.get_module("quests").talking_to(npc_id) or world.player_ids().any(func(pid: String) -> bool:
		return world.actor(pid).get("position", Vector2.INF).distance_to(VillageMap.center_of(to)) < ROOM)


## Caminho a pé de uma célula a outra, ou vazio. As duas pontas podem estar ocupadas.
static func path(map: VillageMap, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var before := {from: from}
	var queue: Array[Vector2i] = [from]
	var next := 0
	while next < queue.size() and not before.has(to):
		var cell := queue[next]
		next += 1
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var side := cell + step
			if not before.has(side) and (side == to or map.is_free(side)):
				before[side] = cell
				queue.append(side)
	var out: Array[Vector2i] = []
	if before.has(to):
		var cell := to
		while cell != from:
			out.push_front(cell)
			cell = before[cell]
	return out
