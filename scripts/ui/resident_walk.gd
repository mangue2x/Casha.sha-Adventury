class_name ResidentWalk
extends RefCounted
## Módulo 10 — os moradores andando até o lugar da hora (scripts/scenery/routines.gd).
## Só o desenho: a célula de cada um já mudou no mapa.

const SPEED := 36.0  # pixels por segundo

var _at := {}     # id -> célula em que o desenho está ou para onde vai
var _paths := {}  # id -> células que faltam
var _phase := {}
var _side := {}


## Quem chega na vila já encontra cada um no lugar.
func arrive(map: VillageMap, people: Dictionary) -> void:
	_paths.clear()
	_phase.clear()
	_side.clear()
	_at = map.npcs.duplicate()
	for id: String in people:
		people[id].position = VillageMap.center_of(_at[id])


func walking(id: String) -> bool:
	return _paths.has(id)


func refresh(delta: float, map: VillageMap, people: Dictionary) -> void:
	for id: String in people:
		if _at.get(id) != map.npcs[id]:
			_paths[id] = Routines.path(map, VillageMap.cell_of(people[id].position), map.npcs[id])
			_at[id] = map.npcs[id]
			if _paths[id].is_empty():
				people[id].position = VillageMap.center_of(_at[id])
		if _paths.has(id):
			_step(id, people[id], SPEED * delta)


func _step(id: String, who: AnimatedSprite2D, length: float) -> void:
	var left: Array[Vector2i] = _paths[id]
	var phase: float = _phase.get(id, 0.0)
	var side: String = _side.get(id, "right")
	while length > 0.0 and not left.is_empty():
		var goal := VillageMap.center_of(left[0])
		var way := goal - who.position
		if way.length() > 0.01:
			side = CharacterComposer.npc_facing(way, side)
			if who.animation != "walk_" + side:
				who.play("walk_" + side)
		who.position = who.position.move_toward(goal, length)
		phase = CharacterSpriteBuilder.stride(phase, minf(length, way.length()), false)
		length -= way.length()
		if who.position.is_equal_approx(goal):
			who.position = goal
			left.pop_front()
	if left.is_empty():
		_paths.erase(id)
		who.play("idle_" + (side if CharacterComposer.NPC_FRONTAL else "down"))
	elif CharacterComposer.NPC_FRONTAL and String(who.animation).begins_with("walk_"):
		CharacterSpriteBuilder.plant_step(who, phase)
	_phase[id] = phase
	_side[id] = side
