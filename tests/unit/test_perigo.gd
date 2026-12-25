extends TestCase
## Módulo 06 — apanhar custa caro, e o chefe castiga quem só avança.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


## Um herói sozinho com uma criatura a `away` pixels dele, na sala final.
func _enter(type: String, away := 30.0, mode := "cerveja", lineage := "crianca") -> Dictionary:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, {"name": "Zefa", "lineage": lineage}), pid)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").start_expedition("ruinas_fumaca", 5, mode)
	_combat().rng.seed = 3
	_combat().tick(0.0)
	for r: Dictionary in _mod("world").map.rooms:
		r.cleared = true
	var room: Dictionary = _mod("world").map.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	var mid := VillageMap.center_of(room.rect.get_center())
	_mod("world").actor(pid).position = mid + Vector2(away, 0)
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy(type, mid)]
	room.enemies = [e.id]
	_combat()._set_state(e, _combat().State.CHASE)
	return {"pid": pid, "e": e, "mid": mid, "p": _combat().player(pid)}


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)
	_mod("character").unload_all()


func _hit(f: Dictionary, amount: int, stun := 0.0) -> void:
	_combat()._apply_enemy_hit(f.e, f.pid, {"element": "", "category": "corpo", "stun": stun, "push": Vector2.ZERO, "crit": false}, amount)


## Nem o golpe mais fraco, com as reduções todas, tira menos de um escudo.
func test_no_hit_takes_less_than_a_shield() -> void:
	var f := _enter("slime")
	for base: float in [0.1, 0.5, 1.0]:
		f.p.grace = 0.0
		f.p.shield = float(f.p.max_shield)
		for i in 40:
			_combat()._hurt_player(f.pid, 1, base, "")
			if f.p.shield < f.p.max_shield:
				break
			f.p.grace = 0.0
		check_eq(f.p.max_shield - f.p.shield, 2.0, "golpe de %.1f" % base)
	_leave()


## O golpe mais fraco do jogo já tira um coração inteiro, no modo mais fácil.
func test_every_hit_costs_at_least_a_heart() -> void:
	for def in DataRegistry.list_defs("enemies"):
		if float(def.get("damage", 0.0)) > 0.0 and def.id != "mendigo_da_roda":  # na briga da abertura vale só o mínimo por golpe
			check(float(def.damage) * DungeonDifficulty.of("cerveja").enemy_damage >= 2.0, "%s tira menos de um coração" % def.id)


## Nem o golpe mais absurdo derruba de uma vez quem está inteiro.
func test_nobody_falls_from_full_in_one_hit() -> void:
	for lineage: String in DataRegistry.list_ids("lineages"):
		var f := _enter("slime", 30.0, "cerveja", lineage)
		f.p.hp = float(f.p.max_hp)
		f.p.shield = float(f.p.max_shield)
		f.p.grace = 0.0
		for i in 40:
			_combat()._hurt_player(f.pid, 60, 9.0, "")
			if f.p.hp < f.p.max_hp or f.p.shield < f.p.max_shield:
				break
			f.p.grace = 0.0
		check(not f.p.down and f.p.hp > 0.0, "%s caiu com um golpe só" % lineage)
		check(f.p.shield <= 0.0, "%s nem sentiu" % lineage)
		_leave()


## Golpe que atravessa: metade passa pelo escudo e tira vida.
func test_piercing_blows_reach_the_hearts() -> void:
	var f := _enter("slime")
	f.p.grace = 0.0
	f.p.shield = 8.0
	var hp: float = f.p.hp
	for i in 40:
		_combat()._hurt_player(f.pid, 1, 4.0, "", {"pierce": 0.5})
		if f.p.hp < hp:
			break
		f.p.grace = 0.0
	check_eq(hp - f.p.hp, 2.0)
	check_eq(f.p.shield, 6.0)
	_leave()


## Depois de um atordoamento a criatura aguenta firme: não dá para travar ninguém.
func test_stun_does_not_chain() -> void:
	var f := _enter("golem")
	var S: Dictionary = _combat().State
	f.e.max_hp = 9999
	f.e.hp = 9999
	_hit(f, 1, 0.5)
	check_eq(f.e.state, S.STUNNED)
	_combat()._set_state(f.e, S.PREPARE, 1.0)
	_hit(f, 1, 0.5)
	check_eq(f.e.state, S.PREPARE, "travou de novo")
	f.e.poise = 0.0
	_hit(f, 1, 0.5)
	check_eq(f.e.state, S.STUNNED)
	_leave()


## O chefe não perde o golpe armado, e revida quem bate sem parar.
func test_boss_answers_a_rush() -> void:
	var f := _enter("renato")
	var S: Dictionary = _combat().State
	_combat()._set_state(f.e, S.PREPARE, 1.0)
	_hit(f, 1, 0.5)
	check_eq(f.e.state, S.PREPARE, "perdeu o golpe")
	_combat()._set_state(f.e, S.CHASE)
	f.e.cooldown = 9.0
	f.e.attack = ""
	for i in 12:
		_hit(f, ceili(f.e.max_hp * 0.01))
	_combat().tick(0.05)
	check_eq([f.e.state, f.e.attack], [S.PREPARE, "pancada"])
	check(f.e.span >= DungeonDifficulty.MIN_WINDUP, "revidou sem aviso")
	check_eq(f.e.heat, 0.0)
	_leave()


## Quem bate de vez em quando não provoca, e de longe demora o dobro.
func test_heat_cools_down() -> void:
	var f := _enter("renato")
	_hit(f, ceili(f.e.max_hp * 0.04))
	var hot: float = f.e.heat
	for i in 80:
		_combat().bosses.tick(f.e, 0.05)
	check(hot > 0.0 and f.e.heat < hot, "não esfriou")
	f.e.heat = 0.0
	_mod("world").actor(f.pid).position = f.mid + Vector2(120, 0)
	_hit(f, ceili(f.e.max_hp * 0.04))
	check(f.e.heat < hot * 0.6, "de longe esquentou igual")
	_leave()


## Depois da pancada o chefe fica aberto: é a hora de bater.
func test_slam_leaves_the_boss_open() -> void:
	var f := _enter("renato", 200.0)
	f.e.attack = "pancada"
	_combat()._boss_attack(f.e)
	check(f.e.open_left > 0.0, "não abriu")
	check_eq(_combat().bosses.taken_mult(f.e), float(BossDifficultyController.rules().open_mult))
	_leave()


## Todo chefe tem, em qualquer dificuldade, um golpe pesado que atravessa o escudo
## e que o deixa aberto depois.
func test_every_boss_has_a_feared_blow() -> void:
	for def in DataRegistry.list_defs("boss_moves"):
		if def.has("a") or def.id == "guardiao":
			continue
		for mode: String in DungeonDifficulty.ORDER:
			if def.get(mode) is Array:
				check(def[mode].any(func(s: Dictionary) -> bool: return s.get("pierce", 0.0) > 0.0 and s.get("open_s", 0.0) > 0.0), "%s no %s" % [def.id, mode])
