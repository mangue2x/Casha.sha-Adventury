extends TestCase
## O Bicho Vai Pegar (Cachorro Ouvido) e Juízo Final (Mariapolus): cada regra,
## empréstimo sem missão e rede.
const Wild := preload("res://scripts/combat/wild.gd")
const Judgment := preload("res://scripts/combat/judgment.gd")
var seq := 0
var pid := ""
var room := {}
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


func place(type := "slime", step := 0) -> Dictionary:
	var foe: Dictionary = combat.enemies[combat.spawn_enemy(type, VillageMap.center_of(room.rect.end - Vector2i(3 + step * 2, 3)), 1)]
	room.enemies.append(foe.id)
	foe.max_hp = 100000
	foe.hp = 100000
	if type == "guardiao":
		foe.rank = "chefe"
	return foe


## Abre o domínio com estes inimigos e passa da entrada.
func open(lineage: String, types: Array, friends := 0) -> Array:
	pid = hero(lineage)
	world.enter_village(pid, "ardor", 5)
	for i in friends:
		world.add_actor(hero("mendigo"))
	combat.tick(0.0)
	world.travel_to("masmorra")
	combat.tick(0.0)
	room = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.map.close_room(room)
	var inside: Rect2i = room.rect.grow(-1)  # sem as caixas e pedras sorteadas, que segurariam quem foge ou é puxado
	for y in range(inside.position.y, inside.end.y):
		for x in range(inside.position.x, inside.end.x):
			world.map.blocked.erase(Vector2i(x, y))
	for id: String in world.player_ids():
		world.actor(id).position = VillageMap.center_of(room.rect.position + Vector2i(1, 1))
	var foes := []
	for i in types.size():
		foes.append(place(types[i], i))
	combat.domain.bind_player(pid)
	combat.domain.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar " + lineage)
	run(2.02)
	return foes


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		for id: String in world.player_ids():
			combat.player(id).grace = 9.0
		combat.tick(0.05)


func jump(clock: float) -> void:
	combat.domain.left = combat.domain.DURATION - clock


func test_lent_without_a_trial() -> void:
	for lineage: String in Unlocks.WITHOUT_TRIAL:
		pid = hero(lineage)
		check_eq(quests.domain_of(pid), lineage, "personagem fixo")
		Unlocks.lending = true
		check_eq(quests.domain_of(pid), lineage, "com empréstimo")
		Unlocks.lending = Unlocks.LENDING
		character.unload_all()


func test_shapes_follow_the_clock() -> void:
	check_eq([0.0, 9.9, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0].map(Wild.shape_at),
		["lobisomem", "lobisomem", "gorila", "sapo_musculoso", "lobisomem", "gorila", "sapo_musculoso", "sapo_musculoso"])
	open("peludinho", ["slime"])
	check_eq(combat.domain.shape_of(pid), "lobisomem")
	check_eq(combat.domain.wild.wolves.spots.size(), 5)
	var p: Dictionary = combat.player(pid)
	var mods: Dictionary = Wild.form_mods()
	for key: String in mods:
		check_eq(combat._powers.mod(p, key), float(mods[key]), key)
	jump(12.0)
	check_eq(combat._powers.mod(p, "damage_pct"), float(mods.damage_pct), "o Gorila usa o bônus do Lobisomem")
	combat.domain.stop()
	check_eq([combat.domain.shape_of(pid), combat._powers.mod(p, "damage_pct")], ["", 0.0], "acabou")
	leave()


func test_roar_scares_and_marks() -> void:
	var foes := open("peludinho", ["slime", "guardiao"])
	var common: Dictionary = foes[0]
	var boss: Dictionary = foes[1]
	check(Wild.is_boss(boss), "chefe")
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	common.pos = world.actor(pid).position + Vector2(20, 0)
	jump(7.94)
	run(0.1)
	var wild = combat.domain.wild
	check(wild.fear.has(common.id) and wild.marks.has(common.id), "comum foge e fica marcado")
	check(wild.fear.has(boss.id) and not wild.marks.has(boss.id), "chefe só fica lento")
	check_eq([combat.domain.pace(boss), combat.domain.pace(common)], [0.8, 1.0])
	check_eq([combat.domain.taken_mult(common), combat.domain.taken_mult(boss)], [1.2, 1.0])
	var near: float = common.pos.distance_to(world.actor(pid).position)
	run(1.0)
	check(common.pos.distance_to(world.actor(pid).position) > near + 5.0, "não fugiu")
	run(2.2)
	check(not wild.fear.has(common.id) and wild.marks.has(common.id), "o susto passa antes da marca")
	run(5.2)
	jump(20.0)
	check(not wild.marks.has(common.id) or wild.fear.has(common.id), "a marca passa")
	leave()


func test_each_form_has_its_blow() -> void:
	var foes := open("peludinho", ["slime", "slime"])
	var wild = combat.domain.wild
	var hit := {"raw": 10.0, "crit": false, "element": "", "category": "espada", "push": Vector2.ZERO, "stun": 0.0}
	combat.strike(foes[0], pid, hit)
	check(foes[0].wounds.has("garra"), "a garra não sangrou")
	foes[1].wounds.clear()
	combat.strike(foes[1], pid, hit.merged({"category": "matilha"}, true))
	check(not foes[1].wounds.has("garra"), "o lobo não é a garra")
	jump(11.0)
	foes[1].pos = foes[0].pos + Vector2(20, 0)
	var before: int = foes[1].hp
	combat.strike(foes[0], pid, hit)
	wild._quake(pid, foes)
	check(foes[1].hp < before, "o tremor não alcançou o vizinho")
	jump(21.0)
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	foes[0].pos = world.actor(pid).position + Vector2(70, 0)
	foes[1].pos = world.actor(pid).position + Vector2(30, 0)
	wild._roars = 2
	wild.fear.clear()
	wild.marks = {foes[0].id: 5.0}
	wild._tongue_rest = 0.0
	run(0.1)
	check_eq(wild.tongue, foes[0].id, "a língua vai no marcado")
	run(0.6)
	check(wild.tongue == "" and foes[0].pos.distance_to(world.actor(pid).position) < 40.0, "não puxou: %s %s" % [wild.tongue, foes[0].pos.distance_to(world.actor(pid).position)])
	leave()


func test_moon_wolf_bites_the_room() -> void:
	var foes := open("peludinho", ["slime", "guardiao"])
	jump(59.38)
	combat.domain.wild._roars = 7
	combat.domain.wild._turn = 5
	var before := foes.map(func(f: Dictionary) -> int: return f.hp)
	run(0.05)
	check(absf(before[0] - foes[0].hp - 15000) < 60, "comum perde 15%%: %d" % (before[0] - foes[0].hp))
	check(absf(before[1] - foes[1].hp - 4000) < 60, "chefe perde 4%%: %d" % (before[1] - foes[1].hp))
	leave()


func test_trumpets_by_the_clock() -> void:
	check_eq([0.0, 7.9, 8.0, 12.1, 16.0, 24.0, 32.0, 40.0, 48.0, 56.0].map(Judgment.plague),
		["", "", "granizo", "", "fogo", "agua", "escuridao", "gafanhotos", "trovao", "juizo"])
	check_eq([Judgment.dry(23.9), Judgment.dry(24.0), Judgment.dry(31.9), Judgment.dry(32.1)], [false, true, true, false])
	var foes := open("mariapolus", ["slime", "guardiao"])
	check_eq(combat.domain.judgment.seraphs.spots.size(), 3)
	var lost := func(clock: float, seconds: float) -> Array:
		jump(clock)
		combat.domain.judgment.seraphs._delays.fill(99.0)
		combat.domain.judgment._rests = 5
		var before := foes.map(func(f: Dictionary) -> int: return f.hp)
		run(seconds)
		return range(2).map(func(i: int) -> int: return roundi((before[i] - foes[i].hp) / 1000.0))
	check_eq(lost.call(7.98, 0.1), [4, 4], "granizo")
	check_eq(combat.domain.pace(foes[0]), 0.7)
	check_eq(lost.call(15.98, 6.0), [5, 5], "fogo")
	check_eq(lost.call(23.98, 6.0), [5, 5], "água amarga")
	check(combat.domain.dry(foes[0]), "sem cura")
	jump(41.0)
	check_eq(combat.domain.taken_mult(foes[0]), 1.25, "gafanhotos")
	combat.domain.judgment._played = 5
	check_eq(lost.call(47.98, 0.1), [4, 4], "trovão")
	check_eq(foes[0].state, combat.State.STUNNED)
	check(foes[1].state != combat.State.STUNNED or foes[1].timer <= 0.5, "chefe só meio segundo")
	check_eq(lost.call(55.98, 0.1), [15, 4], "juízo")
	leave()


func test_darkness_makes_enemies_miss() -> void:
	open("mariapolus", ["slime"])
	jump(33.0)
	var misses := range(200).filter(func(_i: int) -> bool: return combat.domain.judgment.misses(combat.domain.clock())).size()
	check(misses > 60 and misses < 140, "metade: %d" % misses)
	check(not combat.domain.judgment.misses(39.0), "só na escuridão")
	leave()


func test_group_heals_rises_and_keeps_spare_faith() -> void:
	open("mariapolus", ["slime"], 1)
	var friend: String = world.player_ids().filter(func(id: String) -> bool: return id != pid)[0]
	var p: Dictionary = combat.player(pid)
	combat.downed.fall(friend)
	check(combat.player(friend).down, "caiu")
	p.hp = p.max_hp
	jump(9.98)
	run(0.1)
	check_eq([combat.player(friend).down, combat.player(friend).hp], [false, 2.0], "levanta com um coração")
	var judgment = combat.domain.judgment
	check_eq(judgment.faith.get(pid), 2.0, "a cura que sobrou vira escudo")
	check_eq([judgment.absorb(pid, 3.0), judgment.faith[pid]], [1.0, 0.0])
	combat.domain.stop()
	check(judgment.faith.is_empty(), "some com o domínio")
	leave()


func test_state_travels_small() -> void:
	for lineage: String in ["peludinho", "mariapolus"]:
		open(lineage, ["slime", "slime", "slime", "slime", "slime"])
		jump(7.98)
		run(0.1)
		var domain = combat.domain
		var sent: Dictionary = bytes_to_var(var_to_bytes(domain.snapshot()))
		var part: Dictionary = sent.wild if lineage == "peludinho" else sent.judgment
		check(var_to_bytes(part).size() < 420, "%s ocupa %d" % [lineage, var_to_bytes(part).size()])
		var copy = preload("res://scripts/combat/scrap_domain.gd").new(combat)
		copy.apply(sent)
		check_eq([copy.owner, copy.kind(copy.owner), copy.shape_of(pid)], [pid, lineage, domain.shape_of(pid)])
		check_eq(copy.wild.marks.size(), domain.wild.marks.size(), "patinhas")
		check_eq(copy.wild.wolves.spots.size() + copy.judgment.seraphs.spots.size(), 5 if lineage == "peludinho" else 3)
		leave()
