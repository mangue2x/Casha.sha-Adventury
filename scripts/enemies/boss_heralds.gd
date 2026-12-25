class_name BossHeralds
extends RefCounted
## Módulo 06 — os mobs que anunciam os chefes. Cada um faz, em miniatura, um golpe
## que o chefe da masmorra tem, e o último de cada grupo entrega a fraqueza dele:
## quando cai, deixa o elemento no chão, e quem pisa bate com ele por alguns
## segundos. Fichas em data/enemies.json (`herald`, `leaves` e `wall_stun`) e
## lugares em data/expeditions.json (`heralds` e `omen`). Só o host decide.

const KINDS := ["deixar", "nuvens", "clones", "salto", "chicote", "quebra", "chuva", "invocar", "rajada", "feixe", "onda", "anel"]
const CAST := "arauto"       # valor de `attack` enquanto prepara o golpe próprio
const LEAVES_S := 12.0       # tempo do elemento no chão
const LEAVES_REACH := 11.0
const LENT_S := 15.0         # tempo do elemento na arma de quem pisou
const CLOUDS_MAX := 8        # fumaças no chão ao mesmo tempo
const LEAVES_KIND := "sobra"
const SPOT_KINDS := ["vulto", "garra"]  # onde vai aparecer quem sumiu

## Onda antes do chefe, nas masmorras de uma sala só: {room, def}, ou {}.
var escort := {}

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


func reset() -> void:
	escort = {}


# --- Lugar deles na masmorra


## Quem anuncia o chefe nesta sala. O primeiro andar mostra só dois, e o da
## fraqueza aparece perto do fim.
static func types(dungeon: DungeonMap, room: Dictionary) -> Array:
	var def := DataRegistry.get_def("expeditions", dungeon.expedition if dungeon.expedition != "" else "ruinas_antigas")
	if not def.has("heralds"):
		return []
	var floors := int(def.floors)
	var out: Array = def.heralds.slice(0, 2) if floors > 1 and dungeon.floor_number == 1 else def.heralds.duplicate()
	var deepest := 0
	for other: Dictionary in dungeon.rooms:
		deepest = maxi(deepest, int(other.depth))
	if dungeon.floor_number >= floors and (floors > 1 or int(room.depth) * 2 >= deepest):
		out.append(def.omen)
	return out


## Numa arena, um de cada chega antes do dono da casa. true se vieram.
func open_escort(room: Dictionary, def: Dictionary, level: int) -> bool:
	if not def.get("arena", false) or not def.has("heralds") or room.kind != "chefe":
		return false
	for type: String in def.heralds + [def.omen]:
		var e: Dictionary = _module.arrive(room, type, _module._spot_in(room), level)
		_module._set_state(e, _module.State.SPAWN, EnemyBase.APPEAR_TIME)
	escort = {"room": room, "def": def}
	return true


func holds(room: Dictionary) -> bool:
	return not escort.is_empty() and is_same(escort.room, room)


## O chefe entra quando o último da onda cai.
func tick() -> void:
	if escort.is_empty() or not escort.room.enemies.all(func(eid: String) -> bool: return _module.enemies[eid].state == _module.State.DEFEATED):
		return
	var due := escort
	reset()
	_module.call_boss(due.room, due.def)
	var boss: Dictionary = _module.enemies[due.room.enemies[-1]]
	boss.cooldown = maxf(boss.cooldown, _module.ROOM_GRACE)


# --- Golpes


## Escolhe, no começo do aviso, entre o golpe próprio e o comum.
func prepare(e: Dictionary) -> void:
	if not e.def.has("herald"):
		return
	e.attack = ""
	if _able(e):
		e.attack = "zero_um" if e.def.herald.kind == "feixe" else CAST


## Cópias só dão o golpe comum, e ninguém enche a sala.
func _able(e: Dictionary) -> bool:
	if e.fades > 0.0 or e.def.get("mini", false):
		return false
	var s: Dictionary = e.def.herald
	match s.kind:
		"clones":
			return _module.bosses.copies(e) == 0
		"invocar":
			return _released(e) < int(s.limit)
		"nuvens":
			return _clouds() == 0
		"deixar":
			return _clouds() < CLOUDS_MAX
	return true


## Solta o golpe próprio. false: vale o golpe comum da criatura.
func perform(e: Dictionary, foe: Dictionary) -> bool:
	if not e.def.has("herald") or e.attack not in [CAST, "zero_um"]:
		return false
	var s: Dictionary = e.def.herald
	var bosses: BossDifficultyController = _module.bosses
	var target: Vector2 = foe.pos
	var damage: float = _module._enemy_damage(e) * float(s.get("mult", 1.0))
	var delay := bosses._warning(float(s.get("delay", 0.0)))
	match s.kind:
		"deixar":
			bosses._leave(e, s, s.hazard, target, delay, float(s.seconds), damage)
			if s.get("shot", false):
				_module._enemy_shot(e, e.dir, float(s.mult))
		"nuvens":
			for spot: Vector2 in _around_corner(e, float(s.radius)):
				bosses._leave(e, s, "nuvem", spot, delay, float(s.seconds), damage)
		"clones":
			bosses._split(e, s, target)
		"salto":
			_hide(e, s, target, delay, damage)
		"chicote":
			bosses._row(e, s, e.dir, ceili(float(s.reach) / (float(s.radius) * 1.7)), float(s.radius) * 1.7, delay, 0.02, damage)
		"quebra":
			bosses._row(e, s, e.dir, int(s.count), float(s.step), delay, float(s.gap), damage)
		"chuva":
			for i in int(s.count):
				var spot: Vector2 = target if i == 0 else bosses._around(target, float(s.spread))
				bosses._leave(e, s, "banana", spot, delay + i * float(s.gap), 0.25, damage)
		"invocar":
			var pos: Vector2 = _world().slide(e.pos, e.dir * 22.0)
			var small: Dictionary = _module.enemies[_module.spawn_enemy(s.type, pos, e.level)]
			_module.quirks.shrink(small, roundi(small.max_hp * float(s.hp)))
			small["from"] = e.id
			_module.join_room(small.id, e.id)
			_module.events.append({"type": "puff", "pos": pos})
		"rajada":
			for i in int(s.shots):
				var angle := deg_to_rad(float(s.fan)) * (float(i) / (int(s.shots) - 1) - 0.5)
				_module._enemy_shot(e, e.dir.rotated(angle), float(s.mult))
		"feixe":
			e.struck = []
			_module._set_state(e, _module.State.ATTACK, float(e.def.beam.time))
		"onda":
			_module.brain.combat.hazards.append(_module.brain.combat._hazard("onda", e.pos, float(s.radius), 0.0,
				float(s.radius) / EnemyCombat.WAVE_SPEED, damage, e))
			_module.events.append({"type": "slam", "pos": e.pos, "radius": 16.0, "element": e.def.element})
		"anel":
			_module.guardian.ring(e, float(s.wide), float(s.radius), damage)
	return true


## Some do lugar e avisa no chão onde vai aparecer: ao lado do alvo ou, com
## `under`, bem embaixo dele.
func _hide(e: Dictionary, s: Dictionary, target: Vector2, delay: float, damage: float) -> void:
	e.spot = target
	if not s.get("under", false):
		e.spot = _world().slide(target, target.direction_to(e.pos).rotated(_module.rng.randf_range(-1.2, 1.2)) * float(s.side))
	e.mood = "some"
	var mark: Dictionary = _module.brain.combat._hazard("garra" if s.get("under", false) else "vulto", e.spot, float(s.radius), delay, 0.25, damage, e)
	mark["owner"] = e.id
	_module.brain.combat.hazards.append(mark)
	_module.events.append({"type": "puff", "pos": e.pos})
	_module._set_state(e, _module.State.ATTACK, delay)


## Fim do golpe de quem sumiu: aparece na marca. Quem foi atordoado antes perde o
## golpe, e a marca some junto.
func settle(e: Dictionary) -> void:
	if e.mood != "some" or e.def.get("herald", {}).get("kind", "") != "salto":
		return
	if e.state == _module.State.ATTACK:
		if e.timer > 0.0:
			return
		e.pos = e.spot
		_module.events.append({"type": "puff", "pos": e.pos})
	else:
		_forget_mark(e)
	e.mood = ""


func _forget_mark(e: Dictionary) -> void:
	_module.brain.combat.hazards = _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool:
		return h.kind not in SPOT_KINDS or h.get("owner", "") != e.id)


## Bateu na parede no meio da corrida: fica tonto.
func hit_wall(e: Dictionary, moved: float, step: float) -> void:
	if not e.def.has("wall_stun") or e.held > 0.0 or step <= 0.0 or moved >= step * 0.3:
		return
	_module.events.append({"type": "slam", "pos": e.pos, "amount": 0, "crit": false, "element": e.def.element, "radius": 14.0})
	_module._set_state(e, _module.State.STUNNED, float(e.def.wall_stun))


## Fumaças para encher a sala, menos em volta de um canto sorteado.
func _around_corner(e: Dictionary, radius: float) -> Array:
	var room: Dictionary = _module.room_of(e.id)
	var inner: Rect2i = room.rect.grow(-1) if not room.is_empty() else Rect2i(VillageMap.cell_of(e.pos) - Vector2i(5, 4), Vector2i(11, 9))
	var from := VillageMap.center_of(inner.position)
	var size := VillageMap.center_of(inner.end - Vector2i.ONE) - from
	var clean := Vector2i(_module.rng.randi_range(0, 1) * 2, _module.rng.randi_range(0, 1))
	var out: Array = []
	for y in 2:
		for x in 3:
			var spot := from + size * Vector2((x + 0.5) / 3.0, (y + 0.5) / 2.0)
			if Vector2i(x, y) != clean and _world().map.is_free(VillageMap.cell_of(spot)):
				out.append(spot)
	return out


func _clouds() -> int:
	return _module.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind in EnemyCombat.LASTING).size()


## Quantas criaturas esta já soltou da caixa, vivas ou não.
func _released(e: Dictionary) -> int:
	return _module.enemies.values().filter(func(o: Dictionary) -> bool: return o.get("from", "") == e.id).size()


# --- Queda e fraqueza


## Caiu: os clones somem junto, e o da fraqueza deixa o elemento no chão.
func fell(e: Dictionary) -> void:
	_forget_mark(e)
	if e.def.get("herald", {}).get("kind", "") == "clones":
		for other: Dictionary in _module.enemies.values():
			if other.type == e.type and other.fades > 0.0 and other.state != _module.State.DEFEATED:
				_module.elites.vanish(other)
	if not e.def.has("leaves") or _module.training.on():
		return
	var left: Dictionary = _module.brain.combat._hazard(LEAVES_KIND, e.pos, LEAVES_REACH, 0.0, LEAVES_S, 0.0, e)
	left.element = e.def.leaves
	_module.brain.combat.hazards.append(left)
	_module.notice(e.pos, "Deixou %s no chão!" % _name(e.def.leaves))


## Quem pisa no que ficou no chão leva o elemento na arma. Fica lá para o grupo todo.
func lend(h: Dictionary) -> void:
	for pid: String in _module._players:
		var p: Dictionary = _module.player(pid)
		if p.down or not _module.touches(pid, h.pos, h.radius):
			continue
		if p.lent != h.element:
			_module.notice(_world().actor(pid).position, "Bate com %s!" % _name(h.element))
		p.lent = h.element
		p.lent_left = LENT_S


static func tick_player(p: Dictionary, dt: float) -> void:
	p.lent_left = maxf(0.0, p.lent_left - dt)
	if p.lent_left <= 0.0:
		p.lent = ""


static func blank_player() -> Dictionary:
	return {"lent": "", "lent_left": 0.0}


static func _name(element: String) -> String:
	return str(DataRegistry.get_def("elements", element).name).to_lower()


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("enemies"):
		if def.has("herald"):
			if def.herald.kind not in KINDS:
				errs.append("%s com golpe desconhecido" % def.id)
			if def.behavior != "atirador" or not def.has("shot_speed"):
				errs.append("%s sem golpe comum para as cópias" % def.id)
			if (def.herald.kind == "feixe") != def.has("beam"):
				errs.append("%s com feixe incompleto" % def.id)
		if def.has("leaves") and not DataRegistry.has_def("elements", def.leaves):
			errs.append("%s deixa um elemento que não existe" % def.id)
	for trip in DataRegistry.list_defs("expeditions"):
		if not trip.has("heralds"):
			continue
		for type: String in trip.heralds + [trip.omen]:
			if not DataRegistry.has_def("enemies", type):
				errs.append("%s anunciado por %s, que não existe" % [trip.id, type])
		if DataRegistry.get_def("enemies", trip.omen).get("leaves", "") != DataRegistry.get_def("enemies", trip.boss).weakness:
			errs.append("%s: %s não entrega a fraqueza do chefe" % [trip.id, trip.omen])
	return errs
