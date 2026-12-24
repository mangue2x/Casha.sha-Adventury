extends TestCase

const QUEST := "feijao_farinha"
const MASTER := "mestre_expansoes"
var seq := 0
var pid := ""
var world := ModuleRegistry.get_module("world")
var combat := ModuleRegistry.get_module("combat")
var character := ModuleRegistry.get_module("character")
var quests := ModuleRegistry.get_module("quests")


func send(action: String, payload := {}) -> Dictionary:
	seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, seq, payload), pid)


func enter(lineage := "mendigo") -> void:
	pid = Ids.new_id(Ids.PREFIX_PLAYER)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(send("character.perform_ritual", {"name":"Zé", "lineage":lineage}).ok, "ritual")
	world.enter_village(pid, "ardor", 5)
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)


func leave() -> void:
	world.leave()
	combat.tick(0.0)
	character.unload_all()


func test_master_requires_power_and_level() -> void:
	enter("crianca")
	character.sheet(pid).progression.level = 40
	check(not quests.is_open(pid, DataRegistry.get_def("quests", QUEST)), "linhagem errada")
	check(not quests.has_domain(pid), "sem poder")
	leave()


func test_who_started_before_the_change_keeps_it() -> void:
	enter()
	var sheet: Dictionary = character.sheet(pid)
	sheet.progression.level = 12
	var def := DataRegistry.get_def("quests", QUEST)
	check(not quests.is_open(pid, def), "prova nova só no 30")
	sheet.journal.get_or_add("quests", {})[QUEST] = {"step": 0, "done": false}
	check(quests.is_open(pid, def), "prova aceita continua")
	sheet.journal.quests[QUEST].done = true
	check(quests.has_domain(pid), "quem já aprendeu continua sabendo")
	leave()


func test_from_square_to_combat() -> void:
	enter()
	check(CharacterComposer.npc_sheet(MASTER).get_size() == Vector2(96, 64), "folha")
	var sheet: Dictionary = character.sheet(pid)
	sheet.progression.level = 29
	var def := DataRegistry.get_def("quests", QUEST)
	check(not quests.is_open(pid, def), "nível 29")
	check(send("quests.talk", {"npc": MASTER}).ok, "conversa bloqueada")
	send("quests.choose", {"option": 0})
	check(quests.current_step(pid, QUEST).is_empty(), "aceitou cedo")
	sheet.progression.level = 30
	check(quests.is_open(pid, def), "nível 30")
	check(send("quests.talk", {"npc": MASTER}).ok, "conversa na praça")
	check(send("quests.choose", {"option":0}).ok, "aceite")
	send("quests.choose", {"option":0})
	check_eq(quests.current_step(pid, QUEST).get("kind"), "derrotar")
	check_eq(quests.tracked(pid)[0].quest, QUEST)
	world.travel_to("arredores")
	combat.tick(0.0)
	for i in 3:
		var eid: String = combat.spawn_enemy("slime", world.actor(pid).position)
		hit(combat.enemies[eid], 200)
	check_eq(quests.current_step(pid, QUEST).get("kind"), "falar")
	check(not quests.has_domain(pid), "exige retorno")
	world.travel_to("vila")
	combat.tick(0.0)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs[MASTER] + Vector2i.DOWN)
	send("quests.talk", {"npc": MASTER})
	check(send("quests.choose", {"option":0}).ok, "entrega")
	check(quests.has_domain(pid), "desbloqueio")
	check(not send("combat.domain").ok, "proibido na vila")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sheet))
	leave()
	character.load_sheet(saved)
	check(quests.has_domain(pid), "perdeu ao carregar")
	world.enter_village(pid, "ardor", 5)
	world.start_expedition("ruinas_fumaca", 7)
	combat.tick(0.01)
	var d = combat.domain
	check(d.players.has(pid), "não registrado")
	if not d.players.has(pid):
		leave()
		return
	var fight := {}
	for room in world.map.rooms:
		if room.kind in DungeonMap.FIGHTS:
			fight = room
			break
	world.actor(pid).position = VillageMap.center_of(fight.rect.get_center())
	combat.tick(0.01)
	check(not send("combat.domain").ok, "sem carga")
	var enemy: Dictionary = combat.enemies[fight.enemies[0]]
	enemy.hp = 1000
	enemy.max_hp = 1000
	hit(enemy, 125)
	check_charge_rules(enemy)
	d.players[pid].charge = 100.0
	check(send("combat.domain").ok, "ativar")
	check(not send("combat.domain").ok, "ativação duplicada")
	check(d.frozen(), "introdução")
	combat.player(pid).grace = 100.0
	for i in 21:
		combat.tick(0.1)
	check_eq(d.bots.size(), 3)
	check(d.active(pid), "sem domínio")
	var before: int = enemy.hp
	for i in 33:
		combat.tick(0.1)
	check(enemy.hp < before, "robôs e entulho")
	var other = load("res://scripts/combat/scrap_domain.gd").new(combat)
	other.apply(bytes_to_var(var_to_bytes(combat.net_state().domain)))
	check(other.active(pid) and other.bots.size() == 3, "réplica")
	for id in fight.enemies:
		if combat.enemies[id].hp > 0:
			hit(combat.enemies[id], 9999)
	combat.tick(0.05)
	check(d.owner.is_empty() and d.bots.is_empty(), "limpeza")
	check_eq(combat.player(pid).alcoholism, 10.0)
	check(d.locked(pid) and d.players[pid].cool > 0, "fadiga e recarga")
	check_eq(send("combat.power").get("error"), "fatigue")
	leave()
	check(d.players.is_empty(), "carga persistiu fora da expedição")


## A carga vem da parte da vida tirada, e o poder de raça ativo a reduz.
func check_charge_rules(enemy: Dictionary) -> void:
	var d = combat.domain
	var ficha: Dictionary = d.players[pid]
	var p: Dictionary = combat.player(pid)
	var rules := DataRegistry.get_def("balance", "territorio")
	check(ficha.charge > 0.0 and ficha.charge < 10.0, "um golpe ainda enche: %s" % ficha.charge)
	enemy.merge({"rank": "", "share": 1.0, "fades": 0.0}, true)
	var worth: float = rules[DungeonScaling.rank_of(enemy.def)]
	ficha.charge = 0.0
	d.struck(pid, enemy, enemy.max_hp / 2.0)
	check_near(ficha.charge, worth / 2.0, "metade da vida")
	var strong: Dictionary = enemy.merged({"hp": 50000, "max_hp": 50000}, true)
	ficha.charge = 0.0
	d.struck(pid, strong, 25000)
	check_near(ficha.charge, worth / 2.0, "vida maior não rende mais")
	ficha.charge = 0.0
	d.struck(pid, enemy.merged({"rank": "elite"}, true), enemy.max_hp / 2.0)
	check_near(ficha.charge, float(rules.elite) / 2.0, "elite")
	ficha.charge = 0.0
	d.struck(pid, enemy.merged({"fades": 3.0}, true), enemy.max_hp / 2.0)
	check_eq(ficha.charge, 0.0, "cópia")
	p.power = "robo_lixo"
	d.struck(pid, enemy, enemy.max_hp / 2.0)
	check_near(ficha.charge, worth / 2.0 * float(rules.power_pct) / 100.0, "transformado")
	p.power = ""
	ficha.charge = 0.0
	d.suffered(pid, p.max_hp / 2.0)
	check_near(ficha.charge, float(rules.taken) / 2.0, "apanhar")


func check_near(value: float, wanted: float, title: String) -> void:
	check(absf(value - wanted) < 0.05, "%s: %s, esperado %s" % [title, value, wanted])


func hit(enemy: Dictionary, raw: float) -> void:
	combat.strike(enemy, pid, {"raw":raw, "crit":false, "element":"", "push":Vector2.ZERO, "stun":0.0, "category":"sucata"})


## Cair da conexão no meio do domínio encerra o efeito, e voltar não zera a fadiga.
func test_leaving_keeps_penalties() -> void:
	enter()
	character.sheet(pid).progression.level = 10
	var d = combat.domain
	d.register(pid, 10, true)
	d.damage(pid, 100, 1)
	check(d.activate(pid, true), "ativar")
	world.remove_actor(pid)
	combat.tick(0.01)
	check(d.owner.is_empty() and d.bots.is_empty(), "domínio sem dono")
	d.register(pid, 10, true)
	check(d.locked(pid) and d.players[pid].cool > 0, "a volta apagou a penalidade")
	leave()
