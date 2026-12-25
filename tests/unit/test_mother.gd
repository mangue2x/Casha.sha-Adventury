extends TestCase
## Eu Vou Contar Pra Minha Mãe (Criança): missão, bolinhas, disputa e rede.
const QUEST := "vou_contar"
const MASTER := "mestre_expansoes"
const Mother := preload("res://scripts/combat/mother.gd")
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


func hero(lineage: String) -> String:
	var id := Ids.new_id(Ids.PREFIX_PLAYER)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", id))
	check(send("character.perform_ritual", {"name": "Zé", "lineage": lineage}, id).ok, "ritual")
	character.sheet(id).progression.level = 10
	return id


func enter(lineage := "crianca") -> void:
	pid = hero(lineage)
	world.enter_village(pid, "ardor", 5)
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


## Fecha uma sala com uma criatura parada, atordoada, e ativa o domínio.
func ignite(type := "golem") -> Dictionary:
	quests._quests_of(pid)[QUEST] = {"step": 1, "done": true}
	world.travel_to("masmorra")
	combat.tick(0.0)
	var map: DungeonMap = world.map
	var room: Dictionary = map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	map.close_room(room)
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	var foe: Dictionary = combat.enemies[combat.spawn_enemy(type, VillageMap.center_of(room.rect.end - Vector2i(2, 2)), 1)]
	room.enemies.append(foe.id)
	foe.max_hp = 100000
	foe.hp = 100000
	combat._set_state(foe, combat.State.STUNNED, 999.0)
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar")
	return foe


func run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		combat.player(pid).grace = 9.0
		combat.tick(0.05)


func test_mission_from_square_to_domain() -> void:
	enter("mendigo")
	check(not quests.is_open(pid, DataRegistry.get_def("quests", QUEST)), "poder errado")
	leave()
	enter()
	character.sheet(pid).progression.level = 29
	check(not quests.is_open(pid, DataRegistry.get_def("quests", QUEST)), "nível 29")
	character.sheet(pid).progression.level = 30
	check(send("quests.talk", {"npc": MASTER}).ok, "conversa")
	check(send("quests.choose", {"option": 0}).ok, "aceite")
	world.travel_to("arredores")
	combat.tick(0.0)
	for i in 3:
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("slime", world.actor(pid).position)]
		combat.strike(foe, pid, {"raw": 999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	check_eq(quests.current_step(pid, QUEST).get("kind"), "falar")
	check(not quests.has_domain(pid), "exige a volta")
	world.travel_to("vila")
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)
	send("quests.talk", {"npc": MASTER})
	check(send("quests.choose", {"option": 0}).ok, "concluir")
	check_eq(quests.domain_of(pid), "crianca")
	leave()


func test_every_line_of_the_master_exists() -> void:
	var nodes: Dictionary = DataRegistry.get_def("npcs", MASTER).nodes
	for id: String in ["missao_nova_vou_contar", "missao_birra", "missao_bilhete", "aprendeu_crianca", "guia_crianca"]:
		check(nodes.has(id), id)
	for id: String in nodes:
		check(str(nodes[id].text).length() <= 170, id + " comprida demais")
		for option: Dictionary in nodes[id].options:
			check(option.goto == "" or nodes.has(option.goto), "%s leva a %s" % [id, option.goto])


## As bolinhas saem a cada dois segundos, param dentro da sala e ficam lá.
func test_balls_stay_in_the_room() -> void:
	var mother := Mother.new(combat)
	for room: Rect2i in [Rect2i(3, 4, 7, 6), Rect2i(10, 2, 14, 11)]:
		mother.deploy()
		check_eq(mother.thrown(), 0)
		mother.time = 1.95
		check_eq(mother.thrown(), 0)
		mother.time = 2.0
		check_eq(mother.thrown(), 12)
		mother.time = 60.0
		check_eq(mother.thrown(), Mother.JUMPS * Mother.PER_JUMP)
		var area := Rect2(room.position * 16, room.size * 16)
		var corners := {}
		for id in mother.thrown():
			var at: Vector2 = mother.ball(id, room)
			check(area.has_point(at), "bolinha fora da sala")
			corners[Vector2i((at - area.position) / (area.size / 3.0))] = true
		check_eq(corners.size(), 9, "sobrou canto vazio")
		var still: Vector2 = mother.ball(0, room)
		mother.time = 61.0
		check_eq(mother.ball(0, room), still, "não parou")


func test_balls_hurt_only_enemies() -> void:
	enter()
	var foe := ignite()
	run(2.05)
	var mother = combat.domain.mother
	var room: Rect2i = combat.domain.room
	check(combat.domain.active(pid), "sem domínio")
	run(5.0)
	var id := -1
	for i in mother.thrown():
		if not mother.is_spent(i) and mother.ball(i, room).distance_to(foe.pos) > 60.0:
			id = i
			break
	check(id >= 0, "nenhuma bolinha livre")
	var hp: int = combat.player(pid).hp
	world.actor(pid).position = mother.ball(id, room)
	run(0.3)
	check(not mother.is_spent(id), "gastou no jogador")
	check_eq(combat.player(pid).hp, hp)
	world.actor(pid).position = VillageMap.center_of(room.position)
	foe.pos = mother.ball(id, room)
	var before: int = foe.hp
	combat.tick(0.05)
	check_eq(before - int(foe.hp), 2, "dano no nível 10")
	check(range(mother.thrown()).any(func(i: int) -> bool: return mother.is_spent(i)), "não gastou")
	leave()


## No meio da roda, uma criatura gasta no máximo cinco bolinhas por segundo.
func test_one_ball_at_a_time() -> void:
	enter()
	var foe := ignite()
	run(2.05)
	foe.pos = Mother.center(combat.domain.room)
	run(1.8)
	var before: int = foe.hp
	run(1.0)
	var lost := before - int(foe.hp)
	check(lost >= 2 and lost <= 10, "perdeu %d" % lost)
	check(Mother.damage(20) > Mother.damage(10), "não cresce com o nível")
	leave()


func test_clash_keeps_or_clears_the_balls() -> void:
	for wins: bool in [true, false]:
		enter()
		var other := hero("mendigo")
		quests._quests_of(other)["feijao_farinha"] = {"step": 2, "done": true}
		ignite()
		run(5.0)
		world.add_actor(other)
		world.actor(other).position = world.actor(pid).position
		combat.tick(0.05)
		var d = combat.domain
		d.players[other].charge = 100.0
		check(send("combat.domain", {}, other).ok, "desafio")
		var clock: float = d.mother.time
		send("combat.domain", {"round": d.round_id}, pid if wins else other)
		run(4.5)
		check_eq(d.mother.time, clock, "tudo parado na disputa")
		run(0.7)
		check_eq(d.owner, pid if wins else other)
		check(d.mother.thrown() >= 12 if wins else d.mother.thrown() == 0, "bolinhas")
		check_eq(d.bots.size(), 0 if wins else 3)
		leave()


func test_room_cleared_ends_it() -> void:
	enter()
	var foe := ignite()
	run(5.0)
	for e: Dictionary in combat.domain.targets(combat.domain.room):
		combat.strike(e, pid, {"raw": 999999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "x"})
	combat.tick(0.05)
	check(foe.hp <= 0 and combat.domain.owner == "", "não acabou")
	check(combat.domain.mother.used.is_empty() and combat.domain.mother.thrown() == 0, "sobrou bolinha")
	leave()


## O amigo recebe só o relógio e as gastas, e vê as bolinhas no mesmo lugar.
func test_friend_sees_the_same_balls() -> void:
	enter()
	var foe := ignite()
	run(2.05)
	foe.pos = Mother.center(combat.domain.room) + Vector2(20, 0)
	run(57.0)
	var d = combat.domain
	check(d.active(pid), "ainda dura")
	check(range(d.mother.thrown()).any(func(i: int) -> bool: return d.mother.is_spent(i)), "nenhuma gasta")
	var state: Dictionary = d.snapshot()
	check(var_to_bytes(state.mother).size() < 120, "%d bytes" % var_to_bytes(state.mother).size())
	var copy = load("res://scripts/combat/scrap_domain.gd").new(combat)
	copy.apply(bytes_to_var(var_to_bytes(state)))
	check_eq(copy.kind(copy.owner), "crianca")
	for id in d.mother.thrown():
		check_eq(copy.mother.is_spent(id), d.mother.is_spent(id))
		check_eq(copy.mother.ball(id, copy.room), d.mother.ball(id, d.room))
	var net := ModuleRegistry.get_module("network")
	for packet: Dictionary in net.split(net.snapshot()):
		check(net.pack(packet, true).size() <= net.SAFE_PACKET, "pacote grande")
	leave()
	check(combat.domain.mother.used.is_empty(), "ficou depois da saída")
