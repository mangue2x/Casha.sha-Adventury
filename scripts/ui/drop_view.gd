extends RealmView
## Módulo 09 — desenho do Drop Infinito, o domínio do Mago (infinite_drop.gd).
const GOLD := Color("ffd84f")
const NEON := Color("3dffa0")
const PINK := Color("ff6bd0")


func _init() -> void:
	kind = "mago"
	sizes = {"piso": Vector2(16, 16), "parede_frente": Vector2(16, 16), "parede_topo": Vector2(16, 16), "letreiro": Vector2(64, 46),
		"arara": Vector2(58, 38), "prateleira": Vector2(36, 50), "espelho": Vector2(26, 44), "digito": Vector2(8, 12),
		"digito_grande": Vector2(16, 24), "manequim": Vector2(22, 36), "provador": Vector2(46, 60), "chefe": Vector2(34, 34)}


func pieces() -> Array:
	return [["letreiro", 0, 0.5, 4], ["arara", 0, 0.22, 4], ["arara", 1, 0.78, 4], ["espelho", 0, 0.36, 2], ["espelho", 3, 0.64, 2],
		["prateleira", 0, 0.03, 3], ["prateleira", 1, 0.97, 3]]


func _pose(piece: Dictionary) -> int:
	if piece.id == "espelho":
		return (int(clock * 6.0) + int(piece.frame)) % 8
	if piece.id == "letreiro":
		var state := realm()
		var act: Dictionary = state.acts.get("zero_um", {}) if state != null else {}
		if not act.is_empty() and now(state) >= act.at + float(state.rules.zero_um.show):
			return 1 + int(act.want)
	return piece.frame


## Passarela clara no meio, chão de código em volta.
func _tile(cell: Vector2i) -> int:
	if _room.grow(-2).has_point(cell):
		return 4 + posmod(cell.x, 2) + (2 if posmod(cell.y, 3) == 0 else 0)
	return posmod(cell.x + cell.y, 2) + (2 if posmod(hash(cell), 3) == 0 else 0)


func _carpet() -> void:
	var lane := Rect2(_area.grow(-32.0))
	floor_layer.draw_rect(lane, NEON, false, 1.0)
	_stamp(floor_layer, "logo", _area.get_center())
	for x in range(_room.position.x, _room.end.x):  # código escorrendo fora da passarela
		for part in 3:
			var y := fposmod(clock * (26.0 + posmod(x * 7, 5) * 6.0) + part * 9.0 + x * 37.0, _area.size.y)
			var at := Vector2(x * 16.0 + 8.0, _area.position.y + y)
			if not lane.has_point(at):
				_stamp(floor_layer, "digito", at, posmod(x + part, 2) + 2 * (part + 1))


func _stand(state: RefCounted) -> void:
	var t := now(state)
	if state.acts.has("desfile"):
		var act: Dictionary = state.acts.desfile
		for line in state.GAPS.size():
			for i in int(state.rules.desfile.count):
				var spot: Vector2 = state.doll(act, line, i)
				if spot.is_finite():
					_put("boneco%d_%d" % [line, i], "manequim", spot + Vector2(0, 6), (i * 2 + line) % 6 * 4 + int(clock * 8.0) % 4)
	if state.acts.has("provador"):
		var act: Dictionary = state.acts.provador
		for i in 3:
			if act.shut and act.ids[i] == "":
				continue
			var spot: Vector2 = state.booth(act, i) + Vector2(0, 12)
			var here: bool = i == act.real
			var entering: bool = here and t < act.at + float(state.rules.provador.show) * 0.6
			_put("provador%d" % i, "provador", spot, int(entering), Color.WHITE, false, maxf(0.0, 0.3 - (t - act.at)) * 500.0)
			if entering:
				_put("dentro", "chefe", spot + Vector2(0, 0.6), 0)
			elif here and not state.mixing(act):  # a dica: o tênis dele embaixo da cortina
				for side: float in [-6.0, 6.0]:
					_put("tenis%d" % side, "tenis", spot + Vector2(side, 0.6))
	if state.acts.has("buraco"):
		_drop_numbers(state, state.acts.buraco, t)


func _drop_numbers(state: RefCounted, act: Dictionary, t: float) -> void:
	var left: float = act.at + act.warn - t
	if left > 0.35:
		return
	for i in _ones(act).size():
		_put("um%d" % i, "um", _ones(act)[i] + Vector2(0, 8), 0, Color.WHITE, false, maxf(0.0, left) * 700.0)


## Lugares dos uns gigantes, longe do buraco.
func _ones(act: Dictionary) -> Array:
	var out: Array = []
	for i in 10:
		var spot := _area.position + _area.size * Vector2(0.1 + 0.2 * (i % 5), 0.32 if i < 5 else 0.8)
		if spot.distance_to(act.pos) > 66.0:
			out.append(spot)
	return out


func _ground(state: RefCounted) -> void:
	var t := now(state)
	if state.acts.has("zero_um"):
		_board(state, state.acts.zero_um, t)
	if state.acts.has("desfile"):
		_rows(state, state.acts.desfile, t)
	if state.acts.has("cascata"):
		_lanes(state, state.acts.cascata, t)
	if state.acts.has("buraco"):
		var act: Dictionary = state.acts.buraco
		if not act.done:
			floor_layer.draw_rect(_area, _alarm((t - act.at) / act.warn))
			_oval(floor_layer, act.pos, Vector2(46, 31) * state.hole(act).x / 27.0, Color(0.05, 0.08, 0.1, 0.6))
			_oval(floor_layer, act.pos, state.hole(act), Color("0f7a52"), GOOD)


func _board(state: RefCounted, act: Dictionary, t: float) -> void:
	var told: bool = t >= act.at + float(state.rules.zero_um.show)
	var part: float = (t - act.at - float(state.rules.zero_um.show)) / act.warn
	for i in act.bits.size():
		var box: Rect2 = state.square(act, i).grow(-1.0)
		var good: bool = act.bits[i] == act.want
		var fill := Color("8a5f12") if act.bits[i] == 1 else Color("3e4a6c")
		if act.done:
			fill = Color("0f7a52") if good else Color("c4284a")
		elif told and not good and part > 0.7 and int(clock * 14.0) % 2 == 0:
			fill = Color("b02a4a")
		floor_layer.draw_rect(box, Color(fill, 0.88))
		floor_layer.draw_rect(box, (GOOD if good else Color("ffb0b8")) if act.done else (Color("ffe07a") if act.bits[i] == 1 else Color("dfe6f8")), false, 1.0)
		_stamp(floor_layer, "digito_grande", box.get_center(), act.bits[i], Color(1, 1, 1, 0.95))


func _rows(state: RefCounted, act: Dictionary, t: float) -> void:
	var early: bool = t < act.at + act.warn
	for line in state.GAPS.size():
		var y: float = act.y + line * float(state.rules.desfile.row)
		var way := 1.0 if state.rightward(act, line) else -1.0
		floor_layer.draw_rect(Rect2(_area.position.x, y - 14.0, _area.size.x, 28), _alarm((t - act.at) / act.warn) if early else Color(PINK, 0.14))
		for i in ceili(_area.size.x / 40.0):
			var x := _area.position.x + fposmod(i * 40.0 + clock * 40.0 * way, _area.size.x)
			floor_layer.draw_polyline(PackedVector2Array([Vector2(x - 4 * way, y - 4), Vector2(x, y), Vector2(x - 4 * way, y + 4)]), Color("ffc4ee", 0.9), 1.0)


func _lanes(state: RefCounted, act: Dictionary, t: float) -> void:
	if act.done >= act.safe.size():
		return
	var left: float = state.pour_at(act, act.done) - t
	var warn: float = act.first if act.done == 0 else act.warn
	if left > warn:
		return
	var wide: float = _area.size.x / act.lanes
	for lane in act.lanes:
		var box := Rect2(_area.position.x + lane * wide + 1.0, _area.position.y, wide - 2.0, _area.size.y)
		var safe: bool = lane == act.safe[act.done]
		floor_layer.draw_rect(box, Color(NEON, 0.32) if safe else _alarm(1.0 - left / warn))
		floor_layer.draw_rect(box, GOOD if safe else Color("ff9aa8", 0.8), false, 1.0)


func _above(state: RefCounted) -> void:
	var t := now(state)
	if not state.acts.has("provador"):
		for i in 8:  # os números que rodeiam o Mago
			var turn := clock * 1.8 + i * TAU / 8.0
			_stamp(self, "digito", _domain.spot_of(_domain.owner) + Vector2(cos(turn) * 18.0, 2.0 + sin(turn) * 8.0), i % 2 + 4 + 2 * (i % 2), Color(1, 1, 1, 0.85))
	if state.acts.has("zero_um"):
		var act: Dictionary = state.acts.zero_um
		if t < act.at + float(state.rules.zero_um.show):
			_tell("0 ou 1?", GOLD)
		elif not act.done:
			_tell("Pise no %d!" % act.want, GOLD)
	if state.acts.has("cascata"):
		_pour(state, state.acts.cascata, t)
	if state.acts.has("buraco"):
		var act: Dictionary = state.acts.buraco
		var left: float = act.at + act.warn - t
		if left <= 0.35:
			var big: float = state.hole(act).x / 27.0
			_stamp(self, "zero", act.pos - Vector2(0, maxf(0.0, left) * 700.0), 0, Color(1, 1, 1, clampf((state.CRUSH + left) * 3.0, 0.0, 1.0)), big)
		if left > 0.0:
			_tell("Apagando %d" % ceili(left), GOLD)


func _pour(state: RefCounted, act: Dictionary, t: float) -> void:
	var i: int = act.done - 1
	if i < 0:
		return
	var since: float = t - state.pour_at(act, i)
	if since < 0.0 or since > 0.45:
		return
	var wide: float = _area.size.x / act.lanes
	var fade := 1.0 - clampf((since - 0.25) / 0.2, 0.0, 1.0)
	for lane in act.lanes:
		if lane == act.safe[i]:
			continue
		var box := Rect2(_area.position.x + lane * wide + 1.0, _area.position.y - 16.0, wide - 2.0, (_area.size.y + 16.0) * minf(1.0, since / 0.12))
		draw_rect(box, Color("12aa6e", 0.7 * fade))
		draw_rect(box.grow_individual(-6, 0, -6, 0), Color(NEON, 0.75 * fade))
		draw_rect(box.grow_individual(-15, 0, -15, 0), Color("e8fff2", 0.85 * fade))
		for y in range(0, int(box.size.y) - 8, 12):
			for side in 3:
				_stamp(self, "digito", box.position + Vector2(8.0 + side * (wide - 18.0) / 2.0, y + 6.0), posmod(hash(Vector3i(lane, y, side)), 2) + (0 if side == 1 else 6), Color(1, 1, 1, fade))
