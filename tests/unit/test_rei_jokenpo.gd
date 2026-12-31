extends TestCase
## Módulo 06: o Rei do Jokenpô (ReiJokenpo) — as mãos, os golpes, a mão que quebra
## a forma e o prêmio por derrotá-lo.

const DT := 0.05
const ACTS := {"pedra": ["calcamento", "meteoro"], "tesoura": ["picote", "retalho", "geral"], "papel": ["dobradura", "revoada"]}

var _seq := 0
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(lineage := "mendigo") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	_character.sheet(pid).progression.level = 20
	_world.enter_village(pid, "ardor", 5)
	_world.start_expedition("corte_jokenpo", 5)
	_world._open_floor("corte_jokenpo", 3)
	_combat.rng.seed = 4
	_combat.tick(0.0)
	return pid


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)


## O Rei no meio da sala dele, de frente para o jogador, com a primeira mão já tirada.
func _king(pid: String, hand: String) -> Dictionary:
	var e: Dictionary = {}
	for one: Dictionary in _combat.enemies.values():
		if ReiJokenpo.is_king(one) and one.fades <= 0.0:
			e = one
	if e.is_empty():
		var room: Dictionary = (_world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
		e = _combat.enemies[_combat.spawn_enemy(ReiJokenpo.TYPE, VillageMap.center_of(room.rect.get_center()), 5)]
		room.enemies.append(e.id)
	for id: String in _combat.enemies.keys():
		if id != e.id:
			_combat.enemies.erase(id)
	for room in (_world.map as DungeonMap).rooms:
		room.enemies = [e.id] if e.id in room.enemies else []
	var spot: Dictionary = _combat.room_of(e.id)
	e.pos = VillageMap.center_of(spot.rect.get_center())
	_world.actor(pid).position = e.pos + Vector2(60, 0)
	e.max_hp = 100000
	e.hp = 100000
	e.state = _combat.State.CHASE
	e.dir = Vector2.RIGHT
	_tick(pid, 0.5)
	e.king.merge({"act": "", "queue": [], "round": 60.0, "last": hand}, true)
	e.hand = hand
	return e


func _tick(pid: String, seconds: float, safe := true) -> void:
	for i in roundi(seconds / DT):
		if safe:
			_combat.player(pid).grace = 1.0
		_combat.tick(DT)


func test_hands_never_repeat() -> void:
	var pid := _enter()
	var e := _king(pid, "pedra")
	var last := "pedra"
	for i in 12:
		e.king.round = 0.0
		_combat.king._joken(e)
		check_eq([e.hand, e.pose], ["", "joken"], "a mão apareceu antes da hora")
		_tick(pid, 1.4)
		check(e.hand in Jokenpo.HANDS and e.hand != last, "repetiu a mão %s" % e.hand)
		last = e.hand
	_leave()


func test_every_attack() -> void:
	var pid := _enter()
	for hand: String in ACTS:
		check_eq(ReiJokenpo.SKILLS[hand], ACTS[hand])
		for act: String in ACTS[hand]:
			var e := _king(pid, hand)
			e.open_left = 0.0
			_combat.brain.combat.hazards.clear()
			_combat.shots.clear()
			_combat.king._begin(e, _combat._nearest_player(e.pos), act)
			check_eq(e.pose, "prepara", act + " não avisou")
			var kinds := {}
			var planes := 0
			var copies := 0
			var waited := 0.0
			while e.king.act == act and waited < 14.0:
				_tick(pid, DT)
				waited += DT
				for h: Dictionary in _combat.brain.combat.hazards:
					kinds[h.kind] = true
				planes = maxi(planes, _combat.shots.size())
				copies = maxi(copies, _combat.king._copies(e).size())
			check(waited < 14.0, act + " não acabou")
			check(e.open_left > 0.0, act + " não cansou o Rei")
			check_eq(_combat.king._copies(e).size(), 0, "sobrou cópia")
			match act:
				"calcamento": check(kinds.has("rocha"), "sem rochas")
				"meteoro": check(kinds.has("meteoro"), "sem meteoro")
				"picote": check(kinds.has("corte"), "sem cortes")
				"retalho": check(kinds.has("retalho"), "sem retalho")
				"geral": check(kinds.has("geral") and kinds.has("vulto") and kinds.has("corte"), "faltou parte: %s" % [kinds.keys()])
				"dobradura": check(copies == 3 and planes >= 4, "cópias %d, aviões %d" % [copies, planes])
				"revoada": check(kinds.has("fila") and planes >= 3, "aviões %d" % planes)
	_leave()


## O Corta Geral pega a sala inteira: andar não salva, esquivar salva sempre, com folga
## antes e depois do corte, e a esquiva mais lenta recarrega entre um corte e outro.
func test_the_room_cut_needs_a_dodge() -> void:
	var pid := _enter()
	var a: Dictionary = _world.actor(pid)
	a.dodge_wait = 1.5
	var p: Dictionary = _combat.player(pid)
	for when: float in [-1.0, 0.02, 0.15, -0.08]:  # segundos antes do corte; -1: não esquiva
		var e := _king(pid, "tesoura")
		a.dodge_wait = 1.5
		_combat.brain.combat.hazards.clear()
		_combat.king._begin(e, _combat._nearest_player(e.pos), "geral")
		var hurt := 0
		var cuts := {}
		var asked := {}
		while e.king.act == "geral" and cuts.size() < 4:
			var marks: Array = _combat.brain.combat.hazards.filter(func(h: Dictionary) -> bool: return h.kind == "geral")
			if cuts.size() == 3 and marks.is_empty():
				break
			for h: Dictionary in marks:
				var id := str(h.pos) + str(h.way)
				cuts[id] = true
				var until: float = h.delay if h.delay > 0.0 else h.left - h.span
				if when > -1.0 and until <= when and not asked.has(id):
					asked[id] = true
					check_eq(_send(pid, "world.dodge").ok, true, "a esquiva não recarregou")
			p.grace = 0.0
			p.hp = p.max_hp
			p.shield = 0.0
			_world.tick(0.02)
			_combat.tick(0.02)
			hurt += int(p.hp < p.max_hp)
		check_eq(cuts.size(), 3)
		check_eq(hurt, 3 if when <= -1.0 else 0, "esquiva a %.2f s do corte" % when)
	_leave()


func test_three_at_the_end() -> void:
	var pid := _enter()
	var e := _king(pid, "papel")
	e.hp = int(e.max_hp * 0.24)
	_tick(pid, DT)
	check_eq([e.king.act, e.hand], ["tres", "tres"])
	var kinds := {}
	var planes := 0
	for i in 170:
		_tick(pid, DT)
		planes = maxi(planes, _combat.shots.size())
		for h: Dictionary in _combat.brain.combat.hazards:
			kinds[h.kind] = true
	check(kinds.has("meteoro") and kinds.has("corte") and planes > 8, "faltou golpe: %s, %d aviões" % [kinds.keys(), planes])
	check(e.open_left > 0.0 and e.hand == "", "não ficou sem fôlego")
	_leave()


func test_folds_telegraph_the_launch_direction() -> void:
	var pid := _enter()
	var e := _king(pid, "papel")
	_combat.king._begin(e, _combat._nearest_player(e.pos), "dobradura")
	_tick(pid, 1.3)
	var planes: Array = _combat.shots.filter(func(s: Dictionary) -> bool: return s.weapon.get("id") == ReiJokenpo.PLANE)
	check_eq(planes.size(), 4)
	for plane: Dictionary in planes:
		check(plane.hold > 0.0, "o avião saiu sem mostrar a dobra")
		check_eq(plane.flown, 0.0)
	var headings := planes.map(func(s: Dictionary) -> Vector2: return s.vel)
	_world.actor(pid).position += Vector2(0, 30)
	_tick(pid, 0.65)
	for i in planes.size():
		check(planes[i].flown > 0.0, "o avião não saiu depois do aviso")
		check_eq(planes[i].vel, headings[i])
	_leave()


## O corte atinge a linha inteira e poupa quem está ao lado dela; ficar entre as
## fileiras de rocha é seguro.
func test_cuts_hit_only_the_line() -> void:
	var pid := _enter()
	var e := _king(pid, "tesoura")
	var p: Dictionary = _combat.player(pid)
	for off: float in [0.0, 40.0]:
		_combat.brain.combat.hazards.clear()
		p.grace = 0.0
		p.hp = p.max_hp
		var before: int = p.hp + p.shield
		var at: Vector2 = _world.actor(pid).position
		_combat.king._drop(e, "corte", at + Vector2(-70, off), 9.0, 0.1, 1.0, 0.5, Vector2(100, 0))
		e.king.round = 60.0
		e.cooldown = 60.0
		for i in 8:
			_combat.tick(DT)
		check_eq(p.hp + p.shield < before, off == 0.0, "corte a %d de distância" % off)
	_leave()


func test_the_winning_hand_breaks_him() -> void:
	var pid := _enter("jo")
	for hand: String in Jokenpo.HANDS:
		var e := _king(pid, Jokenpo.BEATS[hand])
		var p: Dictionary = _combat.player(pid)
		p.stance = hand
		p.stance_on = true
		p.power = ""
		_combat.king.struck(e, pid)
		check(e.hand != "", "a postura não pode quebrar")
		p.power = Jokenpo.POWER
		p.shape = hand
		p.power_left = 5.0
		check_eq(Jokenpo.form(p), hand)
		_combat.king.struck(e, pid)
		check_eq(e.hand, "", hand + " não quebrou")
		check(e.open_left >= 2.9, "não ficou tonto")
		e.open_left = 0.0
		e.hand = hand
		_combat.king.struck(e, pid)
		check_eq(e.hand, hand, "a mesma mão não ganha")
	_leave()


func test_copies_explode_and_the_real_one_opens() -> void:
	var pid := _enter()
	var e := _king(pid, "papel")
	_combat.king._begin(e, _combat._nearest_player(e.pos), "dobradura")
	_tick(pid, 0.6)
	var copies: Array = _combat.king._copies(e)
	check_eq(copies.size(), 3)
	_combat.shots.clear()
	_combat._defeat_enemy(copies[0], pid, "")
	check_eq(_combat.shots.size(), 8, "a cópia não soltou folhas")
	_combat.king.struck(e, pid)
	_tick(pid, DT)
	check_eq(_combat.king._copies(e).size(), 0, "as cópias ficaram")
	check(e.open_left > 0.0, "o verdadeiro não abriu")
	_leave()


## Vencer o Rei libera o Jô com tudo; antes disso, nada.
func test_victory_frees_jo() -> void:
	var pid := _enter()
	var sheet: Dictionary = _character.sheet(pid)
	var quests: GameModule = ModuleRegistry.get_module("quests")
	quests._on_expedition_completed(pid, "masmorra_mago")
	check_eq(Unlocks.count(sheet, "jo"), 0, "o Mago não dá o Jô")
	quests._on_expedition_completed(pid, "corte_jokenpo")
	check_eq(Unlocks.count(sheet, "jo"), Unlocks.STEPS.size())
	quests._on_expedition_completed(pid, "corte_jokenpo")
	check_eq(Unlocks.count(sheet, "jo"), Unlocks.STEPS.size())
	_leave()


# --- Subchefes


func _hand(pid: String, type: String) -> Dictionary:
	var king := _king(pid, "pedra")
	var room := _combat.room_of(king.id) as Dictionary
	_combat.enemies.erase(king.id)
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy(type, VillageMap.center_of(room.rect.get_center()), 5)]
	room.enemies = [e.id]
	_combat.brain.combat.hazards.clear()
	_combat.shots.clear()
	_world.actor(pid).position = e.pos + Vector2(60, 0)
	e.dir = Vector2.RIGHT
	_tick(pid, 0.5)
	return e


func test_each_floor_has_its_hand() -> void:
	var pid := _enter()
	var def: Dictionary = DataRegistry.get_def("expeditions", "corte_jokenpo")
	check_eq(def.subbosses, MaosDaCorte.SKILLS.keys())
	for floor_number: int in [1, 2, 3]:
		_world._open_floor("corte_jokenpo", floor_number)
		_combat.tick(0.0)
		var hosts: Array = (_world.map as DungeonMap).rooms.filter(func(r: Dictionary) -> bool: return r.kind == "subchefe")
		check_eq(hosts.size(), 1, "andar %d" % floor_number)
		if hosts.size() == 1:
			_combat.call_boss(hosts[0], def)
			check_eq(_combat.enemies[hosts[0].enemies[-1]].type, def.subbosses[floor_number - 1])
	_leave()


func test_their_attacks() -> void:
	var seen := {"rolamento": "fila", "racha": "rocha", "metades": "lamina", "tesourada": "corte"}
	for type: String in MaosDaCorte.SKILLS:
		var pid := _enter()
		var e := _hand(pid, type)
		for act: String in MaosDaCorte.SKILLS[type]:
			e.open_left = 0.0
			_combat.shots.clear()
			_combat.brain.combat.hazards.clear()
			_combat.court._begin(e, act)
			var kinds := {}
			var planes := 0
			var from: Vector2 = e.pos
			var far := 0.0
			var hid := false
			var waited := 0.0
			while e.court.act == act and waited < 14.0:
				_tick(pid, DT)
				waited += DT
				for h: Dictionary in _combat.brain.combat.hazards:
					kinds[h.kind] = true
				planes = maxi(planes, _combat.shots.size())
				far = maxf(far, e.pos.distance_to(from))
				hid = hid or e.mood == "fora"
			check(waited < 14.0 and e.open_left > 0.0, act + " não acabou ou não cansou")
			check(kinds.has(seen[act]) if seen.has(act) else planes >= 3, "%s: %s, %d aviões" % [act, kinds.keys(), planes])
			check_eq(hid, act == "metades", act + " escondeu o corpo")
			check(e.mood != "fora", act + " não voltou")
			if act == "rolamento":
				check(far > 40.0, "não rolou: %d" % far)
		_leave()


## Partido em dois, ninguém acerta o Tesourão; junto de novo, sim.
func test_halves_cannot_be_hit() -> void:
	var pid := _enter()
	var e := _hand(pid, "tesourao")
	_combat.court._begin(e, "metades")
	_tick(pid, 0.6)
	var hp: int = e.hp
	_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.RIGHT, 5.0)
	check_eq(e.hp, hp)
	_tick(pid, 9.0)
	hp = e.hp
	_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.RIGHT, 5.0)
	check(e.hp < hp, "junto e intocável")
	_leave()
