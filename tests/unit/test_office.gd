extends TestCase
## Salário Mínimo, Esforço Máximo (CLT): missão, Demissão em Massa, disputa e rede.
const QUEST := "fechar_turno"
const MASTER := "mestre_expansoes"
const Office := preload("res://scripts/combat/office.gd")
const OfficeView := preload("res://scripts/ui/office_view.gd")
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
	character.sheet(id).progression.level = 30
	return id


func enter(lineage := "clt") -> void:
	pid = hero(lineage)
	world.enter_village(pid, "ardor", 5)
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func dungeon_room() -> Dictionary:
	world.travel_to("masmorra")
	combat.tick(0.0)
	return world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]


## Uma criatura parada, atordoada, com esta vida de 1000.
func place(room: Dictionary, hp: int, type := "slime", step := 0) -> Dictionary:
	var foe: Dictionary = combat.enemies[combat.spawn_enemy(type, VillageMap.center_of(room.rect.end - Vector2i(2 + step * 2, 2)), 1)]
	room.enemies.append(foe.id)
	foe.max_hp = 1000
	foe.hp = hp
	combat._set_state(foe, combat.State.STUNNED, 999.0)
	return foe


func ignite(lives: Array) -> Array:
	quests._quests_of(pid)[QUEST] = {"step": 2, "done": true}
	var room := dungeon_room()
	world.map.close_room(room)
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	var foes := []
	for i in lives.size():
		foes.append(place(room, lives[i], "slime", i))
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar")
	return foes


func run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		for id: String in world.player_ids():
			combat.player(id).grace = 9.0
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
	check_eq(quests.current_step(pid, QUEST).get("kind"), "usar_poder")
	check(send("combat.power").ok, "poder na praça")
	check_eq(quests.current_step(pid, QUEST).get("kind"), "usar_poder", "na praça não vale")
	var room := dungeon_room()
	combat.player(pid).power = ""
	combat.player(pid).power_rest = 0.0
	check(send("combat.power").ok, "poder fora da luta")
	check_eq(quests.current_step(pid, QUEST).get("kind"), "usar_poder", "sem luta não vale")
	check_eq(send("quests.badge").get("error"), "quest_required")
	combat.player(pid).power = ""
	combat.player(pid).power_rest = 0.0
	world.map.close_room(room)
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	check(send("combat.power").ok, "poder na luta")
	check_eq(quests.current_step(pid, QUEST).get("kind"), "bater_ponto")
	check(world.map.features.values().all(func(f: Dictionary) -> bool: return f.kind != "leitor"), "leitor antes da hora")
	world.map.open_room(room)
	combat._room_won(world.map, room)
	var cells: Array = world.map.features.keys().filter(func(c: Vector2i) -> bool: return world.map.features[c].kind == "leitor")
	check_eq(cells.size(), 1, "leitor")
	check(room.rect.has_point(cells[0]) and world.map.is_free(cells[0]), "leitor fora da sala")
	check(room.doors.any(func(d: Vector2i) -> bool: return d.distance_to(cells[0]) < 4.0), "longe da porta")
	check(room.doors.all(func(d: Vector2i) -> bool: return d.distance_to(cells[0]) > 1.0), "na passagem")
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	if room.rect.get_center().distance_to(cells[0]) > 3.0:
		check_eq(send("quests.badge").get("error"), "too_far")
	world.actor(pid).position = VillageMap.center_of(cells[0])
	check(send("quests.badge").ok, "crachá")
	check(not send("quests.badge").ok, "duas vezes")
	check(not quests.has_domain(pid), "exige a volta")
	world.travel_to("vila")
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)
	send("quests.talk", {"npc": MASTER})
	check(send("quests.choose", {"option": 0}).ok, "concluir")
	check_eq(quests.domain_of(pid), "clt")
	leave()


func test_every_line_of_the_master_exists() -> void:
	var nodes: Dictionary = DataRegistry.get_def("npcs", MASTER).nodes
	for id: String in ["missao_nova_fechar_turno", "missao_extra", "missao_ponto", "missao_holerite", "aprendeu_clt", "guia_clt"]:
		check(nodes.has(id), id)
	for id: String in nodes:
		check(str(nodes[id].text).length() <= 170, id + " comprida demais")


## Aos 10 s caem juntos todos os comuns abaixo de 20%. Quem está em 20% fica.
func test_mass_firing_hits_everyone_below_the_line() -> void:
	enter()
	var foes := ignite([199, 150, 200, 1000])
	run(2.0 + 9.8)
	check(foes.all(func(f: Dictionary) -> bool: return f.hp > 0), "antes da hora")
	check(combat.domain.office.stamps.is_empty(), "carimbo antes da hora")
	run(0.4)
	check_eq(foes.map(func(f: Dictionary) -> bool: return f.hp > 0), [false, false, true, true])
	check_eq(combat.domain.office.stamps.size(), 2)
	check_eq(int(foes[2].hp), 200)
	run(1.2)
	check(combat.domain.office.stamps.is_empty(), "carimbo não saiu da tela")
	foes[2].hp = 100
	run(5.0)
	check(foes[2].hp > 0, "fora da rodada")
	run(3.6)
	check(foes[2].hp <= 0, "segunda rodada")
	run(10.0)
	check(combat.domain.office.stamps.is_empty(), "carimbo sem ninguém na faixa")
	leave()


func test_bosses_and_elites_are_never_fired() -> void:
	enter()
	var foes := ignite([1000, 100, 100, 100])
	foes[1].rank = "elite"
	foes[2].rank = "subchefe"
	foes[3].rank = "chefe"
	run(12.5)
	check(foes.all(func(f: Dictionary) -> bool: return f.hp > 0), "demitiu quem tem estabilidade")
	leave()


func test_five_rounds_in_sixty_seconds() -> void:
	check_eq(Office.rounds(9.99), 0)
	check_eq(Office.rounds(50.0), 5)
	check(is_equal_approx(Office.until_next(9.5, 60.0), 0.5), "falta meio segundo")
	check_eq(Office.until_next(55.0, 60.0), INF, "apito sem rodada")


## O último carimbo esvazia a sala, acaba com o domínio e ainda aparece.
func test_last_stamp_outlives_the_domain() -> void:
	enter()
	ignite([100])
	combat.enemies.values().map(func(e: Dictionary) -> void: if e.hp > 100: e.hp = 0)
	run(12.1)
	check_eq(combat.domain.owner, "")
	check_eq(combat.domain.office.stamps.size(), 1)
	run(1.2)
	check(combat.domain.office.stamps.is_empty(), "ficou para sempre")
	leave()


func test_clash_pauses_and_keeps_the_clock() -> void:
	for wins: bool in [true, false]:
		enter()
		var other := hero("mendigo")
		quests._quests_of(other)["feijao_farinha"] = {"step": 2, "done": true}
		var foes := ignite([100, 1000])
		run(11.0)
		world.add_actor(other)
		world.actor(other).position = world.actor(pid).position
		combat.tick(0.05)
		var d = combat.domain
		d.players[other].charge = 100.0
		check(send("combat.domain", {}, other).ok, "desafio")
		send("combat.domain", {"round": d.round_id}, pid if wins else other)
		run(4.5)
		check(foes[0].hp > 0, "demitiu durante a disputa")
		run(2.2)
		check_eq(d.owner, pid if wins else other)
		check_eq(foes[0].hp <= 0 and d.office._round == 1, wins, "retoma de onde parou")
		leave()


func test_friend_sees_the_same_stamps() -> void:
	enter()
	ignite([100, 1000])
	run(12.2)
	var state: Dictionary = combat.domain.snapshot()
	var copy = load("res://scripts/combat/scrap_domain.gd").new(combat)
	copy.apply(bytes_to_var(var_to_bytes(state)))
	check_eq(copy.kind(copy.owner), "clt")
	check_eq(copy.office.stamps, combat.domain.office.stamps)
	check_eq(copy.office.stamps.size(), 1)
	var net := ModuleRegistry.get_module("network")
	for packet: Dictionary in net.split(net.snapshot()):
		check(net.pack(packet, true).size() <= net.SAFE_PACKET, "pacote grande")
	leave()


## O cenário fica na parede, sem cobrir passagem nem outra peça.
func test_furniture_leaves_the_doors_free() -> void:
	enter()
	dungeon_room()
	for room: Dictionary in world.map.rooms:
		var used := {}
		for piece: Dictionary in OfficeView.arrange(world.map, room.rect):
			var wide: int = OfficeView.WIDE[piece.id]
			var from := roundi(piece.pos.x / 16.0 - wide / 2.0)
			for x in range(from, from + wide):
				check(not used.has(x), "peças sobrepostas")
				used[x] = true
				check(not world.map.plaza.has(Vector2i(x, room.rect.position.y - 1)), "peça na passagem")
				check(world.map.features.values().all(func(f: Dictionary) -> bool: return f.get("wall") != Vector2i(x, room.rect.position.y - 1)), "peça na parede rachada")
	leave()


## Leva o relógio do domínio até perto de um horário sem passar pelos anteriores.
func jump(clock: float) -> void:
	combat.domain.left = combat.domain.DURATION - clock
	combat.domain.office._last = clock
	combat.domain.office._round = floori(clock / Office.PERIOD)


func press() -> Dictionary:
	return send("combat.power")


func test_interns_stay_five_seconds_and_only_two_fit() -> void:
	enter()
	var foes := ignite([1000])
	run(2.05)
	var office = combat.domain.office
	check(press().ok, "Hora Extra")
	check_eq(office.interns.size(), 1)
	check(press().ok, "o segundo vem mesmo com a Hora Extra em uso")
	check_eq(office.interns.size(), 2)
	check(office.interns[0].side != office.interns[1].side, "um de cada lado")
	check(not press().ok, "dois é o limite")
	check_eq(office.interns.size(), 2)
	world.actor(pid).position = foes[0].pos + Vector2(-60, 0)
	for intern: Dictionary in office.interns:
		intern.pos = foes[0].pos + Vector2(-60, 0)
	run(4.8)
	check(foes[0].hp < 1000, "o papel não acertou")
	check_eq(office.interns.size(), 2)
	run(0.4)
	check_eq(office.interns.size(), 0, "acabou o estágio")
	leave()


func test_interns_only_inside_the_domain() -> void:
	enter()
	var room := dungeon_room()
	place(room, 1000)
	check(press().ok, "Hora Extra")
	check_eq(combat.domain.office.interns.size(), 0)
	check(not press().ok, "fora do domínio a recarga vale")
	leave()


func test_bill_hits_neighbours_and_triples_when_alone() -> void:
	for alone: bool in [true, false]:
		enter()
		var foes := ignite([1000] if alone else [1000, 1000])
		run(2.05)
		jump(13.9)
		run(0.2)
		var office = combat.domain.office
		check_eq(office.bills.size(), foes.size())
		check_eq(Office.value(3.9, foes.size()), 30 if alone else 10)
		run(3.8)
		check_eq(foes[0].hp, 1000, "ainda não venceu")
		run(0.3)
		check_eq(foes[0].hp, 700 if alone else 900, "10%, ou 30% para um só")
		check_eq(office.blasts[0].value, 240 if alone else 80)
		leave()


func test_bill_is_smaller_for_elites_and_bosses() -> void:
	enter()
	var foes := ignite([1000, 1000, 1000])
	foes[1].rank = "elite"
	foes[2].def = DataRegistry.get_def("enemies", DataRegistry.list_defs("expeditions")[0].boss)
	run(2.05)
	jump(17.9)
	combat.domain.office.bills = [{"foe": foes[0].id, "pos": foes[0].pos, "left": 0.05}]
	for foe: Dictionary in foes:
		foe.pos = foes[0].pos
	run(0.1)
	check_eq(foes.map(func(f: Dictionary) -> int: return f.hp), [900, 950, 970])
	leave()


func test_coffee_stacks_three_times_and_ends_with_the_domain() -> void:
	enter()
	ignite([1000])
	run(2.05)
	var office = combat.domain.office
	var before: float = combat.speed_pct(pid)
	for i in 4:
		jump(12.0 * (i + 1) - 0.1)
		run(0.2)
		check_eq(office.cup.is_finite(), i < 3, "café %d" % i)
		if office.cup.is_finite():
			world.actor(pid).position = office.cup
			run(0.1)
		check_eq(office.coffees, mini(i + 1, 3))
	check_eq(combat.speed_pct(pid), before + 30.0)
	combat.domain.clear_room()
	check_eq(combat.domain.haste(pid), 0.0)
	leave()


func test_the_shift_ends_with_the_final_stamp() -> void:
	enter()
	var foes := ignite([1000, 100, 1000])
	foes[2].rank = "elite"
	run(2.05)
	jump(59.9)
	run(0.2)
	check_eq(combat.domain.owner, "", "o domínio acabou")
	check_eq([foes[0].hp, foes[1].hp <= 0, foes[2].hp], [850, true, 920])
	check(not combat.domain.office.final.is_empty(), "marca no chão")
	run(1.7)
	check(combat.domain.office.final.is_empty(), "marca sai")
	leave()


func test_full_office_fits_the_network() -> void:
	enter()
	var foes := ignite([1000, 1000, 1000])
	run(2.05)
	var office = combat.domain.office
	press()
	press()
	office._send_bills()
	office.cup = foes[0].pos
	office.coffees = 2
	run(0.5)
	var copy = load("res://scripts/combat/scrap_domain.gd").new(combat)
	copy.apply(bytes_to_var(var_to_bytes(combat.domain.snapshot())))
	check_eq(copy.office.snapshot(), office.snapshot())
	check_eq(copy.office.bills.size(), 3)
	check_eq(copy.office.coffees, 2)
	var net := ModuleRegistry.get_module("network")
	for packet: Dictionary in net.split(net.snapshot()):
		check(net.pack(packet, true).size() <= net.SAFE_PACKET, "pacote grande")
	leave()


## Missão de melhoria: conta vitórias com a Hora Extra e libera o Banco de Horas.
func test_bank_of_hours_mission_and_upgrade() -> void:
	enter("mendigo")
	var quest := DataRegistry.get_def("quests", "horas_no_banco")
	check(not quests.is_open(pid, quest), "sem a Hora Extra")
	leave()
	enter()
	check(quests.is_open(pid, quest), "quem tem a Hora Extra")
	world.actor(pid).position = VillageMap.center_of(world.map.npcs["clt"] + Vector2i.DOWN)
	send("quests.talk", {"npc": "clt"})
	send("quests.choose", {"option": 0})
	check_eq(quests.current_step(pid, quest.id).get("kind"), "vencer_com_poder")
	var room := dungeon_room()
	for i in 10:
		var foe := place(room, 5, "slime", i % 5)
		var p: Dictionary = combat.player(pid)
		if i == 0:
			combat.domain_hit(foe, pid, 5, "teste")
			check_eq(int(quests._quests_of(pid)[quest.id].get("count", 0)), 0, "sem o poder não conta")
			foe = place(room, 5, "slime", 6)
		p.power = "hora_extra"
		p.power_time = 5.0
		p.power_left = 3.0
		combat.domain_hit(foe, pid, 5, "teste")
		check_eq(p.power_left, 3.0, "ainda sem a melhoria")
	check_eq(quests.current_step(pid, quest.id).get("kind"), "falar")
	quests._quests_of(pid)[quest.id].done = true
	var p: Dictionary = combat.player(pid)
	p.better = true  # o poder começou já com a melhoria ligada
	for i in 7:
		combat.domain_hit(place(room, 5, "slime", i % 5), pid, 5, "teste")
	check_eq([p.power_time, p.power_left], [10.0, 8.0], "até 10 s no total")
	leave()


## A melhoria é a última missão: só vem depois de o personagem ficar jogável.
func test_upgrade_mission_comes_after_the_character() -> void:
	enter()
	var quest := DataRegistry.get_def("quests", "horas_no_banco")
	var sheet: Dictionary = character.sheet(pid)
	sheet.identity.custom = true
	sheet.unlocks = {"rewards": {"clt": 1}, "met": ["clt"], "tutorial": "feito"}
	for got in [1, 2, 3]:
		sheet.unlocks.rewards.clt = got
		check(not quests.is_open(pid, quest), "cedo demais: %d" % got)
	sheet.unlocks.rewards.clt = 4
	check(quests.is_open(pid, quest), "liberado")
	for id: String in ["cinco_minutinhos", "so_mais_uma", "turno_sem_fim", "dia_de_folga"]:
		quests._quests_of(pid)[id] = {"step": 1, "done": true}
	check_eq(quests._quest_node(pid, "clt"), "missao_nova_horas_no_banco")
	quests._quests_of(pid)[quest.id] = {"step": 0, "done": false}
	sheet.unlocks.rewards.clt = 2
	check(quests.is_open(pid, quest), "quem começou na regra antiga perdeu a missão")
	leave()
