extends Node
## Mede o quanto as criaturas machucam. Dois heróis jogam a mesma luta:
##   parado: vai para cima do mais próximo e bate sem parar, sem desviar de nada;
##   esperto: bate do mesmo jeito, mas sai da frente dos avisos e esquiva.
## Cada um começa com a vida cheia, no nível pedido, sem elixir nem perk,
## e bebe da fonte de cada andar quando está com meia vida.
##   godot --headless --path . res://tests/medir_perigo.tscn -- --tipo=masmorra|chefe
##     [--lugar=ruinas_fumaca] [--modo=cerveja] [--nivel=1] [--arma=punhos] [--linhagem=taroba] [--vezes=4] [--grupo=1]
## Em grupo todos jogam do mesmo jeito e ninguém levanta ninguém: é o pior caso.

const STEP := 0.05
const REACTION := 0.25     # segundos até o esperto notar um aviso
const ROOM_LIMIT := 120.0
const BOSS_LIMIT := 240.0
const REST := 8.0          # caminhada entre duas salas

var world: GameModule
var combat: GameModule
var character: GameModule
var pid := ""
var pids: Array = []
var seq := 0
var lost := 0.0            # vida perdida, em corações
var guarded := 0.0         # escudo perdido, em corações
var hits := 0
var biggest := 0.0


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	await get_tree().process_frame
	world = ModuleRegistry.get_module("world")
	combat = ModuleRegistry.get_module("combat")
	character = ModuleRegistry.get_module("character")
	var kind: String = _option("tipo", ["masmorra"])[0]
	for place: String in _option("lugar", ["ruinas_fumaca"]):
		for mode: String in _option("modo", DungeonDifficulty.ORDER):
			for level: String in _option("nivel", ["1"]):
				for weapon: String in _option("arma", ["punhos"]):
					for lineage: String in _option("linhagem", ["taroba"]):
						for smart: bool in [false, true]:
							var label := "%s %s nv%s x%d %s %s %s" % [place, mode, level, _party(), weapon, lineage, "esperto" if smart else "parado"]
							if kind == "chefe":
								_bosses(label, place, mode, int(level), weapon, lineage, smart)
							else:
								_trips(label, place, mode, int(level), weapon, lineage, smart)
	get_tree().quit()


func _option(name: String, usual: Array) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return Array(arg.get_slice("=", 1).split(","))
	return usual


func _times() -> int:
	return int(_option("vezes", ["4"])[0])


func _party() -> int:
	return int(_option("grupo", ["1"])[0])


func _send(action: String, payload := {}) -> Dictionary:
	seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, seq, payload), pid)


func _hero(place: String, mode: String, level: int, weapon: String, lineage: String, number: int) -> void:
	seq = 0
	pids = []
	for i in _party():
		pid = Ids.new_id(Ids.PREFIX_PLAYER)
		pids.append(pid)
		character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		_send("character.perform_ritual", {"name": "Zé", "lineage": lineage})
		var sheet: Dictionary = character.sheet(pid)
		while int(sheet.progression.level) < level:
			CharacterRules.grant_xp(sheet.progression, CharacterRules.xp_to_next(int(sheet.progression.level)) - int(sheet.progression.xp), 0, lineage)
		if i == 0:
			world.enter_village(pid, "ardor", 5)
		else:
			world.add_actor(pid)
		if weapon != "punhos":
			ModuleRegistry.get_module("forge").add_weapon(pid, weapon, "compra")
			_send("combat.equip", {"weapon": weapon, "slot": 0})
	pid = pids[0]
	if DataRegistry.get_def("expeditions", place).has("region"):
		world.travel_region(DataRegistry.get_def("expeditions", place).region)
	world.start_expedition(place, number, mode)
	combat.rng.seed = number
	combat.tick(0.0)
	lost = 0.0
	guarded = 0.0
	hits = 0
	biggest = 0.0


func _bye() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func _trips(label: String, place: String, mode: String, level: int, weapon: String, lineage: String, smart: bool) -> void:
	var sums := {"rooms": 0, "won": 0, "boss": 0, "lost": 0.0, "shield": 0.0, "hits": 0, "stuck": 0, "biggest": 0.0}
	var ends := PackedStringArray()
	for i in _times():
		_hero(place, mode, level, weapon, lineage, 11 + i * 17)
		var floors := int(DataRegistry.get_def("expeditions", place).get("floors", 1))
		var alive := true
		for number in range(1, floors + 1):
			if number > 1:
				world._open_floor(place, number)
				combat.tick(0.0)
			for room: Dictionary in world.map.rooms:
				if not alive or room.kind not in DungeonMap.FIGHTS:
					continue
				if room.kind == "chefe":
					sums.boss += 1
				for who: String in pids:
					world.actor(who).position = VillageMap.center_of(room.rect.get_center())
					combat.player(who).grace = 0.0
				_drink()
				var result := _fight(room, smart, ROOM_LIMIT if room.kind != "chefe" else BOSS_LIMIT)
				if result == "caiu":
					alive = false
					ends.append("%d-%s" % [number, room.kind])
				else:
					sums.rooms += 1
					if result == "tempo":
						sums.stuck += 1
						_force(room)
					var wait := REST
					while wait > 0.0:
						_tick()
						wait -= STEP
		if alive:
			sums.won += 1
			ends.append("venceu(%s)" % CharacterRules.hearts_text(int(combat.player(pid).hp)))
		sums.lost += lost
		sums.shield += guarded
		sums.hits += hits
		sums.biggest = maxf(sums.biggest, biggest)
		_bye()
	print("%s | salas %.1f | no chefe %d/%d | venceu %d/%d | vida/sala %.2f | escudo/sala %.2f | golpes/sala %.1f | maior %.1f | travou %d | %s" % [
		label, sums.rooms / float(_times()), sums.boss, _times(), sums.won, _times(), sums.lost / maxi(1, sums.rooms),
		sums.shield / maxi(1, sums.rooms), sums.hits / maxf(1.0, sums.rooms), sums.biggest, sums.stuck, ",".join(ends)])


func _bosses(label: String, place: String, mode: String, level: int, weapon: String, lineage: String, smart: bool) -> void:
	var def := DataRegistry.get_def("expeditions", place)
	for which: String in ["subboss", "boss"]:
		if str(def.get(which, "")) == "":
			continue
		var won := 0
		var time := 0.0
		var damage := 0.0
		var most := 0.0
		var left := 0.0
		for i in _times():
			_hero(place, mode, level, weapon, lineage, 11 + i * 17)
			var kind := "chefe" if which == "boss" else "subchefe"
			var floors := int(def.get("floors", 1))
			for number in range(1, floors + 1):
				if number > 1:
					world._open_floor(place, number)
					combat.tick(0.0)
				if world.map.rooms.any(func(r: Dictionary) -> bool: return r.kind == kind):
					break
			var rooms: Array = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == kind)
			if rooms.is_empty():
				_bye()
				continue
			for i_who in pids.size():
				world.actor(pids[i_who]).position = _beside(VillageMap.center_of(rooms[0].rect.get_center()), i_who)
			var spent := world.trip_time as float
			var result := _fight(rooms[0], smart, BOSS_LIMIT)
			time += world.trip_time - spent
			won += int(result == "venceu")
			damage += lost
			most = maxf(most, biggest)
			for eid: String in rooms[0].enemies:
				var e: Dictionary = combat.enemies[eid]
				if e.type == def[which] and e.fades <= 0.0:
					left += float(e.hp) / e.max_hp
			_bye()
		var n := float(_times())
		print("%s %s | venceu %d/%d | %.0f s | vida perdida %.1f | maior golpe %.1f | chefe com %d%%" % [label, def[which], won, _times(), time / n, damage / n, most, roundi(100.0 * left / n)])


## Lugar livre e à vista, a uns passos do centro da sala.
func _beside(center: Vector2, first := 0) -> Vector2:
	for i in range(first, first + 8):
		var spot := center + Vector2.from_angle(TAU * i / 8.0) * 50.0
		if world.map.is_free(VillageMap.cell_of(spot)) and world.map.has_sight(center, spot):
			return spot
	return center


## Bebe da fonte do andar, uma vez, quando a vida passa da metade para baixo.
func _drink() -> void:
	if pids.all(func(who: String) -> bool: return combat.player(who).hp > combat.player(who).max_hp / 2.0):
		return
	for f: Dictionary in world.map.features.values():
		if f.kind == "fonte" and not f.used:
			f.used = true
			for who: String in pids:
				var p: Dictionary = combat.player(who)
				if not p.down:
					p.hp = float(p.max_hp)
					p.shield = float(p.max_shield)
			return


func _force(room: Dictionary) -> void:
	for eid: String in room.enemies:
		combat.enemies[eid].state = combat.State.DEFEATED
	combat.waves.stop()
	room.cleared = true
	(world.map as DungeonMap).open_room(room)


func _fight(room: Dictionary, smart: bool, limit: float) -> String:
	var spent := 0.0
	combat.tick(0.0)
	while spent < limit:
		if pids.all(func(who: String) -> bool: return combat.player(who).down):
			return "caiu"
		if room.cleared:
			return "venceu"
		for who: String in pids:
			pid = who
			if not combat.player(who).down:
				_drive(smart)
		pid = pids[0]
		_tick()
		spent += STEP
		if fmod(spent, 20.0) < STEP and "--ver" in OS.get_cmdline_user_args():
			var foe := _closest(world.actor(pid).position)
			print("  %.0f s eu %s dir %s alvo %s %s estado %s vida %d dist %.0f vejo %s" % [spent, world.actor(pid).position, world.actor(pid).dir, foe.get("type", ""), foe.get("pos", ""),
				foe.get("state", -1), foe.get("hp", 0), world.actor(pid).position.distance_to(foe.get("pos", Vector2.ZERO)), world.map.has_sight(world.actor(pid).position, foe.get("pos", Vector2.ZERO))])
	return "tempo"


func _tick() -> void:
	world.tick(STEP)
	combat.tick(STEP)
	for f: Dictionary in combat.events:
		if f.type == "hurt" and f.player in pids:
			hits += 1
			biggest = maxf(biggest, f.amount / 2.0)
			if f.shield:
				guarded += f.amount / 2.0
			else:
				lost += f.amount / 2.0


func _drive(smart: bool) -> void:
	var p: Dictionary = combat.player(pid)
	var a: Dictionary = world.actor(pid)
	p.attacking = true
	a.run = true
	a.dir = Vector2.ZERO
	var foe := _closest(a.position)
	if smart:
		var out := _escape(a)
		if out != Vector2.ZERO:
			a.dir = out
			return
	if foe.is_empty():
		return
	var reach := float(combat.weapon(pid).range)
	var goal := minf(reach * 0.8 + combat._radius(foe), 60.0)
	if a.position.distance_to(foe.pos) <= goal and world.map.has_sight(a.position, foe.pos):
		return
	a.dir = a.position.direction_to(foe.pos)
	if not world.map.has_sight(a.position, foe.pos) and world.map is DungeonMap:
		var route: Array = (world.map as DungeonMap).route(VillageMap.cell_of(a.position), VillageMap.cell_of(foe.pos))
		if not route.is_empty():
			a.dir = a.position.direction_to(VillageMap.center_of(route[0]))


func _closest(from: Vector2) -> Dictionary:
	var best := {}
	var near := INF
	for e: Dictionary in combat.enemies.values():
		if e.state == combat.State.DEFEATED or EnemyProfiles.is_hidden(e):
			continue
		var away: float = from.distance_to(e.pos)
		if away < near:
			best = e
			near = away
	return best


## Para onde sair agora, ou zero. Só usa o que a tela mostra.
func _escape(a: Dictionary) -> Vector2:
	var here: Vector2 = a.position
	for h: Dictionary in combat.brain.combat.hazards:
		if h.damage <= 0.0 or h.kind.begins_with("runa_"):
			continue
		var gap := here.distance_to(h.pos)
		if h.kind == "onda":
			var crest := EnemyCombat.wave_radius(h)
			if gap > crest and gap - crest < 14.0 and gap < h.radius + 10.0:
				return _roll(a, here.direction_to(h.pos))
		elif gap < h.radius + 10.0 and (h.delay > 0.0 or h.kind in EnemyCombat.LASTING):
			var away: Vector2 = h.pos.direction_to(here) if gap > 1.0 else Vector2.RIGHT
			return _roll(a, away) if h.delay < 0.12 and h.delay > 0.0 else _free(here, away)
	for c: Dictionary in combat.guardian.cracks:
		if c.left > 0.0 and here.distance_to(c.pos) < 22.0:
			return _free(here, c.pos.direction_to(here) if here.distance_to(c.pos) > 1.0 else Vector2.RIGHT)
	for r: Dictionary in combat.guardian.rings:
		var gap := here.distance_to(r.pos) - float(r.radius)
		if gap > 0.0 and gap < 16.0:
			return _roll(a, here.direction_to(r.pos))
	for s: Dictionary in combat.shots:
		if s.owner == "" and s.pos.distance_to(here) < 26.0 and absf(s.vel.angle_to(s.pos.direction_to(here))) < 0.5:
			return _roll(a, s.vel.normalized().orthogonal())
	for e: Dictionary in combat.enemies.values():
		if e.state == combat.State.ATTACK and e.def.behavior in ["investida", "humanoide", "chefe"] and here.distance_to(e.pos) < 30.0 and a.dodge_cooldown <= 0.0:
			return _roll(a, e.dir.orthogonal())
		if e.state != combat.State.PREPARE or e.span - e.timer < REACTION:
			continue
		var far := _danger(e)
		var away: Vector2 = e.pos.direction_to(here)
		if here.distance_to(e.pos) > far or far <= 0.0:
			continue
		var side: Vector2 = e.dir.orthogonal() * (1.0 if e.dir.orthogonal().dot(away) >= 0.0 else -1.0)
		var line: bool = e.def.behavior in ["investida", "atirador"] or (e.def.behavior == "chefe" and e.attack != "pancada" and far > 80.0)
		if e.timer < 0.1:
			return _roll(a, side if line else away)
		return _free(here, side if line else away)
	return Vector2.ZERO


func _danger(e: Dictionary) -> float:
	match e.def.behavior:
		"perseguidor":
			return float(e.def.reach) + 14.0
		"atirador":
			return 0.0
		"investida":
			return 70.0
		"chefe":
			if e.attack == "pancada":
				return float(e.def.slam_radius) + 10.0
			var s: Dictionary = combat.bosses.skill(e, e.attack)
			return (130.0 if s.kind == "investida" else 0.0) if not s.is_empty() else (120.0 if e.attack in ["zero_um", "chifrada"] else 0.0)
	var m := EnemyBase.move(e, e.attack)
	return float(m.get("reach", 0.0)) + 12.0 if m.get("kind", "") in ["arco", "estocada"] else (80.0 if m.get("kind", "") == "investida" else 0.0)


func _roll(a: Dictionary, dir: Vector2) -> Vector2:
	dir = _free(a.position, dir)
	if a.dodge_cooldown <= 0.0:
		a.dir = dir
		_send("world.dodge")
	return dir


func _free(here: Vector2, dir: Vector2) -> Vector2:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		if world.map.has_sight(here, here + dir.rotated(turn) * 26.0):
			return dir.rotated(turn)
	return dir
