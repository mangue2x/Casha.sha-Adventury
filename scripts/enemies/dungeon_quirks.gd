class_name DungeonQuirks
extends RefCounted
## Módulo 06 — a cara de cada masmorra (data/enemy_groups.json): formações da
## última onda e o truque de algumas criaturas. Só o host decide; o que a tela
## precisa mostrar vai em `mood`: "some", "laco" ou "filhote". Só nas expedições
## com dificuldade.

const HURRY := 1.5        # quem sumiu anda mais depressa
const CALM_S := 0.8       # tempo até o primeiro golpe de quem reaparece
const ROPE := 9.0         # meia largura do laço
const KINDS := ["some", "laco", "divide", "portal"]

var _module: GameModule


func _init(module: GameModule) -> void:
	_module = module


static func blank() -> Dictionary:
	return {"quirk_rest": 0.0}


## Dados da masmorra atual, ou {}.
func group() -> Dictionary:
	var dungeon := _module._map as DungeonMap
	if dungeon == null or _module.difficulty().id == "":
		return {}
	var id := dungeon.expedition if dungeon.expedition != "" else "ruinas_antigas"
	return DataRegistry.get_def("enemy_groups", id) if DataRegistry.has_def("enemy_groups", id) else {}


func of(e: Dictionary) -> Dictionary:
	return {} if e.def.get("mini", false) or e.fades > 0.0 else group().get("quirks", {}).get(e.type, {})


# --- Formações


## Sorteia uma formação que só usa quem já aparece neste andar: {name, types}, ou {}.
func formation(types: Array) -> Dictionary:
	var fits: Array = group().get("formations", []).filter(func(f: Dictionary) -> bool:
		return f.types.all(func(type: String) -> bool: return type in types))
	return {} if fits.is_empty() else fits[_module.rng.randi_range(0, fits.size() - 1)]


## Repete a formação até completar a onda, sem passar do limite de quem cura.
static func fill(types: Array, size: int, healers: int) -> Array:
	var out: Array = []
	var i := 0
	while out.size() < size:
		var type: String = types[i % types.size()]
		i += 1
		if WaveManager.role_of(type) == "apoio":
			if healers <= 0:
				continue
			healers -= 1
		out.append(type)
	return out


# --- Truques


## true quando o truque já decidiu o que a criatura faz neste passo.
func tick(e: Dictionary, foe: Dictionary, sees: bool, dt: float) -> bool:
	var q := of(e)
	if q.is_empty() or q.kind == "divide":
		return false
	e.quirk_rest = maxf(0.0, e.quirk_rest - dt)
	var S: Dictionary = _module.State
	var busy: bool = e.mood in ["some", "laco"]
	if foe.is_empty() or foe.has("decoy") or e.state not in [S.CHASE, S.POSITIONING]:
		if busy:  # atordoado ou sem alvo: perde o truque
			e.mood = ""
		return false
	if busy:
		e.mood_left -= dt
		return _rope(e, q) if e.mood == "laco" else _sneak(e, foe, dt)
	if e.quirk_rest > 0.0 or e.mood != "":
		return false
	match q.kind:
		"some":
			if e.hp <= e.max_hp * float(q.at):
				_begin(e, "some", q)
				_module.events.append({"type": "puff", "pos": e.pos})
				return true
		"portal":
			if e.hp <= e.max_hp * float(q.at):
				e.quirk_rest = float(q.rest)
				_module.events.append({"type": "puff", "pos": e.pos})
				e.pos = _module.brain.combat._blink_spot(e, float(q.jump))
				_module.events.append({"type": "puff", "pos": e.pos})
				e.cooldown = maxf(e.cooldown, CALM_S)
		"laco":
			if sees and foe.distance >= float(q.near) and foe.distance <= float(q.far) and _module._map.has_sight(e.pos, foe.pos):
				_begin(e, "laco", q)
				e.dir = e.pos.direction_to(foe.pos)  # a direção trava: dá para sair da linha
				return true
	return false


func _begin(e: Dictionary, mood: String, q: Dictionary) -> void:
	e.mood = mood
	e.mood_left = float(q.seconds)
	e.quirk_rest = float(q.rest)
	_module.brain.coordinator.release(e)


## Sumido, dá a volta pelo lado do alvo. Ainda leva dano de quem acertar.
func _sneak(e: Dictionary, foe: Dictionary, dt: float) -> bool:
	var side: Vector2 = foe.pos.direction_to(e.pos).orthogonal() * (1.0 if hash(e.id) % 2 == 0 else -1.0)
	var goal: Vector2 = foe.pos + side * 58.0
	if e.pos.distance_to(goal) > 8.0:
		_module._walk(e, _module.brain.coordinator.steer(e, e.pos.direction_to(goal)), dt * HURRY)
	if e.mood_left <= 0.0:
		e.mood = ""
		e.cooldown = maxf(e.cooldown, CALM_S)
		_module.events.append({"type": "puff", "pos": e.pos})
	return true


## O fio avisado estica e puxa o primeiro que estiver na linha. Não machuca.
func _rope(e: Dictionary, q: Dictionary) -> bool:
	if e.mood_left > 0.0:
		return true
	e.mood = ""
	e.cooldown = maxf(e.cooldown, 0.5)
	var world: GameModule = ModuleRegistry.get_module("world")
	var best := ""
	var near := INF
	for pid: String in _module._players:
		var at: Vector2 = world.actor(pid).get("position", Vector2.INF)
		if at == Vector2.INF:
			continue
		var along: float = (at - e.pos).dot(e.dir)
		if along > 0.0 and along <= float(q.far) + 6.0 and along < near \
				and absf((at - e.pos).cross(e.dir)) <= ROPE and _module.brain.combat._can_hit(pid) \
				and not world.is_dodging(pid) and _module._map.has_sight(e.pos, at):
			best = pid
			near = along
	if best != "":
		world.shove(best, -e.dir * clampf(near - 18.0, 0.0, float(q.pull)))
		_module.events.append({"type": "puff", "pos": world.actor(best).position})
	return true


## A criatura caiu: a que se divide deixa duas menores, sem prêmio.
func fell(e: Dictionary) -> void:
	var q := of(e)
	if q.get("kind", "") != "divide":
		return
	var room: Dictionary = _module.room_of(e.id)
	if room.is_empty() or not room.closed or room.cleared:
		return
	for i in int(q.parts):
		var pos: Vector2 = ModuleRegistry.get_module("world").slide(e.pos, Vector2(-12.0 if i % 2 == 0 else 12.0, 0.0))
		var small: Dictionary = _module.arrive(room, e.type, pos, e.level)
		shrink(small, roundi(e.max_hp * float(q.hp)))


## Versão menor de uma criatura: sem truque, sem perfil e sem prêmio.
func shrink(small: Dictionary, hp: int) -> void:
	small.def = small.def.duplicate(true)
	small.def.erase("profile")
	small.def.merge({"mini": true, "xp": 0}, true)
	small.max_hp = maxi(1, hp)
	small.hp = small.max_hp
	small.share = 0.0
	small.mood = "filhote"
	small.cooldown = 1.0
	_module._set_state(small, _module.State.SPAWN, EnemyBase.APPEAR_TIME)


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("enemy_groups"):
		if not DataRegistry.has_def("expeditions", def.id):
			errs.append("grupo de uma expedição inexistente: %s" % def.id)
			continue
		var trip := DataRegistry.get_def("expeditions", def.id)
		var known: Array = trip.enemies + trip.get("humanoids", [])
		if not known.is_empty():
			known += trip.get("heralds", [])
		if def.arena != "" and not RoomChallenge.MODIFIERS.has(def.arena):
			errs.append("%s com ambiente inexistente %s" % [def.id, def.arena])
		for f: Dictionary in def.formations:
			for type: String in f.types:
				if not DataRegistry.has_def("enemies", type) or (not known.is_empty() and type not in known):
					errs.append("formação %s com criatura de fora: %s" % [f.name, type])
			if f.types.all(func(type: String) -> bool: return WaveManager.role_of(type) == "apoio"):
				errs.append("formação %s só tem quem cura" % f.name)
		for type: String in def.quirks:
			if def.quirks[type].kind not in KINDS or type not in known:
				errs.append("%s com truque errado: %s" % [def.id, type])
	return errs
