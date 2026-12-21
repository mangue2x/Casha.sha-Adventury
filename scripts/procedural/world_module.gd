extends GameModule
## Módulo 04 — Mundo procedural.
## O jogador só envia a direção desejada; o host simula o movimento em tick(),
## com colisão e esquiva. A cena lê actor() para desenhar.

const WALK_SPEED := 62.0
const RUN_SPEED := 96.0
const DODGE_SPEED := 230.0
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.8
const MAX_DT := 0.1
const MAX_STEP := 4.0        # maior avanço por checagem, para não atravessar paredes
const BODY := Vector2(5, 3)  # metade da caixa de colisão, nos pés
const TALK_RANGE := 30.0
const SAFE_CHECKPOINT := "vila"

var map: VillageMap = null
var _actors: Dictionary = {}


func _init() -> void:
	id = "world"
	agent = 4
	title = "Mundo procedural"
	version = "0.2.0"
	status = Status.WIP
	dependencies = ["core", "character"]


func setup() -> void:
	GameSession.register_handler("world.input", _on_input)
	GameSession.register_handler("world.dodge", _on_dodge)


func enter_village(player_id: String, region_id: String, world_seed: int) -> void:
	map = VillageMap.generate(region_id, world_seed)
	_actors.clear()
	add_actor(player_id)
	EventBus.region_entered.emit(player_id, region_id)


## Coloca o jogador no último ponto salvo da vila, ou na entrada.
func add_actor(player_id: String) -> void:
	var sheet: Dictionary = _character().sheet(player_id)
	var pos := VillageMap.center_of(VillageMap.SPAWN_CELL)
	var saved: Dictionary = sheet.get("location", {})
	if saved.get("region_id", "") == map.region_id and saved.get("checkpoint_id", "") == SAFE_CHECKPOINT:
		var point := Vector2(float(saved.position[0]), float(saved.position[1]))
		if point.is_finite() and _fits(point):
			pos = point
	var agility := int(sheet.get("progression", {}).get("attributes", {}).get("agi", 0))
	_actors[player_id] = {
		"position": pos, "dir": Vector2.ZERO, "run": false, "facing": "down",
		"dodge_dir": Vector2.ZERO, "dodge_left": 0.0, "dodge_cooldown": 0.0,
		"speed_factor": 1.0 + mini(agility, 50) / 100.0,
	}


func leave() -> void:
	store_locations()
	_actors.clear()
	map = null


## Estado do jogador no mundo. A interface só lê.
func actor(player_id: String) -> Dictionary:
	return _actors.get(player_id, {})


## Copia a posição atual para as fichas antes de salvar.
func store_locations() -> void:
	if map == null:
		return
	for pid: String in _actors:
		var sheet: Dictionary = _character().sheet(pid)
		if not sheet.is_empty():
			var p: Vector2 = _actors[pid].position
			sheet.location = {"region_id": map.region_id, "position": [p.x, p.y], "checkpoint_id": SAFE_CHECKPOINT}


func tick(delta: float) -> void:
	if map == null or not GameSession.is_authority():
		return
	var dt := clampf(delta, 0.0, MAX_DT)
	for a: Dictionary in _actors.values():
		a.dodge_cooldown = maxf(0.0, a.dodge_cooldown - dt)
		var walk := dt
		if a.dodge_left > 0.0:
			var dodge := minf(dt, a.dodge_left)
			a.dodge_left -= dodge
			walk = dt - dodge
			_move(a, a.dodge_dir * DODGE_SPEED * dodge)
		if walk > 0.0 and a.dir != Vector2.ZERO:
			var speed := RUN_SPEED if a.run else WALK_SPEED
			_move(a, a.dir * speed * a.speed_factor * walk)


func is_near_npc(player_id: String, npc_id: String) -> bool:
	return VillageMap.NPC_CELLS.has(npc_id) and _is_near(player_id, VillageMap.NPC_CELLS[npc_id])


func is_near_portal(player_id: String) -> bool:
	return _is_near(player_id, VillageMap.PORTAL_CELL)


func _is_near(player_id: String, cell: Vector2i) -> bool:
	if map == null or not _actors.has(player_id):
		return false
	var pos: Vector2 = _actors[player_id].position
	return pos.distance_to(VillageMap.center_of(cell)) <= TALK_RANGE


func _on_input(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var raw: Variant = intent.payload.get("dir")
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() != 2 \
			or typeof(raw[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(raw[1]) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_dir")
	var dir := Vector2(raw[0], raw[1])
	if not dir.is_finite() or dir.length() > 1.01:
		return Intent.fail("dir_too_long")
	var run: Variant = intent.payload.get("run", false)
	var a: Dictionary = _actors[intent.player_id]
	a.dir = dir
	a.run = typeof(run) == TYPE_BOOL and run
	a.facing = CharacterSpriteBuilder.direction_from_vector(dir, a.facing)
	return Intent.ok()


func _on_dodge(intent: Dictionary) -> Dictionary:
	if not _actors.has(intent.player_id):
		return Intent.fail("not_in_world")
	var a: Dictionary = _actors[intent.player_id]
	if a.dodge_cooldown > 0.0:
		return Intent.fail("cooldown")
	var ahead: Vector2 = {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}[a.facing]
	a.dodge_dir = a.dir.normalized() if a.dir != Vector2.ZERO else ahead
	a.dodge_left = DODGE_TIME
	a.dodge_cooldown = DODGE_COOLDOWN
	return Intent.ok()


## Anda um eixo por vez, para deslizar ao longo das paredes.
func _move(a: Dictionary, motion: Vector2) -> void:
	var steps := maxi(1, ceili(motion.length() / MAX_STEP))
	var part := motion / steps
	for i in steps:
		var x: Vector2 = a.position + Vector2(part.x, 0)
		if _fits(x):
			a.position = x
		var y: Vector2 = a.position + Vector2(0, part.y)
		if _fits(y):
			a.position = y


func _fits(point: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not map.is_free(VillageMap.cell_of(point + corner * BODY)):
			return false
	return true


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
