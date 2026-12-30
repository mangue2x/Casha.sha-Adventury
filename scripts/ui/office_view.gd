extends Node2D
## Módulo 09 — desenho de Salário Mínimo, Esforço Máximo: o Call Center 17h59. Carpete,
## divisórias, janelas, placar, baias e chamas ficam atrás dos atores; estagiários,
## boletos, avisos e carimbos, na frente. Só lê o estado do domínio.
const ROOT := "res://assets/dominios/clt/"
const InfernoView := preload("res://scripts/ui/inferno_view.gd")
const Office := preload("res://scripts/combat/office.gd")
const SIZES := {"baia": Vector2(32, 32), "baia_apaga": Vector2(32, 32), "relogio": Vector2(32, 32),
	"relogio_apita": Vector2(32, 32), "relogio_fim": Vector2(32, 32), "vale_refeicao": Vector2(48, 48),
	"lampada": Vector2(32, 16), "caixa_arquivo_quebra": Vector2(32, 32),
	"chama_principal": Vector2(48, 48), "chama_copia": Vector2(24, 24), "carimbo": Vector2(48, 32),
	"demitido_sai": Vector2(32, 32), "ponto_registrado": Vector2(96, 32), "leitor_cracha_erro": Vector2(16, 32),
	"placar": Vector2(82, 40), "janela": Vector2(48, 36), "planta": Vector2(20, 30), "bebedouro": Vector2(18, 34),
	"estagiario": Vector2(20, 24), "poeira": Vector2(36, 30), "boleto": Vector2(24, 18), "boleto_estoura": Vector2(84, 64),
	"cafe": Vector2(20, 26), "arquivo": Vector2(16, 24), "rescisao": Vector2(180, 96), "rescisao_marca": Vector2(200, 54)}
## Colunas da parede que cada peça ocupa.
const WIDE := {"placar": 6, "relogio": 2, "vale_refeicao": 3, "janela": 3, "baia": 2}
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const HEAT := [Color("fffbe8"), Color("fff1a6"), Color("ffc064"), Color("ff7a5a")]
const BYE := "Acabou o horário\ndo estágio!"
const END_TIME := 1.6        # o relógio vira para as 18h00 e as baias apagam
const DROP := 0.3            # o carimbo desce neste tempo antes da rodada
const SEAL_FALL := 0.35      # o carimbo gigante chega ao chão
const FLAME := Color(1, 1, 1, 0.65)

var floor_layer := Node2D.new()
var clock := 0.0
var origin := Vector2.ZERO
var scene: DomainScene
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
var _last_interns: Array = []
var _heard := {}             # quantos boletos, cafés e carimbos gigantes já fizeram som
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


## A segunda arma da Hora Extra ganha a sua chama.
func pose(player: PlayerView, friends: Dictionary) -> void:
	_twin = Vector2.INF
	if not _shown:
		return
	var view: PlayerView = player if player.pid == _domain.owner else friends.get(_domain.owner)
	if view == null:
		return
	if _burning() and view.twin.visible:
		_twin = view.position + view.twin.position


func closing() -> float:
	return _closing


func _burning() -> bool:
	var p: Dictionary = _combat.player(_domain.owner)
	return _shown and RacePowers.of(p).get("mods", {}).get("twin", 0) > 0 and RacePowers.calling(p) <= 0.0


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
	_watch(on)
	var office = _domain.office
	visible = on or _closing > 0.0 or not _puffs.is_empty() or amount > 0 or not office.blasts.is_empty() or not office.final.is_empty()
	floor_layer.visible = on or _closing > 0.0
	floor_layer.queue_redraw()
	queue_redraw()


func _open(map: VillageMap) -> void:
	_room = _domain.room
	_closing = 0.0
	_boxes.clear()
	_rolled = false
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


## Fumaça de quem chega e de quem vai embora, e os sons das outras habilidades.
func _watch(on: bool) -> void:
	var office = _domain.office
	var places: Array = office.interns.map(func(i: Dictionary) -> Vector2: return i.pos)
	for pos: Vector2 in places + _last_interns:
		if (pos in places) != (pos in _last_interns):
			_puff("poeira", pos + Vector2(0, -8), 0.4)
	_last_interns = places
	var now := {"baias": office.blasts.size(), "alarm": office.bills.size(), "mend": office.coffees, "slam": office.final.size()}
	for sound: String in now:
		if now[sound] > int(_heard.get(sound, 0)) and (on or sound != "mend"):
			_sounds.hear({"type": sound})
	_heard = now


func _hear() -> void:
	if _domain.intro > 0.0 and _domain.intro <= DomainScene.OPEN and not _rolled:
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
	var cracks: Array = map.features.values().map(func(f: Dictionary) -> Variant: return f.get("wall"))
	var fits := func(x: int, wide: int) -> bool:
		return x >= room.position.x and x + wide <= room.end.x \
			and range(x, x + wide).all(func(i: int) -> bool: return not taken.has(i) and not map.plaza.has(Vector2i(i, row)) and not cracks.has(Vector2i(i, row)))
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
	# O placar pede seis colunas livres perto do meio, sem porta nem parede rachada; sem elas, fica o relógio pequeno.
	for id: String in ["placar", "relogio"]:
		var middle := room.position.x + (room.size.x - int(WIDE[id])) / 2
		var x: int = nearest.call(middle, WIDE[id])
		if x >= 0 and absi(x - middle) <= room.size.x / 3 or id == "relogio" and x >= 0:
			place.call(id, x, WIDE[id], 14.0 if id == "placar" else 8.0)
			break
	var left: int = nearest.call(room.position.x + int(room.size.x * 0.22) - 1, WIDE.vale_refeicao)
	if left >= 0 and room.size.x >= 14:
		place.call("vale_refeicao", left, WIDE.vale_refeicao, 14.0)
	var x := room.position.x
	var turn := 0
	while x < room.end.x:
		var id: String = ["janela", "baia"][turn % 2]
		if not fits.call(x, WIDE[id]):
			id = "baia"
		if fits.call(x, WIDE[id]):
			place.call(id, x, WIDE[id], 16.0 if id == "janela" else 2.0)
			x += int(WIDE[id]) - 1
			turn += 1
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


func _reached(point: Vector2) -> bool:
	return not _shown or scene == null or scene.reached(point)


func _paint() -> void:
	if not _shown and _closing <= 0.0:
		return
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var ring := _room.grow(1)
	var aisle := _room.position.x + (_room.size.x - 4) / 2 if _room.size.x >= 9 else 9999
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var at := VillageMap.center_of(cell)
			if _room.has_point(cell):
				if x >= aisle and x < aisle + 4:
					_stamp(floor_layer, "corredor", at, posmod(y - _room.position.y, 3) * 4 + x - aisle)
				else:
					_stamp(floor_layer, "chao_azul", at, posmod(hash(cell), 28) * 2 + posmod(x + y, 2))
			elif not map.plaza.has(cell):
				var front: bool = y == ring.position.y and x > ring.position.x and x < ring.end.x - 1
				_stamp(floor_layer, "divisoria_frente" if front else "divisoria_topo", at, 0)
	_paint_edges(map)
	# As pedras de dentro da sala continuam barrando o caminho: viram arquivos de aço.
	for y in range(_room.position.y, _room.end.y):
		for x in range(_room.position.x, _room.end.x):
			var cell := Vector2i(x, y)
			if not map.plaza.has(cell) and not map.is_free(cell):
				_stamp(floor_layer, "arquivo", VillageMap.center_of(cell) + Vector2(0, -4), posmod(hash(cell), 2))
	if _burning():
		var frame := int(clock * 10.0) % 8
		_stamp(floor_layer, "chama_principal", origin + Vector2(0, -20), frame, FLAME)
		if _twin.is_finite():
			_stamp(floor_layer, "chama_copia", _twin + Vector2(0, -4), (frame + 3) % 8, FLAME)
	for bill: Dictionary in _domain.office.bills:
		var level := clampi(int(Office.BILL_TIME - bill.left), 0, 3)
		if level >= 2:
			var foe: Dictionary = _combat.enemies.get(bill.foe, {})
			var target: Vector2 = bill.pos if foe.is_empty() else foe.pos
			AttackInk.patch(floor_layer, target, Office.BILL_RADIUS, 1.0 - bill.left / Office.BILL_TIME, HEAT[level], "runa")


func _paint_edges(map: VillageMap) -> void:
	var frame := int(clock * 8.0) % 8
	var off := clampi(int((END_TIME - _closing) / (END_TIME - DomainScene.CLOSE) * 8.0), 0, 7)
	var bottom := _room.end.y
	for x in range(_room.position.x + 2, _room.end.x - 2, 6):
		var cells := [Vector2i(x, bottom), Vector2i(x + 1, bottom)]
		if cells.all(func(c: Vector2i) -> bool: return not map.plaza.has(c)):
			var at := Vector2(x * 16 + 16, bottom * 16 + 8)
			_stamp(floor_layer, "lampada", at, (int(clock * 5.0) + x) % 8)
	for i in 2:
		var cell := Vector2i(_room.position.x - 1 if i == 0 else _room.end.x, _room.position.y)
		if not map.plaza.has(cell):
			_stamp(floor_layer, "camera", VillageMap.center_of(cell), (int(clock * 3.0) + i * 4) % 8)
	# Plantas e bebedouro nos cantos de baixo, fora das passagens.
	for i in 2:
		var cell := Vector2i(_room.position.x if i == 0 else _room.end.x - 1, bottom - 1)
		if [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN].all(func(d: Vector2i) -> bool: return not map.plaza.has(cell + d) or _room.has_point(cell + d)):
			_stamp(floor_layer, "planta" if i == 0 else "bebedouro", VillageMap.center_of(cell) + Vector2(0, -8), frame)
	for piece: Dictionary in _decor:
		var id: String = piece.id
		var step := (frame + int(piece.pos.x / 16.0)) % 8
		if id == "janela":
			step = 0
		elif id == "placar":
			step = 2 + frame % 2 if not _shown else int(clock * (12.0 if _whistling() else 1.6)) % 2
		elif not _shown and id != "vale_refeicao":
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


func _write(text: String, at: Vector2, color: Color, size := 8) -> void:
	var from := at - Vector2(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0, 0)
	for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_string(FONT, (from + off).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("1b1424"))
	draw_string(FONT, from.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A despedida do estagiário, numa caixinha branca.
func _bubble(text: String, at: Vector2) -> void:
	var lines := text.split("\n")
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var box := Rect2((at - Vector2(wide / 2.0 + 4, lines.size() * 9 + 5)).round(), Vector2(roundf(wide) + 8, lines.size() * 9 + 5))
	draw_rect(box.grow(1), Color("1b1424"))
	draw_rect(box, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 0), at + Vector2(3, 0), at + Vector2(0, 4)]), Color.WHITE)
	for i in lines.size():
		draw_string(FONT, box.position + Vector2(4, 9 + i * 9), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("1b1424"))


## Estagiários, papéis, café e boletos.
func _draw_office(frame: int) -> void:
	var office = _domain.office
	if office.cup.is_finite():
		_stamp(self, "cafe", office.cup + Vector2(0, -8), frame)
	for i in office.coffees:
		_stamp(self, "cafe", origin + Vector2((i - (office.coffees - 1) / 2.0) * 13.0, -40), frame, Color(1, 1, 1, 0.8))
	for intern: Dictionary in office.interns:
		var who := 0 if intern.side > 0.0 else 1
		_stamp(self, "estagiario", intern.pos + Vector2(0, -8), who * 2 + int(clock * 5.0) % 2)
		if intern.left <= Office.BYE:  # se os dois saem juntos, um explica e o outro só se despede
			var first: bool = intern == office.interns[0]
			var rise := -50.0 if first and office.interns.size() > 1 else -26.0
			_bubble(BYE if first else "Tchau!", intern.pos + Vector2(intern.side * 10.0, rise))
	for paper: Dictionary in office.papers:
		var at: Vector2 = paper.from.lerp(paper.aim + Vector2(0, -6), clampf(1.0 - paper.left / Office.PAPER_FLIGHT, 0.0, 1.0))
		AttackInk.projectile(self, at, paper.from.direction_to(paper.aim), minf(24.0, paper.from.distance_to(at)),
			HEAT[1], "papel", false)
		_stamp(self, "papel_voando", at, frame)
	var alive: int = _domain.targets(_room).size()
	for bill: Dictionary in office.bills:
		var level := clampi(int(Office.BILL_TIME - bill.left), 0, 3)
		var foe: Dictionary = _combat.enemies.get(bill.foe, {})
		var target: Vector2 = bill.pos if foe.is_empty() else foe.pos
		var top := target + Vector2((int(clock * 20.0) % 2) if level == 3 else 0, -(InfernoView._tall(foe.def) if not foe.is_empty() else 16.0) - 12)
		_stamp(self, "boleto", top, level)
		_write("%d reais" % Office.value(bill.left, alive), top + Vector2(0, -12), HEAT[level])


## As explosões e a Rescisão continuam depois que o domínio fecha.
func _draw_blasts() -> void:
	var office = _domain.office
	for blast: Dictionary in office.blasts:
		var part := clampf(1.0 - blast.left / Office.BLAST_TIME, 0.0, 1.0)
		_stamp(self, "boleto_estoura", blast.pos, clampi(int(part * 8.0), 0, 7))
		_write("VENCEU! %d reais" % blast.value, blast.pos + Vector2(0, -34 - part * 8.0), HEAT[1])
	if office.final.is_empty():
		return
	var passed: float = Office.FINAL_TIME - office.final.left
	var fade := clampf(office.final.left / 0.5, 0.0, 1.0)
	if passed >= SEAL_FALL:
		_stamp(self, "rescisao_marca", office.final.pos, 0, Color(1, 1, 1, 0.85 * fade))
	var high := 150.0 * pow(1.0 - minf(passed / SEAL_FALL, 1.0), 2.0) if passed < SEAL_FALL + 0.2 else 260.0 * (passed - SEAL_FALL - 0.2)
	if high < 170.0:
		_stamp(self, "rescisao", office.final.pos + Vector2(0, -36 - high), 0)
	if passed >= SEAL_FALL and passed < SEAL_FALL + 0.5:
		var wave := (passed - SEAL_FALL) / 0.5
		draw_set_transform(office.final.pos, 0.0, Vector2(1.0, 0.5))
		for i in 3:
			draw_arc(Vector2.ZERO, 30.0 + 130.0 * wave - i * 9.0, 0, TAU, 48, [Color.WHITE, HEAT[2], HEAT[3]][i], 3.0)
		draw_set_transform(Vector2.ZERO)


## Brasas que sobem das baias.
func _draw_embers() -> void:
	var area := Rect2(_room.position * 16, _room.size * 16)
	for i in clampi(_room.size.x, 8, 22):
		var x := fposmod(i * 37.0, area.size.x) + 3.0 * sin(clock * 1.7 + i)
		var y := fposmod(i * 53.0 - clock * (12.0 + i % 3 * 7.0), area.size.y)
		draw_rect(Rect2((area.position + Vector2(x, y)).round(), Vector2(1 + int(i % 3 == 0), 1)), HEAT[2] if i % 2 else Color("f38739"))


func _draw() -> void:
	_draw_blasts()
	for stamp: Dictionary in _domain.office.stamps:
		var part := clampf(1.0 - stamp.left / Office.STAMP_TIME, 0.0, 1.0)
		_stamp(self, "demitido_sai", stamp.pos + Vector2(0, -8), clampi(int(part * 8.0), 0, 7))
		_stamp(self, "carimbo", stamp.pos + Vector2(0, -18), clampi(3 + int(part * 5.0), 3, 7))
	for puff: Dictionary in _puffs:
		_stamp(self, puff.id, puff.pos, clampi(int((1.0 - puff.left / puff.time) * 8.0), 0, 7))
	if not _shown or _domain.intro > 0.0:
		return
	var frame := int(clock * 8.0) % 8
	_draw_embers()
	_stamp(self, "aura", origin + Vector2(0, 1), frame)
	_draw_office(frame)
	var left: float = Office.until_next(_elapsed(), _domain.DURATION)
	for foe: Dictionary in _domain.targets(_room):
		if not Office.fires(foe):
			continue
		_stamp(self, "alvo_demissao", foe.pos + Vector2(0, -InfernoView._tall(foe.def) - 8), frame)
		if left <= DROP:
			var fall := left / DROP
			_stamp(self, "carimbo", foe.pos + Vector2(0, -18 - 22.0 * fall), clampi(int((1.0 - fall) * 3.0), 0, 2))
