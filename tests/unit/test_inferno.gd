extends TestCase
## Inferno Baiano (Taroba): missão, arena, efeitos e rede.
const QUEST := "inferno_baiano"
const MASTER := "mestre_expansoes"
const Inferno := preload("res://scripts/combat/inferno.gd")
var seq := 0
var pid := ""
var world := ModuleRegistry.get_module("world")
var combat := ModuleRegistry.get_module("combat")
var character := ModuleRegistry.get_module("character")
var quests := ModuleRegistry.get_module("quests")


func send(action: String, payload := {}, who := "") -> Dictionary:
	seq += 1
	who = pid if who == "" else who
	return GameSession.receive_remote_intent(Intent.make(action, who, seq, payload), who)


func enter(lineage := "taroba") -> void:
	pid = hero(lineage)
	world.enter_village(pid, "ardor", 5)
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)


func hero(lineage: String) -> String:
	var id := Ids.new_id(Ids.PREFIX_PLAYER)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", id))
	check(send("character.perform_ritual", {"name": "Zé", "lineage": lineage}, id).ok, "ritual")
	character.sheet(id).progression.level = 10
	return id


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func learn(id := "") -> void:
	quests._quests_of(pid if id == "" else id)[QUEST] = {"step": 2, "done": true}


## Entra na masmorra, fecha uma sala com as criaturas pedidas e ativa o domínio.
func ignite(types: Array) -> Array:
	learn()
	world.travel_to("masmorra")
	combat.tick(0.0)
	var map: DungeonMap = world.map
	var room: Dictionary = map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	map.close_room(room)
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	var foes: Array = []
	for i in types.size():
		var eid: String = combat.spawn_enemy(types[i], VillageMap.center_of(room.rect.end - Vector2i(2 + i * 2, 2)), 1)
		room.enemies.append(eid)
		foes.append(combat.enemies[eid])
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar")
	return foes


func run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		combat.player(pid).grace = 9.0  # o jogador não cai durante a medição
		combat.tick(0.05)


func test_mission_from_square_to_domain() -> void:
	enter("mendigo")
	check(not quests.is_open(pid, DataRegistry.get_def("quests", QUEST)), "linhagem errada")
	leave()
	enter()
	check(send("quests.talk", {"npc": MASTER}).ok, "conversa")
	check(send("quests.choose", {"option": 0}).ok, "aceite")
	check_eq(quests.current_step(pid, QUEST).get("arena"), "cofre_rachado")
	check(not world.expeditions_here().any(func(d: Dictionary) -> bool: return d.id == "cofre_rachado"), "arena na lista das ruínas")
	world.travel_to("arredores")
	combat.tick(0.0)
	var seals: Array = world.map.features.keys().filter(func(c: Vector2i) -> bool: return world.map.features[c].kind == "pentagrama")
	check_eq(seals.size(), 1, "um pentagrama")
	check_eq(send("quests.portal").get("error"), "too_far")
	world.actor(pid).position = VillageMap.center_of(seals[0])
	check(send("quests.portal").ok, "entrar na arena")
	var map: DungeonMap = world.map
	check_eq(map.rooms.size(), 1)
	check(map.is_free(map.spawn), "nascimento livre")
	combat.tick(0.05)
	check(map.rooms[0].closed, "a luta começa ao entrar")
	var boss: Dictionary = combat.enemies.values()[0]
	check_eq(boss.type, "guardiao")
	combat.strike(boss, pid, {"raw": 9999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	combat.tick(0.05)
	check_eq(quests.current_step(pid, QUEST).get("kind"), "falar")
	check(map.exits.has("retorno"), "saída depois da vitória")
	world.travel_to("arredores")
	combat.tick(0.0)
	check(not world.map.features.values().any(func(f: Dictionary) -> bool: return f.kind == "pentagrama"), "o pentagrama some")
	world.travel_to("vila")
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)
	send("quests.talk", {"npc": MASTER})
	check(send("quests.choose", {"option": 0}).ok, "concluir")
	check_eq(quests.domain_of(pid), "taroba")
	leave()


func test_arena_is_valid() -> void:
	var m := DungeonMap.generate_floor("ardor", "cofre_rachado", 1, 9)
	var seen := m.reachable_from(m.spawn)
	check(seen.has(m.rooms[0].rect.get_center()), "chefe alcançável")
	for cell: Vector2i in seen:
		check(m.rooms[0].rect.has_point(cell), "arena com buraco")
	check(Rect2i(Vector2i.ONE, m.size - Vector2i(2, 2)).encloses(m.rooms[0].rect), "arena fora do mapa")
	for cell: Vector2i in m.crates:
		check(m.rooms[0].rect.has_point(cell), "jarro fora da sala")
	enter()
	world.travel_to("arredores")
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.exits.masmorra)
	check(not send("world.expedition", {"id": "cofre_rachado"}).ok, "a entrada das ruínas não abre a arena")
	leave()


func test_roots_and_common_burn() -> void:
	enter()
	var foe: Dictionary = ignite(["golem", "slime"])[1]
	foe.max_hp = 1000
	foe.hp = 1000
	run(2.05)
	check(combat.domain.infernal(pid), "domínio ativo")
	check(foe.held > 4.5, "preso por 5 s")
	var at: Vector2 = foe.pos
	combat.weapon(pid)
	run(4.0)
	check(foe.pos.distance_to(at) < 12.0, "preso não anda")
	var hp: int = foe.hp
	combat.enemies[foe.id].held = 99.0
	run(5.0)
	check(absi(hp - foe.hp - 100) <= 10, "2%% por segundo: %d" % (hp - foe.hp))
	leave()


func test_boss_burn_stops_at_half() -> void:
	enter()
	var boss: Dictionary = ignite(["obelisco"])[0]
	boss.max_hp = 1000
	boss.hp = 1000
	boss.held = 99.0
	run(2.05)
	run(10.0)
	check(absi(1000 - boss.hp - 100) <= 5, "1%% por segundo: %d" % (1000 - boss.hp))
	run(45.0)
	check_eq(boss.hp, 500, "limite de 50%")
	check(boss.id in combat.domain.inferno.spent, "a brasa some")
	leave()


func test_demon_converts_and_does_not_chain() -> void:
	enter()
	var foes := ignite(["slime", "slime", "golem"])
	foes[2].max_hp = 1000
	foes[2].hp = 1000
	run(2.05)
	var fire = combat.domain.inferno
	combat.strike(foes[0], pid, {"raw": 999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	check_eq(fire.demons.size(), 1, "saiu um demônio")
	for i in 60:
		if not fire.allies.is_empty():
			break
		run(0.05)
	check_eq(fire.allies.size(), 1, "o segundo virou aliado")
	check_eq(foes[1].state, combat.State.DEFEATED)
	check(fire.demons.is_empty(), "converter não solta outro demônio")
	var before: int = foes[2].hp
	run(3.0)
	check(before - foes[2].hp > 35, "o aliado bate além da queimadura: %d" % (before - foes[2].hp))
	combat.strike(foes[2], pid, {"raw": 99999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	run(0.1)
	check(combat.domain.owner == "" and fire.allies.is_empty() and fire.demons.is_empty(), "tudo some no fim")
	leave()


func test_demon_hurts_boss() -> void:
	enter()
	var foes := ignite(["slime", "obelisco"])
	foes[1].max_hp = 10000
	foes[1].hp = 10000
	run(2.05)
	combat.strike(foes[0], pid, {"raw": 999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	var fire = combat.domain.inferno
	var seconds := 0.0
	var hp: int = foes[1].hp
	while not fire.demons.is_empty() and seconds < 6.0:
		run(0.05)
		seconds += 0.05
	var extra: float = hp - foes[1].hp - seconds * 100.0
	check(absf(extra - 200.0) <= 55.0, "2%% da vida máxima: %.1f" % extra)
	leave()


func test_sword_takes_one_slot() -> void:
	enter()
	ignite(["golem"])
	check(combat.weapon(pid).id != "espada_inferno", "só depois da entrada")
	run(2.05)
	check_eq(combat.weapon(pid).id, "espada_inferno")
	check(int(combat.weapon(pid).damage) >= 4, "dano")
	send("combat.swap")
	check(combat.weapon(pid).id != "espada_inferno", "a outra arma")
	send("combat.swap")
	check_eq(combat.weapon(pid).id, "espada_inferno")
	combat.player(pid).attacking = true
	run(1.0)
	combat.domain.stop()
	check(combat.weapon(pid).id != "espada_inferno", "some no fim")
	leave()


func test_clash_keeps_or_burns_allies() -> void:
	for wins: bool in [true, false]:
		enter()
		var other := hero("mendigo")
		quests._quests_of(other)["feijao_farinha"] = {"step": 2, "done": true}
		var foes := ignite(["golem"])
		foes[0].max_hp = 100000
		foes[0].hp = 100000
		run(2.05)
		world.add_actor(other)
		world.actor(other).position = world.actor(pid).position
		combat.tick(0.05)
		var d = combat.domain
		d.inferno.allies.append({"type": "slime", "pos": foes[0].pos, "dir": Vector2.RIGHT, "delay": 0.0, "swing": 0.0})
		d.players[other].charge = 100.0
		check(send("combat.domain", {}, other).ok, "desafio")
		var hp: int = foes[0].hp
		send("combat.domain", {"round": d.round_id}, pid if wins else other)
		run(4.5)
		check_eq(foes[0].hp, hp, "tudo parado na disputa")
		run(0.7)
		check_eq(d.owner, pid if wins else other)
		check_eq(d.inferno.allies.size(), 1 if wins else 0, "aliados")
		check_eq(d.bots.size(), 0 if wins else 3, "robôs")
		leave()


func test_guardian_moves() -> void:
	enter()
	world.start_expedition("cofre_rachado", 7)
	combat.tick(0.05)
	var boss: Dictionary = combat.enemies.values()[0]
	var g = combat.guardian
	var me: Dictionary = world.actor(pid)
	check_eq([0, 1, 2, 3].map(func(i: int) -> String: return g.choice({"casts": i})), ["chifrada", "bracos", "anel", "chifrada"])
	# Chifrada: fere quem está na linha e para tonto na parede.
	boss.dir = Vector2.DOWN
	boss.attack = "chifrada"
	boss.struck = []
	me.position = boss.pos + Vector2(0, 30)
	combat.player(pid).grace = 0.0
	var life: float = combat.player(pid).hp + combat.player(pid).shield
	for i in 40:
		if boss.state != combat.State.STUNNED:
			g.charge(boss, 0.05)
	check_eq(boss.struck, [pid], "acerta uma vez só")
	check_eq(boss.state, combat.State.STUNNED, "tonto na parede")
	check(combat.player(pid).hp + combat.player(pid).shield <= life, "vida")
	# Braços: só ferem quem ficou na rachadura quando o aviso acaba.
	g.reset()
	boss.attack = "bracos"
	g.attack(boss)
	check(g.cracks.size() >= 1 and g.cracks[0].pos == me.position, "racha embaixo do jogador")
	check(g.cracks[0].left >= 1.0, "aviso de 1 s")
	# Anel: a abertura salva.
	g.reset()
	boss.attack = "anel"
	g.attack(boss)
	for safe: bool in [true, false]:
		var ring: Dictionary = g.rings[0]
		ring.radius = 22.0
		ring.struck = []
		me.position = ring.pos + Vector2.from_angle(ring.gap + (0.0 if safe else PI)) * 50.0
		for i in 20:
			g.tick(0.05)
		check_eq(ring.struck.is_empty(), safe, "abertura do anel")
	boss.state = combat.State.DEFEATED
	g.tick(0.05)
	check(g.rings.is_empty(), "o fogo some com o chefe")
	leave()


func test_arena_fight_runs() -> void:
	enter()
	world.start_expedition("cofre_rachado", 3)
	combat.tick(0.05)
	var boss: Dictionary = combat.enemies.values()[0]
	var seen := {}
	for i in 900:
		combat.player(pid).grace = 9.0
		combat.tick(0.05)
		if boss.attack != "":
			seen[boss.attack] = true
		check(world.map.plaza.has(VillageMap.cell_of(boss.pos)), "chefe dentro da sala")
	check_eq(seen.size(), 3, "os três golpes")
	leave()


func test_network_copy() -> void:
	enter()
	var foes := ignite(["slime", "golem"])
	run(2.05)
	combat.strike(foes[0], pid, {"raw": 999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	combat.guardian.cracks.append({"pos": Vector2.ONE, "left": 0.5, "level": 1, "damage": 1.0})
	combat.guardian.rings.append({"pos": Vector2.ONE, "radius": 30.0, "gap": 1.0, "wide": 80.0, "level": 1, "damage": 1.0, "struck": []})
	var state: Dictionary = bytes_to_var(var_to_bytes(combat.net_state()))
	combat.net_clear()
	check(combat.domain.owner == "", "limpo")
	combat.net_apply(state)
	check(combat.domain.infernal(pid), "o amigo vê o domínio")
	check_eq(combat.domain.inferno.demons.size(), 1)
	check_eq(combat.domain.inferno.rooted.size(), 2)
	check_eq(combat.guardian.rings[0].wide, 80.0)
	combat.net_advance(0.1)
	leave()
