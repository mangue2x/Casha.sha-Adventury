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
## O dono da casa só entra depois da onda que o anuncia.
func guardian_after_the_wave() -> Dictionary:
	for e: Dictionary in combat.enemies.values():
		combat._defeat_enemy(e, pid, "x")
	combat.tick(0.0)
	return combat.enemies.values()[-1]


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
	character.sheet(pid).progression.level = 30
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
	var boss := guardian_after_the_wave()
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
	check(combat.domain.inferno.binds[foe.id] > 4.5, "preso por 5 s")
	foe.state = combat.State.PREPARE
	foe.timer = 0.0
	combat._tick_enemy(foe, 0.05)
	check_eq(foe.state, combat.State.PREPARE, "mãos impedem ataque pronto")
	foe.state = combat.State.CHASE
	var at: Vector2 = foe.pos
	combat.push(foe, pid, Vector2(10, 0))
	check_eq(foe.pos, at, "mãos seguram contra empurrão")
	combat.weapon(pid)
	run(4.0)
	check(foe.pos.distance_to(at) < 12.0, "preso não anda")
	var hp: int = foe.hp
	combat.enemies[foe.id].held = 99.0
	run(4.0)
	check_eq(hp - foe.hp, 120, "3% por segundo antes da primeira onda")
	leave()


func test_boss_burn_stops_at_half() -> void:
	enter()
	var boss: Dictionary = ignite(["obelisco"])[0]
	boss.max_hp = 1000
	boss.hp = 1000
	boss.held = 99.0
	run(2.05)
	run(10.0)
	check(absi(1000 - boss.hp - 130) <= 5, "fogo e primeira espada: %d" % (1000 - boss.hp))
	run(45.0)
	check_eq(boss.hp, 350, "teto de fogo e cinco espadas")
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
	check(float(combat.weapon(pid).damage) >= 5.0, "dano mínimo")
	check_eq(Inferno.sword({"damage": 7}).damage, 8.75, "multiplicador da arma substituída")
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
		d.simulate(9.0)
		check_eq(d.inferno.warnings.size(), 1, "aviso antes da disputa")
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
		if wins:
			d.simulate(1.0)
			check_eq(d.inferno.impacts.size(), 1, "primeira onda ao retomar")
			d.simulate(0.1)
			check_eq(d.inferno.impacts.size(), 1, "onda sem duplicação")
		else:
			check(d.inferno.warnings.is_empty(), "perda cancela a onda")
			check_eq(d.inferno.impacts[0].kind, "cinzas_aliado")
		leave()


func test_guardian_moves() -> void:
	enter()
	world.start_expedition("cofre_rachado", 7)
	combat.tick(0.05)
	var boss := guardian_after_the_wave()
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
	var boss := guardian_after_the_wave()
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


func test_hexu_infernal_view() -> void:
	enter()
	ignite(["golem"])
	run(2.05)
	check(send("combat.power").ok, "ativar Hexu no domínio")
	var actors := Node2D.new()
	var view := PlayerView.create(pid, actors)
	view.refresh(0.0)
	check(String(view.animation).begins_with("hexu_inferno_idle_"), "com espada")
	check(not view.held.visible and not view.twin.visible, "sem lâmina duplicada")
	send("combat.swap")
	view.refresh(0.1)
	check(String(view.animation).begins_with("hexu_inferno_sem_espada_idle_"), "outro slot")
	send("combat.swap")
	run(1.5)
	view.refresh(1.6)
	check(String(view.animation).begins_with("hexu_inferno_idle_"), "espada de volta")
	combat.domain.stop()
	view.refresh(1.7)
	check(String(view.animation).begins_with("hexu_idle_"), "Hexu externo")
	actors.free()
	leave()


## Sem a transformação, a espada aparece na mão como toda arma corpo a corpo.
func test_inferno_sword_in_hand() -> void:
	enter()
	ignite(["golem"])
	run(2.05)
	var actors := Node2D.new()
	var view := PlayerView.create(pid, actors)
	view.refresh(0.0)
	var sheet: Texture2D = load("res://assets/weapons/golpe/espada_inferno.png")
	check(sheet != null, "falta a folha de ângulos")
	check(view.melee.visible and view.melee.sprite.texture == sheet, "espada fora da mão")
	check_eq(sheet.get_size(), (load("res://assets/weapons/golpe/espada.png") as Texture2D).get_size())
	check(WeaponArt.reach(combat.weapon(pid)) > 10.0, "alcance do desenho")
	actors.free()
	leave()


func test_judgment_final_and_explosion_cap() -> void:
	enter()
	var boss: Dictionary = ignite(["obelisco"])[0]
	boss.max_hp = 1000
	boss.hp = 1000
	var domain = combat.domain
	domain.simulate(2.0)
	domain.simulate(59.0)
	check_eq(boss.hp, 350, "teto independente das cinco ondas")
	check_eq(domain.inferno.warnings.size(), 1)
	check(domain.inferno.warnings[0].final, "aviso central")
	for i in 5:
		var pos: Vector2 = boss.pos if i < 4 else boss.pos + Vector2(49, 0)
		domain.inferno.allies.append({"type": "slime", "pos": pos, "dir": Vector2.RIGHT, "delay": 20.0, "swing": 0.0})
	domain.simulate(1.0)
	check_eq(boss.hp, 230, "Sentença e teto de 6%")
	check_eq(domain.owner, "")
	check(domain.inferno.allies.is_empty() and domain.inferno.demons.is_empty(), "limpeza final")
	check_eq(domain.inferno.impacts[0].kind, "sentenca_final")
	leave()


func test_judgment_threshold_and_unique_kills() -> void:
	enter()
	var foes := ignite(["slime", "slime", "slime"])
	var domain = combat.domain
	domain.simulate(2.0)
	for i in foes.size():
		foes[i].max_hp = 100
		foes[i].hp = 60 if i == 0 else 59
	var before: int = combat.player(pid).kills
	domain.simulate(9.0)
	check_eq(domain.inferno.warnings.size(), 3)
	var wire: Dictionary = bytes_to_var(var_to_bytes(domain.snapshot()))
	check_eq(wire.inferno.warnings.size(), 3)
	domain.simulate(1.0)
	check_eq(foes[0].hp, 20, "o empate não executa")
	check_eq(foes[1].hp, 0)
	check_eq(foes[2].hp, 0)
	check_eq(combat.player(pid).kills - before, 2)
	check_eq(domain.inferno.demons.size(), 2)
	for i in [1, 2]:
		combat.domain_hit(foes[i], pid, 999, "espada_infernal")
	check_eq(combat.player(pid).kills - before, 2, "crédito único")
	domain.stop()
	check(domain.inferno.warnings.is_empty() and domain.inferno.impacts.is_empty(), "limpeza ao interromper")
	leave()


func test_fractional_fire_and_ranked_hands() -> void:
	enter()
	var foes := ignite(["slime", "golem", "obelisco"])
	foes[1].rank = "elite"
	foes[2].rank = "subchefe"
	for foe: Dictionary in foes:
		foe.max_hp = 37
		foe.hp = 37
	var domain = combat.domain
	domain.simulate(2.0)
	check_eq(domain.inferno.binds[foes[2].id], 3.0)
	check_eq(domain.inferno.binds[foes[1].id], 5.0)
	domain.simulate(3.0)
	check_eq([foes[0].hp, foes[1].hp, foes[2].hp], [34, 35, 35])
	check(not domain.inferno.bound(foes[2].id) and domain.inferno.bound(foes[1].id), "elite continua presa")
	domain.simulate(2.0)
	check_eq([foes[0].hp, foes[1].hp, foes[2].hp], [32, 34, 34])
	check(not domain.inferno.bound(foes[0].id), "comum foi solto")
	leave()


func test_judgment_interrupted_at_final_warning_and_restarted() -> void:
	enter()
	var boss: Dictionary = ignite(["obelisco"])[0]
	boss.max_hp = 1000
	boss.hp = 1000
	var domain = combat.domain
	domain.simulate(2.0)
	domain.simulate(59.0)
	check(domain.inferno.warnings[0].final, "aviso final")
	domain.stop()
	domain.simulate(2.0)
	check_eq(boss.hp, 350, "sem Sentença adiantada")
	check(domain.inferno.impacts.is_empty(), "sem impacto após parada")
	domain.players[pid].charge = 100.0
	domain.players[pid].cool = 0.0
	check(send("combat.domain").ok, "reativação")
	domain.simulate(2.0)
	domain.simulate(9.0)
	check_eq(domain.inferno.warnings.size(), 1)
	check(not domain.inferno.warnings[0].final, "reinicia na primeira onda")
	boss.hp = 0
	domain.simulate(60.0)
	check_eq(domain.owner, "", "encerra sem alvos")
	check(domain.inferno.warnings.is_empty() and domain.inferno.impacts.is_empty(), "limpeza sem alvo")
	leave()


func test_explosion_radius_and_no_demon() -> void:
	enter()
	var foes := ignite(["slime", "slime"])
	var domain = combat.domain
	domain.simulate(2.0)
	for foe: Dictionary in foes:
		foe.max_hp = 100
		foe.hp = 2
	foes[1].pos = foes[0].pos + Vector2(49, 0)
	var fire = domain.inferno
	fire.allies.append({"pos": foes[0].pos})
	var before: int = combat.player(pid).kills
	fire._explode(pid, foes)
	check_eq(foes[0].hp, 0)
	check_eq(foes[1].hp, 2, "fora do raio")
	check_eq(combat.player(pid).kills - before, 1)
	check(fire.demons.is_empty(), "explosão não gera demônio")
	leave()

## O desenho do domínio, sem a cena da vila. Quem chama libera stage.
func _room_view(stage: Node2D) -> Node2D:
	var view: Node2D = preload("res://scripts/ui/inferno_view.gd").new()
	stage.add_child(view)
	view.install(stage, stage, combat)
	return view


func test_judgment_art_matches_view() -> void:
	var script := preload("res://scripts/ui/inferno_view.gd")
	for id: String in script.JUDGMENT:
		var tex: Texture2D = load(script.ROOT + id + ".png")
		var size: Vector2 = script.JUDGMENT[id][0]
		check(is_zero_approx(fmod(tex.get_width(), size.x)) and is_zero_approx(fmod(tex.get_height(), size.y)), "grade de " + id)
		check_eq(int(tex.get_width() / size.x) * int(tex.get_height() / size.y), 4 if id in ["chuva_espada", "sentenca_espada"] else 8, "quadros de " + id)
		check(Rect2(Vector2.ZERO, size).has_point(script.JUDGMENT[id][1]), "apoio de " + id)


func test_judgment_view_follows_domain_clock() -> void:
	enter()
	var foes := ignite(["obelisco", "golem"])
	for foe: Dictionary in foes:
		foe.max_hp = 100000
		foe.hp = 100000
	var domain = combat.domain
	var stage := Node2D.new()
	var view := _room_view(stage)
	domain.simulate(2.0)
	domain.simulate(9.0)
	view.refresh(0.05, world)
	check_eq(domain.inferno.warnings.size(), 2)
	check(is_zero_approx(view._warned()), "o aviso começa em zero")
	domain.simulate(0.5)
	view.refresh(0.05, world)
	check(absf(view._warned() - 0.5) < 0.001, "meio do aviso")
	# Sem estado novo, a queda continua só um pouco e nunca passa do golpe.
	for i in 40:
		view.refresh(0.05, world)
	check(absf(view._warned() - 0.6) < 0.001, "limite sem estado novo: %.3f" % view._warned())
	domain.clash = 3.0
	var held: float = view._warned()
	for i in 10:
		view.refresh(0.05, world)
	check_eq(view._warned(), held, "a disputa segura a queda")
	domain.clash = 0.0
	foes[1].pos += Vector2(5, 0)
	var marks: Array = domain.inferno.warnings.map(func(w: Dictionary) -> Vector2: return view._marked(w))
	check(foes[1].pos in marks, "a marca segue o alvo")
	foes[1].hp = 0
	check(domain.inferno.warnings.any(func(w: Dictionary) -> bool: return view._marked(w) == Vector2.INF), "alvo caído não recebe espada")
	foes[1].hp = 100000
	domain.simulate(0.5)
	view.refresh(0.05, world)
	check_eq(domain.inferno.impacts.size(), 2, "um impacto por alvo")
	domain.simulate(49.98)
	view.refresh(0.05, world)
	check(domain.inferno.warnings[0].final and view._warned() > 0.95, "queda da Sentença")
	domain.inferno.allies.append({"type": "slime", "pos": foes[0].pos, "dir": Vector2.RIGHT, "delay": 20.0, "swing": 0.0})
	view.refresh(0.01, world)
	domain.simulate(0.05)
	view.refresh(0.05, world)
	check_eq(domain.owner, "", "domínio encerrado")
	check(view.visible, "o impacto aparece depois do fim")
	check(not view._puffs.any(func(p: Dictionary) -> bool: return p.id == "cinzas"), "explosão e cinzas em dobro")
	for i in 30:
		domain.simulate(0.05)
		view.refresh(0.05, world)
	check(not view.visible and domain.inferno.impacts.is_empty(), "nada fica na sala")
	stage.free()
	leave()


func test_judgment_packet_and_friend_leaving() -> void:
	enter()
	var foes := ignite(["obelisco", "golem", "golem", "slime", "slime", "slime", "golem", "golem", "slime", "slime", "slime", "slime"])
	for foe: Dictionary in foes:
		foe.max_hp = 100000
		foe.hp = 100000
	combat.domain.simulate(2.0)
	combat.domain.simulate(10.0)
	combat.domain.inferno.warnings = foes.map(func(f: Dictionary) -> Dictionary: return {"id": f.id, "pos": f.pos, "final": false})
	var net := ModuleRegistry.get_module("network")
	var sizes: Array = net.split(net.snapshot()).map(func(p: Dictionary) -> int: return net.pack(p, true).size())
	print("  pacotes com 12 avisos e 12 impactos: ", sizes)
	check(sizes.max() <= net.SAFE_PACKET, "o estado não cabe num pacote: %s" % [sizes])
	# Mesmo com muito mais do que uma luta tem, o que sobra segue em outro pacote.
	var full: Dictionary = net.snapshot()
	full.scenery["peso"] = range(400).map(func(_i: int) -> int: return randi())
	var parts: Array = net.split(full)
	check(parts.any(func(p: Dictionary) -> bool: return p.t == "more" and p.parts.has("scenery")), "não separou as partes")
	check(parts[0].t == "state" and net.pack(parts[0], true).size() <= net.SAFE_PACKET, "o estado principal ficou grande")
	combat.net_clear()
	check(combat.domain.owner == "" and combat.domain.inferno.warnings.is_empty() and combat.domain.inferno.impacts.is_empty(), "limpo ao sair")
	leave()
