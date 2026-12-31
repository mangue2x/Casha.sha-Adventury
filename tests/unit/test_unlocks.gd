extends TestCase
## Módulo 03: bloqueio de personagens e poderes, as quatro recompensas de cada
## personagem, a migração das fichas antigas e a aba Poderes.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}
const QUEST := "teste_pessoal"

var _seq := 1000


## Aqui valem as regras de verdade; o empréstimo tem a suíte dele, test_lending.gd.
func _init() -> void:
	Unlocks.lending = false


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _character() -> GameModule:
	return _mod("character")


func _send(pid: String, type: String, payload := {}) -> Dictionary:
	if pid == GameSession.local_player_id:  # a contagem de intenções daqui é a do jogo
		return GameSession.submit_intent(type, payload)
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _blank(pid := "") -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	pid = Ids.new_id(Ids.PREFIX_PLAYER) if pid == "" else pid
	_character().load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	return pid


## Um Personalizável novo, com a linhagem `lineage`.
func _custom(lineage := "clt", pid := "") -> String:
	pid = _blank(pid)
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	_character().sheet(pid).identity.merge({"lineage": lineage, "power": DataRegistry.get_def("lineages", lineage).power}, true)
	return pid


## Os outros testes jogam com todos liberados; aqui a lista começa vazia.
func _lock() -> void:
	Roster.pretend([])


func _unlock_everyone() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


func test_new_adventure_starts_with_only_the_custom_character() -> void:
	_lock()
	var pid := _blank(GameSession.local_player_id)
	for l in DataRegistry.list_ids("lineages"):
		check_eq(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": l}).get("error"), "locked_character", l)
	check_eq(_send(pid, "character.perform_ritual", {"name": "Zefa"}).get("error"), "locked_character", "o sorteio também respeita")
	check(not _character().has_character(pid), "criou mesmo bloqueado")
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "Personalizável")
	var identity: Dictionary = _character().sheet(pid).identity
	check_eq([identity.appearance, identity.passive, identity.power], [LOOK, "", _character().lineage(pid).power])
	check(Unlocks.is_weak(_character().sheet(pid), identity.power), "começou com o especial base")
	check(_character().passive(pid).is_empty(), "começou com passiva")
	check_eq(_mod("quests").domain_of(pid), "")
	check_eq(Roster.list(), [], "jogar com o Personalizável não libera ninguém")
	Roster.pretend(["clt"])
	pid = _blank(pid)
	check_eq(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "mendigo"}).get("error"), "locked_character")
	check(_send(pid, "character.perform_ritual", {"name": "Zefa"}).ok, "sorteio")
	check_eq(_character().sheet(pid).identity.lineage, "clt", "sorteou um bloqueado")
	_unlock_everyone()
	_character().unload_all()


func test_basic_combat_works_with_the_weak_special() -> void:
	var pid := _custom()
	var world := _mod("world")
	var combat := _mod("combat")
	world.enter_village(pid, "ardor", 5)
	world.travel_to("arredores")
	combat.tick(0.0)
	check(_send(pid, "combat.power").ok, "o especial fraco não saiu")
	check(combat.player(pid).weak, "saiu o especial base")
	check(not _send(pid, "combat.domain").ok, "abriu domínio")
	var id: String = combat.spawn_enemy("slime", world.actor(pid).position + Vector2(12, 0))
	var before: int = combat.enemies[id].hp
	check(_send(pid, "combat.attack", {"hold": true}).ok, "ataque")
	for i in 60:
		combat.tick(0.02)
	check(not combat.enemies.has(id) or combat.enemies[id].hp < before, "o golpe básico não feriu")
	check_eq(_send(pid, "character.evolve", {"upgrade": _racial("passive"), "level": 1}).get("error"), "power_locked")
	world.leave()


func _racial(by: String) -> String:
	for u in DataRegistry.list_defs("upgrades"):
		if u.get("by", "") == by:
			return u.id
	return ""


func test_meeting_someone_gives_no_reward() -> void:
	_lock()
	var pid := _custom()
	var before: Dictionary = _character().sheet(pid).duplicate(true)
	check(_character().meet(pid, "mendigo"), "encontro")
	check(not _character().meet(pid, "mendigo"), "encontrou duas vezes")
	check(not _character().meet(pid, "ninguem"), "personagem que não existe")
	var after: Dictionary = _character().sheet(pid)
	check(Unlocks.met(after, "mendigo"), "não guardou o encontro")
	check_eq(Unlocks.count(after, "mendigo"), 0)
	check_eq(after.identity, before.identity)
	check_eq(after.unlocks.tutorial, "")
	check(not Roster.has("mendigo"), "o encontro liberou o personagem")
	_unlock_everyone()


func test_four_rewards_come_in_order_and_once() -> void:
	_lock()
	var pid := _custom("clt", GameSession.local_player_id)
	for step: String in ["especial", "dominio", "personagem"]:
		check_eq(_character().grant_unlock(pid, "mendigo", step), "out_of_order", step)
	check_eq(_character().grant_unlock(pid, "mendigo", "moedas"), "unknown_reward")
	check_eq(_character().grant_unlock(pid, "ninguem", "passiva"), "unknown_reward")
	var heard: Array = []
	var listen := func(who: String, lineage: String, step: String) -> void: heard.append([who, lineage, step])
	EventBus.unlock_granted.connect(listen)
	for step: String in Unlocks.STEPS:
		check(not Roster.has("mendigo"), "ficou jogável antes da quarta missão")
		check_eq(_character().grant_unlock(pid, "mendigo", step), "")
		check_eq(_character().grant_unlock(pid, "mendigo", step), "already_granted")
	EventBus.unlock_granted.disconnect(listen)
	check_eq(heard, Unlocks.STEPS.map(func(step: String) -> Array: return [pid, "mendigo", step]))
	check(Roster.has("mendigo"), "a quarta missão não liberou o personagem")
	check(not Roster.has("clt"), "liberou outro")
	_unlock_everyone()


func test_empty_slot_equips_and_base_replaces_the_weak() -> void:
	var pid := _custom("mendigo")
	var identity: Dictionary = _character().sheet(pid).identity
	_character().grant_unlock(pid, "mendigo", "passiva")
	check_eq([identity.passive, identity.power], ["nada_se_perde", "robo_lixo"])
	_character().grant_unlock(pid, "clt", "passiva")
	check_eq(identity.passive, "nada_se_perde", "trocou o que estava equipado")
	check(_send(pid, "character.set_build", {"power": "choro"}).ok, "a versão fraca de outro é livre")
	check(_send(pid, "character.set_build", {"power": "jokenpo"}).get("error") == "locked", "prêmio de chefe")
	_character().grant_unlock(pid, "mendigo", "especial")
	check_eq([identity.power, Unlocks.is_weak(_character().sheet(pid), "robo_lixo")], ["robo_lixo", false], "o base não tomou o lugar do fraco")
	_character().grant_unlock(pid, "clt", "especial")
	check_eq(identity.power, "robo_lixo", "um base não tira o outro")
	check_eq(_send(pid, "character.set_build", {"passive": "pequena_demais"}).get("error"), "locked", "passiva bloqueada")
	check_eq(_send(pid, "character.set_build", {"passive": "pequena_demais", "power": "choro"}).get("error"), "locked")
	check_eq(identity.passive, "nada_se_perde", "aplicou metade do pedido")
	check(_send(pid, "character.set_build", {"passive": "vale_refeicao"}).ok, "troca liberada")
	check_eq([identity.passive, identity.power], ["vale_refeicao", "robo_lixo"])
	# Personagem fixo recebe a recompensa, mas continua com os próprios poderes.
	var fixed := _blank()
	Roster.pretend(["taroba"], true)
	check(_send(fixed, "character.perform_ritual", {"name": "Zé", "lineage": "taroba"}).ok, "fixo")
	_unlock_everyone()
	check_eq(_character().grant_unlock(fixed, "mendigo", "passiva"), "")
	check_eq([_character().passive(fixed).id, _character().sheet(fixed).unlocks.tutorial], ["furia_interior", ""])
	check_eq(_send(fixed, "character.set_build", {"passive": "nada_se_perde"}).get("error"), "not_custom")


func test_domain_follows_the_equipped_special() -> void:
	var pid := _custom("mendigo")
	var quests := _mod("quests")
	for step: String in ["passiva", "especial", "dominio"]:
		check_eq(quests.domain_of(pid), "")
		_character().grant_unlock(pid, "mendigo", step)
	check_eq(quests.domain_of(pid), "mendigo", "o domínio não entrou com o especial dele")
	for step: String in ["passiva", "especial", "dominio"]:
		_character().grant_unlock(pid, "clt", step)
	check_eq(quests.domain_of(pid), "mendigo", "trocou sozinho")
	check(_send(pid, "character.set_build", {"power": "hora_extra"}).ok, "troca")
	check_eq(quests.domain_of(pid), "clt")
	# Quem não tem prova do Mestre ganha a Expansão pela terceira recompensa.
	check_eq(Unlocks.domain_for("ratao"), "ratao")
	for step: String in Unlocks.STEPS:
		check_eq(_character().grant_unlock(pid, "ratao", step), "")
	check(_send(pid, "character.set_build", {"power": "mao_leve"}).ok, "Mão Leve")
	check_eq(quests.domain_of(pid), "ratao")


## O Mestre das Expansões só ensina o Personalizável depois da passiva e do especial.
func test_master_lesson_is_the_third_reward() -> void:
	var pid := _custom("mendigo")
	var quests := _mod("quests")
	var lesson := DataRegistry.get_def("quests", "feijao_farinha")
	_character().sheet(pid).progression.level = 30
	check(not quests.is_open(pid, lesson), "sem poder")
	_character().grant_unlock(pid, "mendigo", "passiva")
	_character().grant_unlock(pid, "mendigo", "especial")
	check(quests.is_open(pid, lesson), "não abriu")
	_mod("world").enter_village(pid, "ardor", 5)
	quests._quests_of(pid)["feijao_farinha"] = {"step": 1, "done": false}
	quests._advance(pid, "feijao_farinha")
	check_eq([Unlocks.count(_character().sheet(pid), "mendigo"), quests.domain_of(pid)], [3, "mendigo"])
	check(not quests.is_open(pid, lesson), "abriria de novo")
	_mod("world").leave()


## Uma missão futura só precisa do campo `unlock` para dar a recompensa dela.
func test_personal_quest_grants_its_reward_once() -> void:
	var pid := _custom()
	var quests := _mod("quests")
	var all: Dictionary = DataRegistry._defs.quests
	var base: Dictionary = DataRegistry.get_def("quests", "boas_vindas").duplicate(true)
	base.merge({"id": QUEST, "unlock": {"character": "mendigo", "step": "passiva"}}, true)
	base.erase("requires")
	var second := base.duplicate(true)
	second.merge({"id": QUEST + "_2", "unlock": {"character": "mendigo", "step": "especial"}}, true)
	all[base.id] = base
	all[second.id] = second
	_mod("world").enter_village(pid, "ardor", 5)
	check(not quests.is_open(pid, base), "abriu antes do encontro")
	_character().meet(pid, "mendigo")
	check(quests.is_open(pid, base), "o encontro não abriu a primeira")
	check(not quests.is_open(pid, second), "abriu a segunda antes da primeira")
	quests._quests_of(pid)[base.id] = {"step": base.steps.size() - 1, "done": false}
	quests._advance(pid, base.id)
	check(quests.is_done(pid, base.id), "não terminou")
	check_eq([Unlocks.count(_character().sheet(pid), "mendigo"), _character().passive(pid).id], [1, "nada_se_perde"])
	quests._reward(pid, base, {})
	check_eq(Unlocks.count(_character().sheet(pid), "mendigo"), 1, "deu duas vezes")
	check(quests.is_open(pid, second), "a segunda não abriu")
	all.erase(base.id)
	all.erase(second.id)
	_mod("world").leave()


func test_old_saves_keep_what_they_had() -> void:
	var old := Schema.new_player_save("cmp_0000000000000001", "plr_0000000000000001")
	old.erase("unlocks")
	old.identity = Ritual.perform("Zefa", 7, "", LOOK).identity.merged({"lineage": "clt", "passive": "malandragem", "power": "hexu"}, true)
	old.journal["quests"] = {"inferno_baiano": {"step": 2, "done": true}, "fechar_turno": {"step": 1, "done": false}}
	var r := SaveMigrations.migrate(Schema.KIND_PLAYER, 3, old)
	check(r.ok, str(r))
	var s: Dictionary = r.data
	check_eq(s.identity, old.identity, "a migração mexeu na identidade")
	check_eq(s.unlocks.tutorial, Unlocks.DONE)
	for l in DataRegistry.list_ids("lineages"):
		check_eq(Unlocks.count(s, l), 3 if l == "taroba" else (0 if Unlocks.is_prize(l) else 2), l)
	s.player_id = Ids.new_id(Ids.PREFIX_PLAYER)
	_character().load_sheet(s)
	check_eq([_character().passive(s.player_id).id, _character().power(s.player_id)], ["malandragem", "hexu"])
	check_eq(_mod("quests").domain_of(s.player_id), "taroba")
	# A ficha antiga vivia com 1 coração por usar o especial de outra linhagem.
	var mixed: int = _character().stats(s.player_id).max_hp
	s.identity.power = _character().lineage(s.player_id).power
	check_eq([mixed, mixed > 2], [_character().stats(s.player_id).max_hp, true], "a vida máxima não voltou ao normal")
	s.identity.power = "hexu"
	check(_send(s.player_id, "character.set_build", {"passive": "bencao_sagrada", "power": "invocacao"}).ok, "perdeu opções que tinha")
	# Personagem fixo antigo: nada muda na aventura dele, mas ele volta a ficar bloqueado nas novas.
	var fixed: Dictionary = old.duplicate(true)
	fixed.identity = Ritual.perform("Zé", 7, "taroba").identity
	fixed = SaveMigrations.migrate(Schema.KIND_PLAYER, 3, fixed).data
	check_eq([fixed.unlocks.rewards, Roster.proven(fixed)], [{}, []])
	fixed.player_id = Ids.new_id(Ids.PREFIX_PLAYER)
	_character().load_sheet(fixed)
	check_eq([_character().power(fixed.player_id), _mod("quests").domain_of(fixed.player_id)], ["hexu", "taroba"])
	# Ficha antiga que ainda não passou pelo ritual segue as regras novas.
	var empty := Schema.new_player_save("cmp_0000000000000001", "plr_0000000000000001")
	empty.erase("unlocks")
	check_eq(SaveMigrations.migrate(Schema.KIND_PLAYER, 3, empty).data.unlocks, Unlocks.blank())


## Uma ficha da versão 3 gravada em disco: abre e ganha cópia. O personagem
## dela continua jogando, mas volta a ficar bloqueado para aventuras novas.
func test_old_campaign_stays_and_its_character_is_locked_again() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	var made := CampaignStore.create(pid, 7)
	var path := Schema.player_path(made.campaign.campaign_id, pid)
	var data: Dictionary = made.player
	data.identity = Ritual.perform("Zé", 7, "ratao").identity
	data.erase("unlocks")
	SaveManager.write(path, Schema.KIND_PLAYER, data)
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	env.schema_version = 3
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	var before := FileAccess.get_file_as_string(path)
	# Perfil de antes do novo bloqueio: a lista, sem a marca da regra.
	var profile := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	var settings: Variant = profile.data.get("settings")
	profile.data[Roster.KEY] = ["ratao"]
	profile.data.erase(Roster.RULE)
	SaveManager.write(Schema.PROFILE_PATH, Schema.KIND_PROFILE, profile.data)
	Roster.pretend(null)
	check(not Roster.has("ratao"), "o personagem continuou liberado")
	profile = SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	check_eq([profile.data[Roster.KEY], profile.data[Roster.BEFORE]], [[], ["ratao"]], "não gravou no perfil")
	Roster.release("clt")
	Roster.pretend(null)
	check_eq(Roster.list(), ["clt"], "bloqueou de novo quem foi ganho depois")
	profile.data[Roster.KEY] = []
	SaveManager.write(Schema.PROFILE_PATH, Schema.KIND_PROFILE, profile.data)
	check_eq([profile.data.player_id, profile.data.get("settings")], [pid, settings], "mexeu no resto do perfil")
	check(_mod("save").open_campaign(made.campaign.campaign_id).ok, "não abriu")
	check_eq(FileAccess.get_file_as_string(path + CampaignStore.UNLOCKS_COPY), before, "sem a cópia da ficha antiga")
	check_eq(_character().power(pid), "mao_leve")
	_mod("save").close_campaign()
	_unlock_everyone()
	_erase(made.campaign.campaign_id)


func _erase(cid: String) -> void:
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + file)
		DirAccess.remove_absolute(dir)


func test_progress_survives_reload() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	var cid: String = _mod("save").new_campaign().campaign.campaign_id
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	_character().meet(pid, "mendigo")
	_character().grant_unlock(pid, "mendigo", "passiva")
	_character().grant_unlock(pid, "mendigo", "especial")
	var was: Dictionary = _character().sheet(pid).duplicate(true)
	_mod("save").close_campaign()  # sem checkpoint: cada recompensa já se gravou
	check(_mod("save").open_campaign(cid).ok, "não abriu")
	var now: Dictionary = _character().sheet(pid)
	check_eq([now.identity.passive, now.identity.power], ["nada_se_perde", "robo_lixo"])
	check_eq([Unlocks.count(now, "mendigo"), now.unlocks.met, now.unlocks.tutorial], [2, ["mendigo"], Unlocks.WAITING])
	check_eq(now.identity.appearance, was.identity.appearance)
	check_eq(_character().grant_unlock(pid, "mendigo", "passiva"), "already_granted", "depois de recarregar")
	_mod("save").close_campaign()
	_erase(cid)


func test_tampered_build_is_cleared_on_load() -> void:
	var pid := _custom()
	var s: Dictionary = _character().sheet(pid).duplicate(true)
	s.identity.merge({"power": "jokenpo", "passive": "malandragem"}, true)
	_character().load_sheet(s)
	check_eq([_character().power(pid), _character().passive(pid)], [_character().lineage(pid).power, {}], "usou o que não liberou")


## No cooperativo, quem confere é o anfitrião: a lista do amigo vem do aparelho
## dele ao entrar, e o pedido do ritual não a muda.
func test_host_checks_the_friend() -> void:
	_lock()
	var pid := _blank()
	check_eq(_send(pid, "character.perform_ritual", {"name": "Zé", "lineage": "clt", "characters": ["clt"]}).get("error"), "locked_character")
	_character().set_roster(pid, ["clt", "clt", "ninguem", 7])
	check_eq(_character().roster(pid), ["clt"])
	check_eq(_send(pid, "character.perform_ritual", {"name": "Zé", "lineage": "ratao"}).get("error"), "locked_character")
	check(_send(pid, "character.perform_ritual", {"name": "Zé", "lineage": "clt"}).ok, "liberado")
	check_eq(Roster.list(), [], "o personagem do amigo ficou no aparelho do anfitrião")
	_character().set_roster(pid, "clt")
	check_eq(_character().roster(pid), [])
	GameSession.set_mode(GameSession.Mode.CLIENT)
	check_eq(_character().grant_unlock(pid, "mendigo", "passiva"), "not_authority")
	check(not _character().meet(pid, "mendigo"), "o cliente registrou um encontro")
	GameSession.set_mode(GameSession.Mode.SOLO)
	_unlock_everyone()


func _stage(scene: Node) -> void:
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)


func test_selection_shows_who_is_locked() -> void:
	_lock()
	var pid := _blank(GameSession.local_player_id)
	var scene: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	_stage(scene)
	scene.show_ritual()
	check_eq(scene._lineage, scene.CUSTOM, "a escolha inicial está bloqueada")
	var texts := func() -> String: return "\n".join(scene.root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check("especial fraco" in texts.call(), texts.call())
	var cards: Array = scene.root.get_children().filter(func(c: Node) -> bool: return c is Button and c.size == Vector2(64, 78))
	cards[0].pressed.emit()
	check("quarta missão" in texts.call(), texts.call())
	for child in scene.root.get_children():
		if child is LineEdit:
			child.text = "Tonho"
	for child in scene.root.get_children():
		if child is Button and child.text == "Iniciar ritual":
			child.pressed.emit()
			break
	check("bloqueado" in texts.call(), "sem aviso")
	check(not _character().has_character(pid), "criou um personagem bloqueado")
	scene.free()
	_unlock_everyone()
	_character().unload_all()


## Primeiro poder: aviso, bolsa pulsando, aba e espaço destacados. Do segundo em
## diante, só o aviso.
func test_first_power_teaches_the_bag() -> void:
	var pid := _custom("mendigo", GameSession.local_player_id)
	_character().sheet(pid).identity.region = "ardor"
	_character().sheet(pid).progression["combat_class"] = ""
	_mod("save").campaign = {"seed": 12, "participants": []}
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	_stage(scene)
	_mod("save").campaign = {}
	scene._process(0.016)
	check_eq(scene._power_id, "robo_lixo", "botão do especial fraco")
	check(scene._bag_tip == null, "tutorial antes da hora")
	var quests := _mod("quests")
	quests._reward(pid, DataRegistry.get_def("quests", "robo_de_re"), {})
	scene._process(0.016)
	check_eq(scene._reward_card._heading.text, "Passiva liberada")
	check_eq(scene._reward_card._title.text, "Nada se Perde")
	check(DataRegistry.get_def("passives", "nada_se_perde").text in scene._reward_card._details.text, "o aviso explica a passiva")
	check(scene._bag_tip != null and scene._bag_tip.visible, "a bolsa não chamou")
	scene.open_inventory()
	var bag: InventoryPanel = scene.inventory
	check_eq([bag.tab, bag.power_slot], ["poderes", "passiva"])
	check_eq(bag.find_children("Destaque", "", true, false).size(), 1, "espaço sem destaque")
	check(bag.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Poder equipado! Você pode trocá-lo aqui."), "sem a mensagem")
	check_eq(_character().sheet(pid).unlocks.tutorial, Unlocks.DONE)
	bag.close()
	scene._toast_left = 0.0
	scene._process(0.016)
	check(not scene._bag_tip.visible, "a bolsa continuou chamando")
	scene._reward_card._elapsed = scene._reward_card._duration
	quests._reward(pid, DataRegistry.get_def("quests", "so_estacionar"), {})
	scene._process(0.016)
	check_eq(scene._reward_card._heading.text, "Especial liberado")
	check_eq(scene._reward_card._title.text, "Robô de Lixo")
	check_eq(scene._power_id, "robo_lixo", "o botão do especial não apareceu")
	check(not scene._bag_tip.visible, "repetiu o tutorial")
	scene.open_inventory()
	check(not scene.inventory.lesson, "repetiu o destaque")
	scene.inventory.close()
	scene.free()
	_character().unload_all()


func test_powers_tab_swaps_only_what_is_free() -> void:
	var pid := _custom("mendigo", GameSession.local_player_id)
	for step: String in ["passiva", "especial", "dominio"]:
		_character().grant_unlock(pid, "mendigo", step)
	_character().grant_unlock(pid, "clt", "passiva")
	_character().sheet(pid).unlocks.tutorial = Unlocks.DONE
	var bag := InventoryPanel.new()
	bag.tab = "poderes"
	_stage(bag)
	var page: PowersPage = bag.find_children("*", "PowersPage", true, false)[0] if not bag.find_children("*", "PowersPage", true, false).is_empty() else null
	check(page != null, "sem a aba")
	if page != null:
		var button := func(name: String) -> Button: return page.find_children(name, "Button", true, false)[-1]
		page.pick("taroba")
		check(button.call("Equipar").disabled, "deixou equipar uma bloqueada")
		page.pick("clt")
		check(not button.call("Equipar").disabled, "não deixou equipar a liberada")
		button.call("Equipar").pressed.emit()
		check_eq(_character().passive(pid).id, "vale_refeicao")
		for id: String in PowersPage.SLOTS:
			page.open(id)
			for l in DataRegistry.list_ids("lineages"):
				page.pick(l)
		check_eq(PowersPage.owner_in(pid, "dominio"), "mendigo")
	bag.free()
	_character().unload_all()


## O domínio passou do nível 10 para o 30: quem já o tinha continua abrindo.
func test_domain_asks_level_thirty_but_keeps_the_old_ones() -> void:
	check_eq(Unlocks.domain_level(), 30)
	for case: Array in [[15, true, true], [15, false, false], [5, true, false], [30, true, false]]:
		var sheet := Schema.new_player_save("cmp_0000000000000001", Ids.new_id(Ids.PREFIX_PLAYER))
		sheet.identity = {"name": "Zé", "lineage": "mendigo", "custom": true, "passive": "", "power": ""}
		sheet.progression.level = case[0]
		sheet.unlocks = {"rewards": {"mendigo": Unlocks.DOMAIN if case[1] else Unlocks.POWER}, "met": [], "tutorial": Unlocks.DONE}
		Unlocks.prepare(sheet)
		check_eq(Unlocks.has_early_domain(sheet), case[2], "nível %d" % case[0])
	# A resposta é dada uma vez: ganhar o domínio depois não abre antes do 30.
	var late := Schema.new_player_save("cmp_0000000000000001", Ids.new_id(Ids.PREFIX_PLAYER))
	late.identity = {"name": "Zé", "lineage": "mariapolus", "custom": false}
	Unlocks.prepare(late)
	late.progression.level = 20
	Unlocks.prepare(late)
	check(not Unlocks.has_early_domain(late), "ficha nova abriu antes do nível")
