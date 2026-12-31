extends RealmView
## Módulo 09 — desenho do Reino da Fumaça, o domínio do Renato (smoke_realm.gd).
const EMBER := Color("ff9a3c")
const FIRE := Color("e2532d")
const SPAN := 128.0        # comprimento do beque na folha


func _init() -> void:
	kind = "renato"
	sizes = {"piso": Vector2(16, 16), "parede_frente": Vector2(16, 16), "parede_topo": Vector2(16, 16), "coluna": Vector2(21, 62),
		"planta": Vector2(40, 50), "rosto": Vector2(70, 44), "finado": Vector2(34, 44), "bituca": Vector2(19, 44),
		"beque": Vector2(136, 28), "chama": Vector2(40, 46), "chefe": Vector2(34, 34)}
	for tone: String in ["cinza", "verde", "roxa"]:
		sizes["fumaca_%s_9" % tone] = Vector2(24, 20)
		sizes["fumaca_%s_13" % tone] = Vector2(32, 26)
		sizes["fumaca_%s_18" % tone] = Vector2(42, 33)


func pieces() -> Array:
	return [["trono", 0, 0.5, 5], ["coluna", 0, 0.3, 2], ["coluna", 2, 0.7, 2], ["rosto", 0, 0.15, 5], ["rosto", 1, 0.86, 5],
		["planta", 0, 0.0, 3], ["planta", 4, 1.0, 3]]


func _pose(piece: Dictionary) -> int:
	match piece.id:
		"coluna":
			return (int(clock * 6.0) + int(piece.frame)) % 4
		"planta":
			return (int(clock * 5.0) + int(piece.frame)) % 8
	return piece.frame


func _tile(cell: Vector2i) -> int:
	return posmod(cell.y, 4) * 4 + posmod(cell.x, 4) + (16 if posmod(hash(cell), 11) == 0 else 0)


func _carpet() -> void:
	_stamp(floor_layer, "emblema", _area.get_center())


func _puff(on: Node2D, tone: String, pos: Vector2, size: int, i: int, alpha: float) -> void:
	_stamp(on, "fumaca_%s_%d" % [tone, size], pos, posmod(i, 3), Color(1, 1, 1, alpha))


func _stand(state: RefCounted) -> void:
	var t := now(state)
	for i in state.acts.get("finados", {}).get("souls", []).size():
		var soul: Dictionary = state.acts.finados.souls[i]
		if soul.wait <= 0.0:
			_put("alma%d" % i, "finado", soul.pos + Vector2(0, 4), (int(clock * 8.0) + i) % 8, Color.WHITE, i % 2 == 0, 3.0 + 2.0 * sin(clock * 3.0 + i))
	var drops: Array = state.acts.get("bitucas", {}).get("drops", [])
	for i in drops.size():
		var late: float = t - drops[i][1]
		if late > -0.35:
			_put("bituca%d" % i, "bituca" if drops[i][3] else "bituca_fria", drops[i][0] + Vector2(0, 5), (int(clock * 7.0) + i) % 4 if drops[i][3] else 0, Color.WHITE, false, maxf(0.0, -late) * 520.0)
	if state.acts.has("brisa"):
		for fake: Array in state.acts.brisa.fakes:
			_put("falso" + str(fake[1]), "chefe", fake[1] + Vector2(0, 7), int(clock * 3.0) % 2 * 2, Color.WHITE, fake[1].x > _area.get_center().x, 3.0 + roundf(sin(clock * 3.0)))
	if state.open_left > 0.0:
		_put("chama", "chama", _domain.spot_of(_domain.owner) + Vector2(0, 8), int(clock * 12.0) % 4, Color(1, 1, 1, 0.8))


func _ground(state: RefCounted) -> void:
	var t := now(state)
	for soul: Dictionary in state.acts.get("finados", {}).get("souls", []):
		if soul.wait <= 0.0:
			_oval(floor_layer, soul.pos + Vector2(0, 2), Vector2(11, 4), Color(0, 0, 0, 0.35))
		elif soul.wait <= state.RISE:  # avisa onde a alma vai subir
			_oval(floor_layer, soul.pos, Vector2(14, 6) * (1.2 - soul.wait), Color("3a2a58", 0.8), Color("a392c4"))
	for drop: Array in state.acts.get("bitucas", {}).get("drops", []):
		var left: float = drop[1] - t
		var warn := maxf(0.1, float(state.rules.bitucas.warn))
		if left > 0.0 and left < warn * 1.2:
			warn_marks.ask("b:%s" % drop[0], WarnMarks.Shape.DISC, "queda", drop[0], Vector2.RIGHT, Vector2(float(state.rules.bitucas.radius), 0), 1.0 - left / warn)
		elif left <= 0.0 and drop[3]:
			_oval(floor_layer, drop[0], Vector2(22, 15), Color(EMBER, 0.22 + 0.08 * sin(clock * 6.0)), FIRE)
	if state.acts.has("foice"):
		_mark_sweep(state, state.acts.foice, t)
	if state.acts.has("roda"):
		_mark_wheel(state, state.acts.roda, t)
	if state.acts.has("brisa"):  # só o verdadeiro tem sombra
		_oval(floor_layer, _domain.spot_of(_domain.owner) + Vector2(0, 6), Vector2(17, 6), Color(0.02, 0.04, 0.06, 0.85))
	if state.acts.has("tragada"):
		_mark_breath(state, state.acts.tragada, t)


func _mark_sweep(state: RefCounted, act: Dictionary, t: float) -> void:
	if act.done:
		return
	var part := clampf((t - act.at) / act.warn, 0.0, 1.0)
	warn_marks.ask("foice", WarnMarks.Shape.FAN, "corte", act.from, act.dir,
		Vector2(float(state.rules.foice.radius), deg_to_rad(float(state.rules.foice.arc)) / 2.0), part)


func _mark_wheel(state: RefCounted, act: Dictionary, t: float) -> void:
	var angle := _angle(state, act, t)
	var ring := PackedVector2Array()
	for i in 49:
		ring.append(state.tip(TAU * i / 48.0))
	floor_layer.draw_polyline(ring, Color("8fe06a", 0.5), 1.0)
	if t < act.at + act.warn:
		var from := _area.get_center()
		var to: Vector2 = state.tip(angle)
		warn_marks.ask("roda", WarnMarks.Shape.LANE, "fumaca", from, from.direction_to(to),
			Vector2(from.distance_to(to), float(state.rules.roda.width) * 2.0), (t - act.at) / act.warn)
		return
	var trail := minf(float(state.rules.roda.trail), (t - act.at - act.warn) * float(state.rules.roda.speed))
	for step in 6:
		var back := (step + 1) / 6.0 * trail
		if back < 0.12:
			continue
		for far in 4:
			_puff(floor_layer, "verde", _area.get_center().lerp(state.tip(angle - back), 0.35 + 0.2 * far), 18 if step < 3 else 13, step + far, 0.7 - 0.08 * step)


func _angle(state: RefCounted, act: Dictionary, t: float) -> float:
	return act.turn + maxf(0.0, t - act.at - act.warn) * float(state.rules.roda.speed)


## Chão vermelho, menos a sombra de cada bituca, que é o abrigo.
func _mark_breath(state: RefCounted, act: Dictionary, t: float) -> void:
	if act.done:
		return
	floor_layer.draw_rect(_area, _alarm((t - act.at) / act.warn))
	for drop: Array in state.acts.get("bitucas", {}).get("drops", []):
		if not drop[2]:
			continue
		var way: Vector2 = act.from.direction_to(drop[0])
		var side := way.orthogonal()
		var deep := float(state.rules.tragada.shade)
		var shape := PackedVector2Array([drop[0] + side * 14.0, drop[0] - side * 14.0, drop[0] + way * deep - side * state.shade(deep), drop[0] + way * deep + side * state.shade(deep)])
		_shape(shape, Color("3d8f68", 0.95), GOOD)


func _above(state: RefCounted) -> void:
	var t := now(state)
	var boss: Vector2 = _domain.spot_of(_domain.owner)
	if state.acts.has("brisa"):
		for i in 14:
			var turn := TAU * i / 14.0 + clock * 0.25
			_puff(self, "verde", _area.get_center() + Vector2.from_angle(turn) * _area.size * (0.32 + 0.12 * (i % 2)), 18, i, 0.4)
		for pid: String in _combat._world().player_ids():  # quem respirou anda tonto
			for i in 3:
				_stamp(self, "folha", _combat._world().actor(pid).position + Vector2(cos(clock * 4.0 + i * TAU / 3.0) * 10.0, -26.0 + sin(clock * 4.0 + i * TAU / 3.0) * 3.0))
	if state.acts.has("foice"):
		_reap(state, state.acts.foice, t)
	if state.acts.has("roda"):
		var act: Dictionary = state.acts.roda
		var tip: Vector2 = state.tip(_angle(state, act, t))
		var way: Vector2 = tip - _area.get_center()
		draw_set_transform(_area.get_center() + Vector2(0, -4), way.angle(), Vector2(way.length() / SPAN, 1.0))
		draw_texture_rect_region(_tex("beque"), Rect2(-4, -14, 136, 28), _region("beque", int(clock * 8.0) % 2), Color(1, 1, 1, 0.55 if t < act.at + act.warn else 1.0))
		draw_set_transform(Vector2.ZERO)
		for i in 3:
			_puff(self, "cinza", tip + Vector2(3.0 * sin(clock * 5.0 + i), -12.0 - i * 7.0), 9, i, 0.85 - i * 0.2)
	if state.acts.has("tragada"):
		_breathe(state.acts.tragada, t)
	for i in 4:  # a fumaça que segue o Renato
		if not state.acts.has("brisa"):
			_puff(self, "roxa", boss + Vector2(cos(clock * 1.6 + i * TAU / 4.0) * 15.0, 4.0 + sin(clock * 1.6 + i * TAU / 4.0) * 5.0), 9, i, 0.6)


## O ceifador sai do chão atrás do Renato; a foice desce sobre o pedaço marcado.
func _reap(state: RefCounted, act: Dictionary, t: float) -> void:
	var half := deg_to_rad(float(state.rules.foice.arc)) / 2.0
	var rise := clampf((t - act.at) / 0.6, 0.0, 1.0) if not act.done else 1.0
	_stamp(self, "ceifador", act.from + Vector2(0, -46.0 + 14.0 * (1.0 - rise)), 0, Color(1, 1, 1, 0.8 * rise), 0.8)
	var part := clampf((t - act.at - act.warn) / 0.25, 0.0, 1.0)
	var angle: float = act.dir.angle() - half - 0.35 + (2.0 * half + 0.5) * part
	draw_set_transform(act.from + Vector2(0, -6), angle)
	draw_texture_rect(_tex("foice"), Rect2(-2, -40, 170, 80), false, Color(1, 1, 1, rise))
	draw_set_transform(Vector2.ZERO)
	if part > 0.0:
		var edge: Vector2 = act.from + Vector2.from_angle(angle) * float(state.rules.foice.radius)
		AttackInk.cut(self, act.from.lerp(edge, 0.5), (edge - act.from) * 0.5, 6.0, 1.0 - part * 0.7, Color("bedb65"))


func _breathe(act: Dictionary, t: float) -> void:
	if not act.done:
		for i in 22:
			var far := 1.0 - fposmod(t * 0.9 + i * 0.37, 1.0)
			_puff(self, ["cinza", "verde", "roxa"][i % 3], act.from + Vector2.from_angle(i * 2.4) * far * 170.0, 13 if far > 0.4 else 9, i, 0.75)
		_tell("Tragando %d" % ceili(maxf(0.1, act.at + act.warn - t)), Color("ffd27a"))
		return
	var part := clampf((t - act.at - act.warn) / 0.9, 0.0, 1.0)
	_stamp(self, "caveira", act.from + Vector2(0, 10), 0, Color(1, 1, 1, 0.95 * (1.0 - maxf(0.0, part - 0.5) * 2.0)), 0.4 + 1.4 * minf(1.0, part * 2.5))
