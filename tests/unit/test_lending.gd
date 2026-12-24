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
		check(_send(pid, "character.set_build", {"passive": l.passive, "power": l.power}).ok, l.id)
		check_eq([_character().passive(pid).id, _character().power(pid)], [l.passive, l.power])
		check_eq(_mod("quests").domain_of(pid), "", "emprestou o domínio de " + l.id)
	check_eq(_sheet(pid).unlocks, Unlocks.blank(), "gravou o empréstimo como recompensa")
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
	check_eq([_sheet(pid).identity.passive, _sheet(pid).identity.power], ["", ""])
	check_eq([_sheet(earned).identity.passive, _sheet(earned).identity.power], ["nada_se_perde", ""], "perdeu o que ganhou")
	check_eq(_send(pid, "character.set_build", {"power": "hexu"}).get("error"), "locked")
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


func test_powers_tab_offers_everything_but_domains() -> void:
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
			check_eq(ready.call(), id != "dominio" and l != PowersPage.owner_in(pid, id), "%s de %s" % [id, l])
	bag.free()
	_character().unload_all()
