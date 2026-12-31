extends TestCase
## Módulo 03: poderes emprestados ao Personalizável até as missões ficarem prontas
## (Unlocks.LENDING), e o que sobra na ficha quando o empréstimo acaba.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _seq := 1000


func _init() -> void:
	Unlocks.lending = true


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _character() -> GameModule:
	return _mod("character")


func _sheet(pid: String) -> Dictionary:
	return _character().sheet(pid)


## O amigo pede, o anfitrião confere.
func _send(pid: String, type: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _custom() -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	return pid


## Fecha e abre a ficha, como ao reabrir a aventura.
func _reload(pid: String) -> void:
	_character().load_sheet(_sheet(pid).duplicate(true))


func _finish_trial(pid: String) -> void:
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("quests")._quests_of(pid)["feijao_farinha"] = {"step": 1, "done": false}
	_mod("quests")._advance(pid, "feijao_farinha")
	_mod("world").leave()


func test_custom_starts_with_powers_and_swaps_to_any() -> void:
	var pid := _custom()
	var own: Dictionary = _character().lineage(pid)
	check_eq([_character().passive(pid).id, _character().power(pid)], [own.passive, own.power])
	for l in DataRegistry.list_defs("lineages"):
		if Unlocks.is_prize(l.id):  # prêmio de chefe nunca é emprestado
			check(not _send(pid, "character.set_build", {"passive": l.passive, "power": l.power}).ok, l.id)
			continue
		check(_send(pid, "character.set_build", {"passive": l.passive, "power": l.power}).ok, l.id)
		check_eq([_character().passive(pid).id, _character().power(pid)], [l.passive, l.power])
		check_eq(_mod("quests").domain_of(pid), Unlocks.domain_for(l.id), "domínio de " + l.id)
	check_eq(_sheet(pid).unlocks, Unlocks.blank().merged({"early_domain": false}), "gravou o empréstimo como recompensa")
	check_eq(_send(pid, "character.set_build", {"power": "ninguem"}).get("error"), "unknown_build")


## Quem criou a aventura na v0.269.0 ficou sem nada: recebe ao abrir.
func test_empty_sheet_gets_powers_on_load() -> void:
	var pid := _custom()
	_sheet(pid).identity.merge({"passive": "", "power": ""}, true)
	_reload(pid)
	check_eq(_character().power(pid), _character().lineage(pid).power)
	check(not _character().passive(pid).is_empty(), "sem passiva")


func test_fixed_characters_stay_locked() -> void:
	Roster.pretend([])
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	for l in DataRegistry.list_ids("lineages"):
		check_eq(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": l}).get("error"), "locked_character", l)
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	check_eq([Roster.list(), Roster.proven(_sheet(pid))], [[], []], "o empréstimo liberou personagem")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


func test_ending_the_loan_takes_back_only_what_was_lent() -> void:
	var pid := _custom()
	check(_send(pid, "character.set_build", {"passive": "malandragem", "power": "hexu"}).ok, "troca")
	var earned := _custom()
	check_eq(_character().grant_unlock(earned, "mendigo", "passiva"), "")
	check(_send(earned, "character.set_build", {"passive": "malandragem", "power": "hexu"}).ok, "troca")
	Unlocks.lending = false
	_reload(pid)
	_reload(earned)
	check_eq([_sheet(pid).identity.passive, _sheet(pid).identity.power], ["", "hexu"])
	check(Unlocks.is_weak(_sheet(pid), "hexu"), "o especial emprestado não voltou a ser o fraco")
	check_eq([_sheet(earned).identity.passive, _sheet(earned).identity.power], ["nada_se_perde", "hexu"], "perdeu o que ganhou")
	check_eq(_send(pid, "character.set_build", {"passive": "malandragem"}).get("error"), "locked")
	Unlocks.lending = true


## A prova do Mestre com especial emprestado dá o domínio. Sem o empréstimo ele
## espera o especial ser ganho, e a prova não se repete.
func test_trial_counts_during_and_after_the_loan() -> void:
	var pid := _custom()
	var quests := _mod("quests")
	var lesson := DataRegistry.get_def("quests", "feijao_farinha")
	check(_send(pid, "character.set_build", {"power": "robo_lixo"}).ok, "troca")
	check(not quests.is_open(pid, lesson), "abriu antes do nível 30")
	_sheet(pid).progression.level = 30
	check(quests.is_open(pid, lesson), "não abriu")
	_finish_trial(pid)
	check_eq([quests.domain_of(pid), quests.is_open(pid, lesson)], ["mendigo", false])
	check_eq(Unlocks.count(_sheet(pid), "mendigo"), 0, "gravou recompensa")
	Unlocks.lending = false
	_reload(pid)
	check_eq(quests.domain_of(pid), "")
	check_eq(_character().grant_unlock(pid, "mendigo", "passiva"), "")
	check_eq(_character().grant_unlock(pid, "mendigo", "especial"), "")
	check_eq([Unlocks.count(_sheet(pid), "mendigo"), quests.domain_of(pid)], [3, "mendigo"], "a prova feita se perdeu")
	Unlocks.lending = true


## Com o domínio só emprestado, o Mestre ainda oferece a prova.
func test_master_still_teaches_who_borrowed() -> void:
	var pid := _custom()
	check(_send(pid, "character.set_build", {"power": "robo_lixo"}).ok, "troca")
	_sheet(pid).progression.level = 30
	var world := _mod("world")
	world.enter_village(pid, "ardor", 5)
	world.actor(pid).position = VillageMap.center_of(world.map.npcs["mestre_expansoes"] + Vector2i.DOWN)
	check(_send(pid, "quests.talk", {"npc": "mestre_expansoes"}).ok, "conversa")
	check(_send(pid, "quests.choose", {"option": 0}).ok, "aceite")
	check(not str(_mod("quests")._talks.get(pid, {}).get("node", "")).begins_with("aprendeu"), "deu a prova por feita")
	world.leave()


## Três na sala, todos no nível 1, cada um com a sua Expansão.
func test_group_uses_borrowed_domains_at_level_one() -> void:
	var world := _mod("world")
	var combat := _mod("combat")
	var builds := {"mendigo": "robo_lixo", "taroba": "hexu", "crianca": "choro"}
	var group := {}
	for kind: String in builds:
		var pid := _custom()
		group[kind] = pid
		if group.size() == 1:
			world.enter_village(pid, "ardor", 5)
		else:
			world.add_actor(pid)
		check(_send(pid, "character.set_build", {"power": builds[kind]}).ok, "troca de " + kind)
	world.start_expedition("ruinas_fumaca", 7)
	combat.tick(0.01)
	var fight: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind in DungeonMap.FIGHTS)[0]
	for kind: String in group:
		check_eq(combat.domain.players.get(group[kind], {}).get("kind"), kind)
		world.actor(group[kind]).position = VillageMap.center_of(fight.rect.get_center())
	combat.tick(0.01)
	var friend: String = group.taroba
	check_eq(int(_sheet(friend).progression.level), 1)
	check(not _send(friend, "combat.domain").ok, "abriu com a barra vazia")
	combat.domain.damage(friend, 50.0, 1.0)
	check_eq(combat.domain.players[friend].charge, 50.0, "a barra não encheu no nível 1")
	combat.domain.damage(friend, 50.0, 1.0)
	check(_send(friend, "combat.domain").ok, "não abriu no nível 1")
	check_eq([combat.domain.owner, combat.domain.kind(friend)], [friend, "taroba"])
	combat.domain.stop()
	world.leave()
	combat.tick(0.0)


func test_powers_tab_offers_everything_that_exists() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_character().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	var bag := InventoryPanel.new()
	bag.tab = "poderes"
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(bag)
	var page: PowersPage = bag.find_children("*", "PowersPage", true, false)[0]
	var ready := func() -> bool: return not (page.find_children("Equipar", "Button", true, false)[-1] as Button).disabled
	for id: String in PowersPage.SLOTS:
		page.open(id)
		for l in DataRegistry.list_ids("lineages"):
			page.pick(l)
			check_eq(ready.call(), not Unlocks.is_prize(l) and l != PowersPage.owner_in(pid, id) and (id != "dominio" or Unlocks.domain_for(l) != ""), "%s de %s" % [id, l])
	bag.free()
	_character().unload_all()
