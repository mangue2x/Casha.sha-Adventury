extends GameModule
## Módulo 06 — Combate e inimigos.
## Tudo roda no host, em tick(): ataques pedidos, projéteis e a máquina de
## estados das criaturas. A cena lê player(), enemies, shots e events.

const SynIce := preload("res://scripts/combat/syn_ice.gd")

enum State { IDLE, PATROL, DETECT, CHASE, PREPARE, ATTACK, RETREAT, STUNNED, DEFEATED,
	RECOVERY, POSITIONING, INVESTIGATE, BLOCK, DODGE, SUPPORT, SPAWN}

## Criaturas mais longe que isto de todos os jogadores não vão para a rede.
const NET_DISTANCE := 320.0
const MAX_DT := 0.1
const COMBO_TIME := 1.2
const AIM_HOLD := 1.5  # a mira fica no alvo este tempo depois do último tiro
const TAP_TIME := 0.15          # um toque rápido espera este tempo pela arma
const SHOT_STEP := 6.0          # avanço máximo do projétil por checagem
const PLAYER_RADIUS := 7.0
const ENEMY_RADIUS := 8.0
const ACTIVE_DISTANCE := 300.0  # criaturas mais longe que isso não são processadas
const ROOM_SIGHT := 660.0       # visão mínima nas masmorras, para a sala inteira acordar
const DETOUR_TIME := 0.6        # por quanto tempo segue o caminho em volta das caixas
const LEASH := 200.0            # distância máxima de casa durante a perseguição
const DETECT_TIME := 0.35
const ATTACK_ANIM := 0.3
const ROOM_GRACE := 1.0          # espera do primeiro golpe depois que a sala fecha
const SHOT_HOLD := 0.3           # um tiro que nasce em cima de alguém espera antes de sair
const RECOVERY_TIME := 0.3      # depois do golpe, a criatura fica aberta
const CERTAIN := 1000.0  # dano acima disso é queda certa, sem o limite por golpe
const SNARE_PCT := -45.0        # lentidão de quem foi preso por raízes
const ELITE_LEVELS := 3         # níveis a mais do elite de uma expedição
const INSTINCT_TIME := 4.0
const INSTINCT_MAX := 3
const WEAPON_RARITIES := ["rara", "incomum", "comum"]  # da mais difícil para a mais fácil
const SPREAD_SPEED := 40.0       # criaturas encostadas se afastam nesta velocidade
const MAX_COST := 10             # Alcoolismo que uma arma pode gastar por ataque
## Sem Alcoolismo para atacar, a arma vira porrete: fraca, mas ninguém trava.
const BUTT := {"kind": "corpo", "damage": 1, "cost": 0, "strength": 0, "range": 26, "interval": 0.8,
	"arc": 90, "knockback": 6, "crit_stun": 0, "element": "", "ring": false, "slow": 0, "hold": 0, "pull": 0,
	"burn_pct": 0, "chain": 0, "splash": {}, "heal_every": 0, "shield_every": 0, "kill_shield": 0, "weak_pct": 0}

var enemies: Dictionary = {}  # entity_id -> estado
var shots: Array = []
## Fatos do último tick, para efeitos visuais: {type, pos, amount, crit, element}.
var events: Array = []
var rng := RandomNumberGenerator.new()

var _players: Dictionary = {}
var _away: Dictionary = {}  # quem caiu da conexão nesta expedição: o estado espera a volta
var _impacts: Array = []  # explosões de poção à espera do próximo tick
var _map: VillageMap = null
var _powers := RacePowers.new(self)
var blessings := Blessings.new(self)
var perks := PerkEffects.new(self)
var specs := Specs.new(self)
var skills := WeaponSkills.new(self)
var fists := Fists.new(self)
var classes := CombatClasses.new(self)
var paths := ClassPaths.new(self)
var tricks := WeaponTricks.new(self)
var moves := WeaponMoves.new(self)
var brain := EnemyStateMachine.new(self)
var run := DungeonRun.new(self)
var chronicle := AdventurerLog.new(self)
var training := Training.new(self)
var dev: RefCounted = null  # comandos do painel de teste; null na versão pública
var profiles := EnemyProfiles.new(self)
var quirks := DungeonQuirks.new(self)
var heralds := BossHeralds.new(self)
var downed := DownedSystem.new(self)
var elites := EliteModifier.new(self)
var bosses := BossDifficultyController.new(self)
var king := ReiJokenpo.new(self)
var court := MaosDaCorte.new(self, king)
var friend := Entrosa.new(self)
var commander := Olorff.new(self)
var seen_theft := false   # o roubo da revanche só passa inteiro uma vez
var ailments := Ailments.new(self)
var challenge := RoomChallenge.new(self)
var goals := RoomGoals.new(self)
var waves := WaveManager.new(self)
var director := CombatDirector.new(self)
var finds := DungeonFinds.new(self)
var crates := Crates.new(self)
var domain := preload("res://scripts/combat/scrap_domain.gd").new(self)
var missiles := preload("res://scripts/combat/scrap_missiles.gd").new(self)
var jokenpo := Jokenpo.new(self)
var guardian := preload("res://scripts/combat/guardian.gd").new(self)


func _init() -> void:
	id = "combat"
	agent = 6
	title = "Combate e inimigos"
	version = "0.60.0"
	status = Status.WIP
	dependencies = ["core", "character", "alchemy", "world", "forge"]


func setup() -> void:
	rng.randomize()
	GameSession.register_handler("combat.swap", _on_swap)
	GameSession.register_handler("combat.equip", _on_equip)
	GameSession.register_handler("combat.put_away", _on_put_away)
	GameSession.register_handler("combat.target", _on_target)
	GameSession.register_handler("combat.recover", _on_recover)
	GameSession.register_handler("combat.use", _on_use)
	GameSession.register_handler("combat.help", func(intent: Dictionary) -> Dictionary:
		return downed.hold(intent.player_id, intent.payload.get("hold") == true))
	GameSession.register_handler("combat.signal", func(intent: Dictionary) -> Dictionary:
		return downed.send_signal(intent.player_id, str(intent.payload.get("kind", ""))))
	GameSession.register_handler("combat.watch", func(intent: Dictionary) -> Dictionary:
		return downed.watch_next(intent.player_id))
	GameSession.register_handler("combat.choose", func(intent: Dictionary) -> Dictionary:
		return blessings.vote(intent.player_id, intent.payload.get("option")))
	GameSession.register_handler("combat.swap_offer", func(intent: Dictionary) -> Dictionary:
		return blessings.swap(intent.player_id, intent.payload.get("price")))
	GameSession.register_handler("combat.domain", domain.request)
	GameSession.register_handler("combat.power", func(intent: Dictionary) -> Dictionary:
		if domain.locked(intent.player_id):
			return Intent.fail("fatigue")
		var used := _busy_hands(intent, domain.plague.press if domain.infested(intent.player_id) else _powers.use)
		if (used.ok or used.get("error", "") in ["active", "cooldown"]) and domain.office.call_intern(intent.player_id) and not used.ok:
			return Intent.ok({"player_id": intent.player_id})
		if used.ok and used.changes.has("power") and training.on():
			training.stage.special_used()
		if used.ok and used.changes.has("power") and not training.on():
			ModuleRegistry.get_module("quests").power_used(intent.player_id)
		return used)
	GameSession.register_handler("combat.pick_power", func(intent: Dictionary) -> Dictionary:
		return _powers.upgrades.choose(intent.player_id, intent.payload.get("option")))
	GameSession.register_handler("combat.technique", func(intent: Dictionary) -> Dictionary:
		return Intent.fail("fatigue") if domain.locked(intent.player_id) else _busy_hands(intent, specs.use, true))
	GameSession.register_handler("combat.attack", _on_attack_input)
	GameSession.register_handler("combat.charge", moves.on_charge)
	GameSession.register_handler("combat.weapon_skill", func(intent: Dictionary) -> Dictionary:
		return Intent.fail("fatigue") if domain.locked(intent.player_id) else _busy_hands(intent, skills.use, true))
	GameSession.register_handler("combat.learn_spec", func(intent: Dictionary) -> Dictionary:
		return specs.learn(intent.player_id, str(intent.payload.get("id", ""))))
	GameSession.register_handler("combat.equip_spec", func(intent: Dictionary) -> Dictionary:
		return specs.equip(intent.player_id, str(intent.payload.get("id", "")), intent.payload.get("slot")))
	GameSession.register_handler("combat.set_class", func(intent: Dictionary) -> Dictionary:
		return classes.choose(intent.player_id, str(intent.payload.get("id", ""))))
	GameSession.register_handler("combat.train_fists", func(intent: Dictionary) -> Dictionary: return fists.train(intent.player_id))
	paths.setup()
	chronicle.setup()
	training.setup()
	dev = DevGate.session(self)
	if dev != null:
		dev.setup()
	EventBus.player_leveled_up.connect(_on_level_up)
	EventBus.expedition_completed.connect(func(pid: String, _expedition: String) -> void: fists.on_expedition(pid))


## Estado de combate do jogador (somente leitura para a interface).
func player(player_id: String) -> Dictionary:
	return _players.get(player_id, {})


## As duas armas equipadas, por instance_id, e qual está na mão:
## {weapons: [a, b], active: 0}.
func loadout(player_id: String) -> Dictionary:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty():
		return {}
	_forge().prepare(sheet)
	return sheet.equipment


## Instância da arma na mão, como está guardada na ficha.
func held(player_id: String) -> Dictionary:
	var l := loadout(player_id)
	return {} if l.is_empty() else _forge().find(player_id, l.weapons[int(l.active)])


## Arma na mão com o que muda nela por quem a usa: domínio dos punhos e classe.
func weapon(player_id: String) -> Dictionary:
	var owned: Dictionary = _forge().find(player_id, "punhos") if friend.borrows(player_id) else held(player_id)
	if owned.is_empty():
		return {}
	var w: Dictionary = _forge().stats(owned)
	if domain.has_sword(player_id):
		w = domain.inferno.sword(w)
	elif RacePowers.has_sword(player(player_id)):
		w = domain.inferno.hexu_sword(w)
	if w.id == "punhos":
		w = w.merged(fists.traits(player_id), true)
	w = jokenpo.weapon(player_id, tricks.wake(player_id, w))
	return paths.shape(player_id, classes.shape(player_id, w))


## A espada do Hexu está cobrindo a arma da mão, no domínio ou no especial?
func has_sword(player_id: String) -> bool:
	return domain.has_sword(player_id) or RacePowers.has_sword(player(player_id))


## Arma do próximo golpe: a da mão ou, sem Alcoolismo, a coronhada.
func _striking_weapon(pid: String) -> Dictionary:
	var w := weapon(pid)
	var farther := specs.mod(pid, "range_pct")
	if farther > 0.0 and w.kind == "projetil":
		w = w.merged({"range": float(w.range) * (1.0 + farther / 100.0)}, true)
	if float(w.cost) > _players[pid].alcoholism and not domain.active(pid):
		w = w.merged(BUTT, true)
	var longer := perks.range_mult(pid, w)
	return w if longer == 1.0 else w.merged({"range": float(w.range) * longer}, true)


func tick(delta: float) -> void:
	events.clear()
	moves.tell()
	var world := _world()
	if world.map == null or not GameSession.is_authority():
		if _map != null and GameSession.is_authority():
			_end_expedition()  # fechou o jogo ou voltou ao salão
			training.end()
		_map = null
		return
	if training.stage.over:
		training.stage.leave()
	if world.map != _map:
		_enter_map(world.map)
	var dt := clampf(delta, 0.0, MAX_DT)
	for pid: String in _players.keys():
		if world.actor(pid).is_empty():
			domain.player_left(pid)  # a ficha fica, para a volta não apagar a fadiga
			_away[pid] = _players[pid]
			downed.leave(pid)
			_players.erase(pid)  # saiu da sala
	for pid: String in world.player_ids():
		if not _players.has(pid):
			_players[pid] = _new_player(pid)
			domain.bind_player(pid)
			_come_back(pid)
			downed.back(pid)
	if training.on():
		for pid: String in _players:
			training.keep(pid)  # também quem chegou no meio
	chronicle.tick(dt)
	if _map is DungeonMap:
		domain.simulate(dt)
		if domain.frozen():
			return
		missiles.tick(dt)
	_powers.advance(dt)
	for pid: String in world.player_ids():
		_tick_player(pid, dt)
	_powers.upgrades.tick(dt)
	for impact: Dictionary in _impacts:
		_resolve_impact(impact)
	_impacts.clear()
	for e: Dictionary in enemies.values():
		_tick_enemy(e, dt)
	guardian.tick(dt)
	_spread_enemies(dt)
	specs.tick_turrets(dt)
	paths.tick(dt)
	skills.tick_zones(dt)
	elites.tick(dt)
	brain.combat.tick(dt)
	tricks.tick(dt)
	_tick_shots(dt)
	perks.tick(dt)
	director.tick(dt)
	waves.tick(dt)
	challenge.tick(dt)
	goals.tick(dt)
	if training.on():
		training.tick(dt)
	heralds.tick()
	_tick_rooms()
	blessings.tick(dt)
	downed.tick(dt)


func _enter_map(map: VillageMap) -> void:
	if not Training.is_field(map):
		training.end()
	var onward := map is DungeonMap and (map as DungeonMap).follows(_map)
	_map = map
	enemies.clear()
	shots.clear()
	brain.combat.hazards.clear()
	challenge.reset()
	goals.reset()
	waves.reset()
	heralds.reset()
	director.reset()
	_impacts.clear()
	specs.reset()
	paths.reset()
	skills.reset()
	tricks.reset()
	guardian.reset()
	missiles.reset()
	_powers.upgrades.reset()
	if onward:
		domain.stop()
		_keep_players()
		chronicle.floor_reached((map as DungeonMap).floor_number)
	else:
		_players.clear()
		_away.clear()
		_powers.reset()
		run.reset()
		downed.reset()
		_end_expedition()
		if map is DungeonMap:
			chronicle.trip_began(map)
	var types: Array = IslandMap.trail_of(map.region_id).enemies if map is IslandMap and map.area == "arredores" else _types_for(map.area)
	for i in map.enemy_cells.size():
		var cell: Vector2i = map.enemy_cells[i]
		spawn_enemy(types[i % types.size()], VillageMap.center_of(cell), map.level_at(cell))
	finds.enter(map)
	if Training.is_field(map):
		training.enter()
	ModuleRegistry.get_module("quests").wake_foes()


## Todos os bônus temporários acabam aqui.
func _end_expedition() -> void:
	chronicle.trip_ended()
	domain.reset_trip()
	perks.reset()
	blessings.reset()


## De um andar para o outro ficam vida, escudo, recargas e bênçãos; só se perde
## o que apontava para o mapa antigo.
func _keep_players() -> void:
	perks.leave_floor()
	for pid: String in _players:
		_players[pid].merge({"target": "", "aim": "", "attack_left": 0.0, "combo": 0, "step": 0, "charge": -1.0, "helping": false, "help_time": 0.0, "helped": "", "robbed": 0,
			"zone": _world().actor(pid).get("position", Vector2.ZERO)}, true)


## Criatura com `bursts`, {tipo: quantidade}: ao cair, solta estas em volta.
func _burst(e: Dictionary) -> void:
	var i := 0
	for type: String in e.def.get("bursts", {}):
		for n in int(e.def.bursts[type]):
			var spot: Vector2 = e.pos + Vector2.from_angle(i * TAU / 3.0) * 20.0
			i += 1
			spawn_enemy(type, spot if _map.is_free(VillageMap.cell_of(spot)) else e.pos, int(e.level))


## Quem volta para a mesma expedição volta como saiu, sem vida nem escudo novos, e
## ao lado do grupo quando a luta já fechou a sala.
func _come_back(pid: String) -> void:
	if not _away.has(pid):
		return
	var before: Dictionary = _away[pid]
	_away.erase(pid)
	if not _map is DungeonMap:
		return
	var p: Dictionary = _players[pid]
	for key: String in ["down", "down_time", "alcoholism", "power_rest", "tech_rest", "skill_rest", "kills", "robbed"]:
		if before.has(key):
			p[key] = before[key]
	p.hp = minf(before.hp, p.max_hp)
	p.shield = minf(before.shield, p.max_shield)
	if p.down:
		_world().set_frozen(pid, true)
	for room in (_map as DungeonMap).rooms:
		if room.closed:
			for other: String in _players:
				var at: Vector2 = _world().actor(other).position
				if other != pid and room.rect.has_point(VillageMap.cell_of(at)):
					_world().place(pid, at)
					return


func spawn_enemy(type: String, pos: Vector2, level := 1, rank := "") -> String:
	var mode := difficulty()
	var def := mode.tune(DataRegistry.get_def("enemies", type))
	var party := waves.party() if mode.id != "" else 1
	rank = DungeonScaling.rank_of(def, rank)
	if mode.id != "" and (party > 1 or not waves.now.is_empty()):
		def = def.duplicate(true)
		def.damage = float(def.damage) * DungeonScaling.damage(rank, party)
		if int(def.xp) > 0:
			def.xp = maxi(1, roundi(int(def.xp) * waves.share(rank)))
	var eid := Ids.new_id(Ids.PREFIX_ENTITY)
	var hp := roundi(float(def.hp) * (100 + int(_rules().level_hp_pct) * (level - 1)) / 100.0 \
		* mode.hp_mult(def) * DungeonScaling.hp(rank, party))
	enemies[eid] = {
		"id": eid, "type": type, "def": def, "level": level, "home": pos, "pos": pos,
		"hp": hp, "max_hp": hp, "state": State.IDLE, "timer": rng.randf_range(0.5, 2.0),
		"dir": Vector2.RIGHT, "cooldown": 0.0, "target": "", "landed": false, "hitters": {}, "slow": 0.0,
		"attack": "", "raged": false, "wounds": {}, "rank": "", "hen": 0.0,
		"held": 0.0, "blind": 0.0, "weak": 0.0, "weak_pct": 0.0, "flash": 0.0, "poise": 0.0, "marks": {},
		"share": waves.share(rank) if mode.id != "" else 1.0,  # parte do prêmio: mais criaturas, menos de cada uma
		"casts": 0, "pulses": 0, "struck": [],  # só para chefes com feixe e pulso
	}
	enemies[eid].merge(EnemyBase.blank())
	enemies[eid].merge(CombatDirector.blank())
	enemies[eid].merge(EnemyProfiles.blank())
	enemies[eid].merge(DungeonQuirks.blank())
	enemies[eid].merge(EliteModifier.blank())
	enemies[eid].merge(BossDifficultyController.blank())
	enemies[eid].merge(ReiJokenpo.blank())
	return eid


## Dificuldade da masmorra atual; a neutra fora dela.
func difficulty() -> DungeonDifficulty:
	return _world().difficulty.current


## Quantas criaturas comuns entram numa sala sem ondas que normalmente teria
## `amount`. O aumento por jogador só vale numa expedição com dificuldade.
func room_amount(amount: int) -> int:
	var party := waves.party() if difficulty().id != "" else 1
	var many := amount * difficulty().enemy_count * DungeonScaling.mult("enemies", party)
	return mini(DungeonScaling.limit("active_enemies", party), CharacterRules.round_damage(many, rng.randf()))


## Quem pode aparecer neste andar. O primeiro apresenta a masmorra com menos variedade.
func _room_types(def: Dictionary, floor_number: int) -> Array:
	var people: Array = def.get("humanoids", [])
	if floor_number == 1:
		return def.enemies.slice(0, 2) + people.slice(0, 2)
	return def.enemies + people


## Criaturas que aparecem por sorteio numa área.
func _types_for(area: String) -> Array:
	return DataRegistry.list_defs("enemies").filter(func(d: Dictionary) -> bool: return area in d.areas).map(
		func(d: Dictionary) -> String: return d.id)


func _radius(e: Dictionary) -> float:
	return float(e.def.get("radius", ENEMY_RADIUS))


## Meia largura do golpe dado com o corpo: vale `strike` em quem tem o corpo menor
## que o golpe.
func strike_radius(e: Dictionary) -> float:
	return float(e.def.get("strike", _radius(e)))


## Criatura viva mais próxima e à vista de um ponto, ou "".
func nearest_enemy(pos: Vector2, reach: float) -> String:
	var best := ""
	for e: Dictionary in enemies.values():
		var distance := pos.distance_to(e.pos)
		if e.state != State.DEFEATED and distance <= reach and _map.has_sight(pos, e.pos):
			best = e.id
			reach = distance
	return best


func companion_hit(pid: String, enemy_id: String, raw: float, element: String) -> void:
	raw *= 1.0 + classes.mod(pid, "summon_pct", weapon(pid)) / 100.0
	strike(enemies[enemy_id], pid, {"raw": raw, "crit": false, "element": element, "push": Vector2.ZERO,
		"stun": 0.0, "category": "vinculo"})


func notice(pos: Vector2, text: String) -> void:
	events.append({"type": "notice", "pos": pos, "amount": 0, "crit": false, "element": "", "text": text})


# --- Salas da masmorra


func _tick_rooms() -> void:
	var dungeon := _map as DungeonMap
	if dungeon == null:
		return
	for room in dungeon.rooms:
		if room.cleared or room.kind not in DungeonMap.FIGHTS:
			continue
		if not room.closed:
			if dungeon.asleep():
				continue
			for pid: String in _players:
				var cell := VillageMap.cell_of(_world().actor(pid).position)
				if not _players[pid].down and room.rect.grow(-1).has_point(cell):
					_start_room(dungeon, room, pid)
					break
		elif not heralds.holds(room) and not challenge.holds(room) and not goals.holds(room) and not waves.holds(room) and room.enemies.all(func(eid: String) -> bool: return enemies[eid].state == State.DEFEATED):
			challenge.ended(room)
			goals.ended(room)
			if domain.room == room.rect:
				domain.stop()
			dungeon.open_room(room)
			waves.settle(room, WaveManager.Step.REWARD)
			_room_won(dungeon, room)
			waves.settle(room, WaveManager.Step.EXIT_UNLOCKED)
			waves.ended(room)
			notice(VillageMap.center_of(room.rect.get_center()), "Passagem aberta!")


func _room_won(dungeon: DungeonMap, room: Dictionary) -> void:
	ModuleRegistry.get_module("quests").room_won(dungeon, room)
	perks.room_won(room.kind)
	if room.kind == "chefe":
		var expedition := dungeon.expedition if dungeon.expedition != "" else "ruinas_antigas"
		for pid: String in _players:
			EventBus.expedition_completed.emit(pid, expedition)
			run.finish(pid, expedition)
		if dungeon.expedition != "":
			return  # a expedição acabou, e uma bênção agora não serviria
	blessings.cleared("sala")
	blessings.found_seal(room.kind)
	if room.last and room.kind != "chefe":
		blessings.cleared("andar")


## Fecha a sala com o grupo inteiro dentro e solta as criaturas.
func _start_room(dungeon: DungeonMap, room: Dictionary, pid: String) -> void:
	var entry: Vector2 = _world().actor(pid).position
	for other: String in _players:
		if not room.rect.grow(-1).has_point(VillageMap.cell_of(_world().actor(other).position)):
			_world().place(other, entry)
	dungeon.close_room(room)
	waves.enter(room)
	var level := 1 + int(room.depth / 2.0)
	var center := VillageMap.center_of(room.rect.get_center())
	var types := _types_for("masmorra") + BossHeralds.types(dungeon, room)
	var elite := "golem"
	var elite_level := level
	var def := dungeon.definition()
	if not def.is_empty():
		types = _room_types(def, dungeon.floor_number) + BossHeralds.types(dungeon, room)
		level = int(def.get("level", 0)) + dungeon.floor_number + int(room.depth / 3.0) + PathChoice.levels(dungeon.path)
		elite = types[rng.randi_range(0, types.size() - 1)]
		elite_level = level + ELITE_LEVELS
	match room.kind:
		"chefe" when heralds.open_escort(room, def, level):
			pass  # o dono da casa só vem depois da onda
		"chefe", "subchefe":
			call_boss(room, def)
		"elite" when waves.fits(room):
			waves.start(level, types, {"type": elite, "level": elite_level})
		"elite":
			room.enemies.append(spawn_enemy(elite, _spot_in(room), elite_level))
			enemies[room.enemies[-1]].rank = "elite"
			_fill_room(room, room_amount(1), level, types)
			if not def.is_empty():
				notice(center, "Elite: %s!" % DataRegistry.get_def("enemies", elite).name)
		_:
			var guest := challenge.guest(room, def)
			if guest != "":
				room.enemies.append(spawn_enemy(guest, center, 1 + int(_party_level() / 5.0)))
				enemies[room.enemies[-1]].rank = "elite"
				notice(center, "%s apareceu!" % DataRegistry.get_def("enemies", guest).name)
				_fill_room(room, room_amount(1), level, types)
			elif waves.fits(room):
				waves.start(level, types)
			else:
				_fill_room(room, goals.crowd(room, room_amount(3 + mini(1, int(room.depth / 3.0)))), level, types)
	for eid: String in room.enemies:  # ninguém apanha no instante em que a porta fecha
		enemies[eid].cooldown = maxf(enemies[eid].cooldown, ROOM_GRACE)
	challenge.start(room, level, types)
	if challenge.holds(room):
		waves.stop()
	goals.start(room, level, types, entry)


## O chefe ou o subchefe entra no meio da sala.
func call_boss(room: Dictionary, def: Dictionary) -> void:
	var center := VillageMap.center_of(room.rect.get_center())
	var boss: String = def.get("boss" if room.kind == "chefe" else "subboss", "obelisco")
	if room.kind == "subchefe" and def.has("subbosses"):  # um por andar
		boss = def.subbosses[(_map as DungeonMap).floor_number - 1]
	boss = def.get("opens", boss) if room.kind == "chefe" else boss  # quem abre a luta pode não ser quem a termina
	room.enemies.append(spawn_enemy(boss, center, 1 + int(_party_level() / 5.0)))
	enemies[room.enemies[-1]].rank = room.kind
	if boss == Olorff.TYPE and Olorff.at_rematch():
		enemies[room.enemies[-1]].merge({"pos": Entrosa.party_middle(), "pose": "vazio"}, true)
		domain.boss.enroll(enemies[room.enemies[-1]])
		return  # o nome só aparece quando ele nasce
	if boss == Olorff.TYPE:
		enemies[room.enemies[-1]].pos = VillageMap.center_of(dungeon_statue(room))
	if boss == "obelisco":
		SynIce.start(enemies[room.enemies[-1]])
	notice(center, DataRegistry.get_def("enemies", boss).name)
	domain.boss.enroll(enemies[room.enemies[-1]])


## Onde está a estátua vermelha do salão.
func dungeon_statue(room: Dictionary) -> Vector2i:
	return room.rect.position + DungeonMap.HALL_STATUE


## Mexeu na estátua ou tentou ir embora: ela abre os olhos e as saídas somem.
func wake_statue(pid: String) -> void:
	var dungeon := _map as DungeonMap
	for cell: Vector2i in dungeon.features.keys():
		if dungeon.features[cell].kind == DungeonMap.STATUE:
			dungeon.features.erase(cell)
	dungeon.exits.clear()
	_start_room(dungeon, dungeon.rooms[0], pid)


## Uma criatura entra na conta da sala.
func arrive(room: Dictionary, type: String, pos: Vector2, level: int, rank := "") -> Dictionary:
	room.enemies.append(spawn_enemy(type, pos, level, rank))
	return enemies[room.enemies[-1]]


func _fill_room(room: Dictionary, amount: int, level: int, types: Array) -> void:
	for i in amount:
		var e := arrive(room, _pick_type(room, types), _spot_in(room), level)
		if EnemyBase.is_one(e):
			_set_state(e, State.SPAWN, EnemyBase.APPEAR_TIME)
		var crowned: int = room.enemies.filter(func(eid: String) -> bool: return not enemies[eid].elite.is_empty()).size()
		if crowned < difficulty().elite_max and rng.randf() * 100.0 < difficulty().elite_pct:
			elites.crown(e, elites.roll())
		profiles.disguise(e)


## Sorteia sem encher a sala de quem atira ou cura: no máximo dois à distância,
## e um deles de apoio.
func _pick_type(room: Dictionary, types: Array) -> String:
	var roles: Array = room.enemies.map(func(eid: String) -> String: return enemies[eid].def.get("role", ""))
	var far := roles.filter(func(role: String) -> bool: return role in EnemyBase.RANGED).size()
	var fits := types.filter(func(type: String) -> bool:
		var role: String = DataRegistry.get_def("enemies", type).get("role", "")
		return role not in EnemyBase.RANGED or (far < 2 and (role != "apoio" or "apoio" not in roles)))
	return fits[rng.randi_range(0, fits.size() - 1)]


## Ponto da sala longe das outras criaturas e dos jogadores: o melhor de alguns
## sorteios. Passado um limite, mais distância não conta.
func _spot_in(room: Dictionary, taken: Array = []) -> Vector2:
	var inner: Rect2i = room.rect.grow(-1)
	var best := Vector2.ZERO
	var best_score := -INF
	for i in 24:
		var point := VillageMap.center_of(inner.position
			+ Vector2i(rng.randi_range(0, inner.size.x - 1), rng.randi_range(0, inner.size.y - 1)))
		if not _map.is_free(VillageMap.cell_of(point)):
			continue
		var score := minf(_nearest_player(point).get("distance", 0.0), 90.0)
		for eid: String in room.enemies:
			score = minf(score, (point.distance_to(enemies[eid].pos) - _radius(enemies[eid]) - ENEMY_RADIUS) * 3.0)
		for other: Vector2 in taken:
			score = minf(score, (point.distance_to(other) - ENEMY_RADIUS * 2.0) * 3.0)
		if score > best_score:
			best = point
			best_score = score
	return best


## Criaturas vivas não ficam umas em cima das outras: as que se encostam se
## afastam aos poucos, sem atravessar paredes.
func _spread_enemies(dt: float) -> void:
	var awake := enemies.values().filter(func(e: Dictionary) -> bool:
		return e.state not in [State.DEFEATED, State.ATTACK] and e.held <= 0.0 and not domain.enemy_bound(e.id) \
			and _nearest_player(e.pos).get("distance", INF) <= (ROOM_SIGHT if _map is DungeonMap else ACTIVE_DISTANCE))
	for i in awake.size():
		for j in range(i + 1, awake.size()):
			var gap: Vector2 = awake[j].pos - awake[i].pos
			if gap.length() >= (_radius(awake[i]) + _radius(awake[j])) * 0.9:
				continue
			var away := Vector2.from_angle(hash(awake[i].id) % 628 / 100.0) if gap.length() < 0.1 else gap.normalized()
			awake[i].pos = _world().slide(awake[i].pos, -away * SPREAD_SPEED * dt)
			awake[j].pos = _world().slide(awake[j].pos, away * SPREAD_SPEED * dt)


func _party_level() -> int:
	var highest := 1
	for pid: String in _players:
		highest = maxi(highest, int(_character().sheet(pid).progression.level))
	return highest


# --- Jogadores


func _new_player(pid: String) -> Dictionary:
	var s := _stats(pid)
	return {
		"hp": float(s.max_hp), "max_hp": int(s.max_hp),
		"shield": float(s.max_shield), "max_shield": int(s.max_shield),
		"alcoholism": float(s.max_alcoholism), "max_alcoholism": int(s.max_alcoholism), "down": false, "cooldown": 0.0,
		"grace": 0.0, "calm": 0.0, "attack_left": 0.0, "since_attack": 10.0, "attack_dir": Vector2.DOWN, "target": "", "aim": "",
		"down_time": 0.0, "kills": 0, "instinct": 0, "instinct_left": 0.0, "helping": false, "help_time": 0.0,
		"combo": 0, "parry_left": 0.0, "hand": 1.0, "sips": 0, "snare": 0.0, "robbed": 0, "ails": {},
	}.merged(RacePowers.blank()).merged(Specs.blank()).merged(WeaponSkills.blank()).merged(WeaponMoves.blank()).merged(DownedSystem.blank()) \
		.merged(ClassPaths.blank()).merged(BossHeralds.blank_player()).merged(Jokenpo.blank())


## O que a arma da mão faz num boneco de treino. No salão ainda não há ninguém em
## combate, então vale um jogador recém-chegado, só para a conta.
func practice(pid: String) -> Dictionary:
	var guest := not _players.has(pid)
	if guest:
		_players[pid] = _new_player(pid)
	var w := weapon(pid)
	var haste: float = mastery_pct(pid, w.category) + classes.mod(pid, "haste_pct", w) + paths.mod(pid, "haste_pct", w)
	var out := {"name": w.name, "damage": raw_damage(pid, w) * int(w.pellets), "interval": float(w.interval) / (1.0 + haste / 100.0),
		"crit_pct": float(_stats(pid).crit_pct) + float(w.crit_pct), "crit_mult": perks.crit_mult(pid, float(_rules().crit_mult))}
	if guest:
		_players.erase(pid)
	return out


## Bônus temporário de movimento, em %: elixires, Instinto Selvagem e poder.
func speed_pct(pid: String) -> float:
	if not _players.has(pid):
		return 0.0
	return domain.bonus(pid) + domain.haste(pid) - domain.boss.slow_pct() + float(_alchemy().mods(pid).get("speed_pct", 0.0)) + _powers.mod(_players[pid], "speed_pct") \
		+ int(player(pid).get("instinct", 0)) * _character().trait_of(pid, "instinct_pct") + specs.speed_pct(pid) + perks.speed_pct(pid) + _pets().speed_pct(pid) \
		+ moves.speed_pct(pid) + (SNARE_PCT if float(player(pid).get("snare", 0.0)) > 0.0 else 0.0) + ailments.speed_pct(pid)


## Multiplicador do dano causado: linhagem, tipo de arma e Fúria Interior.
func damage_mult(pid: String, magic: bool) -> float:
	var p: Dictionary = _players[pid]
	var lost := 1.0 - clampf(p.hp / p.max_hp, 0.0, 1.0)
	var out: float = 1.0 + (_character().trait_of(pid, "damage_pct") + _character().trait_of(pid, "fury_pct") * perks.fury_mult(pid) * lost) / 100.0
	out *= 1.0 + (perks.damage_pct(pid) + domain.bonus(pid)) / 100.0
	out *= (1.0 + _powers.mod(p, "damage_pct") / 100.0) * _powers.upgrades.damage_mult(p) * (1.0 + skills.ally_pct(pid) / 100.0)
	if magic:
		out *= 1.0 + _character().trait_of(pid, "magic_pct") / 100.0
	return out


func _stats(pid: String) -> Dictionary:
	var stats: Dictionary = _character().stats(pid)
	var mods: Dictionary = _alchemy().mods(pid)
	var p: Dictionary = player(pid)
	if not p.is_empty():
		stats.defense *= 1.0 + _powers.mod(p, "defense_pct") / 100.0
	stats.defense += float(mods.get("defense", 0.0)) + classes.mod(pid, "defense", weapon(pid)) + paths.mod(pid, "defense", weapon(pid)) \
		+ float(weapon(pid).get("guard", 0.0)) + _pets().defense(pid)
	stats.max_shield = 0 if perks.shield_lost(pid) else stats.max_shield + (int(_powers.mod(p, "shield_points") / 2.0) * 2 if not p.is_empty() else 0) + 2 * int(specs.mod(pid, "shield") + paths.sum(pid, "shield"))
	stats.crit_pct = minf(float(CharacterRules.balance().crit_max), stats.crit_pct + float(mods.get("crit_pct", 0.0)))
	# Movimento acima do teto vira crítico: 1% a cada 10%.
	var excess: float = (stats.speed - 1.0) * 100.0 + speed_pct(pid) - float(CharacterRules.balance().speed_bonus_max)
	stats.crit_pct = minf(float(CharacterRules.balance().crit_max), stats.crit_pct + maxf(0.0, excess) / 10.0)
	if not p.is_empty():
		stats.crit_pct += _powers.mod(p, "crit_pct")  # o poder passa do limite
	var factor := 1.0 + domain.bonus(pid) / 100.0
	stats.defense *= factor
	stats.crit_pct *= factor
	stats.heal_mult *= factor
	return stats


func max_hp(pid: String) -> int:
	return int(_stats(pid).max_hp)


## Aplica máximos que mudaram no meio da aventura. O que cresceu chega cheio,
## menos o Alcoolismo.
func grow(pid: String) -> void:
	if not _players.has(pid):
		return
	var p: Dictionary = _players[pid]
	var stats := _stats(pid)
	var limit := full_hp(pid)
	if not p.down:
		p.hp = minf(limit, p.hp + maxf(0.0, limit - p.max_hp))
	p.max_hp = limit
	p.shield = minf(stats.max_shield, p.shield + maxf(0.0, stats.max_shield - p.max_shield))
	p.max_shield = int(stats.max_shield)
	p.max_alcoholism = int(stats.max_alcoholism)


## A passiva, o poder ou o domínio mudou fora de uma luta.
func powers_changed(pid: String) -> void:
	if _players.has(pid):
		domain.bind_player(pid)
		_players[pid].hp = minf(_players[pid].hp, full_hp(pid))
		grow(pid)


## A armadura mudou: o escudo novo não chega cheio, e o que passar do limite se perde.
func refit(pid: String) -> void:
	if _players.has(pid):
		var p: Dictionary = _players[pid]
		p.max_shield = int(_stats(pid).max_shield)
		p.shield = minf(p.max_shield, p.shield)


## A maior Sorte do grupo vale nos sorteios que são de todos.
func party_luck() -> float:
	var best := 0.0
	for pid: String in _players:
		best = maxf(best, float(_character().stats(pid).luck_pct))
	return best


## Vida máxima agora, com o corpo de robô se for o caso.
func full_hp(pid: String) -> int:
	return roundi(max_hp(pid) * (1.0 + _powers.mod(_players[pid], "hp_pct") / 100.0))


## Cura em meios corações. O Espírito de quem recebe aumenta o valor. `by` é quem
## curou, quando não foi o próprio jogador. Quem caiu não se cura: precisa ser reanimado.
func heal(pid: String, amount: float, by := "") -> void:
	var p: Dictionary = _players[pid]
	if p.down:
		return
	var before: float = p.hp
	p.hp = minf(p.max_hp, p.hp + amount * _stats(pid).heal_mult)
	if domain.judging():
		domain.judgment.spill(pid, before + amount * _stats(pid).heal_mult - p.hp)
	training.healed(by if by != "" else pid, amount * _stats(pid).heal_mult)
	var healer := by if by != "" else pid
	chronicle.add(healer, "healed", p.hp - before)
	downed.tally.healed(healer, p.hp - before)


func gain_shield(pid: String, points: float) -> void:
	var p: Dictionary = _players[pid]
	p.shield = minf(p.max_shield, p.shield + points)


func gain_alcoholism(pid: String, amount: float) -> void:
	var p: Dictionary = _players[pid]
	p.alcoholism = minf(p.max_alcoholism, p.alcoholism + amount)


## Efeito imediato de uma poção: cura na hora; a explosão sai no próximo tick.
func potion_impact(pid: String, info: Dictionary) -> void:
	if not _players.has(pid):
		return
	ailments.drank(pid)
	heal(pid, _players[pid].max_hp * float(info.heal_pct) / 100.0)
	gain_shield(pid, _players[pid].max_shield * float(info.guard_pct) / 100.0)
	gain_alcoholism(pid, float(_rules().drink_alcoholism) * (1.0 + specs.mod(pid, "drink_pct") / 100.0))
	gain_shield(pid, _character().trait_of(pid, "drink_shield"))
	_impacts.append({"player": pid, "info": info})


## A Inteligência já entrou na potência da poção.
func _resolve_impact(impact: Dictionary) -> void:
	var pid: String = impact.player
	var actor: Dictionary = _world().actor(pid)
	if actor.is_empty():
		return
	var pos: Vector2 = actor.position
	var info: Dictionary = impact.info
	var burst: Dictionary = info.burst
	events.append({"type": "drink", "pos": pos, "amount": 0, "crit": false, "element": info.element,
		"radius": float(burst.get("radius", 0))})
	if info.get("seal", "") != "" and weapon(pid).get("drink", "") == info.seal:
		notice(pos + Vector2(0, -14), "A katana despertou!")
	if burst.is_empty():
		return
	crates.blast(pos, float(burst.radius))
	var raw := float(burst.power) * float(info.power) * damage_mult(pid, false)
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or pos.distance_to(e.pos) > float(burst.radius) or not _map.has_sight(pos, e.pos):
			continue
		e.slow = maxf(e.slow, float(burst.slow))
		var push: Vector2 = pos.direction_to(e.pos) * float(burst.push)
		if float(burst.push) < 0.0:
			push = push.limit_length(maxf(0.0, pos.distance_to(e.pos) - 14.0))
		strike(e, pid, {"raw": raw, "crit": false, "element": info.element, "push": push,
			"stun": float(burst.stun), "category": "elixires"})


func _tick_player(pid: String, dt: float) -> void:
	var p: Dictionary = _players[pid]
	p.cooldown = maxf(0.0, p.cooldown - dt)
	p.grace = maxf(0.0, p.grace - dt)
	if p.snare > 0.0:
		p.snare = maxf(0.0, p.snare - dt / (1.0 + Armor.bonus(_character().sheet(pid)).debuff_pct / 100.0))
	BossHeralds.tick_player(p, dt)
	p.attack_left = maxf(0.0, p.attack_left - dt)
	p.calm += dt
	p.since_attack += dt
	p.instinct_left -= dt
	p.parry_left = maxf(0.0, p.parry_left - dt)
	if p.instinct_left <= 0.0:
		p.instinct = 0
	perks.tick_player(pid, p, dt)
	_world().actor(pid).stiff = _powers.upgrades.helpless(pid)
	_powers.tick(pid, dt)
	jokenpo.tick(pid, p, dt)
	var form := RacePowers.form(p)
	_world().set_body(pid, Vector2.ZERO if form.is_empty() else Vector2(form.body[0], form.body[1]))
	specs.tick(pid, p, dt)
	paths.tick_player(p, dt)
	skills.tick(pid, p, dt)
	moves.tick(pid, p, dt)
	ailments.tick(pid, p, dt)
	if p.down:
		p.aim = ""
		p.down_time += dt
		return
	p.max_hp = full_hp(pid)
	heal(pid, p.max_hp * float(_alchemy().mods(pid).get("regen_pct", 0.0)) / 100.0 * dt)
	# A vida não volta sozinha; o escudo, sim, depois de um tempo sem apanhar.
	if p.calm >= float(_rules().shield_delay_s) + _character().trait_of(pid, "shield_delay_s") + Jokenpo.stance_mod(p, "shield_delay_s"):
		p.shield = minf(p.max_shield, p.shield + 2.0 * float(_rules().shield_per_s) * dt * perks.regen_mult(pid) \
			* (1.0 + _character().trait_of(pid, "shield_speed_pct") / 100.0))
	_tick_aim(pid, p)
	if p.cooldown > 0.0 or p.charge >= 0.0 or _world().is_dodging(pid) or _powers.upgrades.helpless(pid):
		return
	if not p.attacking and p.tap_left <= 0.0:
		return  # só ataca quando o jogador aperta
	var target := _pick_target(pid)
	if target.is_empty() and _map.area == "vila":
		return
	p.tap_left = 0.0
	_attack(pid, target)


## Com arma de tiro, apertar o ataque prende a mira numa criatura, e a mira a
## segue até ela cair, sair do alcance ou o jogador parar de atirar. Só a mira: o
## tiro sai na direção dela naquele instante e voa por conta própria.
func _tick_aim(pid: String, p: Dictionary) -> void:
	var firing: bool = p.attacking or p.tap_left > 0.0 or p.charge >= 0.0
	if not firing and p.aim == "" and p.target == "":
		return
	var w := _striking_weapon(pid)
	var id: String = "" if w.kind != "projetil" or w.has("summon") else _pick_target(pid).get("id", "")
	var recent: bool = p.cooldown > 0.0 or p.since_attack < AIM_HOLD
	p.aim = id if firing or id == p.target or (id == p.aim and recent) else ""


## Para onde a mira do jogador aponta agora, ou ZERO sem ninguém na mira.
func aim_dir(pid: String) -> Vector2:
	var e: Dictionary = enemies.get(player(pid).get("aim", ""), {})
	if e.is_empty() or e.state == State.DEFEATED:
		return Vector2.ZERO
	return (_world().actor(pid).get("position", e.pos) as Vector2).direction_to(e.pos)


## Prioridade: alvo escolhido, quem já está na mira, ameaça imediata, mais próximo.
func _pick_target(pid: String) -> Dictionary:
	var pos: Vector2 = _world().actor(pid).position
	var reach := float(_striking_weapon(pid).range)
	var best := {}
	var best_score := INF
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or EnemyProfiles.is_hidden(e):
			continue
		var distance := pos.distance_to(e.pos)
		if distance > reach + _radius(e) or (not domain.active(pid) and not _map.has_sight(pos, e.pos)):
			continue
		var score := distance
		if e.id == _players[pid].target:
			score -= 20000.0
		elif e.id == _players[pid].aim:
			score -= 15000.0
		elif e.target == pid and e.state in [State.PREPARE, State.ATTACK]:
			score -= 10000.0
		if score < best_score:
			best_score = score
			best = e
	return best


## Sem alvo ao alcance, o golpe sai para onde o jogador olha. `level` é a força
## de um golpe carregado, e `flash`, o Tapa da Mulesta.
func _attack(pid: String, target: Dictionary, level := 0, flash := false) -> void:
	var p: Dictionary = _players[pid]
	var w := _striking_weapon(pid)
	if not domain.active(pid):
		p.alcoholism -= float(w.cost)
	if w.cost == 0 and float(weapon(pid).cost) > 0.0:
		notice(_world().actor(pid).position, "Sem Alcoolismo!")
	var pos: Vector2 = _world().actor(pid).position
	var dir: Vector2 = Specs.FACING[_world().actor(pid).facing] if target.is_empty() else pos.direction_to(target.pos)
	var haste: float = float(_alchemy().mods(pid).get("haste_pct", 0.0)) + mastery_pct(pid, w.category) \
		+ classes.mod(pid, "haste_pct", w) + paths.mod(pid, "haste_pct", w) + perks.haste_pct(pid) + _powers.mod(p, "haste_pct") + domain.haste(pid)
	# Sem Alcoolismo, a coronhada não tem sequência nem carga.
	var step := {} if w.cost == 0 and float(weapon(pid).cost) > 0.0 else moves.next(pid, w, level)
	p.cooldown = float(w.interval) * float(step.get("pace", 1.0)) / maxf(0.25, 1.0 + (haste + domain.bonus(pid)) / 100.0)
	# A sequência se perde ao parar de bater ou trocar de arma.
	p.combo = 0 if not w.has("combo") else (p.combo + 1 if p.since_attack < COMBO_TIME else 1)
	var closing := paths.step_mult(pid, w, step)
	w = moves.shape(w, step)
	if w.has("splash") and level == 0 and not step.get("last", false):
		w = w.merged({"splash": {}}, true)  # só no fim da sequência ou no golpe carregado
	var focus := moves.spend_focus(p, w)
	w = focus[0]
	var luck: float = float(step.get("damage", 1.0)) * float(focus[1]) * closing
	flash = flash and int(step.get("level", 0)) > 0
	p.flash_due = flash
	if flash:
		w = w.merged({"flash": true}, true)
		luck *= float(WeaponMoves.rules().flash_mult)
	if w.get("wild", false) and not domain.active(pid):
		var roll := rng.randf()
		if roll < 0.01:
			luck *= 10.0
			notice(pos, "FUNCIONOU?!")
		elif roll < 0.11:
			dir = dir.rotated(rng.randf_range(1.0, TAU - 1.0))
			notice(pos, "Errou feio!")
	training.attacked(pid, not w.has("summon"))
	luck *= perks.attacked(pid, pos + dir * 60.0 if target.is_empty() else target.pos)
	p.attack_left = ATTACK_ANIM
	p.since_attack = 0.0
	p.attack_dir = dir
	if not step.is_empty():
		var big: bool = step.get("last", false) or level > 0
		events.append({"type": "move", "player": pid, "pos": pos, "dir": dir, "weight": int(step.weight), "level": level,
			"name": step.name if big and not flash else "", "range": float(w.range), "arc": float(w.arc) if w.kind == "corpo" else 0.0})
		if step.get("wave", false):
			events.append({"type": "slam", "pos": pos, "amount": 0, "crit": false, "element": _weapon_element(pid, w), "radius": float(w.range)})
	_land_attack(pid, target, w, pos, dir, luck)
	if step.get("twice", false):
		_land_attack(pid, target, w, pos, dir, luck)
	var twin := _powers.mod(p, "twin")  # Hora Extra: tudo em dobro
	if twin > 0.0:
		_land_attack(pid, target, w, pos + dir.orthogonal() * 5.0, dir, twin * luck)
		if perks.has(pid, "promocao"):
			_land_attack(pid, target, w, pos - dir.orthogonal() * 5.0, dir, luck)
	if w.kind == "projetil" and not w.has("summon") and perks.extra_shot(pid):
		shoot(pid, w, pos, dir.rotated(0.12), _weapon_element(pid, w), luck)
	skills.on_attack(pid, target, pos, dir)
	var warning := "" if has_sword(pid) or training.on() else SmithTrade.wear(held(pid))
	if warning != "":
		notice(pos, warning)
	fists.on_attack(pid, w, pos)
	training.attack_done()
	moves.move_body(pid, target, step, dir)


func _land_attack(pid: String, target: Dictionary, w: Dictionary, pos: Vector2, dir: Vector2, strength: float) -> void:
	if w.has("dash"):
		jokenpo.dash(pid, w, dir, strength)
		return
	if w.kind == "projetil":
		tricks.fire(pid, w, pos, dir, _weapon_element(pid, w), strength)
		return
	if w.get("ring", false):  # onda em volta: o anel mostra até onde ela vai
		events.append({"type": "drink", "pos": pos, "amount": 0, "crit": false, "element": _weapon_element(pid, w), "radius": float(w.range)})
	crates.swing(pos, dir, float(w.range), 360.0 if w.get("ring", false) else float(w.arc))
	var chosen: String = target.get("id", "")
	var struck: Array = enemies.values().filter(func(e: Dictionary) -> bool:
		if e.state == State.DEFEATED or pos.distance_to(e.pos) > float(w.range) + _radius(e):
			return false
		var angle := absf(dir.angle_to(pos.direction_to(e.pos)))
		return e.id == chosen or (rad_to_deg(angle) <= float(w.arc) / 2.0 and _map.has_sight(pos, e.pos)))
	if w.has("pierce"):
		# O alvo vem primeiro; depois, os mais próximos.
		struck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.id == chosen or (b.id != chosen and pos.distance_to(a.pos) < pos.distance_to(b.pos)))
		struck.resize(mini(struck.size(), int(w.pierce)))
	for e: Dictionary in struck:
		_hit_enemy(e, pid, w, dir if not w.get("ring", false) else pos.direction_to(e.pos), strength)
	if float(w.get("pull", 0)) > 0.0:
		tricks.pull(pos, float(w.pull))
	if not struck.is_empty():
		tricks.landed(pid, w, struck, strength)


## Põe um tiro no ar. `bounces` é da arma, que também salta entre criaturas;
## `ricochets` vem da perk e só vale na parede.
func shoot(pid: String, w: Dictionary, pos: Vector2, dir: Vector2, element: String, strength: float, wait := 0.0) -> void:
	w = jokenpo.paper(pid, w)
	shots.append({"pos": pos, "vel": dir * float(w.speed), "left": float(w.range) + 20.0, "flown": 0.0,
		"owner": pid, "weapon": w, "damage": 0.0, "element": element, "strength": strength,
		"wait": wait, "swing": training.swing, "bounces": int(w.get("bounce", 0)), "ricochets": perks.bounces(pid), "back": false, "struck": {}})


## Nível de maestria (0 a 5) de uma categoria de arma.
func mastery_level(pid: String, category: String) -> int:
	return _mastery_for(int(_character().sheet(pid).progression.mastery.get(category, 0)))


static func _mastery_for(victories: int) -> int:
	return DataRegistry.get_def("balance", "maestria").wins.filter(func(n: float) -> bool: return victories >= int(n)).size()


## Bônus de dano e de cadência da maestria, em %.
func mastery_pct(pid: String, category: String) -> float:
	return mastery_level(pid, category) * float(DataRegistry.get_def("balance", "maestria").pct)


func _weapon_element(pid: String, w: Dictionary) -> String:
	if player(pid).get("lent", "") != "":  # pisou no que um mob deixou no chão
		return player(pid).lent
	var infused: String = _alchemy().infusion(pid)
	if infused != "":
		return infused
	if w.element == "afinidade":
		return str(_character().sheet(pid).identity.affinity)
	return w.element


## Dano de um golpe comum, antes do crítico e do que depende da criatura.
func raw_damage(pid: String, w: Dictionary, extra := 0.0) -> float:
	var raw: float = float(w.damage) + _stats(pid).damage_bonus * float(w.strength) + extra
	raw *= 1.0 + _alchemy().effects(pid).size() * float(w.get("elixir_pct", 0)) / 100.0
	var bonus: float = mastery_pct(pid, w.category) + classes.damage_pct(pid, w) + paths.mod(pid, "damage_pct", w) + Armor.bonus(_character().sheet(pid)).hand_pct
	if _character().sheet(pid).identity.weapon_specialty in w.specialties:
		bonus += float(_rules().specialty_pct)
	return raw * damage_mult(pid, w.stat == "magico") * (100 + bonus) / 100.0 \
		* (1.0 + float(_alchemy().mods(pid).get("damage_pct", 0.0)) / 100.0)


func _hit_enemy(e: Dictionary, pid: String, w: Dictionary, dir: Vector2, strength := 1.0) -> void:
	if SynIce.locked(e) or e.get("mood", "") == "fora":  # escondido: ninguém acerta
		return
	var rules := _rules()
	var stats := _stats(pid)
	var p: Dictionary = _players[pid]
	var mods: Dictionary = _alchemy().mods(pid)
	var raw := strength * raw_damage(pid, w, 2.0 if w.has("combo") and p.combo > 0 and p.combo % int(w.combo) == 0 else 0.0)
	raw *= specs.hit_mult(pid, p, e) * skills.hit_mult(w, e) * perks.weapon_mult(pid, w) * paths.hit_mult(pid, p, w)
	if e.hp == e.max_hp:
		raw *= 1.0 + _character().trait_of(pid, "first_hit_pct") / 100.0
	var crit: bool = p.sure_crit or p.cry != "" or rng.randf() * 100.0 < float(stats.crit_pct) + float(w.crit_pct)
	p.sure_crit = false
	if p.cry != "":
		p.cry = "agora"  # vale para todos que este mesmo golpe pegar
	if crit:
		raw *= perks.crit_mult(pid, float(rules.crit_mult))
	e.slow = maxf(e.slow, float(mods.get("slow_s", 0.0)))
	tricks.on_hit(w, e)
	if rng.randf() * 100.0 < float(w.get("burn_pct", 0)):
		wound(e, pid, "queimadura", "fogo")
	if crit and (blessings.mods().has("burn") or specs.mod(pid, "burn") > 0.0):
		wound(e, pid, "queimadura", "fogo")
	perks.burn(pid, e, crit)
	if w.get("bleed", false):
		wound(e, pid, w.category)
	var stun := float(w.crit_stun) if crit else 0.0
	if rng.randf() * 100.0 < float(w.get("stun_chance", 0)):
		stun = maxf(stun, float(w.stun_s))
		notice(e.pos, w.stun_text)
	var ice := perks.freeze(pid)
	stun = maxf(stun, ice)
	var flash: bool = w.get("flash", false)
	var from: Vector2 = e.pos
	var finish := flash and WeaponMoves.can_finish(e)
	strike(e, pid, {"raw": raw, "crit": crit, "element": _weapon_element(pid, w),
		"push": dir * float(w.knockback) * (1.0 + _character().trait_of(pid, "push_pct") / 100.0),
		"stun": stun, "category": w.category, "instance": w.get("instance_id", ""),
		"weight": int(w.get("weight", 0)), "arm": w.id, "flash": flash, "finish": finish})
	if flash:
		moves.flash_hit(pid, p, e, from, dir, finish)
	skills.on_hit(pid, w, e)
	perks.landed(pid, e, crit, raw)
	paths.landed(pid, e, crit, w)
	if ice > 0.0:
		perks.froze(pid, e)
	if e.state == State.DEFEATED and not p.down:
		p.hp = minf(p.max_hp, p.hp + float(w.get("kill_heal", 0)))
		training.healed(pid, float(w.get("kill_heal", 0)))
		gain_shield(pid, float(w.get("kill_shield", 0)))


## Queimadura ou sangramento: o dano sai aos poucos, em nome de quem feriu.
## A vitória conta para a categoria; ferir de novo só renova o tempo.
func wound(e: Dictionary, pid: String, category: String, element := "", seconds := 0.0) -> void:
	var before: Dictionary = e.wounds.get(category, {})
	if seconds <= 0.0:
		seconds = float(DataRegistry.get_def("balance", "bencaos").burn_s)
	e.wounds[category] = {"left": maxf(seconds, before.get("left", 0.0)), "sum": before.get("sum", 0.0), "by": pid, "element": element}


func _tick_wounds(e: Dictionary, dt: float) -> void:
	var rules := DataRegistry.get_def("balance", "bencaos")
	for category: String in e.wounds.keys():
		if e.state == State.DEFEATED or SynIce.locked(e):
			return
		var cut: Dictionary = e.wounds[category]
		cut.left -= dt
		cut.sum += dt * float(rules.burn_points) / float(rules.burn_s)
		if cut.sum >= 0.999:
			cut.sum -= 1.0
			strike(e, cut.by, {"raw": 1.0, "crit": false, "element": cut.element, "push": Vector2.ZERO, "stun": 0.0, "category": category, "wound": true})
		if cut.left <= 0.0:
			e.wounds.erase(category)


## Aplica um golpe já calculado: {raw, crit, element, push, stun, category} e,
## se veio de uma arma fundida, `instance`.
func strike(e: Dictionary, pid: String, hit: Dictionary) -> void:
	if e.state == State.DEFEATED or domain.boss.away(e.id):
		return  # outra explosão do mesmo golpe chegou antes, ou ele está escondido
	if friend.allied(e) or commander.untouchable(e) or friend.untouchable(e):
		events.append({"type": "immune", "pos": e.pos, "amount": 0, "crit": false, "element": ""})
		return
	var rules := _rules()
	var raw: float = hit.raw * perks.foe_mult(pid, e)
	var element: String = hit.element
	if element != "" and element == e.def.weakness:
		# O Primordial tem os seus próprios aprimoramentos.
		raw *= float(rules.weakness_mult) + (0.0 if hit.category == "vinculo" else _character().trait_of(pid, "weakness_pct") / 100.0)
	elif element != "" and element == e.def.element:
		raw *= float(rules.resist_mult)
	raw *= 1.0 - float(e.def.get("armor_pct", 0)) / 100.0
	raw *= brain.combat.guard_mult(e, pid, hit) * elites.taken_mult(e) * bosses.taken_mult(e) * domain.boss.taken_mult(e.id) * domain.taken_mult(e) * domain.borrowed(hit.category)
	if e.flash > 0.0:
		raw *= 1.0 + float(WeaponMoves.rules().flash_weak_pct) / 100.0
	var amount := CharacterRules.round_damage(raw, rng.randf())
	if hit.get("finish", false):
		amount = maxi(amount, int(e.hp))  # golpe final do Tapa da Mulesta
	_apply_enemy_hit(e, pid, hit, amount)


## Dano percentual já calculado pelo domínio, com o fluxo normal de derrota.
func domain_hit(e: Dictionary, pid: String, amount: int, category: String) -> void:
	if e.hp <= 0 or e.state == State.DEFEATED or amount <= 0:
		return
	_apply_enemy_hit(e, pid, {"category": category, "crit": false, "element": "",
		"push": Vector2.ZERO, "stun": 0.0, "burn": category in ["fogo_infernal", "peste"]}, amount)


func _apply_enemy_hit(e: Dictionary, pid: String, hit: Dictionary, amount: int) -> void:
	if SynIce.locked(e) or commander.untouchable(e) or friend.untouchable(e):
		return
	var element: String = hit.element
	domain.struck(pid, e, amount, hit)
	bosses.struck(e, pid, amount)
	king.struck(e, pid)
	friend.struck(e)
	downed.tally.hit(pid, minf(e.hp, amount))
	e.hp = maxi(1 if e.def.behavior == Training.DUMMY or commander.spares(e) or training.stage.spares(hit.category) else 0, int(e.hp) - amount)
	e.hitters[pid] = true
	commander.struck(e)
	chronicle.hit(pid, e, hit, amount)
	e.hurt_by = pid
	e.hurt_left = float(CombatDirector.rules().hurt_s)
	e.target = pid
	elites.struck(e)
	push(e, pid, hit.push)
	events.append({"type": "hit", "id": e.id, "pos": e.pos, "amount": amount, "crit": hit.crit, "element": element,
		"burn": hit.get("burn", false) or hit.get("wound", false), "weight": hit.get("weight", 0), "by": pid, "dir": hit.push.normalized(),
		"arm": hit.get("arm", ""), "flash": hit.get("flash", false), "finish": hit.get("finish", false), "surface": e.def.get("surface", ""), "last": not e.has("syn") and e.hp == 0 and e.def.behavior == "chefe" and e.fades <= 0.0})
	EventBus.entity_damaged.emit(e.id, amount, element)
	if e.hp == 0 and e.has("syn"):
		if e.syn.flavor == "":
			SynIce.lethal(self, e, pid, hit)
		else:
			_set_state(e, State.DEFEATED)
		return
	if e.hp == 0:
		_defeat_enemy(e, pid, hit.category)
		skills.on_defeat(pid, hit.get("instance", ""))
	elif hit.stun > 0.0 and not firm(e):
		_set_state(e, State.STUNNED, hit.stun * float(e.def.get("stun_pct", 100)) / 100.0)
		e.poise = e.timer + float(_rules().stun_rest_s)
	elif e.state in [State.IDLE, State.PATROL, State.INVESTIGATE] or (e.state == State.RETREAT and not EnemyBase.is_one(e)):
		_set_state(e, State.CHASE)


## Quem acabou de ser atordoado por um golpe aguenta firme por um tempo, e um chefe
## não perde o ataque que já armou: bater sem parar não trava ninguém.
func firm(e: Dictionary) -> bool:
	return e.poise > 0.0 or (e.def.behavior == "chefe" and e.state in [State.PREPARE, State.ATTACK])


## Quem já armou o golpe não é empurrado; só o atordoamento interrompe.
func push(e: Dictionary, pid: String, motion: Vector2) -> void:
	if e.state in [State.PREPARE, State.ATTACK] or motion == Vector2.ZERO or domain.enemy_bound(e.id):
		return
	var from: Vector2 = e.pos
	motion *= float(e.def.get("push_pct", 100)) / 100.0
	e.pos = _world().slide(from, motion)
	perks.pushed(pid, e, from, motion)


## Atordoa sem encurtar um atordoamento que já dure mais.
func daze(e: Dictionary, seconds: float) -> void:
	var time := seconds * float(e.def.get("stun_pct", 100)) / 100.0
	if time > 0.0 and (e.state != State.STUNNED or e.timer < time):
		_set_state(e, State.STUNNED, time)


func _defeat_enemy(e: Dictionary, pid: String, category: String) -> void:
	_set_state(e, State.DEFEATED, float(_rules().respawn_s))
	events.append({"type": "defeat", "pos": e.pos, "amount": 0, "crit": false, "element": "", "foe": e.type})
	profiles.fell(e)
	king.fell(e)
	if e.fades > 0.0:
		return  # cópias não valem prêmio
	_powers.upgrades.fell(pid, e)
	quirks.fell(e)
	heralds.fell(e)
	if _map is DungeonMap and difficulty().id != "":
		for ally: String in _players:  # quem cura ou defende também luta
			e.hitters[ally] = true
	if e.def.behavior == "chefe":
		bosses.fell(e)
	paths.trigger(pid, "defeat")
	if training.on():
		_fell_in_training(e, pid)
		return
	domain.defeated(e, category)
	_powers.felled(pid)
	downed.tally.killed(pid)
	_learn_weapon(pid, category, e)
	specs.on_defeat(pid, e, category)
	fists.on_defeat(pid, e, category)
	for hitter: String in e.hitters:
		if _players.has(hitter):
			gain_alcoholism(hitter, float(_rules().kill_alcoholism) * (1.0 + _character().trait_of(hitter, "kill_alcoholism_pct") / 100.0))
		_character().grant_xp(hitter, roundi(int(e.def.xp) * int(e.level) * difficulty().xp))
		var item: String = _alchemy().drop_from(hitter, e.def.element, e.share)
		if item != "":
			var amount := perks.materials(1)
			if amount > 1:
				_alchemy().add_item(hitter, item, amount - 1)
			events.append({"type": "loot", "pos": e.pos, "player": hitter, "item": item, "amount": amount, "crit": false, "element": ""})
	if _players.has(pid):
		_reward_kill(pid, e.pos)
		if not _players[pid].down:
			perks.won(pid, e)
	if e.rank != "":
		perks.rank_won(e.rank)
	_burst(e)
	EventBus.entity_defeated.emit(e.id, pid)


## No treino a vitória devolve o fôlego, e nada mais: sem experiência, itens nem moedas.
func _fell_in_training(e: Dictionary, pid: String) -> void:
	training.fell(e)
	if _players.has(pid):
		_reward_kill(pid, e.pos)


## Só vitória com arma, contra quem dá experiência, conta para a maestria.
func _learn_weapon(pid: String, category: String, e: Dictionary) -> void:
	var names: Dictionary = DataRegistry.get_def("balance", "maestria").names
	if not names.has(category) or int(e.def.xp) <= 0:
		return
	var mastery: Dictionary = _character().sheet(pid).progression.mastery
	var before := mastery_level(pid, category)
	mastery[category] = int(mastery.get(category, 0)) + (2 if rng.randf() * 100.0 < specs.mod(pid, "mastery_pct") else 1)
	if mastery_level(pid, category) > before and _players.has(pid):
		notice(_world().actor(pid).position, "Maestria: %s %d" % [names[category], before + 1])


## Passivas que contam vitórias: Vale-Refeição, Instinto Selvagem e Malandragem.
func _reward_kill(pid: String, pos: Vector2) -> void:
	var p: Dictionary = _players[pid]
	var meal := int(_character().trait_of(pid, "kills_per_heart"))
	p.kills += 1
	if not p.down:
		p.hp = minf(p.max_hp, p.hp + float(blessings.mods().get("kill_heal", 0.0)))
	if meal > 0 and p.kills % meal == 0 and not p.down:
		p.hp = minf(p.max_hp, p.hp + 2.0 + _character().trait_of(pid, "meal_points"))
		training.healed(pid, 2.0 + _character().trait_of(pid, "meal_points"))
		notice(_world().actor(pid).position, "Vale-Refeição!")
	if _character().trait_of(pid, "instinct_pct") > 0.0:
		p.instinct = mini(INSTINCT_MAX, p.instinct + 1)
		p.instinct_left = INSTINCT_TIME + _character().trait_of(pid, "instinct_s")
	if not training.on() and rng.randf() * 100.0 < _character().trait_of(pid, "coin_pct"):
		var coins := perks.give_coins(pid, 1.0, true)
		notice(pos, "+%d moeda%s" % [coins, "s" if coins > 1 else ""])


## `by` descreve o golpe: `pierce` é a parte que passa pelo escudo e tira vida
## direto, e `ailment`, o efeito que ele pode deixar.
func _hurt_player(pid: String, e_level: int, base_damage: float, element: String, by := {}) -> void:
	var p: Dictionary = _players.get(pid, {})
	if p.is_empty() or p.down or p.grace > 0.0 or base_damage <= 0.0 or _indoors(pid):
		return
	var safe: float = float(_rules().hurt_grace_s) + _character().trait_of(pid, "hurt_grace_s")
	var pos: Vector2 = _world().actor(pid).position
	if _world().is_dodging(pid):
		specs.count(pid, "esquivar")
		perks.dodged_hit(pid)
		if not moves.dodged(pid):
			events.append({"type": "dodge", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	if domain.judging() and domain.judgment.misses(domain.clock()):
		p.grace = safe
		events.append({"type": "dodge", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	var luck: float = _pets().dodge_pct(pid)
	if luck > 0.0 and rng.randf() * 100.0 < luck:
		p.grace = safe
		events.append({"type": "dodge", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	if _powers.untouchable(pid, p):
		p.grace = safe
		events.append({"type": "immune", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	if jokenpo.slips(pid, p):
		p.grace = safe
		return
	if perks.intercepts(pid):
		p.grace = safe
		events.append({"type": "block", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	if domain.shielded(pid):
		p.grace = safe
		events.append({"type": "block", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	p.calm = 0.0
	if skills.absorbs(pid):
		p.grace = safe
		events.append({"type": "block", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	if rng.randf() * 100.0 < minf(float(CharacterRules.balance().block_max), _stats(pid).defense):
		p.grace = safe
		chronicle.add(pid, "blocked", base_damage)
		events.append({"type": "block", "pos": pos, "amount": 0, "crit": false, "element": ""})
		return
	var raw := base_damage * (100 + int(_rules().level_damage_pct) * (e_level - 1)) / 100.0
	if element != "":
		raw *= (100 - int(_character().sheet(pid).identity.bonus.resistance_pct)) / 100.0
	if element == "agua":
		raw *= 1.0 + _character().trait_of(pid, "water_taken_pct") / 100.0
	raw *= perks.form_taken(p, _powers.mod(p, "taken_pct")) * perks.taken_mult(pid) * (1.0 + paths.sum(pid, "taken_pct") / 100.0)
	# Nenhum golpe leva sozinho quem está inteiro: há sempre a chance de reagir.
	if base_damage < CERTAIN:
		raw = minf(raw, (float(p.max_hp) + float(p.max_shield)) * float(_rules().hit_max_pct) / 100.0)
	# Nenhuma redução deixa um golpe tirar menos de um escudo inteiro.
	var amount := maxi(int(_rules().hit_min), CharacterRules.round_damage(raw, rng.randf(), 0))
	amount += Jokenpo.extra_hurt(p)
	var left: float = _alchemy().absorb(pid, amount)
	if domain.judging():
		left = domain.judgment.absorb(pid, left)
	var shield_before: float = p.shield
	var blocked := minf(p.shield, left - floorf(left * float(by.get("pierce", 0.0))))
	p.shield -= blocked
	chronicle.add(pid, "blocked", amount - left + blocked)
	chronicle.break_combo(pid)
	run.hurt(pid, minf(p.hp, left - blocked))
	domain.suffered(pid, minf(p.hp + blocked, left))
	p.hp = maxf(0.0, p.hp - (left - blocked))
	p.grace = safe
	downed.interrupt(pid)
	events.append({"type": "hurt", "player": pid, "shield": left - blocked <= 0.0, "pos": pos, "amount": amount, "crit": false, "element": element})
	EventBus.entity_damaged.emit(pid, amount, element)
	if p.hp > 0.0:
		ailments.struck(pid, by)
	if p.hp <= 0.0 and not _powers.survives(pid) and not perks.survives(pid):
		if p.power != "":
			_powers.finish(pid)
		if training.on():  # ninguém cai no treino: levanta na hora, com a vida cheia
			p.hp = float(p.max_hp)
			p.shield = float(p.max_shield)
			p.grace = float(downed._gift(false).grace_s)
			notice(pos, "De novo!")
			return
		run.fell(pid)
		downed.fall(pid)
		EventBus.player_defeated.emit(pid)
	elif left > 0.0:
		perks.hurt(pid, shield_before)
		if shield_before > 0.0 and p.shield <= 0.0:
			paths.trigger(pid, "broken")


# --- Criaturas


func _set_state(e: Dictionary, state: State, time := 0.0) -> void:
	e.state = state
	e.timer = time
	e.span = time  # quanto dura: a animação e o aviso no chão se guiam por ele


## Quem está dentro de um cômodo não é visto nem ferido por quem ficou na rua.
func _indoors(pid: String) -> bool:
	return ModuleRegistry.get_module("scenery").inside.has(pid)


## Jogador de pé mais próximo: {id, pos, distance}. Vazio se não houver.
func _nearest_player(pos: Vector2) -> Dictionary:
	var best := {}
	for pid: String in _players:
		var a: Dictionary = _world().actor(pid)
		if _players[pid].down or _players[pid].mist_left > 0.0 or a.is_empty() or _indoors(pid):
			continue
		var distance := pos.distance_to(a.position)
		if best.is_empty() or distance < best.distance:
			best = {"id": pid, "pos": a.position, "distance": distance}
	return best


## true se um golpe em `point`, com alcance `reach`, encosta no corpo do jogador.
func touches(pid: String, point: Vector2, reach: float) -> bool:
	var local: Vector2 = point - _world().actor(pid).get("position", Vector2.INF)
	var form := RacePowers.form(_players[pid])
	if form.is_empty():
		return local.length() <= reach + PLAYER_RADIUS
	var box := Rect2(form.hurtbox[0], form.hurtbox[1], form.hurtbox[2], form.hurtbox[3])
	return local.distance_to(local.clamp(box.position, box.end)) <= reach


## Quem a criatura persegue: o mais próximo ou, para chefes e elites, quem for
## "Procurado" e estiver à vista.
func _foe_of(e: Dictionary) -> Dictionary:
	var decoy := _powers.upgrades.decoy_for(e)
	if decoy.is_empty():
		decoy = jokenpo.decoy_for(e)
	if decoy.is_empty():
		decoy = perks.decoy_for(e)
	if not decoy.is_empty():
		return decoy
	var best := director.target(e) if director.active() else _nearest_player(e.pos)
	if not e.def.get("elite", false):
		return best
	for pid: String in _players:
		var pos: Vector2 = _world().actor(pid).get("position", Vector2.INF)
		if not _players[pid].down and _players[pid].mist_left <= 0.0 and not _indoors(pid) and _character().trait_of(pid, "hunted") > 0.0 \
				and e.pos.distance_to(pos) <= _sight(e, pid) and _map.has_sight(e.pos, pos):
			return {"id": pid, "pos": pos, "distance": e.pos.distance_to(pos)}
	return best


func _tick_enemy(e: Dictionary, dt: float) -> void:
	e.timer -= dt
	e.cooldown = maxf(0.0, e.cooldown - dt)
	for key: String in ["slow", "held", "blind", "weak", "flash", "pick_left", "hurt_left", "poise"]:
		e[key] = maxf(0.0, e[key] - dt)
	_tick_wounds(e, dt)
	if domain.enemy_bound(e.id) or (e.state != State.DEFEATED and domain.holds(e, dt)):
		return
	if e.has("syn"):
		if e.state != State.DEFEATED:
			SynIce.tick(self, e, dt)
		return
	if e.def.behavior == Training.DUMMY:
		training.tick_dummy(e, dt)
		return
	if e.state != State.DEFEATED:
		bosses.tick(e, dt)
		heralds.settle(e)
	var foe := _foe_of(e)
	var distance: float = foe.get("distance", INF)
	if e.state == State.DEFEATED:
		if _map is DungeonMap:
			return  # sala vencida continua vencida
		if e.timer <= 0.0 and _nearest_player(e.home).get("distance", INF) > 160.0:
			e.pos = e.home
			e.hp = e.max_hp
			e.hitters = {}
			e.merge({"slow": 0.0, "held": 0.0, "blind": 0.0, "weak": 0.0, "flash": 0.0}, true)
			e.wounds.clear()
			e.marks.clear()
			e.hen = 0.0
			e.target = ""
			_set_state(e, State.IDLE, 1.0)
		return
	if perks.tick_hen(e, foe, dt):
		return
	if distance > (ROOM_SIGHT if _map is DungeonMap else ACTIVE_DISTANCE) and e.state in [State.IDLE, State.PATROL]:
		return
	# Na masmorra, a criatura nasce com a sala já fechada: uma caixa no caminho não a deixa dormindo.
	var sees: bool = not foe.is_empty() and distance <= _sight(e, foe.id) \
		and (_map is DungeonMap or _map.has_sight(e.pos, foe.pos))
	if goals.steer(e, foe, dt):
		return
	if king.tick(e, foe, sees, dt) or court.tick(e, foe, sees, dt) or friend.tick(e, foe, sees, dt) or commander.tick(e, foe, sees, dt):
		return
	if quirks.tick(e, foe, sees, dt) or profiles.tick(e, foe, sees, dt):
		return
	if EnemyBase.is_one(e) and e.state not in [State.IDLE, State.PATROL]:
		brain.tick(e, foe, sees, dt)
		return
	match e.state:
		State.IDLE, State.PATROL:
			if sees:
				_set_state(e, State.DETECT, float(e.def.get("ai", {}).get("reaction", DETECT_TIME)))
				events.append({"type": "alert", "pos": e.pos, "amount": 0, "crit": false, "element": ""})
			elif e.state == State.IDLE and e.timer <= 0.0:
				var away: bool = e.pos.distance_to(e.home) > 40.0
				e.dir = e.pos.direction_to(e.home) if away else Vector2.from_angle(rng.randf() * TAU)
				_set_state(e, State.PATROL, rng.randf_range(0.6, 1.4))
			elif e.state == State.PATROL:
				e.pos = _world().slide(e.pos, e.dir * _speed(e) * 0.4 * dt)
				if e.timer <= 0.0:
					_set_state(e, State.IDLE, rng.randf_range(0.8, 2.2))
		State.SPAWN, State.DETECT, State.STUNNED, State.RECOVERY:
			if e.timer <= 0.0:
				_set_state(e, State.CHASE)
		State.CHASE:
			if foe.is_empty() or distance > _sight(e, foe.id) * 1.8 or (e.pos.distance_to(e.home) > LEASH and not _map is DungeonMap):
				e.target = ""
				_set_state(e, State.RETREAT, 6.0)
			else:
				_chase(e, foe, dt)
		State.PREPARE:
			# Quem morde acompanha o alvo na primeira metade do aviso; depois a direção trava.
			if e.def.behavior == "perseguidor" and not foe.is_empty() and e.timer > e.span * 0.5:
				e.dir = e.pos.direction_to(foe.pos)
			if e.timer <= 0.0:
				_start_attack(e, foe)
		State.ATTACK:
			if e.attack == "zero_um" or (e.def.has("beam") and bosses.cross(e) > 0):
				_burn(e)
			elif e.attack == "chifrada":
				guardian.charge(e, dt)
			if e.def.behavior == "investida":
				var step: Vector2 = e.dir * (0.0 if e.held > 0.0 else float(e.def.dash_speed)) * dt
				var from: Vector2 = e.pos
				e.pos = _world().slide(e.pos, step)
				if not e.landed and not foe.is_empty() and touches(foe.id, e.pos, strike_radius(e)):
					e.landed = true
					_bite(e, foe.id, "")
				heralds.hit_wall(e, from.distance_to(e.pos), step.length())
			elif e.def.behavior == "chefe":
				bosses.advance(e, dt)
			if e.timer <= 0.0:
				_set_state(e, State.RECOVERY, RECOVERY_TIME)
		State.RETREAT:
			_walk(e, e.pos.direction_to(e.home), dt)
			if e.timer <= 0.0:
				e.home = e.pos  # preso num obstáculo: passa a morar aqui
			if e.pos.distance_to(e.home) < 10.0:
				e.hp = e.max_hp
				e.hitters = {}
				_set_state(e, State.IDLE, 1.0)


## Dano da criatura, menor enquanto ela está enfraquecida.
func _enemy_damage(e: Dictionary) -> float:
	return float(e.def.damage) * (1.0 - e.weak_pct / 100.0 if e.weak > 0.0 else 1.0) * domain.foe_damage(e)


func _speed(e: Dictionary) -> float:
	if e.held > 0.0:
		return 0.0
	return float(e.def.speed) * (float(_alchemy_rules().slow_factor) if e.slow > 0.0 else 1.0) * perks.enemy_speed(e.pos) * profiles.speed_mult(e) * domain.pace(e)


## Distância em que a criatura enxerga este jogador.
func _sight(e: Dictionary, pid: String) -> float:
	var base := maxf(float(e.def.sight), ROOM_SIGHT) if _map is DungeonMap else float(e.def.sight)
	return base * maxf(0.2, 1.0 + float(_alchemy().mods(pid).get("sight_pct", 0.0)) / 100.0)


func _chase(e: Dictionary, foe: Dictionary, dt: float) -> void:
	e.target = foe.id
	var to: Vector2 = e.pos.direction_to(foe.pos)
	e.dir = to
	if e.open_left > 0.0:
		return  # cansado do golpe forte: é a hora de bater
	var sight := _map.has_sight(e.pos, foe.pos)
	if e.def.behavior == "chefe" and not e.raged and e.fades <= 0.0 and e.hp <= e.max_hp / 2.0:
		_enrage(e)
	if sight and e.blind <= 0.0 and not foe.has("decoy") and bosses.provoked(e, foe):
		e.attack = bosses.answer(e)
		notice(e.pos + Vector2(0, -12), "Sai de perto!")
		_set_state(e, State.PREPARE, maxf(DungeonDifficulty.MIN_WINDUP, float(e.def.windup) * float(BossDifficultyController.rules().heat_windup)))
		return
	if e.def.behavior == "chefe" and e.cooldown <= 0.0 and sight and e.blind <= 0.0 and not foe.has("decoy"):
		var special := bosses.choose(e, foe)
		if special != "" and director.allows_special():
			e.attack = special
			notice(e.pos + Vector2(0, -12), bosses.skill(e, special).name)
			_set_state(e, State.PREPARE, bosses.windup(e, special))
			return
	if foe.distance <= float(e.def.reach) and e.cooldown <= 0.0 and sight and e.blind <= 0.0:
		if e.def.behavior == "chefe":
			e.attack = _boss_choice(e, foe.distance)
		elif not brain.coordinator.claim(e, foe.id):
			_wait_turn(e, foe, dt)
			return
		else:
			heralds.prepare(e)  # escolhe entre o golpe próprio e o comum
		_set_state(e, State.PREPARE, maxf(DungeonDifficulty.MIN_WINDUP, float(e.def.windup) * _rage(e)))
		return
	if e.def.behavior == "atirador" and sight:
		if foe.distance < float(e.def.keep):
			_walk(e, -to, dt)
		elif foe.distance > float(e.def.reach) * 0.85:
			_walk(e, to, dt)
	elif foe.distance > _radius(e) + 5.0:
		_walk(e, brain.coordinator.steer(e, to) if e.def.behavior != "chefe" and foe.distance > float(e.def.reach) else to, dt)


## Fora da vez, procura um lado livre em volta do alvo em vez de ficar na fila.
func _wait_turn(e: Dictionary, foe: Dictionary, dt: float) -> void:
	var goal: Vector2 = brain.coordinator.spot(e, foe, dt)
	if e.pos.distance_to(goal) > 5.0:
		_walk(e, brain.coordinator.steer(e, e.pos.direction_to(goal)), dt * EnemyStateMachine.WALK)


## Golpe de contato de uma criatura comum.
func _bite(e: Dictionary, pid: String, element: String) -> void:
	var before: float = _players[pid].hp + _players[pid].shield
	_hurt_player(pid, e.level, _enemy_damage(e), element, Ailments.blow(e))
	profiles.landed(e, pid, before)


## Segunda fase do chefe: chama ajuda, ataca mais rápido e atira em círculo.
func _enrage(e: Dictionary) -> void:
	e.raged = true
	notice(e.pos, "Agora ele se zangou!")
	if e.def.has("pulse"):
		e.casts = int(e.def.pulse.every)  # a ajuda vem no próximo pulso, pelos portais
		return
	for i in int(e.def.summon_count):
		var side := Vector2.from_angle(TAU * i / int(e.def.summon_count)) * 28.0
		_summon(e, _world().slide(e.pos, side))


## Quem chega no meio da luta entra na conta da sala de `of`.
func join_room(eid: String, of: String) -> void:
	var room := room_of(of)
	if not room.is_empty():
		room.enemies.append(eid)


## Sala em que uma criatura luta, ou {}.
func room_of(eid: String) -> Dictionary:
	if _map is DungeonMap:
		for room in (_map as DungeonMap).rooms:
			if eid in room.enemies:
				return room
	return {}


## Uma criatura chamada pelo chefe. A sala só abre quando ela também cair.
func _summon(e: Dictionary, pos: Vector2) -> Dictionary:
	var eid := spawn_enemy(e.def.summon, pos, e.level)
	join_room(eid, e.id)
	return enemies[eid]


## Golpe do chefe: perto, a pancada; longe, tiros ou o feixe. Quem tem pulso
## chama ajuda de tempos em tempos, desde que a anterior já tenha caído.
func _boss_choice(e: Dictionary, distance: float) -> String:
	if e.def.get("guardian", false):
		return guardian.choice(e)
	if pulse_ready(e):
		return "pulso"
	if distance <= float(e.def.slam_radius) * 0.9:
		return "pancada"
	return "zero_um" if e.def.has("beam") else "tiros"


func pulse_ready(e: Dictionary) -> bool:
	return e.def.has("pulse") and e.casts >= int(e.def.pulse.every) and e.pulses < int(e.def.pulse.max) \
		and not enemies.values().any(func(o: Dictionary) -> bool: return o.type == e.def.summon and o.state != State.DEFEATED)


## Trechos [de, até] do feixe Zero Um, até a parede. A direção trava no começo do
## aviso, e a tela usa a mesma conta para desenhar a linha dourada.
func beam_lines(e: Dictionary) -> Array:
	if _map == null:
		return []  # o anfitrião saiu no meio do feixe
	var beam: Dictionary = e.def.beam
	var cross := bosses.cross(e)
	var amount := cross if cross > 0 else (int(beam.rage_beams) if e.raged else 1)
	var out: Array = []
	for i in amount:
		var angle := 0.0
		if cross > 0:
			angle = TAU * i / amount
		elif amount > 1:
			angle = deg_to_rad(float(beam.rage_deg)) * (float(i) / (amount - 1) - 0.5)
		var dir: Vector2 = e.dir.rotated(angle)
		var length := 0.0
		while length < float(beam.length) and _map.is_free(VillageMap.cell_of(e.pos + dir * (length + 4.0))):
			length += 4.0
		out.append([e.pos, e.pos + dir * length])
	return out


## Portais dos macacos, em volta do chefe.
func portal_points(e: Dictionary) -> Array:
	var amount := int(bosses.pulse(e).count)
	return range(amount).map(func(i: int) -> Vector2:
		return _world().slide(e.pos, Vector2.from_angle(PI + TAU * i / amount) * float(e.def.pulse.side_px)))


## O feixe aceso fere uma vez cada jogador que estiver no corredor dele.
func _burn(e: Dictionary) -> void:
	for line: Array in beam_lines(e):
		for pid: String in _players:
			if pid in e.struck or _players[pid].down:
				continue
			var at: Vector2 = _world().actor(pid).position
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[0], line[1])) <= float(e.def.beam.width) / 2.0 + 3.0:
				e.struck.append(pid)
				var s := bosses.skill(e, e.attack)
				_hurt_player(pid, e.level, _enemy_damage(e) * float(s.get("mult", 1.0)), e.def.element, Ailments.blow(e, s))


func _rage(e: Dictionary) -> float:
	return float(e.def.rage_mult) if e.raged else 1.0


func _boss_attack(e: Dictionary) -> void:
	if e.def.get("guardian", false):
		guardian.attack(e)
		return
	if e.attack == "zero_um":
		e.casts += 1
		e.struck = []
		e.timer = float(e.def.beam.time)
		return
	if e.attack == "pulso":
		e.casts = 0
		e.pulses += 1
		var crowned := int(bosses.pulse(e).elite)
		for point: Vector2 in portal_points(e):
			var mob := _summon(e, point)
			if crowned > 0 and mob.elite.is_empty():
				elites.crown(mob, elites.roll().slice(0, 1))
				crowned -= 1
		return
	if e.attack == "pancada":
		events.append({"type": "slam", "pos": e.pos, "amount": 0, "crit": false, "element": e.def.element,
			"radius": float(e.def.slam_radius)})
		crates.blast(e.pos, float(e.def.slam_radius))
		for pid: String in _players:
			if e.pos.distance_to(_world().actor(pid).position) <= float(e.def.slam_radius) and _map.has_sight(e.pos, _world().actor(pid).position):
				_hurt_player(pid, e.level, _enemy_damage(e), "", Ailments.blow(e))
		bosses.tire(e, float(BossDifficultyController.rules().slam_open_s))
		return
	var amount := int(e.def.ring_shots if e.raged else e.def.fan_shots)
	for i in amount:
		var angle := TAU * i / amount if e.raged else deg_to_rad(float(e.def.fan_deg)) * (float(i) / (amount - 1) - 0.5)
		_enemy_shot(e, e.dir.rotated(angle), 0.6)


func _enemy_shot(e: Dictionary, dir: Vector2, strength := 1.0) -> void:
	shots.append({"pos": e.pos, "vel": dir * float(e.def.shot_speed), "left": 170.0, "flown": 0.0, "hold": shot_hold(e.pos),
		"owner": "", "weapon": {"id": e.get("type", "")}, "damage": _enemy_damage(e) * strength, "element": e.def.element,
		"level": e.level, "ailment": Ailments.of(e)})


## Quanto um tiro espera parado: só quando nasce encostado num jogador, para ele
## ter tempo de sair.
func shot_hold(pos: Vector2) -> float:
	for pid: String in _players:
		if touches(pid, pos, ENEMY_RADIUS):
			return SHOT_HOLD
	return 0.0


## Anda e, se bater de frente em algo, tenta contornar pelo lado. Na masmorra,
## quem persegue segue o caminho livre até o alvo por um instante.
func _walk(e: Dictionary, dir: Vector2, dt: float) -> void:
	var step := _speed(e) * dt
	e.detour = maxf(0.0, e.get("detour", 0.0) - dt)
	if e.detour > 0.0 and not e.route.is_empty():
		var spot := VillageMap.center_of(e.route[0])
		var way: Vector2 = e.pos.direction_to(spot)
		if EnemyBase.is_one(e):
			way = brain.coordinator.steer(e, way)  # dois no mesmo caminho não andam colados
		e.pos = _world().slide(e.pos, way * minf(step, maxf(1.0, e.pos.distance_to(spot))))
		if e.pos.distance_to(spot) < 5.0:
			e.route.pop_front()
		return
	var next: Vector2 = _world().slide(e.pos, dir * step)
	var stuck: bool = next.distance_to(e.pos) < step * 0.3
	if step > 0.0 and _map is DungeonMap and _find_route(e, dir, stuck):
		return
	if stuck:
		var side := dir.orthogonal() * (1.0 if hash(e.id) % 2 == 0 else -1.0)
		next = _world().slide(e.pos, side * step)
	e.pos = next


## Traça o contorno das caixas quando a criatura vai na direção do alvo e não o
## vê, ou quando travou numa quina.
func _find_route(e: Dictionary, dir: Vector2, stuck: bool) -> bool:
	var goal: Vector2 = _world().actor(e.target).get("position", Vector2.INF)
	if goal == Vector2.INF or dir.dot(e.pos.direction_to(goal)) < 0.3 or (not stuck and _map.has_sight(e.pos, goal)):
		return false
	e.route = (_map as DungeonMap).route(VillageMap.cell_of(e.pos), VillageMap.cell_of(goal))
	e.detour = DETOUR_TIME
	return not e.route.is_empty()


## A direção é travada aqui: quem se moveu durante o aviso escapa da investida.
func _start_attack(e: Dictionary, foe: Dictionary) -> void:
	e.cooldown = float(e.def.cooldown) * _rage(e)
	e.landed = false
	_set_state(e, State.ATTACK, float(e.def.get("dash_time", ATTACK_ANIM)))
	if foe.is_empty():
		return
	if heralds.perform(e, foe):
		return
	match e.def.behavior:
		"perseguidor":
			if foe.distance <= float(e.def.reach) + EnemyCombat.BITE_ROOM and not foe.has("decoy") and _map.has_sight(e.pos, foe.pos) \
					and absf(e.dir.angle_to(e.pos.direction_to(foe.pos))) <= deg_to_rad(EnemyCombat.BITE_ARC) / 2.0:
				_bite(e, foe.id, e.def.element)
		"atirador":
			_enemy_shot(e, e.dir)
		"chefe":
			if e.def.get("guardian", false) or e.attack in ["pancada", "tiros", "zero_um", "pulso"]:
				_boss_attack(e)
			else:
				bosses.perform(e, foe)


# --- Projéteis


func _tick_shots(dt: float) -> void:
	var alive: Array = []
	for s: Dictionary in shots:
		if s.get("expired_syn", false):
			continue
		if s.get("hold", 0.0) > 0.0:
			s.hold -= dt
			alive.append(s)
			continue
		var course := tricks.steer(s, dt)
		if course != "voa":
			if course == "espera":
				alive.append(s)
			continue
		var guided := domain.active(s.owner)
		if guided:
			var best := INF
			var aim: Vector2 = s.pos
			for foe: Dictionary in domain.targets(domain.room):
				var distance: float = s.pos.distance_to(foe.pos)
				if distance < best and not s.get("struck", {}).has(foe.id):
					best = distance
					aim = foe.pos
			if best < INF and best > 0.01:
				s.vel = s.pos.direction_to(aim) * s.vel.length()
				s.left = maxf(s.left, best + SHOT_STEP)
		var motion: Vector2 = s.vel * dt
		var steps := maxi(1, ceili(motion.length() / SHOT_STEP))
		var flying := true
		for i in steps:
			s.pos += motion / steps
			s.left -= motion.length() / steps
			s.flown += motion.length() / steps
			if s.left <= 0.0 or (not guided and not _map.has_sight(s.pos, s.pos)):
				if s.owner != "" and not s.get("back", false):
					crates.shot(s.pos)
				if s.left > 0.0 and int(s.get("ricochets", 0)) > 0 and not s.get("back", false):
					_bounce(s, motion / steps)
					break  # segue na direção nova no próximo passo
				var returning: bool = s.get("back", false)
				if not tricks.outlive(s, motion / steps):
					flying = false
					if s.left > 0.0:
						events.append({"type": "spark", "pos": s.pos, "amount": 0, "crit": false, "element": s.element})
					break
				if not returning:
					break  # mudou de rumo: o resto fica para o próximo tick
			var course_before: Vector2 = s.vel
			if _shot_landed(s):
				flying = false
				break
			if s.vel != course_before:
				break
		if flying:
			alive.append(s)
	shots = alive


## Volta para antes da parede e inverte o eixo que bateu.
func _bounce(s: Dictionary, step: Vector2) -> void:
	s.ricochets -= 1
	s.pos -= step
	var side := not _map.has_sight(s.pos + Vector2(step.x, 0), s.pos + Vector2(step.x, 0))
	var ahead := not _map.has_sight(s.pos + Vector2(0, step.y), s.pos + Vector2(0, step.y))
	if side or not ahead:
		s.vel.x = -s.vel.x
	if ahead or not side:
		s.vel.y = -s.vel.y


func _shot_landed(s: Dictionary) -> bool:
	if s.owner == "":
		var foe := _nearest_player(s.pos)
		# Uma forma grande pode ser atingida mesmo com outro jogador mais perto.
		if foe.is_empty() or not touches(foe.id, s.pos, 0.0):
			foe = {}
			for pid: String in _players:
				if not _players[pid].down and _players[pid].mist_left <= 0.0 and touches(pid, s.pos, 0.0):
					foe = {"id": pid}
		if foe.is_empty():
			return false
		var guard: Dictionary = _players[foe.id]
		var pan := weapon(foe.id)
		if pan.has("parry_s") and guard.parry_left <= 0.0 and not _world().is_dodging(foe.id):
			guard.parry_left = float(pan.parry_s)
			events.append({"type": "block", "pos": s.pos, "amount": 0, "crit": false, "element": ""})
			if pan.get("reflect", false):
				tricks.reflect(s, foe.id, pan)
				return false
			return true
		if skills.deflects(foe.id):
			events.append({"type": "block", "pos": s.pos, "amount": 0, "crit": false, "element": ""})
			return true
		_hurt_player(foe.id, s.level, s.damage * (1.0 + _character().trait_of(foe.id, "shot_taken_pct") / 100.0), s.element, {"ailment": s.get("ailment", "")})
		return not _world().is_dodging(foe.id)
	for e: Dictionary in enemies.values():
		if e.state == State.DEFEATED or s.pos.distance_to(e.pos) > _radius(e) + 2.0 or s.get("struck", {}).has(e.id) or commander.lets_through(e, s):
			continue
		var dir: Vector2 = s.vel.normalized()
		var area := float(s.weapon.area)
		var center: Vector2 = e.pos
		training.swing = s.get("swing", 0)
		_hit_enemy(e, s.owner, s.weapon, dir, s.strength)
		if s.weapon.get("id", "") == Jokenpo.BOMB:
			jokenpo.boomed(s.owner, center)
		if area > 0.0:
			for other: Dictionary in enemies.values():
				if other.id != e.id and other.state != State.DEFEATED and center.distance_to(other.pos) <= area:
					_hit_enemy(other, s.owner, s.weapon, dir, s.strength)
		training.swing = 0
		return not tricks.after_hit(s, e)
	return false


# --- Intenções


## Segurar o botão repete o ataque; um toque vale um golpe. No modo manual, a
## tela manda só `tap`.
func _on_attack_input(intent: Dictionary) -> Dictionary:
	if not _players.has(intent.player_id):
		return Intent.fail("not_in_world")
	var p: Dictionary = _players[intent.player_id]
	p.attacking = intent.payload.get("hold") == true and not p.down
	if p.attacking or intent.payload.get("tap") == true:
		p.tap_left = TAP_TIME
		downed.interrupt(intent.player_id)
	return Intent.ok()


## Poder, técnica e habilidade de arma interrompem a reanimação de quem as usa.
## `strikes`: é golpe, e quem está sem o Hexu não consegue.
func _busy_hands(intent: Dictionary, action: Callable, strikes := false) -> Dictionary:
	if strikes and _powers.upgrades.helpless(intent.player_id):
		return Intent.fail("helpless")
	var before := events.size()
	var result: Dictionary = action.call(intent.player_id)
	moves.keep(before)
	if result.ok:
		downed.interrupt(intent.player_id)
	return result


func _on_swap(intent: Dictionary) -> Dictionary:
	if player(intent.player_id).get("down", false):
		return Intent.fail("down")
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var l := loadout(intent.player_id)
	l.active = 1 - int(l.active)
	return Intent.ok({"player_id": intent.player_id, "equipment": l.duplicate(true)})


## Coloca uma arma do jogador em um dos dois espaços. Se ela já estiver no
## outro, troca. `weapon` é o instance_id ou o id do modelo.
func _on_equip(intent: Dictionary) -> Dictionary:
	if player(intent.player_id).get("down", false):
		return Intent.fail("down")
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var asked := str(intent.payload.get("weapon", ""))
	var owned: Dictionary = _forge().find(intent.player_id, asked)
	if owned.is_empty():
		return Intent.fail("not_owned" if DataRegistry.has_def("weapons", asked) else "unknown_weapon")
	if int(_character().sheet(intent.player_id).progression.level) < int(_forge().stats(owned).min_level):
		return Intent.fail("level_too_low")
	var weapon_id: String = owned.instance_id
	var raw: Variant = intent.payload.get("slot")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) not in [0, 1]:
		return Intent.fail("bad_slot")
	var slot := 1 - Jokenpo.SLOT if Jokenpo.owns(_character().sheet(intent.player_id)) else int(raw)
	var l := loadout(intent.player_id)
	# Os punhos cabem nos dois espaços: escolhê-los sempre tira a arma dali.
	if l.weapons[1 - slot] == weapon_id and owned.def_id != "punhos":
		l.weapons[1 - slot] = l.weapons[slot]
	l.weapons[slot] = weapon_id
	return Intent.ok({"player_id": intent.player_id, "equipment": l.duplicate(true)})


## Guarda os punhos: os dois espaços ficam com a mesma arma, e o botão Arma não cai
## mais neles. Uma arma nova ou os próprios punhos ocupam o espaço de volta.
func _on_put_away(intent: Dictionary) -> Dictionary:
	if player(intent.player_id).get("down", false):
		return Intent.fail("down")
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	var l := loadout(intent.player_id)
	if Jokenpo.owns(_character().sheet(intent.player_id)):
		return Intent.fail("nothing_else")  # o outro espaço é da postura
	var fists_id: String = _forge().find(intent.player_id, "punhos").instance_id
	var slot: int = l.weapons.find(fists_id)
	if slot < 0 or l.weapons[1 - slot] == fists_id:
		return Intent.fail("nothing_else")
	l.weapons[slot] = l.weapons[1 - slot]
	return Intent.ok({"player_id": intent.player_id, "equipment": l.duplicate(true)})


func _on_target(intent: Dictionary) -> Dictionary:
	if not _players.has(intent.player_id):
		return Intent.fail("not_in_world")
	var target := str(intent.payload.get("id", ""))
	if target != "" and not enemies.has(target):
		return Intent.fail("unknown_target")
	_players[intent.player_id].target = target
	return Intent.ok()


## Sozinho, quem cai volta à vila com a vida cheia e nada permanente se perde.
## Em grupo, quem decide é DownedSystem.
func _on_recover(intent: Dictionary) -> Dictionary:
	if not player(intent.player_id).get("down", false):
		return Intent.fail("not_down")
	if downed.party():
		return Intent.fail("wait")
	_players.clear()
	_world().travel_to("vila")  # refaz os jogadores, já de pé
	return Intent.ok({"player_id": intent.player_id})


# --- Rede: o host copia, o cliente aplica


func net_state() -> Dictionary:
	var out := {"players": {}, "enemies": [], "shots": [], "offer": blessings.offer, "picks": blessings.picks,
		"turrets": specs.turrets.map(func(t: Dictionary) -> Array: return [t.kind, t.pos, t.left]),
		"zones": skills.zones.map(func(z: Dictionary) -> Array: return [z.skill, z.owner, z.pos, z.left]),
		"domain": domain.snapshot(), "missiles": missiles.snapshot(), "scrap": _powers.upgrades.snapshot(), "guardian": guardian.snapshot(), "goal": goals.snapshot(), "wave": waves.snapshot(), "allies": tricks.net_state(), "training": training.net_state(),
		"things": perks.things.map(func(t: Dictionary) -> Array: return [t.kind, t.pos, t.left, t.owner])}
	for pid: String in _players:
		var p: Dictionary = _players[pid]
		out.players[pid] = [p.hp, p.max_hp, p.down, p.attack_left, p.since_attack, p.attack_dir, p.target, p.down_time,
			p.shield, p.max_shield, p.alcoholism, p.max_alcoholism,
			p.power, p.power_left, p.power_rest, p.after, p.after_left, p.zone, p.copied, p.helping, p.help_time,
			p.tech_rest, p.mist_left, p.shape, p.copied_from, p.skill_rest, p.power_time, p.zone_px,
			p.step, p.charge, p.focus_left, DownedSystem.net_state(p), Ailments.pack(p), p.aim, p.lent,
			p.better, p.scraps, p.echo, p.echo_dir, p.echo_rest, p.pick, p.pick_left, Jokenpo.pack(p), p.weak, p.after_weak]
	for e: Dictionary in enemies.values():
		if _in_net_range(e.pos):
			out.enemies.append([e.id, e.type, e.pos, e.hp, e.max_hp, e.state, e.timer, e.dir, e.slow, e.attack, e.raged, e.hen,
				e.span, e.side, e.elite, e.fades, e.mood, e.spot, e.flash, e.hand, e.pose])
			if e.has("syn"):
				out.enemies.back().append(e.syn.duplicate(true))
	out["alive"] = PackedInt32Array(out.enemies.map(func(e: Array) -> int: return tag(e[0])))
	for s: Dictionary in shots:
		out.shots.append([s.pos, s.vel, s.flown, s.owner, s.weapon.get("id", ""), s.element])
		if s.has("syn_owner"):
			out.shots.back().append(s.syn_owner)
	out["hazards"] = brain.combat.hazards.map(func(h: Dictionary) -> Array:
		return [h.kind, h.pos, h.radius, h.delay, h.warn, h.left, h.span, h.element, h.get("way", Vector2.ZERO)])
	return out


func _in_net_range(pos: Vector2) -> bool:
	for pid: String in _world().player_ids():
		if pos.distance_to(_world().actor(pid).position) <= NET_DISTANCE:
			return true
	return false


## Número curto que faz as vezes do id na lista de quem existe: o id inteiro de
## cada criatura ocupava quase metade do pacote.
static func tag(eid: String) -> int:
	return eid.hash() & 0x7fffffff


func net_apply(data: Dictionary) -> void:
	domain.apply(data.get("domain", {}))
	guardian.apply(data.guardian)
	goals.apply(data.goal)
	waves.apply(data.wave)
	_players.clear()
	for pid: String in data.players:
		var p: Array = data.players[pid]
		_players[pid] = {"hp": p[0], "max_hp": p[1], "down": p[2], "attack_left": p[3], "since_attack": p[4],
			"attack_dir": p[5], "target": p[6], "down_time": p[7], "shield": p[8], "max_shield": p[9],
			"alcoholism": p[10], "max_alcoholism": p[11], "power": p[12], "power_left": p[13], "power_rest": p[14],
			"after": p[15], "after_left": p[16], "zone": p[17], "copied": p[18],
			"helping": p[19], "help_time": p[20], "tech_rest": p[21], "mist_left": p[22], "shape": p[23], "copied_from": p[24], "skill_rest": p[25],
			"power_time": p[26], "zone_px": p[27], "step": p[28], "charge": p[29], "focus_left": p[30], "ails": Ailments.unpack(p[32]), "aim": p[33], "lent": p[34],
			"better": p[35], "scraps": p[36], "echo": p[37], "echo_dir": p[38], "echo_rest": p[39], "pick": p[40], "pick_left": p[41], "weak": p[43], "after_weak": p[44]}
		_players[pid].merge(Jokenpo.unpack(p[42]))
		DownedSystem.net_apply(_players[pid], p[31])
	training.net_apply(data.training)
	blessings.offer = data.offer
	blessings.picks = data.picks
	for eid: String in enemies.keys():
		if tag(eid) not in data.alive:
			enemies.erase(eid)
	net_apply_enemies(data.enemies)
	net_apply_loose(data)


## Partes que o host pode mandar em outro pacote quando a luta está cheia (ver
## NetworkModule.split). A que não veio fica como estava.
func net_apply_loose(data: Dictionary) -> void:
	if data.has("zones"):
		skills.zones = data.zones.map(func(z: Array) -> Dictionary: return {"skill": z[0], "owner": z[1], "pos": z[2], "left": z[3]})
	if data.has("allies"):
		tricks.net_apply(data.allies)
	if data.has("missiles"):
		missiles.apply(data.missiles)
	if data.has("scrap"):
		_powers.upgrades.apply(data.scrap)
	if data.has("turrets"):
		specs.turrets = data.turrets.map(func(t: Array) -> Dictionary: return {"kind": t[0], "pos": t[1], "left": t[2]})
	if data.has("things"):
		perks.things.assign(data.things.map(func(t: Array) -> Dictionary: return {"kind": t[0], "pos": t[1], "left": t[2], "owner": t[3]}))
	if data.has("hazards"):
		brain.combat.hazards = data.hazards.map(func(h: Array) -> Dictionary:
			return {"kind": h[0], "pos": h[1], "radius": h[2], "delay": h[3], "warn": h[4], "left": h[5], "span": h[6], "element": h[7], "way": h[8]})
	if data.has("shots"):
		shots.clear()
		for n: Array in data.shots:
			shots.append({"pos": n[0], "vel": n[1], "flown": n[2], "owner": n[3],
				"weapon": _shot_weapon(n[3], n[4]), "element": n[5]})
			if n.size() > 6:
				shots.back().syn_owner = n[6]


## Criaturas que o host descreveu. As que não vieram ficam como estavam.
func net_apply_enemies(rows: Array) -> void:
	for n: Array in rows:
		if not enemies.has(n[0]):
			enemies[n[0]] = {"id": n[0], "type": n[1], "def": DataRegistry.get_def("enemies", n[1]), "pos": n[2]}
		if n.size() > 21:
			enemies[n[0]].syn = n[21]
		enemies[n[0]].merge({"net_pos": n[2], "hp": n[3], "max_hp": n[4], "state": n[5], "timer": n[6],
			"dir": n[7], "slow": n[8], "attack": n[9], "raged": n[10], "hen": n[11],
			"span": n[12], "side": n[13], "elite": n[14], "fades": n[15], "mood": n[16], "spot": n[17], "flash": n[18], "hand": n[19], "pose": n[20]}, true)


## Arma de um tiro que veio do host: a da mão do dono, com o visual dela, ou só o modelo.
func _shot_weapon(owner: String, def_id: String) -> Dictionary:
	if def_id == "":
		return {}
	if owner == "":
		return {"id": def_id}  # quem atirou, ou o aviãozinho do Rei do Jokenpô
	if def_id.begins_with(Jokenpo.PREFIX):  # não está no catálogo, e a mão pode já ser outra
		return {"id": def_id, "jo": true}
	var w := weapon(owner)
	return w if w.get("id", "") == def_id else DataRegistry.get_def("weapons", def_id)


## Entre dois estados do host, só continua os movimentos já conhecidos.
func net_advance(delta: float) -> void:
	for pid: String in _players:
		var p: Dictionary = _players[pid]
		if p.power == "invocacao" and p.better:
			p.zone = _world().actor(pid).get("position", p.zone)  # Procissão
		p.attack_left = maxf(0.0, p.attack_left - delta)
		p.since_attack += delta
		for key: String in ["power_left", "power_rest", "after_left", "tech_rest", "mist_left", "skill_rest", "focus_left", "pick_left"]:
			p[key] = maxf(0.0, p[key] - delta)
		if p.charge >= 0.0:
			p.charge += delta
		if p.down:
			p.down_time += delta
	downed.net_advance(delta)
	for z: Dictionary in skills.zones:
		z.left -= delta
	for h: Dictionary in brain.combat.hazards:
		h["delay" if h.delay > 0.0 else "left"] -= delta
	guardian.advance(delta)
	waves.advance(delta)
	if not goals.view.is_empty():
		goals.view.left = maxf(0.0, goals.view.left - delta)
	for e: Dictionary in enemies.values():
		e.timer -= delta
		e.flash = maxf(0.0, e.flash - delta)
		e.pos = _world().net_glide(e.pos, e.net_pos, delta)
	for s: Dictionary in shots:
		s.pos += s.vel * delta
		s.flown += s.vel.length() * delta


func net_clear() -> void:
	domain.apply({})
	guardian.reset()
	goals.reset()
	waves.reset()
	heralds.reset()
	training.net_apply({})
	enemies.clear()
	shots.clear()
	brain.combat.hazards.clear()
	_players.clear()
	blessings.offer = {}
	blessings.picks = []
	perks.things.clear()
	specs.reset()
	paths.reset()
	skills.reset()
	tricks.reset()


## Abre um baú ou bebe da fonte, para o grupo todo e uma vez só, ou pega um item
## do chão, só para quem pediu.
func _on_use(intent: Dictionary) -> Dictionary:
	if not _players.has(intent.player_id):
		return Intent.fail("not_in_world")
	if _players[intent.player_id].down:
		return Intent.fail("down")
	var feature: Dictionary = _world().near_feature(intent.player_id)
	var rarity := ""
	match feature.get("kind", ""):
		"bau":
			rarity = Blessings.roll_rarity(rng.randf(), party_luck())
			if feature.has("good"):  # só nas Ruínas Antigas: comum no meio, melhor depois do chefe
				rarity = "comum" if not feature.good else ("raro" if rarity == "comum" else rarity)
			for pid: String in _players:
				specs.count(pid, "abrir")
			_world().scatter(_world().near_feature_cell(intent.player_id), _chest_loot(rarity, "incomum" if feature.get("good", false) else "comum"))
		"bau_trancado":
			var err := finds.unlock(intent.player_id, feature)
			if err != "":
				return Intent.fail(err)
			var least := Blessings.RARITIES.find(str(DungeonFinds.rules().lock_rarity))
			rarity = Blessings.RARITIES[maxi(least, Blessings.RARITIES.find(Blessings.roll_rarity(rng.randf(), party_luck())))]
			for pid: String in _players:
				specs.count(pid, "abrir")
			_world().scatter(_world().near_feature_cell(intent.player_id), _chest_loot(rarity, "incomum") + [{"kind": "item",
				"item": "ferro_bruto", "amount": perks.materials(int(DungeonFinds.rules().lock_ore))}])
		"arma", "item":
			return _pick_up(intent.player_id, feature)
		"recurso":
			return finds.gather(intent.player_id, feature)
		"rachadura":
			return finds.break_wall(feature)
		DrinkFinds.KIND:
			return _alchemy().finds.open(intent.player_id, feature)
		"fonte":
			for p: Dictionary in _players.values():
				if not p.down:
					p.ails.clear()
					p.hp = float(p.max_hp)
					p.shield = float(p.max_shield)
					p.alcoholism = float(p.max_alcoholism)
		DungeonMap.STATUE:
			wake_statue(intent.player_id)
			return Intent.ok({"kind": feature.kind, "rarity": rarity})
		"altar":
			if not downed.use_altar(intent.player_id):
				return Intent.fail("no_one")
		_:
			return Intent.fail("too_far")
	feature.used = true
	return Intent.ok({"kind": feature.kind, "rarity": rarity})


## O que sai de um baú: três ingredientes, uma bebida e sempre uma arma, de raridade e tipo
## sorteados. Fica tudo no chão, e cada jogador escolhe o que pegar da sua parte.
func _chest_loot(rarity: String, least := "comum") -> Array:
	var loot: Array = [{"kind": "arma", "weapon": roll_weapon(least)}]
	var kinds := Array(DataRegistry.list_ids("ingredients"))
	for i in 3:
		loot.append({"kind": "item", "item": kinds.pop_at(rng.randi_range(0, kinds.size() - 1)),
			"amount": perks.materials(int(DataRegistry.get_def("balance", "bencaos").chest_amount[rarity]))})
	return loot + _alchemy().finds.loot()


## A arma cabe no nível do grupo.
func fits_party(def_id: String) -> bool:
	return int(DataRegistry.get_def("weapons", def_id).min_level) <= _party_level()


## Sorteia primeiro a raridade, que melhora com a sorte do grupo, e depois a
## arma, entre as dos baús desta parada que o grupo já consegue usar. Sem
## nenhuma da raridade, desce um degrau. Sem nenhuma mesmo, sai uma das lojas.
## `least` é a raridade mais baixa que serve, se houver arma dela.
func roll_weapon(least := "comum") -> String:
	var chances: Dictionary = DataRegistry.get_def("balance", "armas_achadas").chances
	var roll := rng.randf() * 100.0 - party_luck() - perks.treasure_pct()
	var at := 0
	for i in WEAPON_RARITIES.size():
		if roll < float(chances[WEAPON_RARITIES[i]]):
			at = i
			break
		roll -= float(chances[WEAPON_RARITIES[i]])
	at = mini(at, WEAPON_RARITIES.find(least))
	var stop: String = _forge().stop_here()
	for pool: Array in [WeaponStock.from(stop, "bau"), WeaponStock.from(stop, "loja"), WeaponStock.from("vila_inicial", "loja")]:
		for i in range(at, WEAPON_RARITIES.size()):
			var options := pool.filter(func(id: String) -> bool:
				return DataRegistry.get_def("weapons", id).rarity == WEAPON_RARITIES[i] and fits_party(id))
			if not options.is_empty():
				return options[rng.randi_range(0, options.size() - 1)]
	return "bastao_de_madeira"


## Pega um item do chão. O que não cabe continua lá; uma arma a mais troca com a
## da mão (forge.pick_up).
func _pick_up(pid: String, feature: Dictionary) -> Dictionary:
	var picked := feature.duplicate(true)
	if feature.kind == "arma":
		var got: Dictionary = _forge().pick_up(pid, feature)
		if got.has("error"):
			return Intent.fail(got.error)
		picked["left"] = got.left
		return Intent.ok(picked)
	picked.amount = _alchemy().receive(pid, feature.item, int(feature.amount))
	if picked.amount < 1:
		return Intent.fail("full")
	feature.taken.append(pid)
	return Intent.ok(picked)


func _on_level_up(player_id: String, _level: int) -> void:
	if _players.has(player_id):
		domain.bind_player(player_id)
	_world().refresh_stats(player_id)
	grow(player_id)
	if _players.has(player_id) and not _players[player_id].down:
		var p: Dictionary = _players[player_id]
		p.hp = minf(p.max_hp, p.hp + p.max_hp * float(CharacterRules.balance().level_up_heal_pct) / 100.0)
		events.append({"type": "level", "pos": _world().actor(player_id).position, "amount": 0, "crit": false, "element": ""})


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "combate")


func _alchemy_rules() -> Dictionary:
	return DataRegistry.get_def("balance", "alquimia")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _pets() -> GameModule:
	return ModuleRegistry.get_module("pets")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for w in DataRegistry.list_defs("weapons"):
		if float(w.cost) < 0.0 or float(w.cost) > MAX_COST or float(w.crit_pct) <= 0.0 or float(w.crit_pct) > 100.0:
			errs.append("arma %s com Alcoolismo ou crítico fora do limite" % w.id)
		if not ResourceLoader.exists("res://assets/weapons/mao/%s.png" % w.sprite):
			errs.append("arma %s sem sprite" % w.id)
		for folder: String in {"corpo": ["corpo", "efeito"], "golpe": ["golpe"]}.get(w.get("art", ""), ["ataque"]):
			if not ResourceLoader.exists("res://assets/weapons/%s/%s.png" % [folder, w.sprite]):
				errs.append("arma %s sem animação de ataque" % w.id)
		if (w.kind == "projetil" or w.has("reflect")) and not ResourceLoader.exists("res://assets/weapons/projeteis/%s.png" % w.sprite):
			errs.append("arma %s sem projétil" % w.id)
	var names: Dictionary = DataRegistry.get_def("balance", "maestria").names
	for c in DataRegistry.list_defs("combat_classes"):
		if not ResourceLoader.exists("res://assets/classes/%s.png" % c.id):
			errs.append("classe %s sem ícone" % c.id)
		if not c.categories.all(func(id: String) -> bool: return names.has(id)) \
				or not c.weapons.all(func(id: String) -> bool: return DataRegistry.has_def("weapons", id)):
			errs.append("classe %s com domínio que não existe" % c.id)
	for e in DataRegistry.list_defs("enemies"):
		if e.behavior == EnemyBase.BEHAVIOR:
			errs.append_array(EnemyBase.problems(e))
		elif not ResourceLoader.exists("res://assets/creatures/%s.png" % e.sprite):
			errs.append("criatura %s sem sprite" % e.id)
		for element: String in ([] if e.behavior == Training.DUMMY or e.id == PrologueModule.RIVAL else [e.element, e.weakness]):
			if not DataRegistry.has_def("elements", element):
				errs.append("criatura %s com elemento inexistente %s" % [e.id, element])
	errs.append_array(BossDifficultyController.problems())
	errs.append_array(EnemyProfiles.problems())
	errs.append_array(Ailments.problems())
	errs.append_array(DungeonQuirks.problems())
	errs.append_array(BossHeralds.problems())
	errs.append_array(domain.boss.problems())
	errs.append_array(WeaponMoves.problems())
	errs.append_array(ClassPaths.problems())
	for s: String in Ritual.CLASS_WEAPON.values():
		if int(DataRegistry.get_def("weapons", s).get("min_level", 99)) > 1:
			errs.append("especialidade %s sem arma de nível 1" % s)
	return errs
