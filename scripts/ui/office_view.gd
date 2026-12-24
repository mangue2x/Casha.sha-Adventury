extends Node2D
## Módulo 09 — desenho de Salário Mínimo, Esforço Máximo. Carpete, divisórias, baias
## e chamas ficam atrás dos atores; avisos e carimbos, na frente. Só lê o estado do
## domínio.
const ROOT := "res://assets/dominios/clt/"
const InfernoView := preload("res://scripts/ui/inferno_view.gd")
const Office := preload("res://scripts/combat/office.gd")
const SIZES := {"baia": Vector2(32, 32), "baia_apaga": Vector2(32, 32), "relogio": Vector2(32, 32),
	"relogio_apita": Vector2(32, 32), "relogio_fim": Vector2(32, 32), "vale_refeicao": Vector2(48, 48),
	"lampada": Vector2(32, 16), "caixa_arquivo_quebra": Vector2(32, 32), "pose_entrada": Vector2(32, 32),
	"chama_principal": Vector2(48, 48), "chama_copia": Vector2(24, 24), "carimbo": Vector2(48, 32),
	"demitido_sai": Vector2(32, 32), "ponto_registrado": Vector2(96, 32), "leitor_cracha_erro": Vector2(16, 32)}
const END_TIME := 1.6        # o relógio vira para as 18h00 e as baias apagam
const FADE := 0.4
const ROLL_START := 1.2      # segundos que faltam de entrada quando o carpete desce
const DROP := 0.3            # o carimbo desce neste tempo antes da rodada
const FLAME := Color(1, 1, 1, 0.65)

var floor_layer := Node2D.new()
var clock := 0.0
var origin := Vector2.ZERO
var _room := Rect2i()
var _closing := 0.0
var _shown := false
var _fighting := false
var _whistled := false
var _stamped := 0
var _rolled := false
var _puffs: Array = []       # efeitos que terminam sozinhos: {id, pos, left, time}
var _boxes: Array = []
var _decor: Array = []       # {id, pos} preso à parede de cima
var _twin := Vector2.INF
var _pose: Texture2D       # com a cor da roupa dele
var _posing := false
var _combat: GameModule
var _domain
var _sounds := CombatSounds.new()
var _textures := {}


func install(ground: Node2D, combat: GameModule) -> void:
	_combat = combat
	_domain = combat.domain
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)
	add_child(_sounds)


func crate_art(cell: Vector2i, common: Texture2D) -> Texture2D:
	return _tex("caixa_arquivo") if _shown and _room.has_point(cell) and _reached(VillageMap.center_of(cell)) else common


## O CLT afrouxa a gravata durante a entrada, no lugar do corpo dele. Fora dela, a
## segunda arma da Hora Extra ganha a sua chama.
func pose(player: PlayerView, friends: Dictionary) -> void:
	_twin = Vector2.INF
	_posing = false
	if not _shown:
		return
	var view: PlayerView = player if player.pid == _domain.owner else friends.get(_domain.owner)
	if view == null:
		return
	if _domain.intro > 0.0 and view.own_skins and _combat.player(_domain.owner).get("power", "") == "":
		var identity: Dictionary = ModuleRegistry.get_module("character").sheet(_domain.owner).get("identity", {})
		if identity.get("lineage", "") == "clt":
			if _pose == null:
				_pose = CharacterComposer._dyed(_tex("pose_entrada"), "clt", identity.appearance.cloth)
			_posing = true
			view.visible = false
	elif _burning() and view.twin.visible:
		_twin = view.position + view.twin.position


func _burning() -> bool:
	var p: Dictionary = _combat.player(_domain.owner)
	return _shown and p.get("power", "") == "hora_extra" and RacePowers.calling(p) <= 0.0


func refresh(dt: float, world: GameModule) -> void:
	var on: bool = _domain.kind(_domain.owner) == "clt" and _domain.room.has_area()
	if on and not _shown:
		_open(world.map)
	elif _shown and not on:
		_finish()
	_shown = on
	_closing = maxf(0.0, _closing - dt)
	if _domain.clash <= 0.0:
		clock += dt
	for puff: Dictionary in _puffs:
		puff.left -= dt
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return p.left > 0.0)
	if on:
		origin = world.actor(_domain.owner).get("position", origin)
		if _fighting and _domain.clash <= 0.0:
			_puff("ponto_registrado", origin + Vector2(0, -44), 1.4)
		_break_boxes(world.map as DungeonMap)
		_hear()
	_fighting = on and _domain.clash > 0.0
	var amount: int = _domain.office.stamps.size()
	if amount > _stamped:
		_sounds.hear({"type": "carimbo"})
	_stamped = amount
	visible = on or _closing > 0.0 or not _puffs.is_empty() or amount > 0
	floor_layer.visible = on or _closing > 0.0
	floor_layer.modulate.a = 1.0 if on else minf(1.0, _closing / FADE)
	floor_layer.queue_redraw()
	queue_redraw()


func _open(map: VillageMap) -> void:
	_room = _domain.room
	_closing = 0.0
	_boxes.clear()
	_rolled = false
	_pose = null
	_whistled = false
	_decor = arrange(map, _room)


## Fim normal: dá 18h00 e as baias apagam. Derrota na disputa: o leitor dá erro.
func _finish() -> void:
	if _domain.owner == "":
		_closing = END_TIME
		_sounds.hear({"type": "baias"})
	else:
		_puff("leitor_cracha_erro", origin + Vector2(0, -34), 1.0)
		_sounds.hear({"type": "leitor_erro"})


func _hear() -> void:
	if _domain.intro > 0.0 and _domain.intro <= ROLL_START and not _rolled:
		_rolled = true
		_sounds.hear({"type": "carpete"})
	var whistle := _whistling()
	if whistle and not _whistled:
		_sounds.hear({"type": "apito"})
	_whistled = whistle


func _puff(id: String, pos: Vector2, time: float) -> void:
	_puffs.append({"id": id, "pos": pos, "left": time, "time": time})


func _break_boxes(map: DungeonMap) -> void:
	if map == null:
		return
	for cell: Vector2i in _boxes:
		if not map.crates.has(cell):
			_puff("caixa_arquivo_quebra", VillageMap.center_of(cell) + Vector2(0, -8), 0.5)
	_boxes = map.crates.keys().filter(func(cell: Vector2i) -> bool: return _room.has_point(cell))


## Relógio no meio da parede de cima, vale-refeição de um lado e baias no resto,
## sempre fora das passagens.
static func arrange(map: VillageMap, room: Rect2i) -> Array:
	var out: Array = []
	var row := room.position.y - 1
	var taken := {}
	var fits := func(x: int, wide: int) -> bool:
		return x >= room.position.x and x + wide <= room.end.x \
			and range(x, x + wide).all(func(i: int) -> bool: return not taken.has(i) and not map.plaza.has(Vector2i(i, row)))
	var place := func(id: String, x: int, wide: int, rise: float) -> void:
		for i in wide:
			taken[x + i] = true
		out.append({"id": id, "pos": Vector2((x + wide / 2.0) * VillageMap.TILE, room.position.y * VillageMap.TILE - rise)})
	var nearest := func(goal: int, wide: int) -> int:
		for away in room.size.x:
			for x: int in [goal - away, goal + away]:
				if fits.call(x, wide):
					return x
		return -1
	for piece: Array in [["relogio", 0.5, 2, 8.0], ["vale_refeicao", 0.22, 3, 14.0]]:
		var x: int = nearest.call(room.position.x + int(room.size.x * piece[1]) - 1, piece[2])
		if x >= 0:
			place.call(piece[0], x, piece[2], piece[3])
	var x := room.position.x
	while x < room.end.x:
		if fits.call(x, 2):
			place.call("baia", x, 2, 2.0)
			x += 1
		x += 1
	return out


func _elapsed() -> float:
	return _domain.DURATION - _domain.left


func _whistling() -> bool:
	return _shown and _domain.intro <= 0.0 and Office.until_next(_elapsed(), _domain.DURATION) <= Office.WHISTLE


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(ROOT + id + ".png")
	return _textures[id]


func _stamp(on: Node2D, id: String, center: Vector2, frame: int, tint := Color.WHITE) -> void:
	var tex := _tex(id)
	var size: Vector2 = SIZES.get(id, Vector2(16, 16))
	var columns := maxi(1, int(tex.get_width() / size.x))
	on.draw_texture_rect_region(tex, Rect2((center - size / 2.0).round(), size),
		Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * size, size), tint)


## Quanto o carpete já andou, para cima e para baixo do CLT.
func _unrolled() -> float:
	var top := _room.position.y * 16.0 - 16.0
	var far := maxf(origin.y - top, _room.end.y * 16.0 + 16.0 - origin.y)
	return clampf(1.0 - _domain.intro / ROLL_START, 0.0, 1.0) * far


func _reached(point: Vector2) -> bool:
	return not _shown or _domain.intro <= 0.0 or (_domain.intro < ROLL_START and absf(point.y - origin.y) <= _unrolled())


func _paint() -> void:
	if not _shown and _closing <= 0.0:
		return
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var ring := _room.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var at := VillageMap.center_of(cell)
			if not _reached(at):
				continue
			var pick := posmod(hash(cell), 56)
			if _room.has_point(cell):
				_stamp(floor_layer, "piso", at, pick)
			elif not map.plaza.has(cell):
				var front: bool = y == ring.position.y and x > ring.position.x and x < ring.end.x - 1
				_stamp(floor_layer, ("parede_frente" if front else "parede_topo") + ("_2" if pick % 4 == 0 else ""), at, 0)
	if _shown and _domain.intro > 0.0:
		_paint_roll()
	_paint_edges(map)
	if _burning():
		var frame := int(clock * 10.0) % 8
		_stamp(floor_layer, "chama_principal", origin + Vector2(0, -20), frame, FLAME)
		if _twin.is_finite():
			_stamp(floor_layer, "chama_copia", _twin + Vector2(0, -4), (frame + 3) % 8, FLAME)


## A borda enrolada do carpete: desce para um lado e, espelhada, sobe para o outro.
func _paint_roll() -> void:
	var reach := _unrolled()
	if reach <= 0.0:
		return
	var frame := int(clock * 14.0) % 8
	for side: float in [1.0, -1.0]:
		var y := roundf(origin.y + side * reach)
		if y < _room.position.y * 16.0 or y > _room.end.y * 16.0:
			continue
		for x in range(_room.position.x, _room.end.x):
			floor_layer.draw_set_transform(Vector2(x * 16.0 + 8.0, y), 0.0, Vector2(1, side))
			_stamp(floor_layer, "carpete_rolo", Vector2.ZERO, frame)
	floor_layer.draw_set_transform(Vector2.ZERO)


func _paint_edges(map: VillageMap) -> void:
	var frame := int(clock * 8.0) % 8
	var off := clampi(int((END_TIME - _closing) / (END_TIME - FADE) * 8.0), 0, 7)
	var bottom := _room.end.y
	for x in range(_room.position.x + 2, _room.end.x - 2, 6):
		var cells := [Vector2i(x, bottom), Vector2i(x + 1, bottom)]
		if cells.all(func(c: Vector2i) -> bool: return not map.plaza.has(c)) and _reached(VillageMap.center_of(cells[0])):
			var at := Vector2(x * 16 + 16, bottom * 16 + 8)
			_stamp(floor_layer, "lampada", at, (int(clock * 5.0) + x) % 8)
	for i in 2:
		var cell := Vector2i(_room.position.x - 1 if i == 0 else _room.end.x, _room.position.y)
		if not map.plaza.has(cell) and _reached(VillageMap.center_of(cell)):
			_stamp(floor_layer, "camera", VillageMap.center_of(cell), (int(clock * 3.0) + i * 4) % 8)
	for piece: Dictionary in _decor:
		if not _reached(piece.pos):
			continue
		var id: String = piece.id
		var step := (frame + int(piece.pos.x / 16.0)) % 8
		if not _shown and id != "vale_refeicao":
			id = "relogio_fim" if id == "relogio" else "baia_apaga"
			step = off
		elif id == "relogio":
			step = frame
			if _whistling():
				id = "relogio_apita"
		_stamp(floor_layer, id, piece.pos, step)
	if not _shown or _domain.intro > 0.0:
		return
	# Papéis soltos perto das paredes, longe do meio da luta.
	var area := Rect2(_room.position * 16, _room.size * 16)
	for i in clampi(floori(_room.size.x / 3.0), 3, 7):
		var t := clock * 0.35 + i * 1.7
		var at := Vector2(area.position.x + fposmod(i * 71.0 + clock * 9.0, area.size.x),
			(area.position.y + 26.0 if i % 2 == 0 else area.end.y - 14.0) + sin(t * 2.0) * 7.0)
		_stamp(floor_layer, "papel_voando", at, (frame + i) % 8)


func _draw() -> void:
	for stamp: Dictionary in _domain.office.stamps:
		var part := clampf(1.0 - stamp.left / Office.STAMP_TIME, 0.0, 1.0)
		_stamp(self, "demitido_sai", stamp.pos + Vector2(0, -8), clampi(int(part * 8.0), 0, 7))
		_stamp(self, "carimbo", stamp.pos + Vector2(0, -18), clampi(3 + int(part * 5.0), 3, 7))
	for puff: Dictionary in _puffs:
		_stamp(self, puff.id, puff.pos, clampi(int((1.0 - puff.left / puff.time) * 8.0), 0, 7))
	if not _shown:
		return
	if _domain.intro > 0.0:
		if _posing:
			var step := clampi(int((2.0 - _domain.intro) / 1.2 * 8.0), 0, 7)
			draw_texture_rect_region(_pose, Rect2((origin + Vector2(-16, -26)).round(), Vector2(32, 32)), Rect2(step * 32, 0, 32, 32))
		return
	var frame := int(clock * 8.0) % 8
	_stamp(self, "aura", origin + Vector2(0, 1), frame)
	var left: float = Office.until_next(_elapsed(), _domain.DURATION)
	for foe: Dictionary in _domain.targets(_room):
		if not Office.fires(foe):
			continue
		_stamp(self, "alvo_demissao", foe.pos + Vector2(0, -InfernoView._tall(foe.def) - 8), frame)
		if left <= DROP:
			var fall := left / DROP
			_stamp(self, "carimbo", foe.pos + Vector2(0, -18 - 22.0 * fall), clampi(int((1.0 - fall) * 3.0), 0, 2))
