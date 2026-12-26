class_name QuestMarks
extends Node2D
## Módulo 09 — os sinais de missão no mundo e a seta em volta do jogador, que
## aponta para a missão atual enquanto ela está longe. Só na vila e nos arredores:
## nas masmorras quem guia é RoomPointers.

const INTERVAL := 0.25   # segundos entre consultas às missões
const HEAD := 23.0       # altura do sinal sobre o pé da pessoa
const RING := 30.0       # distância da seta até o jogador
const NEAR := 88.0       # perto assim, a exclamação já está à vista

var calls: Array[Dictionary] = []  # veja MapMarkers.calls()
var way := Vector2.ZERO            # para onde a seta aponta; zero sem seta

var _world: GameModule = ModuleRegistry.get_module("world")
var _wait := 0.0
var _signs: Array[QuestSign] = []
var _map := 0
var _center := Vector2.ZERO  # meio da seta


func _init() -> void:
	z_index = 45


## `people` são os desenhos dos moradores, que andam; `aim` é o balão do botão de usar.
func refresh(delta: float, pid: String, people: Dictionary, aim: Node2D, active: bool, time: float) -> void:
	visible = active and not _world.map is DungeonMap
	if not visible:
		return
	_wait -= delta
	if _wait <= 0.0 or _map != _world.map.get_instance_id():
		_wait = INTERVAL
		_map = _world.map.get_instance_id()
		calls = MapMarkers.calls(pid)
	while _signs.size() < calls.size():
		_signs.append(QuestSign.new())
		add_child(_signs[-1])
	var me: Vector2 = _world.actor(pid).get("position", Vector2.ZERO)
	var goal := Vector2.INF
	for i in _signs.size():
		if i >= calls.size():
			_signs[i].hide()
			continue
		var call: Dictionary = calls[i]
		var at: Vector2 = people[call.npc].position if people.has(call.npc) else VillageMap.center_of(call.cell)
		if call.kind == MapMarkers.CURRENT and me.distance_squared_to(at) < me.distance_squared_to(goal):
			goal = at
		var over := at - Vector2(0, HEAD)
		if aim.visible and absf(aim.position.x - over.x) < 10.0 and absf(aim.position.y - over.y) < 12.0:
			over.y -= 9.0
		_signs[i].point(call.kind, over, time)
	_turn(me, me.direction_to(goal) if goal.is_finite() and me.distance_to(goal) > NEAR else Vector2.ZERO, time)


func _turn(me: Vector2, to: Vector2, time: float) -> void:
	way = to
	_center = (me - Vector2(0, 6) + way * (RING + sin(time * 5.0) * 2.0)).round()
	queue_redraw()



func _draw() -> void:
	if way == Vector2.ZERO:
		return
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([_center + way * 9.0, _center + side * 7.5 - way * 4.0, _center - side * 7.5 - way * 4.0]), QuestSign.INK)
	draw_colored_polygon(PackedVector2Array([_center + way * 6.0, _center + side * 4.5 - way * 2.0, _center - side * 4.5 - way * 2.0]), MapArt.GOLD)
