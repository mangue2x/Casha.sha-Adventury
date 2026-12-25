extends TestCase
## Domínios do Renato (Reino da Fumaça) e do Mago (Drop Infinito): abertura,
## disputa, dano, poderes e rede.
const BossDomain := preload("res://scripts/combat/boss_domain.gd")
const Territory := preload("res://scripts/combat/scrap_domain.gd")
var pid := ""
var friend := ""
var boss := {}
var room := {}
var world := ModuleRegistry.get_module("world")
var combat := ModuleRegistry.get_module("combat")
var character := ModuleRegistry.get_module("character")


func hero() -> String:
	var id := Ids.new_id(Ids.PREFIX_PLAYER)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", id))
	check(GameSession.receive_remote_intent(Intent.make("character.perform_ritual", id, 1, {"name": "Zé", "lineage": "clt"}), id).ok, "ritual")
	character.sheet(id).progression.level = 30
	return id


## Sala do chefe já fechada, com ele parado no meio e o jogador ao lado.
func enter(expedition := "ruinas_fumaca", people := 1) -> void:
	pid = hero()
	world.enter_village(pid, "ardor", 5)
	if people > 1:
		friend = hero()
		world.add_actor(friend)
	combat.tick(0.0)
	world.start_expedition(expedition, 5)
	world._open_floor(expedition, 3)
	combat.tick(0.0)
	room = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	for id: String in world.player_ids():
		world.actor(id).position = VillageMap.center_of(room.rect.get_center() + Vector2i(0, 4))
	combat.tick(0.0)
	boss = combat.enemies[room.enemies[0]]
	combat.domain.rain.clear()
	combat.rng.seed = 7


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


## Anda o relógio com todos protegidos, para só o que interessa ferir.
func run(seconds: float, safe := true) -> void:
	for i in roundi(seconds / 0.05):
		for id: String in world.player_ids():
			combat.player(id).grace = 99.0 if safe else combat.player(id).grace
		combat.tick(0.05)


func open() -> RefCounted:
	boss.hp = int(boss.max_hp * 0.25)
	combat.tick(0.05)
	run(2.0)
	return combat.domain.boss.realm


## Prepara só um poder, começando agora.
func only(power: String) -> Dictionary:
	var realm: RefCounted = combat.domain.boss.realm
	for old: String in realm.acts.keys():
		realm.acts.erase(old)
	realm.drop_props()
	if boss.mood == realm.AWAY:
		boss.mood = ""
	realm._step = 99
	boss.cooldown = 999.0  # os golpes de sempre ficam de fora da conta
	combat._set_state(boss, combat.State.CHASE)
	combat.shots.clear()
	combat.brain.combat.hazards.clear()
	for other: Dictionary in combat.enemies.values():
		if other.id != boss.id:
			combat._set_state(other, combat.State.STUNNED, 999.0)
	realm.begin(power)
	return realm.acts[power]


func put(id: String, pos: Vector2) -> void:
	world.actor(id).position = pos
	var p: Dictionary = combat.player(id)
	p.merge({"grace": 0.0, "hp": float(p.max_hp), "shield": float(p.max_shield), "calm": 0.0}, true)
	p.ails.clear()


## Pontos perdidos desde put(), contando o escudo.
func lost(id := "") -> float:
	var p: Dictionary = combat.player(id if id != "" else pid)
	return p.max_hp + p.max_shield - p.hp - p.shield


func test_opens_once_with_little_life() -> void:
	enter()
	check_eq(combat.domain.boss_id, boss.id, "cadastro")
	boss.hp = int(boss.max_hp * 0.3)
	run(0.5)
	check_eq(combat.domain.owner, "", "cedo demais")
	var realm := open()
	check_eq(combat.domain.owner, boss.id)
	check_eq(combat.domain.kind(boss.id), "renato")
	check_eq(combat.domain.room, room.rect, "sala")
	check(realm != null and realm.KIND == "renato", "reino")
	run(61.0)
	check_eq(combat.domain.owner, "", "acaba nos 60 s")
	check(combat.domain.boss.realm == null, "reino ficou")
	check(combat.enemies.values().all(func(e: Dictionary) -> bool: return e.get("mood", "") != "cena" or e.state == combat.State.DEFEATED), "sobrou corpo de mentira")
	run(3.0)
	check_eq(combat.domain.owner, "", "abriu duas vezes")
	leave()


func test_only_bosses_with_a_domain_enroll() -> void:
	enter("masmorra_fios")
	check_eq(combat.domain.boss_id, "", "a Rita não tem domínio")
	leave()
	check_eq(BossDomain.problems().size(), 0, "dados")
	for id: String in BossDomain.REALMS:
		check(Territory.NAMES.has(id) and DomainMeter.COLORS.has(id), "sem nome ou cor: " + id)


func test_answers_the_player_and_disputes() -> void:
	enter()
	combat.domain.players[pid] = {"level": 30, "unlocked": true, "connected": true, "charge": 100.0, "cool": 0.0, "fatigue": 0.0, "kind": "clt"}
	combat.domain.room = room.rect
	check(combat.domain.activate(pid, true), "ativar")
	run(2.05)
	check_eq(combat.domain.challenger, boss.id, "resposta")
	run(2.0)
	check(int(combat.domain.taps[boss.id]) >= 8, "o chefe toca")
	run(3.2)
	check_eq(combat.domain.owner, boss.id, "quem não toca perde")
	check(combat.domain.boss.realm != null, "o reino abre no lugar do outro")
	leave()


func test_losing_the_dispute_stuns_him() -> void:
	enter()
	open()
	combat.domain.players[pid] = {"level": 30, "unlocked": true, "connected": true, "charge": 100.0, "cool": 0.0, "fatigue": 0.0, "kind": "clt"}
	check(combat.domain.activate(pid, true), "disputa")
	for i in 70:
		combat.domain.tap(pid, combat.domain.round_id)
		run(0.05)
		combat.domain.tap(pid, combat.domain.round_id)
		if combat.domain.clash <= 0.0:
			break
		run(0.05)
	check_eq(combat.domain.owner, pid, "o grupo ganha")
	check(combat.domain.boss.realm == null, "o reino some")
	check_eq(boss.state, combat.State.STUNNED)
	check(boss.timer > 4.0, "5 s tonto")
	combat.strike(boss, pid, {"raw": 1.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.5})
	check(boss.timer > 4.0, "bater não encurta")
	leave()


func test_half_damage_until_the_weakness() -> void:
	enter()
	var realm := open()
	check_eq(combat.domain.boss.taken_mult(boss.id), 0.5)
	var act := only("bitucas")
	act.drops[0][0] = boss.pos
	act.drops[0][1] = realm.time
	run(0.2)
	check(realm.open_left > 3.0, "a brasa queima o Renato")
	check_eq(combat.domain.boss.taken_mult(boss.id), 1.0, "dano cheio")
	check(not act.drops[0][3], "a brasa gasta uma vez")
	leave()


func test_souls_grab_and_return() -> void:
	enter()
	var realm := open()
	var act := only("finados")
	check_eq(act.souls.size(), 3)
	put(pid, realm.area.get_center())
	run(1.2)
	var soul: Dictionary = act.souls[0]
	check(combat.enemies.has(soul.id), "a alma aparece")
	soul.pos = world.actor(pid).position + Vector2(8, 0)
	combat.player(pid).grace = 0.0
	combat.tick(0.05)
	check_eq(lost(), 1.0, "meio coração")
	check("asfixia" in Ailments.active(combat.player(pid)), "sem ar")
	combat.strike(combat.enemies[soul.id], pid, {"raw": 1.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	run(0.1)
	check(soul.wait > 7.0 and soul.id == "", "um golpe desfaz")
	run(8.0)
	check(soul.id != "", "volta depois de 8 s")
	leave()


func test_scythe_marks_before_cutting() -> void:
	enter()
	var realm := open()
	put(pid, boss.pos + Vector2(60, 0))
	var act := only("foice")
	check(combat.domain.enemy_bound(boss.id), "ele fica parado")
	run(act.warn - 0.2, false)
	check_eq(lost(), 0.0, "aviso")
	run(0.3, false)
	check(lost() >= 2.0, "acertou")
	put(pid, act.from - act.dir * 60.0)
	check(not realm.reaped(act, world.actor(pid).position), "atrás dele é seguro")
	leave()


func test_joint_turns_like_a_clock() -> void:
	enter()
	var realm := open()
	var act := only("roda")
	var center: Vector2 = realm.area.get_center()
	put(pid, center.lerp(realm.tip(act.turn + 1.0), 0.5))
	run(act.warn + 0.8, false)
	check_eq(lost(), 0.0, "ainda não chegou")
	run(1.0, false)
	check(lost() >= 2.0, "o beque passou")
	run(10.0)
	check(not realm.acts.has("roda"), "acaba")
	leave()


func test_breeze_punishes_who_hits_a_fake() -> void:
	enter()
	var realm := open()
	put(pid, realm.area.end - Vector2(24, 24))
	var act := only("brisa")
	check_eq(act.fakes.size(), 2)
	check(combat.speed_pct(pid) <= -25.0, "mais lento")
	combat.strike(combat.enemies[act.fakes[0][0]], pid, {"raw": 1.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	combat.tick(0.05)
	check(lost() >= 2.0, "bateu no falso")
	check_eq(act.fakes.size(), 1)
	combat.strike(boss, pid, {"raw": 9.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	combat.tick(0.05)
	check(not realm.acts.has("brisa"), "achou o verdadeiro")
	leave()


func test_last_drag_spares_who_hides() -> void:
	enter("ruinas_fumaca", 2)
	var realm := open()
	only("bitucas")
	run(5.5)
	var act: Dictionary = {}
	realm.begin("tragada")
	act = realm.acts.tragada
	check(realm._butts().size() >= 3, "tem abrigo")
	var drop: Array = realm._butts()[0]
	act.at = realm.time - act.warn
	put(pid, drop[0] + act.from.direction_to(drop[0]) * 20.0)
	put(friend, act.from + Vector2(20, 30))
	check(not realm.sheltered(act, world.actor(friend).position), "sem abrigo")
	combat.tick(0.05)
	check_eq(lost(), 0.0, "protegido")
	check(lost(friend) >= 5.0, "levou a caveira")
	leave()


func test_board_always_has_a_way_out() -> void:
	enter("masmorra_mago")
	var realm := open()
	check_eq(realm.KIND, "mago")
	for i in 20:
		var act: Dictionary = realm._board(1)
		for n in act.bits.size():
			var spot: Rect2 = realm.square(act, n)
			var near := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(func(side: Vector2) -> bool:
				var goal: Vector2 = spot.get_center() + side * spot.size
				return realm.area.has_point(goal) and realm.bit_at(act, goal) != act.bits[n])
			check(near, "quadrado sem saída")
	var act := only("zero_um")
	var bad: int = act.bits.find(1 - act.want)
	var good: int = act.bits.find(act.want)
	put(pid, realm.square(act, bad).get_center())
	run(float(realm.rules.zero_um.show) + act.warn - 0.1, false)
	check_eq(lost(), 0.0, "tempo de trocar")
	run(0.2, false)
	check(lost() >= 2.0, "número errado")
	put(pid, realm.square(act, good).get_center())
	check_eq(realm.bit_at(act, world.actor(pid).position), act.want)
	leave()


func test_parade_has_a_gap_and_pushes() -> void:
	enter("masmorra_mago")
	var realm := open()
	var act := only("desfile")
	run(act.warn + 1.0)
	var dolls := range(9).filter(func(i: int) -> bool: return realm.doll(act, 0, i).is_finite())
	check(not dolls.is_empty() and not realm.GAPS[0] in dolls, "a falha")
	put(pid, realm.doll(act, 0, 0))
	var before: Vector2 = world.actor(pid).position
	combat.tick(0.05)
	check(lost() >= 2.0, "esbarrou")
	check((world.actor(pid).position.x - before.x) * (1.0 if realm.rightward(act, 0) else -1.0) > 0.0, "empurrou")
	leave()


func test_booths_hide_him() -> void:
	enter("masmorra_mago")
	var realm := open()
	put(pid, realm.area.end - Vector2(24, 24))
	var act := only("provador")
	check(EnemyProfiles.is_hidden(boss), "sumiu")
	var life: int = boss.hp
	combat.strike(boss, pid, {"raw": 50.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	check_eq(boss.hp, life, "escondido não apanha")
	run(8.0)
	check(act.shut, "pararam")
	var spots := range(3).map(func(i: int) -> Vector2: return realm.booth(act, i))
	check(spots[0].distance_to(spots[1]) > 60.0 and spots[1].distance_to(spots[2]) > 60.0 and spots[0].distance_to(spots[2]) > 60.0, "um em cada lugar")
	combat.player(pid).grace = 0.0
	combat.strike(combat.enemies[act.ids[(act.real + 1) % 3]], pid, {"raw": 1.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	combat.tick(0.05)
	check(lost() >= 2.0, "vazio")
	combat.strike(combat.enemies[act.ids[act.real]], pid, {"raw": 1.0, "crit": false, "element": "", "category": "soco", "push": Vector2.ZERO, "stun": 0.0})
	combat.tick(0.05)
	check(realm.open_left > 3.0 and boss.mood == "" and boss.state == combat.State.STUNNED, "achou")
	check(boss.pos.distance_to(spots[act.real]) < 30.0, "sai de onde estava")
	leave()


func test_code_falls_beside_the_safe_lane() -> void:
	enter("masmorra_mago")
	var realm := open()
	var act := only("cascata")
	check_eq(act.safe.size(), 3)
	for i in 2:
		check(absi(act.safe[i] - act.safe[i + 1]) <= 2, "dá para chegar")
	var wide: float = realm.area.size.x / act.lanes
	put(pid, Vector2(realm.area.position.x + (act.safe[0] + 0.5) * wide, realm.area.get_center().y))
	run(act.first + 0.1, false)
	check_eq(lost(), 0.0, "faixa livre")
	put(pid, Vector2(realm.area.position.x + ((act.safe[1] + 1) % act.lanes + 0.5) * wide, realm.area.get_center().y))
	run(float(realm.rules.cascata.gap), false)
	check(lost() >= 2.0, "embaixo do código")
	leave()


func test_the_hole_of_the_zero_is_safe() -> void:
	enter("masmorra_mago", 2)
	var realm := open()
	var act := only("buraco")
	check(combat.domain.boss.realm.free_cells(act.pos) >= 8, "caixa no buraco")
	put(pid, act.pos)
	put(friend, act.pos + Vector2(60, 0))
	run(act.warn - 0.1, false)
	check_eq(lost(friend), 0.0, "aviso")
	run(0.2, false)
	check_eq(lost(), 0.0, "coube")
	check(lost(friend) >= 5.0, "esmagado")
	leave()


## O amigo reconstrói o mesmo quadro com o que vem pela rede, no meio de cada poder.
func test_friend_sees_the_same_domain() -> void:
	for expedition: String in ["ruinas_fumaca", "masmorra_mago"]:
		enter(expedition)
		var realm := open()
		for step: Array in realm.rules.plan:
			run(maxf(0.0, float(step[0]) + 0.6 - realm.time))
			check(realm.acts.has(step[1]), "não começou: " + str(step[1]))
			var data: Dictionary = bytes_to_var(var_to_bytes(combat.domain.snapshot()))
			check(var_to_bytes(data.boss).size() < 3000, "pacote grande: %s %d" % [step[1], var_to_bytes(data.boss).size()])
			var copy := Territory.new(combat)
			copy.apply(data)
			check_eq(copy.boss.realm.KIND, realm.KIND)
			check_eq(copy.boss.realm.area, realm.area)
			check_eq(str(copy.boss.realm.acts), str(realm.acts), step[1])
			copy.apply({})
			check(copy.boss.realm == null, "fim")
			boss.hp = maxi(boss.hp, int(boss.max_hp * 0.2))
		leave()


func test_dying_ends_the_domain() -> void:
	enter()
	open()
	run(3.0)
	combat.domain_hit(boss, pid, int(boss.hp), "soco")
	run(0.2)
	check_eq(combat.domain.owner, "")
	check(combat.domain.boss.realm == null, "reino ficou")
	leave()
