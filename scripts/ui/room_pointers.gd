class_name RoomPointers
extends Control
## Módulo 09 — setas na borda da tela para o que está fora dela: inimigos da sala
## fechada (vermelho, ponta cheia; chefe com contorno dourado), o objetivo da sala
## (dourado) e aliados (azul,
## com um quadrado; caído, com uma cruz piscando).

const EDGE := Vector4(34, 66, 34, 40)  # esquerda, alto, direita e baixo
const FOE := Color("ff5c4d")
const FRIEND := Color("6fb7ee")
const DARK := Color("1b1424")
const FOES_MAX := 4

var marks: Array[Dictionary] = []  # {at, dir, kind}

var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func refresh(camera: Camera2D, pid: String, active: bool) -> void:
	var now: Array[Dictionary] = []
	var dungeon := _world.map as DungeonMap
	if active and dungeon != null and is_inside_tree():
		var screen := get_viewport_rect().size
		for other: String in _world.player_ids():
			if other != pid:
				_mark(now, camera, screen, _world.actor(other).position, "caido" if _combat.player(other).get("down", false) else "aliado")
		var me: Vector2 = _world.actor(pid).position
		var foes: Array = []
		for room in dungeon.rooms:
			if room.closed and room.rect.has_point(VillageMap.cell_of(me)):
				# Um mímico escondido não se entrega aqui.
				foes = room.enemies.filter(func(eid: String) -> bool:
					return _combat.enemies.has(eid) and _combat.enemies[eid].state != _combat.State.DEFEATED and not EnemyProfiles.is_hidden(_combat.enemies[eid]))
		for m: Dictionary in _combat.goals.view.get("marks", []):
			if not m.on and m.kind not in ["placa", "tocha"]:  # no escuro, a tocha é para procurar
				_mark(now, camera, screen, m.pos, "objetivo")
		foes.sort_custom(func(a: String, b: String) -> bool:
			return me.distance_squared_to(_combat.enemies[a].pos) < me.distance_squared_to(_combat.enemies[b].pos))
		for eid: String in foes.slice(0, FOES_MAX):
			_mark(now, camera, screen, _combat.enemies[eid].pos, "chefe" if _combat.enemies[eid].def.behavior == "chefe" else "inimigo")
	if now != marks or now.any(func(m: Dictionary) -> bool: return m.kind == "caido"):
		marks = now
		queue_redraw()


func _mark(out: Array[Dictionary], camera: Camera2D, screen: Vector2, pos: Vector2, kind: String) -> void:
	var from := camera.get_screen_center_position()
	var at := (pos - from) * camera.zoom + screen / 2.0
	if Rect2(Vector2.ZERO, screen).grow(4.0).has_point(at):
		return
	out.append({"at": at.clamp(Vector2(EDGE.x, EDGE.y), screen - Vector2(EDGE.z, EDGE.w)).round(), "dir": from.direction_to(pos).snappedf(0.01), "kind": kind})


func _draw() -> void:
	for m in marks:
		var tone := FRIEND if m.kind in ["aliado", "caido"] else FOE
		if m.kind == "objetivo":
			tone = Color("ffcb54")
		if m.kind == "caido" and int(Time.get_ticks_msec() / 250.0) % 2 == 0:
			tone = Color.WHITE
		var tip: Vector2 = m.at + m.dir * 11.0
		var side: Vector2 = m.dir.orthogonal() * 7.0
		var arrow := PackedVector2Array([tip, m.at + side, m.at - side])
		draw_colored_polygon(PackedVector2Array([tip + m.dir * 4.0, m.at + side * 1.5 - m.dir * 2.0, m.at - side * 1.5 - m.dir * 2.0]),
			Color("ffcb54") if m.kind == "chefe" else DARK)
		draw_colored_polygon(arrow, tone)
		if m.kind == "aliado":
			draw_rect(Rect2(m.at - m.dir * 8.0 - Vector2(3, 3), Vector2(6, 6)), tone)
		elif m.kind == "caido":
			draw_rect(Rect2(m.at - m.dir * 9.0 - Vector2(5, 1), Vector2(10, 3)), tone)
			draw_rect(Rect2(m.at - m.dir * 9.0 - Vector2(1, 5), Vector2(3, 10)), tone)
