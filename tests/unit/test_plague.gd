extends TestCase
## Peste Negra (Ratão): ratos, peste, Rodízio, Ratoeira, Enxurrada, Carroça e rede.
const Plague := preload("res://scripts/combat/plague.gd")
var seq := 0
var pid := ""
var room := {}
var world := ModuleRegistry.get_module("world")
var combat := ModuleRegistry.get_module("combat")
var character := ModuleRegistry.get_module("character")


func send(action: String, payload := {}) -> Dictionary:
	seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, seq, payload), pid)


func place(type := "slime", step := 0) -> Dictionary:
	var foe: Dictionary = combat.enemies[combat.spawn_enemy(type, world.slide(middle(), Vector2(70 - step * 14, 24)), 1)]
	room.enemies.append(foe.id)
	foe.max_hp = 100000
	foe.hp = 100000
	return foe


func middle() -> Vector2:
	return VillageMap.center_of(room.rect.get_center())


## Abre a Peste Negra com estes inimigos e passa da entrada.
func open(types: Array) -> Array:
	pid = Ids.new_id(Ids.PREFIX_PLAYER)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(send("character.perform_ritual", {"name": "Zé", "lineage": "ratao"}).ok, "ritual")
	character.sheet(pid).progression.level = 30
	world.enter_village(pid, "ardor", 5)
	combat.tick(0.0)
	world.travel_to("masmorra")
	combat.tick(0.0)
	room = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.map.close_room(room)
	var inside: Rect2i = room.rect.grow(-1)  # sem as caixas e pedras sorteadas, que segurariam quem foge ou é puxado
	for y in range(inside.position.y, inside.end.y):
		for x in range(inside.position.x, inside.end.x):
			world.map.blocked.erase(Vector2i(x, y))
	world.actor(pid).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	var foes := []
	for i in types.size():
		foes.append(place(types[i], i))
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar")
	run(2.02)
	return foes


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		combat.player(pid).grace = 9.0
		combat.tick(0.05)


func jump(clock: float) -> void:
	combat.domain.left = combat.domain.DURATION - clock
	combat.domain.plague._last = clock


func hurt() -> void:
	combat.player(pid).grace = 0.0
	combat._hurt_player(pid, 1, 50.0, "")


func test_rats_take_the_blows_and_come_back_one_by_one() -> void:
	open(["slime"])
	var plague = combat.domain.plague
	var p: Dictionary = combat.player(pid)
	var before := [p.hp, p.shield]
	check_eq([plague.spots.size(), plague.alive], [4, 15], "quatro desde o começo")
	hurt()
	hurt()
	check_eq([p.hp, p.shield], before, "o golpe passou pelos ratos")
	check_eq(plague.alive, 12, "um rato por golpe")
	run(9.8)
	check_eq(plague.alive, 12, "cedo demais")
	run(0.4)
	check_eq(plague.alive, 13, "volta um só")
	run(10.0)
	check_eq(plague.alive, 15, "e depois o outro")
	for i in 5:
		hurt()
	check(p.hp + p.shield < before[0] + before[1], "sem ratos o dono apanha")
	leave()


func test_rats_charge_with_the_owner() -> void:
	var foe: Dictionary = open(["slime"])[0]
	run(0.3)
	check(not combat.domain.plague.sick.has(foe.id), "atacaram sozinhos")
	world.actor(pid).position = foe.pos + Vector2(-60, 0)
	run(3.0)  # os ratos chegam
	world.actor(pid).position = foe.pos + Vector2(-60, 0)
	check(not combat.domain.plague.sick.has(foe.id), "atacaram sem o dono")
	combat.player(pid).since_attack = 0.0
	run(1.0)
	check(combat.domain.plague.sick.has(foe.id) and foe.hp < foe.max_hp, "os ratos não foram junto")
	leave()


func test_plague_gets_worse_and_spreads() -> void:
	var foes := open(["slime", "slime", "guardiao"])
	var plague = combat.domain.plague
	for foe: Dictionary in foes:
		plague.infect(foe)
	check_eq(foes.map(plague.stage), [0, 0, 0])
	check_eq([combat.domain.taken_mult(foes[0]), combat.domain.pace(foes[0]), combat.domain.foe_damage(foes[0])], [1.1, 0.9, 0.9])
	plague.sick[foes[0].id] = 10.0
	check_eq(plague.stage(foes[0]), 1)
	for id: String in plague.sick:
		plague.sick[id] = 25.0
	check_eq(foes.map(plague.stage), [2, 2, 1], "chefe para na amarela")
	plague.sick.erase(foes[1].id)
	foes[1].pos = foes[0].pos + Vector2(12, 0)
	var life: int = foes[0].hp
	run(1.1)
	check(plague.sick.has(foes[1].id), "não pegou de perto")
	check(absf((life - foes[0].hp) / float(life) - 0.011) < 0.002, "1%% por segundo, tirou %d" % (life - foes[0].hp))
	plague.sick.erase(foes[1].id)
	combat.domain_hit(foes[0], pid, foes[0].hp, "teste")
	check(plague.sick.has(foes[1].id), "não passou ao estourar")
	leave()


func test_rotation_brings_each_domain() -> void:
	var foe: Dictionary = open(["slime", "guardiao"])[0]
	var domain = combat.domain
	var p: Dictionary = combat.player(pid)
	var powers := []
	for i in 7:
		check(send("combat.power").ok, "vez %d" % i)
		powers.append(p.power)
		check_eq(send("combat.power").get("error"), "cooldown", "dez segundos por poder")
		check(domain.copies(pid, Plague.TURNS[i % 6]), Plague.TURNS[i % 6])
		var life: int = foe.hp
		match domain.plague.copying():
			"mendigo":
				check_eq(domain.bots.size(), 3)
			"peludinho":
				check_eq([p.shape, domain.wild.wolves.spots.size(), domain.wild.fear.has(foe.id)], ["lobisomem", 5, true])
			"mariapolus":
				check_eq(domain.judgment.seraphs.spots.size(), 3)
			"taroba":
				check(domain.demonic(pid) and not domain.infernal(pid), "o Hexu não é o demônio")
			"crianca":
				foe.pos = middle() + Vector2(30, 20)
				check(domain.mother.thrown() >= 0 and not domain.mother.used.is_empty(), "a mãe não veio")
			"clt":
				check_eq(RacePowers.calling(p), 0.0, "sem espera da ligação")
				foe.hp = 100
		jump(1.0)  # longe da Ratoeira e do fim
		run(9.0)
		check_eq(p.after, "", "ressaca ou fadiga dentro do domínio")
		check(foe.hp < life, "não feriu ninguém: " + Plague.TURNS[i % 6])
		if i == 5:
			check_eq(foe.hp, 0, "não foi demitido")
			foe = place()
		run(1.05)
		check_eq([p.power, domain.plague.copying(), domain.bots.size(), domain.wild.wolves.spots.size()], ["", "", 0, 0], "sobrou algo")
	check_eq(powers, ["robo_lixo", "estouro", "invocacao", "hexu", "choro", "hora_extra", "robo_lixo"])
	send("combat.power")
	domain.stop()
	check_eq([p.power, p.after, domain.bots.size()], ["", "", 0], "o poder copiado acaba com o domínio")
	leave()


func test_trap_draws_everyone_and_snaps() -> void:
	var foes := open(["slime", "morcego", "slime"])
	var plague = combat.domain.plague
	jump(14.98)
	run(0.1)
	check(not plague.trap.is_empty(), "não caiu aos 15 s")
	run(4.0)
	check(plague.trap.hp < 1.0, "ninguém mordeu")
	for foe: Dictionary in foes:
		check(foe.pos.distance_to(plague.trap.pos) <= Plague.TRAP_REACH, "%s ficou longe" % foe.type)
		check(plague.sick.has(foe.id), "mordeu e não adoeceu")
	plague.trap.hp = 0.0
	var life: int = foes[0].hp
	run(0.05)
	check(plague.trap.is_empty() and life - foes[0].hp >= 10000, "a ratoeira não desarmou")
	jump(44.98)
	run(0.1)
	check(not plague.trap.is_empty(), "não voltou aos 45 s")
	run(10.1)
	check(plague.trap.is_empty(), "ficou para sempre")
	leave()


func test_wave_drags_but_not_the_boss() -> void:
	var foes := open(["slime", "guardiao"])
	for foe: Dictionary in foes:
		foe.pos = middle()
	var life := foes.map(func(f: Dictionary) -> int: return f.hp)
	jump(29.98)
	run(2.6)
	check(foes[0].pos.x > middle().x + 40.0, "não foi arrastado")
	check(life[0] - foes[0].hp >= 6000 and life[1] - foes[1].hp >= 2000, "a onda não feriu")
	check(foes[1].pos.x < foes[0].pos.x, "arrastou o chefe")
	check(combat.domain.plague.sick.size() == 2 and combat.domain.plague.wave < 0.0, "peste e fim")
	leave()


func test_cart_takes_the_sick_but_never_a_boss() -> void:
	var foes := open(["slime", "slime", "guardiao", "slime"])
	var plague = combat.domain.plague
	jump(56.9)
	for i in 3:
		plague.infect(foes[i])
	foes[3].pos = VillageMap.center_of(room.rect.position + Vector2i(2, 2))
	run(0.4)
	check_eq(plague.grabs.map(func(g: Dictionary) -> String: return g.id), [foes[0].id, foes[1].id], "quem vai")
	check(combat.domain.carted(foes[0].id), "não saiu do chão")
	run(2.2)
	check(combat.domain.owner == pid, "o domínio acabou antes da Carroça")
	check_eq([foes[0].hp, foes[1].hp], [0, 0], "não foram levados")
	check(foes[2].hp > 0 and foes[3].hp > 0, "levou chefe ou quem estava são")
	leave()


## Sala cheia: todos cabem antes do fim.
func test_cart_has_time_for_a_crowd() -> void:
	var foes := open(["slime", "slime", "slime", "slime", "slime", "slime", "slime", "slime", "slime", "guardiao"])
	jump(57.0)
	for foe: Dictionary in foes:
		foe.pos = middle()
		combat.domain.plague.infect(foe)
	run(2.8)
	check_eq(foes.filter(func(f: Dictionary) -> bool: return f.hp > 0).size(), 1, "sobrou doente")
	leave()


func test_state_travels_small() -> void:
	var foes := open(["slime", "slime", "slime", "slime", "slime", "slime"])
	var domain = combat.domain
	for foe: Dictionary in foes:
		domain.plague.infect(foe)
	send("combat.power")
	hurt()
	jump(14.98)
	run(0.2)
	var sent: Dictionary = bytes_to_var(var_to_bytes(domain.snapshot()))
	check(var_to_bytes(sent.plague).size() < 620, "ocupa %d" % var_to_bytes(sent.plague).size())
	var copy = preload("res://scripts/combat/scrap_domain.gd").new(combat)
	copy.apply(sent)
	check_eq([copy.plague.copying(), copy.plague.alive, copy.plague.spots.size()], ["mendigo", domain.plague.alive, 4])
	check_eq(copy.plague.trap.pos, domain.plague.trap.pos.round())
	check_eq(foes.map(copy.plague.stage), foes.map(domain.plague.stage), "cores da peste")
	jump(57.18)
	run(0.2)
	copy.apply(bytes_to_var(var_to_bytes(domain.snapshot())))
	check(copy.carted(foes[0].id), "o amigo não vê o voo")
	copy.stop()
	leave()
