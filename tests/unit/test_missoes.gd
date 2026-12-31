extends TestCase
## Módulo 08: as missões pessoais, do encontro até o personagem na seleção, com as
## regras de verdade (o empréstimo de poderes desligado).

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _seq := 5000
var _equip := "choro"  # o especial que a aula da praça põe na bolsa
var _world := ModuleRegistry.get_module("world")
var _combat := ModuleRegistry.get_module("combat")
var _character := ModuleRegistry.get_module("character")
var _quests := ModuleRegistry.get_module("quests")


func _init() -> void:
	Unlocks.lending = false


func _send(pid: String, action: String, payload := {}) -> Dictionary:
	return GameSession.submit_intent(action, payload) if pid == GameSession.local_player_id \
		else GameSession.receive_remote_intent(Intent.make(action, pid, _next(), payload), pid)


func _next() -> int:
	_seq += 1
	return _seq


func _custom() -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id  # só o jogador daqui libera personagens
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	return pid


func _village(person := "") -> String:
	var pid := _custom()
	if person != "":
		_character.meet(pid, person)
	_world.enter_village(pid, "ardor", 5)
	_combat.tick(0.0)
	return pid


func _goto(pid: String, npc: String) -> void:
	_world.actor(pid).position = VillageMap.center_of(_world.map.npcs[npc]) + Vector2(0, 16)


## Conversa escolhendo sempre a primeira resposta. Retorna a última resposta do jogo.
func _talk(pid: String, npc: String) -> Dictionary:
	_goto(pid, npc)
	var r := _send(pid, "quests.talk", {"npc": npc})
	check(r.ok, "conversa com %s: %s" % [npc, r])
	for i in 12:
		r = _send(pid, "quests.choose", {"option": 0})
		if not r.ok or r.changes.get("ended", false):
			return r
	return r


func _step(pid: String, quest: String) -> String:
	return _quests.current_step(pid, quest).get("id", "")


## Um lado do inimigo em que o jogador cabe e de onde o alcança: ninguém entra na sucata.
func _beside(pos: Vector2) -> Vector2:
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var spot := pos + way * 14.0
		if _world._fits(spot) and _world.map.has_sight(spot, pos):
			return spot
	return pos


## O que cada prova das missões de melhoria pede.
func _prove(pid: String, proof: String) -> void:
	var p: Dictionary = _combat.player(pid)
	var pos: Vector2 = _world.actor(pid).position
	if not p.pick.is_empty():
		_send(pid, "combat.pick_power", {"option": p.pick.find(proof.trim_prefix("copia_"))})
	elif proof == "tiros":
		if _combat.shots.any(func(s: Dictionary) -> bool: return s.owner == "" and s.pos.distance_to(pos) < 40.0):
			_send(pid, "combat.power")
	else:
		if p.power == "":
			_send(pid, "combat.power")
		for e: Dictionary in _combat.enemies.values():
			if e.hp > 0:
				_world.actor(pid).position = _beside(e.pos)
				break
		_send(pid, "combat.attack", {"hold": true})


## Corre o palco até o fim, fazendo o que cada momento pede.
func _play(pid: String, seconds := 90.0) -> void:
	var stage: StoryStage = _combat.training.stage
	_combat.tick(0.0)
	check(stage.on(), "não abriu o palco")
	for i in roundi(seconds / 0.05):
		if not stage.on():
			return
		var now := stage.beat()
		var actor: Dictionary = _world.actor(pid)
		if StageGames.is_game(now.get("until", "")) and not stage.games.state.is_empty():
			_game(pid, now)
		match now.get("until", "fala"):
			"prova":
				_prove(pid, now.proof)
			"visitas":
				for n in now.patients.size():
					if n not in stage.visited:
						actor.position = stage.spot_of(now.patients[n])
						break
			"poder", "especial", "roubou":
				_send(pid, "combat.power")
			"equipar":
				check(_character.must_swap(pid), "a aula não esperou a escolha")
				check(_send(pid, "character.set_build", {"power": _equip}).ok, "não equipou no palco")
			"bebeu":
				check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "não bebeu no palco")
			"dominio":
				_send(pid, "combat.domain")
			"vaga":
				actor.position = stage.zone_of(now).get_center()
			"critico", "vencer", "vida", "bolinhas", "carimbo", "cansaco", "golpes":
				if now.until == "critico" and _combat.player(pid).power == "":
					_send(pid, "combat.power")
				for e: Dictionary in _combat.enemies.values():
					if e.hp > 0:
						actor.position = _beside(e.pos)
						break
				_send(pid, "combat.attack", {"hold": true})
		_combat.tick(0.05)
	check(not stage.on(), "parou no momento %d" % stage.at)


## Do jeito de uma aventura nova: a saída da casa já cai na luta.
func test_square_fight_teaches_the_bag() -> void:
	for lent: bool in [true, false]:
		Unlocks.lending = lent
		var pid := _village()
		var alchemy := ModuleRegistry.get_module("alchemy")
		check_eq(_send(pid, "quests.alarm").get("error"), "not_new", "só quem passou pela abertura")
		_character.sheet(pid).journal["prologue"] = {"step": "done"}
		check(_send(pid, "quests.alarm").ok, "não começou")
		check(_world.map.is_free(_world.map.spawn) and _world.map.is_free(_world.map.exits.retorno), "entrada ou saída tapada")
		_play(pid)
		check_eq(_world.map.area, "vila")
		check_eq(_character.power(pid), "choro", "a escolha da aula fica")
		check_eq(_step(pid, "boas_vindas"), "relato")
		check_eq(_send(pid, "quests.alarm").get("error"), "not_new", "começou duas vezes")
		check(not _character.can_swap(pid) or _character.in_city(pid), "troca fora da cidade")
		_talk(pid, "seu_tonho")
		check(_quests.is_done(pid, "boas_vindas"), "não terminou")

		_goto(pid, "ze_latinha")
		_send(pid, "quests.talk", {"npc": "ze_latinha"})
		_send(pid, "quests.choose", {"option": 0})
		var had: int = alchemy.potions(pid)[0].doses
		_send(pid, "quests.choose", {"option": 0})
		_play(pid)
		check_eq(_step(pid, "primeira_latinha"), "latinha_achar")
		check_eq(int(alchemy.potions(pid)[0].doses), had, "a latinha bebida na luta volta")
		_world.leave()
	Unlocks.lending = false


## A missão ficou mais curta: quem parou na última etapa antiga continua dela.
func test_older_progress_lands_on_the_last_step() -> void:
	var pid := _village()
	_quests._quests_of(pid)["boas_vindas"] = {"step": 2, "done": false}
	check_eq(_step(pid, "boas_vindas"), "relato")
	_talk(pid, "seu_tonho")
	check(_quests.is_done(pid, "boas_vindas"), "ficou presa")


## Quem já venceu o chefe não precisa vencer de novo quando a missão chega nele.
func test_beaten_bosses_count_for_the_quest() -> void:
	for case: Array in [["ultimo_cuscuz", "chefe", "ruinas_antigas"], ["zero_ou_um", "mago_vencer", "masmorra_mago"]]:
		var steps: Array = DataRegistry.get_def("quests", case[0]).steps
		var step: Dictionary = steps.filter(func(s: Dictionary) -> bool: return s.id == case[1])[0]
		check_eq(step.get("won", ""), case[2])
		check(DataRegistry.has_def("expeditions", step.get("won", "")), "masmorra não existe")



func test_captive_waits_before_the_boss() -> void:
	var pid := _village()
	_character.sheet(pid).journal.get_or_add("expeditions", {})["ruinas_fumaca"] = 1
	check(not _world.map.npcs.has("mendigo"), "já estava na vila")
	_world.start_expedition("ruinas_fumaca")
	for floor_number in 3:
		var cages: Array = _world.map.features.keys().filter(func(c: Vector2i) -> bool: return _world.map.features[c].kind == "cativo")
		check_eq(cages.size(), 1 if floor_number == 2 else 0, "andar %d" % (floor_number + 1))
		if floor_number < 2:
			_world.descend("")
			continue
		var cell: Vector2i = cages[0]
		check(_world.map.is_free(cell), "fora do chão")
		check_eq(_send(pid, "quests.rescue").get("error"), "too_far", "soltou de longe")
		_world.actor(pid).position = VillageMap.center_of(cell)
		check(_send(pid, "quests.rescue").ok, "não soltou")
		check(Unlocks.met(_character.sheet(pid), "mendigo"), "encontro não ficou na ficha")
		check_eq(Unlocks.count(_character.sheet(pid), "mendigo"), 0, "o encontro não dá recompensa")
		check(not _send(pid, "quests.rescue").ok, "soltou duas vezes")
	_world.travel_to("vila")
	check(_world.map.npcs.has("mendigo"), "não foi para a vila")


## A Trilha calma tem outra sala de descanso no andar, e o Mendigo é um só.
func test_calm_path_has_one_captive() -> void:
	var pid := _village()
	_character.sheet(pid).journal.get_or_add("expeditions", {})["ruinas_fumaca"] = 1
	for turn in 8:
		_world.start_expedition("ruinas_fumaca")
		_world.descend("calma")
		_world.descend("calma")
		var rests: Array = _world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "descanso")
		check(rests.size() > 1, "a trilha calma deixou de ter duas salas de descanso")
		var cages: Array = _world.map.features.keys().filter(func(c: Vector2i) -> bool: return _world.map.features[c].kind == "cativo")
		check_eq(cages.size(), 1, "mendigos no andar")
		var home: Dictionary = rests.filter(func(r: Dictionary) -> bool: return r.rect.has_point(cages[0]))[0]
		check(home.links.any(func(i: int) -> bool: return _world.map.rooms[i].kind == "chefe"), "longe do chefe")
		_world.travel_to("vila")


func test_mendigo_from_first_talk_to_playable() -> void:
	Roster.pretend([])
	var pid := _village("mendigo")
	var sheet: Dictionary = _character.sheet(pid)
	_talk(pid, "mendigo")
	check_eq(_step(pid, "robo_de_re"), "robo_espada")
	var r := _talk(pid, "ferreiro")
	check_eq([_step(pid, "robo_de_re"), r.changes.get("open", "")], ["robo_curva", "curva"])
	check(not _send(pid, "quests.curve", {"trace": []}).changes.bent, "sem bater, saiu torta")
	check_eq(_step(pid, "robo_de_re"), "robo_curva", "pode tentar de novo")
	check(_send(pid, "quests.curve", {"trace": _good_trace(pid)}).changes.bent, "batendo certo, ficou reta")
	check_eq(_step(pid, "robo_de_re"), "robo_cambio")
	var rewards: Array[Dictionary] = []
	var record := func(who: String, reward: Dictionary) -> void:
		if who == pid:
			rewards.append(reward)
	EventBus.quest_rewarded.connect(record)
	_talk(pid, "mendigo")
	EventBus.quest_rewarded.disconnect(record)
	check(_quests.is_done(pid, "robo_de_re"), "1")
	check_eq([Unlocks.count(sheet, "mendigo"), sheet.identity.passive], [1, "nada_se_perde"])
	check_eq(rewards.size(), 1, "a passiva rende um aviso")
	if rewards.size() == 1:
		check_eq(rewards[0].unlocks, [["mendigo", "passiva"]], "o aviso identifica a passiva")

	var kept: Dictionary = sheet.identity.duplicate(true)
	_talk(pid, "mendigo")
	_play(pid)
	check_eq(_world.map.area, "vila")
	check_eq(_character.sheet(pid).identity, kept, "a missão mexeu na ficha")
	check_eq(_step(pid, "so_estacionar"), "robo_vaga")
	_talk(pid, "mendigo")
	check_eq(_character.sheet(pid).identity.power, "robo_lixo")
	check(not _quests.improved(pid, "robo_lixo"), "melhorou sem a missão")

	_talk(pid, "mendigo")
	_play(pid)
	check_eq(_step(pid, "minha_marmita"), "marmita_fim")
	check_eq(_quests.domain_of(pid), "", "o domínio só vem depois da conversa")
	_talk(pid, "mendigo")
	check_eq(_quests.domain_of(pid), "mendigo")
	check("mendigo" not in Roster.list(), "cedo demais")
	_talk(pid, "mendigo")
	check(_quests.is_done(pid, "feijao_pra_dois"), "4")
	check_eq(Unlocks.count(_character.sheet(pid), "mendigo"), 4)
	check("mendigo" in Roster.list(), "não entrou na seleção")
	_refuse(pid, "mendigo")
	_talk(pid, "mendigo")
	_play(pid)
	_talk(pid, "mendigo")
	check(_quests.improved(pid, "robo_lixo"), "a Revisão dá o Ferro-Velho")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)  # as outras suítes jogam com todos
	check_eq(_send(pid, "quests.talk", {"npc": "mendigo"}).changes.get("node", "parceiro"), "parceiro")


func test_crianca_from_first_talk_to_playable() -> void:
	Roster.pretend([])
	var pid := _village()
	_talk(pid, "crianca")
	check(Unlocks.met(_character.sheet(pid), "crianca"), "o encontro é a primeira conversa")
	_talk(pid, "crianca")
	check_eq(_step(pid, "giz_vermelho"), "giz_rastro")
	_world.travel_to("arredores")
	_combat.tick(0.0)
	var thieves := func() -> Array: return _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.type == "gosma_giz" and e.hp > 0)
	check(thieves.call().is_empty(), "a gosma apareceu antes da hora")
	var reach: Dictionary = _world.map.reachable_from(_world.map.spawn)
	for id: String in ["giz_porta", "giz_gente", "giz_seta"]:
		check(reach.has(_world.map.marks[id]), id + " fora de alcance")
		_world.actor(pid).position = VillageMap.center_of(_world.map.marks[id])
		check(_send(pid, "scenery.use", {"spot": id}).ok, id)
	check_eq(_step(pid, "giz_vermelho"), "giz_gosma")
	check_eq(thieves.call().size(), 1, "gosma na toca")
	_world.travel_to("vila")
	_world.travel_to("arredores")
	_combat.tick(0.0)
	check_eq(thieves.call().size(), 1, "a gosma some para quem sai e volta")
	var thief: Dictionary = thieves.call()[0]
	_combat.strike(thief, pid, {"raw": 9999.0, "crit": false, "element": "", "push": Vector2.ZERO, "stun": 0.0, "category": "espada"})
	check_eq(_step(pid, "giz_vermelho"), "giz_volta")
	_world.travel_to("vila")
	_combat.tick(0.0)
	_talk(pid, "crianca")
	check_eq(_character.sheet(pid).identity.passive, "pequena_demais")
	_talk(pid, "crianca")
	_play(pid)
	_talk(pid, "crianca")
	check_eq(_character.sheet(pid).identity.power, "choro")
	_talk(pid, "crianca")
	_play(pid, 150.0)
	_talk(pid, "crianca")
	check_eq(_quests.domain_of(pid), "crianca")
	_talk(pid, "crianca")
	check("crianca" in Roster.list(), "não entrou na seleção")
	_talk(pid, "crianca")
	_play(pid)
	_talk(pid, "crianca")
	check(_quests.improved(pid, "choro"), "o treino dá a Birra")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


func test_clt_from_first_talk_to_playable() -> void:
	Roster.pretend([])
	var pid := _village()
	_talk(pid, "clt")
	check(Unlocks.met(_character.sheet(pid), "clt"), "o encontro é a primeira conversa")
	_talk(pid, "clt")
	check_eq(_character.sheet(pid).identity.passive, "vale_refeicao")
	_talk(pid, "clt")
	_play(pid)
	_talk(pid, "clt")
	check_eq(_character.sheet(pid).identity.power, "hora_extra")
	_talk(pid, "clt")
	_play(pid, 150.0)
	_talk(pid, "clt")
	check_eq(_quests.domain_of(pid), "clt")
	_talk(pid, "clt")
	check("clt" in Roster.list(), "não entrou na seleção")
	_talk(pid, "clt")
	check_eq(_quests.current_step(pid, "horas_no_banco").get("kind"), "vencer_com_poder", "melhoria da Hora Extra")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


## Quem chega com a versão fraca ligada, ou roubada, não passa da lição sem o poder inteiro.
func test_lent_power_replaces_the_weak_one() -> void:
	for own: String in ["hora_extra", "mao_leve", "choro"]:
		var pid := _village()
		_character.sheet(pid).identity["power"] = own
		check_eq(_combat.training.stage.open(pid, "palco_extra"), "")
		var stage: StoryStage = _combat.training.stage
		for i in 2000:
			if stage.at == 3:
				break
			_combat.tick(0.05)
		_combat._powers._begin(pid, "hora_extra" if own == "mao_leve" else own, "", own == "mao_leve")
		_combat.player(pid).weak = true
		_combat.tick(0.05)
		check_eq(_combat.player(pid).power, "", "a fraca deu lugar: " + own)
		_play(pid)
		_world.leave()


## "Agora não" na missão de melhoria: ela continua lá para depois.
func _refuse(pid: String, npc: String) -> void:
	_goto(pid, npc)
	_send(pid, "quests.talk", {"npc": npc})
	var better: Dictionary = _quests._quest_with(pid, npc)
	check(better.has("improves"), "a melhoria é a última")
	check(_send(pid, "quests.choose", {"option": 1}).ok, "agora não")
	_world.travel_to("arredores")
	_world.travel_to("vila")
	_combat.tick(0.0)
	check_eq(_quests._quest_with(pid, npc).get("id"), better.id, "volta a ser oferecida")


## As quatro melhorias que esperam as missões do personagem já se jogam até o fim.
func test_waiting_upgrades_can_be_played() -> void:
	Roster.pretend([])
	var wait: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/missoes/melhorias_espera.json"))
	for i in wait.stages.size():
		var stage: Dictionary = wait.stages[i]
		var quest: Dictionary = wait.quests[i]
		if DataRegistry.has_def("quests", quest.id):
			continue  # tools/missoes/ligar_melhorias.py já pôs em data/
		check_eq(DataRegistry.get_def("powers", quest.improves).upgrade.quest, quest.id, "o poder aponta para a missão")
		for beat: Dictionary in stage.beats:
			for type: String in beat.get("foes", {}):
				check(DataRegistry.has_def("enemies", type), type)
		var nodes: Dictionary = wait.nodes[quest.giver]
		check(nodes.has("missao_nova_" + quest.id), quest.id)
		for step: Dictionary in quest.steps:
			check(nodes.has("missao_" + step.id), step.id)
		DataRegistry._defs["stages"][stage.id] = stage
		var pid := _village()
		check_eq(_combat.training.stage.open(pid, stage.id), "")
		_play(pid, 120.0)
		_world.leave()
		DataRegistry._defs["stages"].erase(stage.id)
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


func test_trail_marks_in_every_map() -> void:
	for region: String in ["ardor", "piratobas"]:
		for world_seed in 40:
			var map := WildMap.generate(region, world_seed)
			var reach: Dictionary = map.reachable_from(map.spawn)
			for id: String in map.marks:
				check(reach.has(map.marks[id]), "%s em %s/%d" % [id, region, world_seed])


## Mantém o fole na faixa e bate quando o marcador passa pela ponta.
func _good_trace(pid: String) -> Array:
	var game := ForgeGame.new(CurveTask.seed_of(pid), CurveTask.AIM)
	while not game.over():
		if (game.blowing and game.heat > game.zone() + 5.0) or (not game.blowing and game.heat < game.zone() - 5.0):
			game.press(ForgeGame.RELEASE if game.blowing else ForgeGame.PRESS)
		var at := game.round_index()
		if at >= 0 and game.strikes[at] < 0.0 and absf(game.marker() - game.aim) < 0.05:
			game.press(ForgeGame.STRIKE)
		game.advance()
	return game.trace


func test_missiles_need_both_effects() -> void:
	for both: bool in [true, false]:
		var pid := _village("mendigo")
		check_eq(_combat.training.stage.open(pid, "palco_marmita"), "")
		_combat.tick(0.0)
		var stage: StoryStage = _combat.training.stage
		stage._go(5)
		stage._power = "robo_lixo"
		for i in 400:
			for e: Dictionary in _combat.enemies.values():
				e.hp = e.max_hp
			if _combat.domain.owner == "":
				_send(pid, "combat.domain")
			elif _combat.domain.left > 0.0:
				break
			_combat.tick(0.05)
		check(_combat.domain.active(pid), "domínio não abriu")
		stage.at = 6
		if not both:
			_combat.domain.stop()
			_combat.tick(0.05)
		var turned := _send(pid, "combat.power")
		check(turned.ok, "não virou robô: %s %s" % [turned, _combat.player(pid).get("power")])
		var fired: Array = []
		var burned := {}
		var start := {}
		for i in 220:
			var before: int = _combat.missiles.flying.size()
			for e: Dictionary in _combat.enemies.values():
				start[e.id] = e.max_hp
			_combat.tick(0.05)
			if _combat.missiles.flying.size() > before:
				fired.append(snappedf((i + 1) * 0.05, 0.1))
			for id: String in _combat.missiles.burns:
				burned[id] = _combat.missiles.burns[id].total
		if both:
			check_eq(fired, [3.5, 7.0], "disparos")
			for id: String in burned:
				check_eq(burned[id], maxi(1, roundi(start[id] * 0.02)), "queimadura")
			check(not burned.is_empty(), "ninguém queimou")
		else:
			check_eq(fired, [], "disparou sem o domínio")
		_world.travel_to("vila")


# --- Os quatro da Igarasselva


const FOREST := {
	"taroba": [["disque_alem", "hexu_prestacao", "fila_do_alem", "sombra_trocada", "caixa_postal"], "furia_interior", "hexu"],
	"peludinho": [["quem_cochichou", "sono_leve", "uivo_condominio", "quem_passeia", "sapo_respeito"], "instinto_selvagem", "estouro"],
	"mariapolus": [["agua_eu_disse", "anjo_plantao", "ceu_desafinado", "quem_cuida", "visita_domicilio"], "bencao_sagrada", "invocacao"],
	"ratao": [["cade_bolinha", "devolve_carteira", "queijo_do_rei", "quem_me_roubou", "bolso_furado"], "malandragem", "mao_leve"],
}


## Faz o que a brincadeira pede, sempre pela regra de verdade: anda, para e espera.
func _game(pid: String, now: Dictionary) -> void:
	var stage: StoryStage = _combat.training.stage
	var games := stage.games
	var s: Dictionary = games.state
	var actor: Dictionary = _world.actor(pid)
	var rest: Vector2 = stage.spot_of(now.get("start", [0, 4]))
	match now.until:
		"teclas":
			if games.shown() >= 0 or s.show >= 0.0:
				actor.position = rest
				return
			var goal := stage.spot_of(now.pads[int(now.order[mini(s.n, now.order.size() - 1)])])
			if now.get("mirror", false):
				goal = games.shade(goal)
			actor.position = goal if actor.position == rest or actor.position == goal else rest
		"escuta":
			for i in now.spots.size():
				if i not in s.found:
					actor.position = stage.spot_of(now.spots[i])
					return
		"almas":
			_combat.player(pid).grace = 1.0
			var goal := stage.zone_of(now).get_center()
			for i in s.pos.size():
				if s.who[i] == "":
					goal = s.pos[i]
					break
			actor.position = actor.position.move_toward(goal, 4.0)
		"estatua":
			if s.mode == "ronca":
				actor.position = actor.position.move_toward(stage.zone_of(now).get_center(), 4.0)
		"balde":
			_combat.player(pid).grace = 1.0
			var goal := stage.spot_of(now.source)
			if pid in s.full:
				for i in now.patients.size():
					if i not in s.done:
						goal = stage.spot_of(now.patients[i])
						break
			actor.position = goal
		"plantao":
			if now.has("noise"):
				actor.position = stage.spot_of([11, 0])
				for e: Dictionary in _combat.enemies.values():
					e.pos = stage.spot_of([10, 0])
			elif _combat.player(pid).power == "invocacao":
				_combat.player(pid).zone = stage.spot_of([0, 0])
			else:
				var low := 0
				for i in s.bars.size():
					if s.bars[i] < s.bars[low]:
						low = i
				actor.position = actor.position.move_toward(stage.spot_of(now.patients[low]), 4.5)
		"copos":
			actor.position = games.cup_spot(now, s.prize) if s.mode == "escolhe" else rest
		"furtivo":
			# Passa quando ninguém olha: cada quadro escolhe um passo que não é visto.
			var goal := stage.zone_of(now).get_center()
			var next: Vector2 = actor.position.move_toward(goal, 4.0)
			var ahead: float = s.t
			for way: Vector2 in [next, actor.position, actor.position - (next - actor.position), actor.position + Vector2(0, 4), actor.position - Vector2(0, 4)]:
				var seen := false
				for k in 12:
					s.t = ahead + k * 0.05
					seen = seen or now.guards.any(func(g: Dictionary) -> bool: return games.sees(games.guard(g), way))
				s.t = ahead
				if not seen and _world._fits(way):
					actor.position = way
					break
		"chuva":
			actor.position = rest
			for drop: Array in s.drops:
				if not drop[2] and drop[1] < 0.4:
					actor.position = drop[0]
		"ratoeiras":
			actor.position = rest
			for i in now.items.size():
				if i not in s.got:
					actor.position = stage.spot_of(now.items[i])
					break


func test_forest_four_from_first_talk_to_upgrade() -> void:
	for person: String in FOREST:
		Roster.pretend([])
		var pid := _custom()
		_world.enter_village(pid, "igarasselva", 5)
		_combat.tick(0.0)
		_talk(pid, person)
		check(person in _character.sheet(pid).get("met", [person]), "não conheceu " + person)
		var quests: Array = FOREST[person][0]
		for i in quests.size():
			var quest := DataRegistry.get_def("quests", quests[i])
			_talk(pid, person)
			for step: Dictionary in quest.steps:
				if _step(pid, quest.id) != step.id:
					check(false, "%s parou antes de %s (%s)" % [quest.id, step.id, _step(pid, quest.id)])
					break
				match step.kind:
					"palco":
						if not _combat.training.stage.on():
							_talk(pid, person)
						_play(pid, 240.0)
						check_eq([_world.map.region_id, _world.map.area], ["igarasselva", "vila"], "voltou para outro lugar")
					"falar":
						_talk(pid, person)
					"apurar":
						for clue: String in step.targets:
							if step.has("at"):
								_talk(pid, step.at[clue])
							else:
								var spot := DataRegistry.get_def("spots", clue)
								_world.actor(pid).position = Vector2(spot.base[0], spot.base[1])
								check(_send(pid, "scenery.use", {"spot": clue}).ok, clue)
			check(_quests.is_done(pid, quest.id), quest.id)
			var sheet: Dictionary = _character.sheet(pid)
			check_eq(Unlocks.count(sheet, person), mini(i + 1, 4), quest.id)
			match i:
				0:
					check_eq(sheet.identity.passive, FOREST[person][1])
				1:
					check_eq(sheet.identity.power, FOREST[person][2])
				2:
					check_eq(_quests.domain_of(pid) if _quests.domain_of(pid) != "" else _character.unlocked_domain(pid), person)
				3:
					check(person in Roster.list(), "não entrou na seleção: " + person)
				4:
					check(_quests.improved(pid, FOREST[person][2]), "não melhorou: " + person)
		check_eq(_send(pid, "quests.talk", {"npc": person}).get("changes", {}).get("node", "parceiro"), "parceiro")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)


## Toda pista da Igarasselva fica onde se chega a pé.
func test_forest_clues_are_within_reach() -> void:
	var map := IslandMap.generate("igarasselva", 5)
	var reach: Dictionary = map.reachable_from(map.spawn)
	for person: String in FOREST:
		for quest_id: String in FOREST[person][0]:
			for step: Dictionary in DataRegistry.get_def("quests", quest_id).steps:
				for clue: String in step.get("targets", []):
					if DataRegistry.has_def("spots", clue):
						var base: Array = DataRegistry.get_def("spots", clue).base
						check(reach.has(VillageMap.cell_of(Vector2(base[0], base[1]))), "fora de alcance: " + clue)


## Abre um palco da mata direto num momento.
func _open_game(stage_id: String, beat: int) -> String:
	var pid := _custom()
	_world.enter_village(pid, "igarasselva", 5)
	_combat.tick(0.0)
	check_eq(_combat.training.stage.open(pid, stage_id), "")
	_combat.tick(0.0)
	_combat.training.stage._go(beat)
	return pid


## Errar nunca trava nem derruba: só volta um pouco.
func test_games_forgive_mistakes() -> void:
	var stage: StoryStage = _combat.training.stage
	var pid := _open_game("palco_disque", 1)
	var actor: Dictionary = _world.actor(pid)
	for key: int in [6, 4]:
		actor.position = stage.spot_of(stage.beat().pads[key])
		for i in 10:
			_combat.tick(0.05)
		check_eq(stage.games.state.n, 1 if key == 6 else 0, "tecla %d" % key)

	pid = _open_game("palco_sono", 1)
	actor = _world.actor(pid)
	actor.position = stage.spot_of([0, 0])
	_combat.tick(0.05)
	stage.games.state.merge({"mode": "ouve", "left": 1.0}, true)
	actor.position += Vector2(3, 0)
	_combat.tick(0.05)
	check(actor.position.distance_to(stage.spot_of(stage.beat().start)) < 2.0, "andou com o bicho ouvindo")

	pid = _open_game("palco_agua", 1)
	actor = _world.actor(pid)
	actor.position = stage.spot_of(stage.beat().source)
	_combat.tick(0.05)
	check(pid in stage.games.state.full, "não encheu")
	actor.dodge_left = 0.2
	_combat.tick(0.05)
	check(pid not in stage.games.state.full or actor.dodge_left <= 0.0, "a esquiva não derramou")

	pid = _open_game("palco_plantao", 3)
	actor = _world.actor(pid)
	actor.position = stage.spot_of([8, 4])  # longe dos três
	_combat.tick(0.05)
	check(_send(pid, "combat.power").ok, "não abriu as runas")
	for i in 20:
		_combat.tick(0.05)
	check_eq(stage.at, 4, "as runas não valeram")
	actor.position = stage.spot_of([0, 0])
	for i in 500:
		if stage.at == 4 and _combat.player(pid).power == "":
			_send(pid, "combat.power")  # o anjo gastou as runas para levantar quem caiu
		if stage.at == 4:
			_combat.tick(0.05)
	check_eq(stage.at, 5, "runas no lugar errado prenderam o jogador")

	pid = _open_game("palco_devolve", 1)
	actor = _world.actor(pid)
	var guard: Dictionary = stage.games.guard(stage.beat().guards[0])
	actor.position = guard.pos + guard.dir * 30.0
	_combat.tick(0.02)
	check(actor.position.distance_to(stage.spot_of(stage.beat().start)) < 2.0, "passou na luz sem ser visto")


## O amigo desenha a mesma brincadeira com o que chega pela rede.
func test_games_travel_by_network() -> void:
	var stage: StoryStage = _combat.training.stage
	for id: String in ["palco_disque", "palco_cochicho", "palco_fila", "palco_sono", "palco_agua", "palco_plantao", "palco_copos", "palco_devolve", "palco_ceu", "palco_queijo"]:
		_open_game(id, 1)
		_combat.tick(0.05)
		var sent := var_to_bytes(stage.net_state())
		check(sent.size() < 900, "%s manda %d bytes" % [id, sent.size()])
		var before: Dictionary = stage.games.state.duplicate(true)
		stage.net_apply(bytes_to_var(sent))
		check_eq(stage.games.state, before, id)
