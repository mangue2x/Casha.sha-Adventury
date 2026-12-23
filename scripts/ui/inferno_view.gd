extends Node2D
## Módulo 09 — desenho do Inferno Baiano. O piso e as paredes ficam atrás dos
## atores; braços, brasas e demônios, na frente. Só lê o estado do domínio.
const ROOT := "res://assets/dominios/taroba/"
const SIDES := {"correntes": 32, "correntes_rompem": 32, "cofre": 48, "cofre_fecha": 48, "jarro_quebra": 32,
	"pose_entrada": 32, "bracos_surgir": 32, "bracos_segurar": 32, "bracos_soltar": 32, "espada_apaga": 32,
	"corte": 32, "conversao": 32, "cinzas": 32}
const END_TIME := 1.0      # a porta do cofre fecha e a sala volta ao normal
const PUFF_TIME := 0.8
const WAVE_START := 1.1    # segundos que faltam de entrada quando a espada bate no chão
const WAVE_SPEED := 230.0

var floor_layer := Node2D.new()
var clock := 0.0
var origin := Vector2.ZERO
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


func _posing() -> bool:
	return _shown and _domain.intro > 0.0 and _combat.player(_domain.owner).get("power", "") == "" \
		and ModuleRegistry.get_module("character").sheet(_domain.owner).get("identity", {}).get("lineage", "") == "taroba"


func refresh(dt: float, world: GameModule) -> void:
	var on: bool = _domain.kind(_domain.owner) == "taroba" and _domain.room.has_area()
	if not on and _shown:
		_finish()
	if on and not _shown:
		_room = _domain.room
		_vault = _find_vault(world.map)
		_jars.clear()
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
			for at: Vector2 in _chains():
				_puffs.append({"id": "correntes_rompem", "pos": at, "left": PUFF_TIME})
		_break_jars(world.map as DungeonMap)
		_last_allies = _domain.inferno.allies.duplicate(true)
	_fighting = on and _domain.clash > 0.0
	_draw_allies(dt)
	visible = on or _closing > 0.0 or not _puffs.is_empty()
	floor_layer.visible = on or _closing > 0.0
	floor_layer.modulate.a = 1.0 if on else _closing / END_TIME
	floor_layer.queue_redraw()
	queue_redraw()


## Fim normal: a porta fecha. Derrota na disputa: a espada apaga. Nos dois, os
## convertidos viram cinzas.
func _finish() -> void:
	for ally: Dictionary in _last_allies:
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
	var def := DataRegistry.get_def("enemies", type)
	var body: Node2D
	if def.behavior == EnemyBase.BEHAVIOR:
		body = EnemyAnimationController.new().setup(def.sprite)
	else:
		var s := Sprite2D.new()
		s.texture = load("res://assets/creatures/%s.png" % def.sprite)
		s.hframes = 7
		s.offset = Vector2(0, 3 - s.texture.get_height() / 2.0)
		body = s
	body.set_meta("type", type)
	body.modulate = Color(0.75, 1.05, 0.95)
	_actors.add_child(body)
	return body


func _tall(def: Dictionary) -> int:
	if def.behavior == EnemyBase.BEHAVIOR:
		return 30
	return (load("res://assets/creatures/%s.png" % def.sprite) as Texture2D).get_height()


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


## A onda da entrada já passou por este ponto.
func _reached(point: Vector2) -> bool:
	return not _shown or _domain.intro <= 0.0 or point.distance_to(origin) <= (WAVE_START - _domain.intro) * WAVE_SPEED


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


func _paint() -> void:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	var frame := int(clock * 8.0) % 8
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
				if pick % 9 == 0:
					_stamp(floor_layer, "rachadura", at, (frame + pick) % 8)
			elif _wall(map, cell):
				var twin := "_2" if pick % 4 == 0 else ""
				if y != ring.position.y or x == ring.position.x or x == ring.end.x - 1:
					_stamp(floor_layer, "parede_topo" + twin, at, 0)
				elif x % 3 == 1:
					_stamp(floor_layer, "parede_olhos", at, (int(clock * 5.0) + pick) % 8)
				else:
					_stamp(floor_layer, "parede_frente" + twin, at, 0)
	if _vault.is_finite() and _reached(_vault):
		if _shown:
			_stamp(floor_layer, "cofre", _vault, frame)
		else:
			_stamp(floor_layer, "cofre_fecha", _vault, clampi(int((1.0 - _closing / END_TIME) * 14.0), 0, 7))
	for at: Vector2 in _chains():
		if _reached(at) and not _puffs.any(func(p: Dictionary) -> bool: return p.id == "correntes_rompem"):
			_stamp(floor_layer, "correntes", at, frame)
	if _shown and not RacePowers.shape(_combat.player(_domain.owner)).is_empty():
		# Claridade atrás da forma infernal, que é tão escura quanto o piso.
		floor_layer.draw_circle(origin + Vector2(0, -12), 26.0, Color(0.98, 0.38, 0.3, 0.16))
		floor_layer.draw_circle(origin + Vector2(0, -12), 18.0, Color(0.98, 0.38, 0.3, 0.12))
	if _shown and _domain.intro > 0.0 and _domain.intro < WAVE_START:
		var radius: float = (WAVE_START - _domain.intro) * WAVE_SPEED
		var amount := maxi(8, int(radius / 3.0))
		for i in amount:
			var spot := origin + Vector2.from_angle(TAU * i / amount) * radius
			if _room.has_point(VillageMap.cell_of(spot)):
				_stamp(floor_layer, "onda", spot, clampi(int((WAVE_START - _domain.intro) / WAVE_START * 8.0), 0, 7))


func _draw() -> void:
	for puff: Dictionary in _puffs:
		_stamp(self, puff.id, puff.pos, clampi(int((1.0 - puff.left / puff.get("time", PUFF_TIME)) * 8.0), 0, 7))
	if not _shown:
		return
	var frame := int(clock * 10.0) % 8
	if _domain.intro > 0.0:
		var step := clampi(int((2.0 - _domain.intro) / 1.2 * 8.0), 0, 7)
		if _posing():
			_stamp(self, "pose_entrada", origin + Vector2(0, -10), step)
		return
	var state = _domain.inferno
	_stamp(self, "aura", origin + Vector2(0, -6), frame)
	for foe: Dictionary in _domain.targets(_room):
		var tall := _tall(foe.def)
		if foe.id in state.rooted and state.root > 0.0:
			_draw_arms(foe.pos + Vector2(0, -7), state.root, frame)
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


func _draw_arms(at: Vector2, left: float, frame: int) -> void:
	var passed: float = _domain.inferno.ROOT_TIME - left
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
