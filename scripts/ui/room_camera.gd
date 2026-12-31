class_name RoomCamera
extends RefCounted
## Módulo 09 — câmera das masmorras: olha um pouco para onde o herói vai, mostra
## mais da sala fechada do que da parede e se afasta nas salas grandes e nos chefes. Fora da
## masmorra, o herói fica no centro, como sempre.

const BASE_ZOOM := 2.0
const BOSS_ZOOM := 1.7
## Quanto maior a sala fechada, mais longe a câmera. A de chefe usa BOSS_ZOOM.
const ROOM_ZOOM := {"pequena": 2.0, "comum": 1.9, "grande": 1.8, "elite": 1.8, "subchefe": 1.8}
const AHEAD := 16.0          # pixels na direção em que ele olha
const TO_FOES := 0.18        # parte do caminho até o meio dos inimigos
const TO_FOES_MAX := 26.0
const WALL := 40.0           # quanto da parede em volta da sala ainda aparece
const SPEED := 3.0
const SIDES := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}

var offset := Vector2.ZERO   # em relação ao herói
var zoom := BASE_ZOOM


func follow(map: DungeonMap, me: Dictionary, enemies: Dictionary, dt: float, screen: Vector2) -> void:
	var goal := Vector2.ZERO
	var far := BASE_ZOOM
	if map != null and not me.is_empty():
		goal = SIDES.get(me.get("facing", ""), Vector2.ZERO) * AHEAD
		for room in map.rooms:
			if room.closed and room.rect.has_point(VillageMap.cell_of(me.position)):
				far = BASE_ZOOM if map.definition().get("hall", false) else BOSS_ZOOM if room.kind == "chefe" else ROOM_ZOOM.get(DataRegistry.get_def("room_shapes", room.shape).get("group", ""), BASE_ZOOM)
				goal = _in_room(room, me.position, goal + _to_foes(room, me.position, enemies), screen / far)
				break
		for e: Dictionary in enemies.values():  # acordando ou se transformando: todos olham para ele
			if Olorff.is_one(e) and e.hp > 0 and (e.get("pose", "") in Olorff.SLEEP or e.get("pose", "") in Olorff.CHANGE):
				goal = e.pos + Vector2(0, -28) - me.position
			elif Olorff.is_one(e) and e.hp > 0:  # ele é alto: a cabeça precisa caber na tela
				goal = ((e.pos + Vector2(0, -64 if e.raged else -40) - me.position) * 0.6).clamp(Vector2(-105, -42), Vector2(105, 45))
	if map != null and not me.is_empty() and str(map.definition().get("hall", "")) == "festa":  # a pista fica no meio da tela
		var eye := FestaView.middle() + Vector2(0, -28)
		goal = eye + (((me.position as Vector2) - eye - Vector2(0, 45)) * 0.4).clamp(Vector2(-90, -5), Vector2(90, 34)) - me.position
		for e: Dictionary in enemies.values():  # na cena, todos olham para a porta e depois para a pista
			if Olorff.is_one(e) and (Olorff.theft(e) != "" or e.pose in Olorff.COMEBACK):
				goal = eye + (Vector2(-86, -4) if e.pose in ["toc", "porta", "oi", "nega", "show"] else Vector2(0, 8)) - me.position
	var step := 1.0 - exp(-SPEED * dt)
	offset = offset.lerp(goal, step) if map != null else Vector2.ZERO
	zoom = lerpf(zoom, far, step) if absf(zoom - far) > 0.004 else far


func _to_foes(room: Dictionary, from: Vector2, enemies: Dictionary) -> Vector2:
	var middle := Vector2.ZERO
	var count := 0
	for eid: String in room.enemies:
		if enemies.has(eid) and enemies[eid].hp > 0:
			middle += enemies[eid].pos
			count += 1
	return Vector2.ZERO if count == 0 else ((middle / count - from) * TO_FOES).limit_length(TO_FOES_MAX)


## Prende a tela à sala. Se a sala cabe inteira, a câmera só tende para o meio.
func _in_room(room: Dictionary, from: Vector2, wish: Vector2, view: Vector2) -> Vector2:
	var area := Rect2(Vector2(room.rect.position) * VillageMap.TILE, Vector2(room.rect.size) * VillageMap.TILE).grow(WALL)
	var spot := from + wish
	for axis in 2:
		var low := area.position[axis] + view[axis] / 2.0
		var high := area.end[axis] - view[axis] / 2.0
		spot[axis] = clampf(spot[axis], low, high) if low <= high else lerpf(spot[axis], area.get_center()[axis], 0.5)
	return spot - from
