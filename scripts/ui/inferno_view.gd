extends Node2D
## Módulo 09 — desenho do Inferno Baiano. O piso e as paredes ficam atrás dos
## atores; braços, brasas e demônios, na frente. Só lê o estado do domínio.
const ROOT := "res://assets/dominios/taroba/"
const SIDES := {"fogo_negro": 32, "correntes": 32, "correntes_rompem": 32, "cofre": 48, "cofre_fecha": 48, "jarro_quebra": 32,
	"bracos_surgir": 32, "bracos_segurar": 32, "bracos_soltar": 32, "espada_apaga": 32,
	"corte": 32, "conversao": 32, "cinzas": 32}
## Julgamento Infernal: tamanho do quadro e o ponto dele que toca o chão.
const JUDGMENT := {"chuva_espada": [Vector2(24, 48), Vector2(12, 46)], "chuva_espada_some": [Vector2(24, 48), Vector2(12, 46)],
	"chuva_marca": [Vector2(40, 28), Vector2(20, 14)], "chuva_impacto": [Vector2(56, 56), Vector2(28, 44)],
	"sentenca_espada": [Vector2(64, 160), Vector2(32, 157)], "sentenca_espada_some": [Vector2(64, 160), Vector2(32, 157)],
	"sentenca_marca": [Vector2(208, 136), Vector2(104, 68)], "sentenca_impacto": [Vector2(208, 144), Vector2(104, 96)],
	"explosao_aliado": [Vector2(96, 96), Vector2(48, 62)]}
const FORM_TIME := 0.25         # a espada se forma acima do alvo
const FALL_TIME := 0.2          # e cai no fim do aviso
const FINAL_FALL := 0.35        # a colossal vem de fora da sala
const FINAL_HEIGHT := 260.0
const FOLLOW := 0.1             # quanto o amigo continua a queda sem estado novo do anfitrião
const END_TIME := 1.0      # a porta do cofre fecha e a sala volta ao normal
const PUFF_TIME := 0.8

var floor_layer := Node2D.new()
var clock := 0.0
var origin := Vector2.ZERO
var scene: DomainScene
var _room := Rect2i()
var _closing := 0.0
var _shown := false
var _fighting := false      # havia uma disputa no último quadro
var _puffs: Array = []      # efeitos que terminam sozinhos: {id, pos, left}
var _jars: Array = []
var _bodies: Array[Node2D] = []
var _last_allies: Array = []
var _vault := Vector2.INF
var _actors: Node2D
var _combat: GameModule
var _domain
var _textures := {}
var _map_id := 0
var _told := 0.0            # segundos de domínio, como o anfitrião contou
var _elapsed := 0.0         # os mesmos segundos, sem saltos entre dois estados da rede


func install(ground: Node2D, actors: Node2D, combat: GameModule) -> void:
	_actors = actors
	_combat = combat
	_domain = combat.domain
	ground.add_child(floor_layer)
	floor_layer.draw.connect(_paint)


func crate_art(cell: Vector2i, common: Texture2D) -> Texture2D:
	var map := ModuleRegistry.get_module("world").map as DungeonMap
	if map != null and map.expedition == "cofre_rachado":
		return _tex("jarro")
	return _tex("jarro") if _shown and _room.has_point(cell) and _reached(VillageMap.center_of(cell)) else common


## O Taroba ergue e crava a espada durante a entrada, no lugar do corpo dele.
func pose(player: PlayerView, friends: Dictionary) -> void:
	var view: PlayerView = player if player.pid == _domain.owner else friends.get(_domain.owner)
	if player.pid == GameSession.local_player_id:
		player.visible = true
	if view != null and _posing():
		view.visible = false


## A folha que a cena de entrada desenha, ou vazio.
func entrance() -> Dictionary:
	return {"tex": _tex("pose_entrada"), "frame": DomainScene.pose_frame(_domain.intro)} if _posing() else {}


func closing() -> float:
	return _closing


func _posing() -> bool:
	return _shown and _domain.intro > 0.0 and _combat.player(_domain.owner).get("power", "") == "" \
		and ModuleRegistry.get_module("character").sheet(_domain.owner).get("identity", {}).get("lineage", "") == "taroba"


func refresh(dt: float, world: GameModule) -> void:
	var map_id: int = world.map.get_instance_id() if world.map != null else 0
	if map_id != _map_id:
		_map_id = map_id
		_shown = false
		_fighting = false
		_closing = 0.0
		_puffs.clear()
		_last_allies.clear()
		_room = Rect2i()
	var on: bool = map_id != 0 and _domain.kind(_domain.owner) == "taroba" and _domain.room.has_area()
	if not on and _shown:
		_finish()
	if _domain.owner != "":
		_closing = 0.0
	if on and (not _shown or _room != _domain.room):
		_room = _domain.room
		_vault = _find_vault(world.map)
		_jars.clear()
	_shown = on
	_follow_clock(dt)
	_closing = maxf(0.0, _closing - dt)
	if _domain.clash <= 0.0:
		clock += dt
	for puff: Dictionary in _puffs:
		puff.left -= dt
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return p.left > 0.0)
	if on:
		origin = world.actor(_domain.owner).get("position", origin)
		if _fighting and _domain.clash <= 0.0:
			for at: Vector2 in _chains():
				_puffs.append({"id": "correntes_rompem", "pos": at, "left": PUFF_TIME})
		_break_jars(world.map as DungeonMap)
		_last_allies = _domain.inferno.allies.duplicate(true)
	_fighting = on and _domain.clash > 0.0
	_draw_allies(dt)
	visible = on or _closing > 0.0 or not _puffs.is_empty() or not _domain.inferno.impacts.is_empty()
	floor_layer.visible = on or _closing > 0.0
	floor_layer.queue_redraw()
	queue_redraw()


## O relógio é o do domínio: para na disputa e na entrada. No amigo, que recebe
## 20 estados por segundo, a queda continua por no máximo FOLLOW entre eles.
func _follow_clock(dt: float) -> void:
	var now: float = _domain.DURATION - _domain.left
	if now != _told:
		_elapsed = maxf(_elapsed, now) if now > _told and _elapsed <= now + FOLLOW else now  # sem voltar no meio da queda
		_told = now
	elif not _domain.frozen():
		_elapsed = minf(_elapsed + dt, _told + FOLLOW)


## Quanto do aviso já passou, de 0 a 1. O aviso só some quando o anfitrião bate.
func _warned() -> float:
	var start: float = ceilf((_told - 0.001) / _domain.inferno.WAVE_PERIOD) * _domain.inferno.WAVE_PERIOD - _domain.inferno.WARNING_TIME
	return clampf((_elapsed - start) / _domain.inferno.WARNING_TIME, 0.0, 1.0)


## Pés do alvo de um aviso, ou INF se ele já caiu e a espada não vem mais.
func _marked(warning: Dictionary) -> Vector2:
	if warning.final:
		return warning.pos
	if not _combat.enemies.has(warning.id):
		# O amigo pode não ter recebido uma criatura distante.
		return Vector2.INF if GameSession.is_authority() else warning.pos
	var foe: Dictionary = _combat.enemies[warning.id]
	return foe.pos if foe.hp > 0 and foe.state != _combat.State.DEFEATED else Vector2.INF


## Fim normal: a porta fecha. Derrota na disputa: a espada apaga. Nos dois, os
## convertidos somem; se o anfitrião já mandou a explosão ou as cinzas, elas bastam.
func _finish() -> void:
	var told: bool = _domain.inferno.impacts.any(func(i: Dictionary) -> bool: return i.kind in ["explosao_aliado", "cinzas_aliado"])
	for ally: Dictionary in _last_allies if not told else []:
		_puffs.append({"id": "cinzas", "pos": ally.pos + Vector2(0, -8), "left": PUFF_TIME})
	_last_allies = []
	if _domain.owner == "":
		_closing = END_TIME
	else:
		_puffs.append({"id": "espada_apaga", "pos": origin + Vector2(0, -12), "left": PUFF_TIME})


func _break_jars(map: DungeonMap) -> void:
	if map == null:
		return
	for cell: Vector2i in _jars:
		if not map.crates.has(cell):
			_puffs.append({"id": "jarro_quebra", "pos": VillageMap.center_of(cell) + Vector2(0, -6), "left": 0.5, "time": 0.5})
	_jars = map.crates.keys().filter(func(cell: Vector2i) -> bool: return _room.has_point(cell))


## Os convertidos entram na ordem de profundidade dos outros corpos.
func _draw_allies(dt: float) -> void:
	var allies: Array = _domain.inferno.allies if _shown else []
	while _bodies.size() < allies.size():
		_bodies.append(null)
	for i in _bodies.size():
		if i >= allies.size():
			_bodies[i].visible = false
			continue
		var ally: Dictionary = allies[i]
		if _bodies[i] == null or _bodies[i].get_meta("type") != ally.type:
			if _bodies[i] != null:
				_bodies[i].queue_free()
			_bodies[i] = _new_ally(ally.type)
		_bodies[i].visible = true
		if _bodies[i] is EnemyAnimationController:
			var states: Dictionary = _combat.State
			(_bodies[i] as EnemyAnimationController).refresh({"pos": ally.pos, "dir": ally.dir, "timer": ally.swing,
				"span": _domain.inferno.ALLY_SWING, "attack": "", "def": DataRegistry.get_def("enemies", ally.type),
				"state": states.ATTACK if ally.swing > 0.0 else states.CHASE}, states, clock, dt, -1.0)
			continue
		var body: Sprite2D = _bodies[i]
		body.frame = 4 + int(clock * 10.0) % 3 if ally.swing > 0.0 else int(clock * 8.0) % 4
		body.position = ally.pos
		body.flip_h = ally.dir.x < 0.0


func _new_ally(type: String) -> Node2D:
	var body := make_body(type)
	body.set_meta("type", type)
	body.modulate = Color(0.75, 1.05, 0.95)
	_actors.add_child(body)
	return body


## Um corpo solto desta criatura, sem barra de vida.
static func make_body(type: String) -> Node2D:
	var def := DataRegistry.get_def("enemies", type)
	var body: Node2D
	if def.behavior == EnemyBase.BEHAVIOR:
		body = EnemyAnimationController.new().setup(def.sprite)
	else:
		var s := Sprite2D.new()
		s.texture = Hd.creature("res://assets/creatures/%s.png" % def.sprite)
		s.hframes = 7
		s.offset = Vector2(0, 3 - s.texture.get_height() / 2.0)
		body = s
	return body


static func _tall(def: Dictionary) -> int:
	if def.behavior == EnemyBase.BEHAVIOR:
		return EnemyAnimationController.TALL
	return Hd.creature("res://assets/creatures/%s.png" % def.sprite).get_height()


func _tex(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(ROOT + id + ".png")
	return _textures[id]


func _stamp(on: Node2D, id: String, center: Vector2, frame: int) -> void:
	var tex := _tex(id)
	var side: int = SIDES.get(id, 16)
	var size := Vector2.ONE * side
	var columns := maxi(1, floori(tex.get_width() / float(side)))
	on.draw_texture_rect_region(tex, Rect2((center - size / 2.0).round(), size),
		Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * side, size))


## Peça do Julgamento com o ponto de apoio dela em at.
func _plant(on: Node2D, id: String, at: Vector2, frame: int, tint := Color.WHITE, scaled := 1.0) -> void:
	var size: Vector2 = JUDGMENT[id][0]
	var tex := _tex(id)
	var columns := int(tex.get_width() / size.x)
	on.draw_texture_rect_region(tex, Rect2((at - JUDGMENT[id][1] * scaled).round(), (size * scaled).round()),
		Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * size, size), tint)


## O maior pentagrama que cabe na sala, sem passar do tamanho da arte.
func _final_scale() -> float:
	var free := Vector2(_room.size * 16) / JUDGMENT.sentenca_marca[0]
	return minf(1.0, minf(free.x, free.y))


func _paint_warnings() -> void:
	var passed := _warned()
	for warning: Dictionary in _domain.inferno.warnings:
		var at := _marked(warning)
		if at.is_finite():
			_plant(floor_layer, "sentenca_marca" if warning.final else "chuva_marca", at, mini(7, int(passed * 8.0)),
				Color.WHITE, _final_scale() if warning.final else 1.0)
			if not warning.final:
				AttackInk.crease(floor_layer, at + Vector2(0, -9.0 * (1.0 - passed)), Vector2.DOWN, 5.0, Color("ffb05e"))


## Espadas acima dos alvos. Todas chegam ao chão no instante em que o anfitrião bate.
func _draw_swords() -> void:
	var left: float = (1.0 - _warned()) * _domain.inferno.WARNING_TIME
	var frame := int(clock * 10.0) % 4
	for warning: Dictionary in _domain.inferno.warnings:
		var at := _marked(warning)
		if not at.is_finite():
			continue
		if warning.final:
			if left < FINAL_FALL:
				var drop := 1.0 - left / FINAL_FALL
				_plant(self, "sentenca_espada", at + Vector2(0, -FINAL_HEIGHT * (1.0 - drop * drop)), frame)
			continue
		var foe: Dictionary = _combat.enemies.get(warning.id, {})
		var high := float(_tall(foe.def) if not foe.is_empty() else 24) + 12.0 + 1.5 * sin(clock * 6.0)
		var fall := clampf(1.0 - left / FALL_TIME, 0.0, 1.0)
		var seen := clampf((_domain.inferno.WARNING_TIME - left) / FORM_TIME, 0.0, 1.0)
		_plant(self, "chuva_espada", at + Vector2(0, -high * (1.0 - fall * fall)), frame, Color(1, 1, 1, seen))


## Os impactos sobrevivem ao fim do domínio pelo tempo que o anfitrião manda.
func _draw_impacts() -> void:
	if _domain.intro > 0.0:
		return
	var state = _domain.inferno
	for impact: Dictionary in state.impacts:
		var frame := clampi(int((1.0 - impact.left / state.IMPACT_TIME) * 8.0), 0, 7)
		match impact.kind:
			"espada":
				_plant(self, "chuva_espada_some", impact.pos, frame)
				_plant(self, "chuva_impacto", impact.pos, frame)
			"sentenca_final":
				_plant(self, "sentenca_espada_some", impact.pos, frame)
				_plant(self, "sentenca_impacto", impact.pos, frame)
			"explosao_aliado":
				_plant(self, "explosao_aliado", impact.pos, frame)
			"cinzas_aliado":
				_stamp(self, "cinzas", impact.pos + Vector2(0, -8), frame)


## A onda da entrada já passou por este ponto.
func _reached(point: Vector2) -> bool:
	return not _shown or scene == null or scene.reached(point)


func _wall(map: VillageMap, cell: Vector2i) -> bool:
	return not map.plaza.has(cell)


## Trecho de parede de cima, sem passagem, mais perto do meio da sala.
func _find_vault(map: VillageMap) -> Vector2:
	var middle := _room.position.x + floori(_room.size.x / 2.0)
	for away in _room.size.x:
		for x: int in [middle - away, middle + away]:
			if x - 1 >= _room.position.x and x + 1 < _room.end.x \
					and [-1, 0, 1].all(func(i: int) -> bool: return _wall(map, Vector2i(x + i, _room.position.y - 1))):
				return VillageMap.center_of(Vector2i(x, _room.position.y - 1)) + Vector2(0, -8)
	return Vector2.INF


func _chains() -> Array:
	var top := _room.position.y * 16.0 - 6.0
	return [Vector2(_room.position.x * 16 + 8, top), Vector2(_room.end.x * 16 - 8, top)]


## Todas as posições são locais à sala. Nenhum sorteio no RNG do jogo.
func _ambience(map: VillageMap, frame: int) -> void:
	var area := Rect2(_room.position * 16, _room.size * 16)
	var pulse := sin(clock * 2.4)
	if mini(_room.size.x, _room.size.y) >= 4:
		var lava := _tex("lava")
		var count := clampi(floori((area.size.x + area.size.y) / 52), 2, 10)
		for i in count:
			var angle := TAU * i / count + 0.36
			var offset := area.size / 2 + (area.size / 2 - Vector2(24, 24)) * Vector2.from_angle(angle)
			offset = offset.round()
			var dest := Rect2(area.position + offset - Vector2(24, 24), Vector2(48, 48))
			if i % 2:
				dest.size.x *= -1
			floor_layer.draw_texture_rect_region(lava, dest, Rect2(i % 8 * 48, 0, 48, 48),
				Color(1, 1, 1, 0.73 + 0.19 * sin(clock * 2.4 + i)))
		var size := minf(80, minf(area.size.x, area.size.y))
		var center := origin.clamp(area.position + Vector2.ONE * size / 2, area.end - Vector2.ONE * size / 2)
		floor_layer.draw_texture_rect(_tex("pentagrama_sala"), Rect2((center - Vector2.ONE * size / 2).round(),
			Vector2.ONE * size), false, Color(1, 1, 1, 0.57 + 0.09 * pulse))
	for side in [-1, 1]:
		var x := _room.position.x - 1 if side < 0 else _room.end.x
		for y in range(_room.position.y + 1, _room.end.y, 4):
			var cell := Vector2i(x, y)
			if not _wall(map, cell) or not _wall(map, cell + Vector2i.UP):
				continue
			var at := VillageMap.center_of(cell)
			var rise := fmod(clock * 10 + y, 16)
			floor_layer.draw_circle(at + Vector2(sin(clock + y) * 3, -17 - rise), 3 + rise / 4,
				Color(0.34, 0.18, 0.24, 0.22 * (1 - rise / 16)))
			_stamp(floor_layer, "fogo_negro", at + Vector2(0, -5), (frame + y) % 8)
	for i in mini(48, _room.get_area() / 3):
		var t := fmod(clock * 0.4 + i * 0.618, 1.0)
		var spot := area.position + Vector2(fposmod(i * 53 + 3 * sin(clock + i), area.size.x),
			fposmod(i * 31 - t * 24, area.size.y))
		floor_layer.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(1, 0.26, 0.17, sin(t * PI)))


func _paint() -> void:
	if not _shown and _closing <= 0.0:
		return
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var frame := int(clock * 8.0) % 8
	var ring := _room.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var at := VillageMap.center_of(cell)
			var pick := posmod(hash(cell), 56)
			if _room.has_point(cell):
				_stamp(floor_layer, "piso", at, pick)
			elif _wall(map, cell):
				var twin := "_2" if pick % 4 == 0 else ""
				if x in [ring.position.x, ring.end.x - 1] and y % 3 == 1:
					_stamp(floor_layer, "parede_olhos", at, (int(clock * 4.0) + pick) % 8)
				elif y != ring.position.y or x == ring.position.x or x == ring.end.x - 1:
					_stamp(floor_layer, "parede_topo" + twin, at, 0)
				elif x % 3 == 1:
					_stamp(floor_layer, "parede_olhos", at, (int(clock * 5.0) + pick) % 8)
				else:
					_stamp(floor_layer, "parede_frente" + twin, at, 0)
	_ambience(map, frame)
	if _vault.is_finite():
		if _shown:
			_stamp(floor_layer, "cofre", _vault, frame)
		else:
			_stamp(floor_layer, "cofre_fecha", _vault, clampi(int((1.0 - _closing / END_TIME) * 14.0), 0, 7))
	for at: Vector2 in _chains():
		if _wall(map, VillageMap.cell_of(at)) and not _puffs.any(func(p: Dictionary) -> bool: return p.id == "correntes_rompem"):
			_stamp(floor_layer, "correntes", at, frame)
	if _shown and not RacePowers.shape(_combat.player(_domain.owner)).is_empty():
		# Claridade atrás da forma infernal, que é tão escura quanto o piso.
		floor_layer.draw_circle(origin + Vector2(0, -12), 26.0, Color(0.98, 0.38, 0.3, 0.16))
		floor_layer.draw_circle(origin + Vector2(0, -12), 18.0, Color(0.98, 0.38, 0.3, 0.12))
	if _shown and scene != null and scene.opening() and scene.radius > 6.0:
		var radius := scene.radius - 6.0
		var amount := maxi(8, int(radius / 3.0))
		for i in amount:
			var spot := origin + Vector2.from_angle(TAU * i / amount) * radius * Vector2(1, DomainScene.FLAT)
			if _room.has_point(VillageMap.cell_of(spot)):
				_stamp(floor_layer, "onda", spot, clampi(int((1.0 - _domain.intro / DomainScene.OPEN) * 8.0), 0, 7))
	if _shown:
		_paint_warnings()


func _draw() -> void:
	for puff: Dictionary in _puffs:
		_stamp(self, puff.id, puff.pos, clampi(int((1.0 - puff.left / puff.get("time", PUFF_TIME)) * 8.0), 0, 7))
	if not _shown:
		_draw_impacts()
		return
	var frame := int(clock * 10.0) % 8
	if _domain.intro > 0.0:
		return
	var state = _domain.inferno
	_stamp(self, "aura", origin + Vector2(0, -6), frame)
	for foe: Dictionary in _domain.targets(_room):
		var tall := _tall(foe.def)
		if state.bound(foe.id):
			_draw_arms(foe.pos + Vector2(0, -7), _elapsed, state.binds[foe.id], frame)
		if foe.id not in state.spent:
			_stamp(self, "brasa", foe.pos + Vector2(0, -tall - 8), frame)
	for ally: Dictionary in state.allies:
		var tall := _tall(DataRegistry.get_def("enemies", ally.type))
		_stamp(self, "marca_aliado", ally.pos + Vector2(0, -tall - 3), frame)
	for demon: Dictionary in state.demons:
		var at: Vector2 = demon.pos + Vector2(0, -8)
		# Halo claro: o demônio é negro e o piso também.
		draw_circle(at, 8.0, Color(0.98, 0.38, 0.3, 0.28))
		if demon.born > 0.0:
			_stamp(self, "demonio_nasce", at, clampi(int((1.0 - demon.born / state.DEMON_BIRTH) * 8.0), 0, 7))
			continue
		draw_set_transform(at, 0.0 if demon.dir.x >= 0.0 else PI, Vector2(1, 1 if demon.dir.x >= 0.0 else -1))
		_stamp(self, "demonio_voa", Vector2.ZERO, frame)
		draw_set_transform(Vector2.ZERO)
	for spark: Dictionary in state.sparks:
		_stamp(self, spark.kind, spark.pos + Vector2(0, -6), clampi(int((1.0 - spark.left / state.SPARK_TIME) * 8.0), 0, 7))
	_draw_slash()
	_draw_impacts()
	_draw_swords()


## Os braços surgem no segundo zero do domínio, e cada categoria se solta no seu tempo.
func _draw_arms(at: Vector2, passed: float, left: float, frame: int) -> void:
	if passed < 0.7:
		_stamp(self, "bracos_surgir", at, clampi(int(passed / 0.7 * 8.0), 0, 7))
	elif left < 0.6:
		_stamp(self, "bracos_soltar", at, clampi(int((1.0 - left / 0.6) * 8.0), 0, 7))
	else:
		_stamp(self, "bracos_segurar", at, frame)


func _draw_slash() -> void:
	var p: Dictionary = _combat.player(_domain.owner)
	if not _domain.has_sword(_domain.owner) or p.get("since_attack", 10.0) >= 0.32 or not RacePowers.shape(p).is_empty():
		return
	draw_set_transform(origin + Vector2(0, -5) + p.attack_dir * 16.0, p.attack_dir.angle())
	_stamp(self, "corte", Vector2.ZERO, clampi(int(p.since_attack / 0.32 * 8.0), 0, 7))
	draw_set_transform(Vector2.ZERO)
