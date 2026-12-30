class_name StageGamesView
extends Node2D
## Módulo 09 — o desenho das brincadeiras dos palcos (scripts/quests/stage_games.gd).
## Este nó fica no chão, atrás dos lutadores; `over`, na frente deles.

const ART := "res://assets/missoes/%s.png"
const PAPER := Color("ffe9a8")
const GOOD := Color("7dff8a")
const BAD := Color("ff5a4d")
const NIGHT := Color("9a7bff")

var over := Node2D.new()

var _stage: StoryStage
var _time := 0.0
var _guards: Array = []  # desenho de cada vigia
var _shadow: AnimatedSprite2D = null
var _bodies: Node2D
var _art := {}           # peças já carregadas: quem desenha não pode soltá-las


func install(stage: StoryStage, bodies: Node2D) -> void:
	_stage = stage
	_bodies = bodies
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	over.draw.connect(_paint_over)


func _kind() -> String:
	var until: String = _stage.beat().get("until", "")
	return until if StageGames.is_game(until) and not _state().is_empty() else ""


func _state() -> Dictionary:
	return _stage.games.state


## O contador que aparece junto da dica.
func score() -> String:
	var now := _stage.beat()
	var s := _state()
	match _kind():
		"teclas":
			if now.has("limit"):
				return "%d de %d - %d s" % [s.n, now.order.size(), ceili(s.left)]
			if now.order.size() > 1:
				return "Escute e decore..." if s.show >= 0.0 else "%d de %d" % [s.n, s.round]
		"escuta":
			return "%d de %d" % [s.found.size(), now.spots.size()]
		"almas":
			return "%d de %d" % [s.who.count("-"), now.souls.size()]
		"estatua":
			return {"ronca": "Ronc... pode andar", "aviso": "Parou de roncar!", "ouve": "PARADO!"}[s.mode]
		"balde":
			return "%d de %d" % [s.done.size(), now.patients.size()]
		"plantao":
			return "Faltam %d s" % ceili(s.left)
		"copos":
			return {"mostra": "Está neste!", "troca": "Olho no copo...", "escolhe": "Pare no copo certo", "abre": ""}[s.mode] + "  %d de %d" % [s.round, now.rounds]
		"chuva":
			return "%d de %d" % [s.got, now.amount]
		"ratoeiras":
			return "%d de %d" % [s.got.size(), now.items.size()]
	return ""


func refresh(delta: float) -> void:
	_time += delta
	var kind := _kind()
	_walk_guards(kind)
	_walk_shadow(kind)
	queue_redraw()
	over.queue_redraw()


func _walk_guards(kind: String) -> void:
	var now := _stage.beat()
	if kind != "furtivo":
		for who: Node2D in _guards:
			who.queue_free()
		_guards.clear()
		return
	while _guards.size() < now.guards.size():
		var who := _person(now.guards[_guards.size()].npc)
		_guards.append(who)
	for i in _guards.size():
		var g: Dictionary = _stage.games.guard(now.guards[i])
		var face := "down" if absf(g.dir.y) > absf(g.dir.x) and g.dir.y > 0.0 else "up" if absf(g.dir.y) > absf(g.dir.x) else "right" if g.dir.x > 0.0 else "left"
		_guards[i].position = g.pos
		_guards[i].play(("idle_" if g.still else "walk_") + face)


## A sombra que anda do outro lado usa o corpo de quem abriu a missão.
func _walk_shadow(kind: String) -> void:
	var on: bool = kind == "teclas" and _stage.beat().get("mirror", false)
	if not on:
		if _shadow != null:
			_shadow.queue_free()
			_shadow = null
		return
	if _shadow == null:
		_shadow = _person(_stage.def().cast[0].npc)
		_shadow.modulate = Color(0.12, 0.05, 0.22, 0.85)
	var a: Dictionary = ModuleRegistry.get_module("world").actor(GameSession.local_player_id)
	if a.is_empty():
		return
	_shadow.position = _stage.games.shade(a.position)
	var dir: Vector2 = -a.dir
	var face := "down" if dir == Vector2.ZERO or absf(dir.y) > absf(dir.x) and dir.y > 0.0 else "up" if absf(dir.y) > absf(dir.x) else "right" if dir.x > 0.0 else "left"
	_shadow.play(("idle_" if dir == Vector2.ZERO else "walk_") + face)


func _person(npc: String) -> AnimatedSprite2D:
	var who := AnimatedSprite2D.new()
	who.sprite_frames = CharacterComposer.npc_frames(npc)
	who.offset = Vector2(0, -6)
	_bodies.add_child(who)
	return who


func _stamp(on: CanvasItem, art: String, at: Vector2, frame := 0, frames := 1, tint := Color.WHITE, lift := 0.0) -> void:
	if not _art.has(art):
		_art[art] = load("res://" + art if "/" in art else ART % art)
	var t: Texture2D = _art[art]
	var one := Vector2(t.get_width() / float(frames), t.get_height())
	on.draw_texture_rect_region(t, Rect2((at + Vector2(-one.x / 2.0, 8.0 - one.y - lift)).round(), one), Rect2(Vector2(frame * one.x, 0), one), tint)


func _word(on: CanvasItem, at: Vector2, text: String, tint := Color.WHITE, size := 8) -> void:
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		on.draw_string(PagePanel.FONT, at + Vector2(-40, 0) + side, text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, Color("1a1423"))
	on.draw_string(PagePanel.FONT, at + Vector2(-40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, tint)


func _pad(at: Vector2, tint: Color, fill: float, half := 13.0) -> void:
	var box := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
	draw_rect(Rect2(box.position + Vector2(0, 2), box.size), Color("1a1423"))
	draw_rect(box, Color(tint, 1.0).darkened(0.45))
	draw_rect(box.grow(-2.0), Color(tint, 0.55 + 0.35 * fill))
	draw_rect(box, Color("1a1423"), false, 1.0)


func _zone(text: String) -> void:
	var zone := _stage.zone_of(_stage.beat())
	draw_rect(zone, Color(GOOD, 0.2 + 0.08 * sin(_time * 4.0)))
	for side: Array in [[zone.position, Vector2(zone.end.x, zone.position.y)], [Vector2(zone.end.x, zone.position.y), zone.end],
			[zone.end, Vector2(zone.position.x, zone.end.y)], [Vector2(zone.position.x, zone.end.y), zone.position]]:
		draw_dashed_line(side[0], side[1], GOOD, 2.0, 6.0)
	_word(self, Vector2(zone.get_center().x, zone.position.y - 4.0), text, GOOD)


func _bar(on: CanvasItem, at: Vector2, k: float, tint: Color) -> void:
	on.draw_rect(Rect2(at - Vector2(13, 2), Vector2(26, 5)), Color("1a1423"))
	on.draw_rect(Rect2(at - Vector2(12, 1), Vector2(24.0 * clampf(k, 0.0, 1.0), 3)), tint)


# --- Atrás dos lutadores


func _draw() -> void:
	var now := _stage.beat()
	var s := _state()
	match _kind():
		"teclas":
			_draw_pads(now, s)
		"almas", "estatua", "furtivo":
			_zone(now.get("sign", "AQUI"))
			if now.until == "furtivo":
				_draw_lights(now)
		"escuta":
			for i: int in s.found:
				_stamp(self, now.get("art", "alma"), _stage.spot_of(now.spots[i]), int(_time * 3.0) % int(now.get("frames", 2)), now.get("frames", 2))
		"balde":
			var well := _stage.spot_of(now.source)
			draw_arc(well, 26.0, 0.0, TAU, 24, Color(0.4, 0.85, 1.0, 0.5 + 0.3 * sin(_time * 5.0)), 2.0)
			_stamp(self, "balde", well)
		"plantao":
			for i in now.patients.size():
				var bed := _stage.spot_of(now.patients[i])
				var reach: float = float(now.get("noise", 0.0)) * VillageMap.TILE
				draw_arc(bed, reach if reach > 0.0 else StageGames.CARE, 0.0, TAU, 40, Color(BAD if reach > 0.0 else GOOD, 0.55), 1.0)
		"chuva":
			for drop: Array in s.drops:
				if drop[1] > 0.0:
					var k: float = 1.0 - drop[1] / StageGames.FALL
					draw_circle(drop[0], 3.0 + 8.0 * k, Color(BAD if drop[2] else PAPER, 0.18 + 0.3 * k))
					draw_arc(drop[0], StageGames.TOUCH, 0.0, TAU, 20, Color(BAD if drop[2] else PAPER, 0.7), 1.0)
		"ratoeiras":
			for i in now.traps.size():
				var left: float = _stage.games.trap(i)
				var at := _stage.spot_of(now.traps[i])
				if left >= 0.0 and left < 0.35:
					at += Vector2(sin(_time * 60.0), 0)
				_stamp(self, "ratoeira", at, 1 if left < 0.0 else 0, 2)
			for i in now.items.size():
				if i not in s.got:
					_stamp(self, now.get("art", "queijo"), _stage.spot_of(now.items[i]), 0, 1, Color.WHITE, 1.0 + sin(_time * 4.0 + i))


func _draw_pads(now: Dictionary, s: Dictionary) -> void:
	var lit := _stage.games.shown()
	var order: Array = now.order.map(func(n: Variant) -> int: return int(n))  # o JSON devolve números com vírgula
	for i in now.pads.size():
		var pad: Array = now.pads[i]
		var at := _stage.spot_of(pad)
		var tint: Color = Color(now.get("tint", "c9b7e8"))
		var done: bool = i in order.slice(0, s.n) and not now.get("memory", false)
		if now.get("race", false):
			var next: bool = i == order[mini(s.n, order.size() - 1)]
			if not done:
				draw_arc(at, 15.0, 0.0, TAU, 24, GOOD if next else Color(PAPER, 0.35), 3.0 if next else 1.0)
				_word(self, at + Vector2(0, 4), str(order.find(i) + 1), GOOD if next else Color(PAPER, 0.5))
				if next:
					draw_arc(at, 15.0 + fposmod(_time * 14.0, 12.0), 0.0, TAU, 24, Color(GOOD, 0.4), 1.0)
			continue
		if now.get("plain", false):  # quem está ali é gente: só o anel no chão
			draw_arc(at, 15.0, 0.0, TAU, 24, Color(PAPER, 0.6), 1.0)
		else:
			_pad(at, GOOD if done else BAD if s.bad > 0.0 else Color.WHITE if lit == i else tint, 1.0 if lit == i else s.hold if s.at == i else 0.0)
			if pad.size() > 2:
				_word(self, at + Vector2(0, 4), str(pad[2]), Color.WHITE)
		if s.at == i and s.hold > 0.0:
			draw_arc(at, 17.0, -PI / 2.0, -PI / 2.0 + TAU * float(s.hold), 24, GOOD, 2.0)


func _draw_lights(now: Dictionary) -> void:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	for g: Dictionary in now.guards:
		var who := _stage.games.guard(g)
		var fan := PackedVector2Array([who.pos])
		for i in 13:
			var way: Vector2 = who.dir.rotated(lerpf(-StageGames.CONE, StageGames.CONE, i / 12.0))
			var far := StageGames.SIGHT
			while far > 8.0 and not map.has_sight(who.pos, who.pos + way * far):
				far -= 8.0
			fan.append(who.pos + way * far)
		draw_colored_polygon(fan, Color(BAD if _state().bad > 0.0 else Color("ffe27a"), 0.32))
		draw_polyline(fan, Color("fff3c0", 0.5), 1.0)


# --- Na frente


func _paint_over() -> void:
	var now := _stage.beat()
	var s := _state()
	_point_the_way(now, s)
	match _kind():
		"teclas":
			var lit := _stage.games.shown()
			if lit >= 0:
				var at := _stage.spot_of(now.pads[lit])
				_rings(at, 30.0, Color.WHITE)
				_word(over, at + Vector2(0, -20), now.pads[lit][2], Color.WHITE)
		"escuta":
			_paint_ears(now, s)
		"almas":
			for i in s.pos.size():
				if s.who[i] != "-":
					_stamp(over, "alma", s.pos[i], int(_time * 4.0 + i) % 2, 2, Color(1, 1, 1, 0.9), 2.0 + 2.0 * sin(_time * 3.0 + i))
		"estatua":
			_paint_sleeper(now, s)
		"balde":
			for pid: String in s.full:
				var a: Dictionary = ModuleRegistry.get_module("world").actor(pid)
				if not a.is_empty():
					_stamp(over, "balde", a.position + Vector2(0, -20), 0, 1, Color.WHITE, absf(sin(_time * 8.0)) if a.dir != Vector2.ZERO else 0.0)
			for i in now.patients.size():
				var done: bool = i in s.done
				_word(over, _stage.spot_of(now.patients[i]) + Vector2(0, -18), "Ahh!" if done else "Sede...", GOOD if done else PAPER)
		"plantao":
			for i in s.bars.size():
				var k: float = s.bars[i]
				_bar(over, _stage.spot_of(now.patients[i]) + Vector2(0, -22), k, GOOD if k > 0.5 else PAPER if k > 0.25 else BAD)
				if float(now.get("noise", 0.0)) > 0.0:
					_word(over, _stage.spot_of(now.patients[i]) + Vector2(10, -28 - fposmod(_time * 6.0, 8.0)), "Zzz" if k > 0.35 else "Hã?", PAPER)
		"copos":
			_paint_cups(now, s)
		"furtivo":
			for g: Dictionary in now.guards:
				if s.bad > 0.0:
					_word(over, _stage.games.guard(g).pos + Vector2(0, -20), "!", BAD, 16)
		"chuva":
			for drop: Array in s.drops:
				var up: float = maxf(0.0, drop[1]) / StageGames.FALL * 150.0
				if drop[2]:
					_stamp(over, now.get("bad_art", "gota"), drop[0], 0, now.get("bad_frames", 1), Color(1, 1, 1, 1.0 if drop[1] > -0.1 else 0.5), up)
				else:
					_stamp(over, now.get("art", "gota"), drop[0], 0, 1, Color(1, 1, 1, 1.0 if drop[1] > -StageGames.LIE + 0.4 else 0.5), up)


## O palco é maior que a tela: uma seta em volta do jogador diz para que lado ir.
func _point_the_way(now: Dictionary, s: Dictionary) -> void:
	var a: Dictionary = ModuleRegistry.get_module("world").actor(GameSession.local_player_id)
	if a.is_empty() or now.is_empty():
		return
	var goals: Array = []
	match _kind():
		"teclas":
			if not (now.get("memory", false) or now.get("mirror", false) or now.get("plain", false)):
				goals = [now.pads[int(now.order[mini(s.n, now.order.size() - 1)])]]
		"almas":
			for i in s.pos.size():
				if s.who[i] == "":
					goals.append(s.pos[i])
			if goals.is_empty():
				goals = [_stage.zone_of(now).get_center()]
		"estatua", "furtivo":
			goals = [_stage.zone_of(now).get_center()]
		"balde":
			goals = [now.source]
			if GameSession.local_player_id in s.full:
				goals = range(now.patients.size()).filter(func(i: int) -> bool: return i not in s.done).map(func(i: int) -> Array: return now.patients[i])
		"ratoeiras":
			goals = range(now.items.size()).filter(func(i: int) -> bool: return i not in s.got).map(func(i: int) -> Array: return now.items[i])
	var best := Vector2.INF
	for goal: Variant in goals:
		var spot: Vector2 = goal if goal is Vector2 else _stage.spot_of(goal)
		if spot.distance_to(a.position) < best.distance_to(a.position):
			best = spot
	if best == Vector2.INF or best.distance_to(a.position) < 84.0:
		return
	var way: Vector2 = (best - a.position).normalized()
	var tip: Vector2 = a.position + Vector2(0, -4) + way * (30.0 + 2.0 * sin(_time * 6.0))
	var side := way.orthogonal()
	var arrow := PackedVector2Array([tip + way * 7.0, tip + side * 6.0 - way * 3.0, tip - side * 6.0 - way * 3.0])
	over.draw_colored_polygon(arrow, GOOD)
	arrow.append(arrow[0])
	over.draw_polyline(arrow, Color("1a1423"), 1.5)


func _rings(at: Vector2, most: float, tint: Color) -> void:
	for i in 2:
		var k := fposmod(_time * 1.6 + i * 0.5, 1.0)
		over.draw_arc(at, most * k, 0.0, TAU, 24, Color(tint, 1.0 - k), 2.0)


## A orelha do jogador: quanto mais perto do barulho, mais depressa ela bate.
func _paint_ears(now: Dictionary, s: Dictionary) -> void:
	var a: Dictionary = ModuleRegistry.get_module("world").actor(GameSession.local_player_id)
	if a.is_empty():
		return
	var near := INF
	for i in now.spots.size():
		if i not in s.found:
			near = minf(near, _stage.spot_of(now.spots[i]).distance_to(a.position))
	if near == INF:
		return
	var heat := clampf(1.0 - near / 170.0, 0.0, 1.0)
	var tint := Color("6fb7ff").lerp(BAD, heat)
	var beat := fposmod(_time * lerpf(0.8, 5.0, heat), 1.0)
	var head: Vector2 = a.position + Vector2(0, -4)
	over.draw_arc(head, 12.0 + 16.0 * beat, 0.0, TAU, 28, Color(tint, 1.0 - beat), 2.0)
	_word(over, a.position + Vector2(0, -24), ["frio", "morno", "quente", "FERVENDO"][mini(3, int(heat * 4.6))], tint)
	if s.get("at", -1) >= 0 and s.at not in s.found:
		over.draw_arc(a.position, 17.0, -PI / 2.0, -PI / 2.0 + TAU * float(s.hold), 24, GOOD, 2.0)


func _paint_sleeper(now: Dictionary, s: Dictionary) -> void:
	var at := _stage.spot_of(now.sleeper) + Vector2(0, -34)
	match s.mode:
		"ronca":
			for i in 3:
				var k := fposmod(_time * 0.5 + i / 3.0, 1.0)
				_word(over, at + Vector2(10.0 + 10.0 * k, -16.0 * k), "Z", Color(PAPER, 1.0 - k), 8 + 4 * i)
		"aviso":
			_word(over, at, "...", PAPER, 16)
		_:
			_word(over, at, "!", BAD, 24)
			_rings(at + Vector2(0, 30), 60.0, BAD)


func _paint_cups(now: Dictionary, s: Dictionary) -> void:
	var open: bool = s.mode in ["mostra", "abre"]
	var cups: Array = range(now.cups.size())
	cups.sort_custom(func(a: int, b: int) -> bool: return _stage.games.cup_spot(now, a).y < _stage.games.cup_spot(now, b).y)
	for cup: int in cups:
		var at := _stage.games.cup_spot(now, cup)
		if open and cup == s.prize:
			_stamp(over, now.get("art", "queijo"), at)
			_stamp(over, "copo", at + Vector2(0, -16), 0, 1, Color(1, 1, 1, 0.85))
		else:
			_stamp(over, "copo", at)
		if s.mode == "escolhe" and s.get("at", -1) == cup:
			over.draw_arc(at, 17.0, -PI / 2.0, -PI / 2.0 + TAU * float(s.hold), 24, GOOD, 2.0)
