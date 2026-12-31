extends GameModule
## Módulo 08 — História e quests.
## Diálogos com escolhas. O host guarda em que ponto da conversa cada jogador
## está, então a resposta enviada é só o número da opção.
## Missões: o progresso fica em journal.quests, {id: {step, done}}. Cada etapa
## vencida vale para quem está no grupo e já chegou nela. Etapas com vários alvos
## guardam o que já foi feito em `seen` (nomes) ou `count` (quantidade).
## "apurar" junta pistas: um ponto de data/spots.json ou uma resposta com `clue`.
## Elas ficam em `clues` até o fim da missão, e `ending` guarda o final escolhido.

const MAX_REPUTATION := 100
const TEACHERS := ["mestre_expansoes", "vo_mulesta", "ze_latinha", "damiao"]  # chamam para a lição já na primeira conversa
const ALARM := "boas_vindas"
const PENTAGRAM_ROOM: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _talks: Dictionary = {}  # player_id -> {npc, node}
var _aside: Dictionary = {}  # player_id -> missões de melhoria deixadas para depois, até sair do mapa


func _init() -> void:
	id = "quests"
	agent = 8
	title = "História e quests"
	version = "0.6.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "forge"]


func setup() -> void:
	GameSession.register_handler("quests.talk", _on_talk)
	GameSession.register_handler("quests.choose", _on_choose)
	GameSession.register_handler("quests.leave", func(intent: Dictionary) -> Dictionary:
		_talks.erase(intent.player_id)
		return Intent.ok())
	GameSession.register_handler("quests.alarm", _on_alarm)
	GameSession.register_handler("quests.visit", _on_visit)
	GameSession.register_handler("quests.portal", _on_portal)
	GameSession.register_handler("quests.badge", _on_badge)
	GameSession.register_handler("quests.rescue", _on_rescue)
	GameSession.register_handler("quests.curve", _on_curve)
	GameSession.register_handler("quests.set_upgrade", _on_set_upgrade)
	EventBus.region_entered.connect(_on_region_entered)
	EventBus.entity_defeated.connect(_on_entity_defeated)
	EventBus.fish_caught.connect(_on_fish_caught)
	EventBus.expedition_completed.connect(_on_expedition_completed)
	EventBus.expedition_ranked.connect(_on_expedition_ranked)
	EventBus.weapon_forged.connect(_on_weapon_forged)


## Alguém está conversando com este morador? Só o host sabe.
func talking_to(npc_id: String) -> bool:
	return _talks.keys().any(func(pid: String) -> bool: return _talks[pid].npc == npc_id and _world().is_near_npc(pid, npc_id))


func reputation(player_id: String, region_id: String) -> int:
	var journal: Dictionary = _character().sheet(player_id).get("journal", {})
	return int(journal.get("reputation", {}).get(region_id, 0))


## Quantas vezes o jogador concluiu uma expedição.
func expeditions_done(player_id: String, expedition_id: String) -> int:
	return int(_character().sheet(player_id).get("journal", {}).get("expeditions", {}).get(expedition_id, 0))


func _on_expedition_completed(player_id: String, expedition_id: String) -> void:
	var journal: Dictionary = _character().sheet(player_id).journal
	if not journal.has("expeditions"):
		journal["expeditions"] = {}
	journal.expeditions[expedition_id] = expeditions_done(player_id, expedition_id) + 1
	_grant_prize(player_id, expedition_id)
	settle(player_id)


## Personagem que é prêmio de um chefe (`prize_of` na linhagem): derrotar o chefe abre
## os quatro passos dele de uma vez.
func _grant_prize(player_id: String, expedition_id: String) -> void:
	if not DataRegistry.has_def("expeditions", expedition_id):
		return
	var boss: String = DataRegistry.get_def("expeditions", expedition_id).get("boss", "")
	for lineage in DataRegistry.list_defs("lineages"):
		if boss != "" and lineage.get("prize_of", "") == boss:
			var sheet: Dictionary = _character().sheet(player_id)
			if Unlocks.has(sheet, lineage.id, "personagem"):
				continue
			for step: String in Unlocks.STEPS.slice(Unlocks.count(sheet, lineage.id)):
				_character().grant_unlock(player_id, lineage.id, step)
			if Unlocks.has(sheet, lineage.id, "personagem"):
				EventBus.quest_rewarded.emit(player_id, {"unlocks": [[lineage.id, "personagem"]]})


# --- Missões


func _quests_of(player_id: String) -> Dictionary:
	var journal: Dictionary = _character().sheet(player_id).get("journal", {})
	if not journal.has("quests"):
		journal["quests"] = {}
	return journal.quests


func has_started(player_id: String, quest_id: String) -> bool:
	return _quests_of(player_id).has(quest_id)


func clues(player_id: String, quest_id: String) -> Array:
	return _quests_of(player_id).get(quest_id, {}).get("clues", [])


func ending(player_id: String, quest_id: String) -> String:
	return str(_quests_of(player_id).get(quest_id, {}).get("ending", ""))


## Missão em andamento que ainda procura esta pista, ou "". As de `extras` não
## são obrigatórias e valem do começo ao fim da missão.
func wants(player_id: String, clue: String) -> String:
	for quest_id: String in _quests_of(player_id):
		var step := current_step(player_id, quest_id)
		if step.is_empty() or clue in clues(player_id, quest_id):
			continue
		if (step.kind == "apurar" and clue in step.targets) or clue in DataRegistry.get_def("quests", quest_id).get("extras", []):
			return quest_id
	return ""


## Acertou o tempo do golpe no boneco de treino. Só o host chama.
func practiced(player_id: String, quest_id: String) -> void:
	var step := current_step(player_id, quest_id)
	if step.get("kind", "") == "treinar":
		_add_count(player_id, quest_id, step)


## Só o host. Guarda a pista e fecha a etapa quando não falta nenhuma.
func learn(player_id: String, clue: String) -> void:
	var quest_id := wants(player_id, clue)
	if quest_id == "":
		return
	_quests_of(player_id)[quest_id].get_or_add("clues", []).append(clue)
	var step := current_step(player_id, quest_id)
	var known := clues(player_id, quest_id)
	if step.kind == "apurar" and step.targets.all(func(c: String) -> bool: return c in known):
		_advance(player_id, quest_id)


## De 0 a 5: missões feitas para a pessoa e conversas em que ela gostou da resposta.
func friendship(player_id: String, npc_id: String) -> int:
	var points := 0
	for quest in DataRegistry.list_defs("quests"):
		if quest.giver == npc_id and is_done(player_id, quest.id):
			points += 3
	var nodes: Dictionary = DataRegistry.get_def("npcs", npc_id).nodes
	for d: Dictionary in _character().sheet(player_id).journal.decisions:
		var node: Dictionary = nodes.get(str(d.id).get_slice("/", 1), {}) if str(d.id).begins_with(npc_id + "/") else {}
		if not node.is_empty() and int(d.option) < node.options.size() and int(node.options[int(d.option)].get("reputation", 0)) > 0:
			points += 1
	return mini(points, 5)


func is_done(player_id: String, quest_id: String) -> bool:
	return _quests_of(player_id).get(quest_id, {}).get("done", false)


## Etapa atual da missão. Vazio se não começou ou se já terminou.
func current_step(player_id: String, quest_id: String) -> Dictionary:
	var progress: Dictionary = _quests_of(player_id).get(quest_id, {})
	if progress.is_empty() or progress.done:
		return {}
	var steps: Array = DataRegistry.get_def("quests", quest_id).steps
	return steps[mini(int(progress.step), steps.size() - 1)]  # uma ficha antiga pode vir de quando a missão era maior


## Ainda não terminou, a missão anterior, se houver, já terminou, e o ofício de
## ferreiro chegou ao nível pedido.
func is_open(player_id: String, quest: Dictionary) -> bool:
	if not _unlock_open(player_id, quest):
		return false
	if quest.has("improves") and not has_started(player_id, quest.id) and not _owns_power(player_id, quest.improves):
		return false
	if quest.has("required_power") and not can_learn(player_id, quest):
		return false
	if not quest.has("required_power") and not _old_enough(player_id, quest):
		return false
	return not is_done(player_id, quest.id) and (not quest.has("requires") or is_done(player_id, quest.requires)) \
		and _forge().smith_level(player_id) >= int(quest.get("smith_level", 1))


## Missões por fazer: primeiro as que estão em andamento, depois as que esperam
## uma conversa.
func open_quests(player_id: String) -> Array:
	var open: Array = DataRegistry.list_defs("quests").filter(func(q: Dictionary) -> bool: return is_open(player_id, q))
	var started: Array = open.filter(func(q: Dictionary) -> bool: return not current_step(player_id, q.id).is_empty())
	var out := started + open.filter(func(q: Dictionary) -> bool: return q not in started)
	for q: Dictionary in out:
		if q.has("domain") and (started.is_empty() or q in started):
			out.erase(q)
			out.push_front(q)
			break
	return out


## Missão pessoal, com `unlock: {character, step}`: só depois de encontrar o
## personagem e de receber as recompensas anteriores dele.
func _unlock_open(pid: String, quest: Dictionary) -> bool:
	if not quest.has("unlock"):
		return true
	var sheet: Dictionary = _character().sheet(pid)
	return Unlocks.met(sheet, quest.unlock.character) \
		and Unlocks.count(sheet, quest.unlock.character) >= Unlocks.STEPS.find(quest.unlock.step)


## Missão de melhoria, com `improves: poder`: a última do personagem, depois de ele
## ficar jogável. Quem já tinha começado antes dessa regra continua.
func _owns_power(pid: String, power: String) -> bool:
	if _character().by_unlocks(pid):
		return Unlocks.has(_character().sheet(pid), Unlocks.owner_of("power", power), "personagem")
	return _character().power(pid) == power


## Este jogador tem a melhoria deste poder? A missão feita é o próprio registro, então
## vale para o personagem e para o Personalizável, sem campo novo na ficha.
func improved(pid: String, power: String) -> bool:
	var better: Dictionary = DataRegistry.get_def("powers", power).get("upgrade", {})
	return DataRegistry.has_def("quests", better.get("quest", "")) and is_done(pid, better.quest)


func upgrade_enabled(pid: String, power: String) -> bool:
	return improved(pid, power) and Unlocks.upgrade_on(_character().sheet(pid), power)


func _on_set_upgrade(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var power: Variant = intent.payload.get("power")
	var enabled: Variant = intent.payload.get("enabled")
	if power is not String or enabled is not bool:
		return Intent.fail("bad_upgrade")
	if not _character().has_character(pid) or not improved(pid, power):
		return Intent.fail("locked")
	var sheet: Dictionary = _character().sheet(pid)
	if Unlocks.upgrade_on(sheet, power) != enabled:
		Unlocks.set_upgrade(sheet, power, enabled)
		var saved: Dictionary = ModuleRegistry.get_module("combat").training.saved(pid)
		if not is_same(sheet, saved):
			Unlocks.set_upgrade(saved, power, enabled)
		ModuleRegistry.get_module("save").checkpoint()
	return Intent.ok({"player_id": pid, "power": power, "enabled": enabled})


## Vitória com o poder ativo. Só o host chama, e o treino não conta.
func won_with_power(player_id: String, power: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "vencer_com_poder" and step.power == power:
			_add_count(player_id, quest_id, step)


## Missões com `min_level` só abrem nele. Quem já aceitou ou terminou não perde nada.
func _old_enough(pid: String, quest: Dictionary) -> bool:
	return has_started(pid, quest.id) or int(_character().sheet(pid).get("progression", {}).get("level", 1)) >= int(quest.get("min_level", 1))


func can_learn(pid: String, quest: Dictionary) -> bool:
	return _character().has_character(pid) and _old_enough(pid, quest) \
		and _character().power(pid) == quest.required_power and (is_done(pid, quest.id) or _lesson_open(pid, quest))


## O Personalizável aprende com o Mestre das Expansões a terceira recompensa do dono
## do poder: antes dela vêm a passiva e o especial. Um especial emprestado também serve.
func _lesson_open(pid: String, quest: Dictionary) -> bool:
	if not _character().by_unlocks(pid):
		return true
	var got := Unlocks.count(_character().sheet(pid), Unlocks.owner_of("power", quest.required_power))
	return got == Unlocks.POWER or (Unlocks.lending and got < Unlocks.POWER)


## Domínio que o jogador já aprendeu e pode abrir com o poder que tem, ou "".
func domain_of(pid: String) -> String:
	if _character().by_unlocks(pid):
		return _character().unlocked_domain(pid)
	for quest in DataRegistry.list_defs("quests"):
		if quest.has("domain") and is_done(pid, quest.id) and can_learn(pid, quest):
			return quest.domain
	# Personagem pronto cujo domínio não tem prova: já é dele.
	var lineage := Unlocks.owner_of("power", _character().power(pid))
	return Unlocks.domain_for(lineage) if Unlocks.trial_of(lineage).is_empty() else ""


func has_domain(pid: String) -> bool:
	return domain_of(pid) != ""


## Já passou pela prova do Mestre. Um domínio emprestado não conta: ele ainda ensina.
func _learned_domain(pid: String) -> bool:
	if not has_domain(pid):
		return false
	var sheet: Dictionary = _character().sheet(pid)
	var owner := Unlocks.owner_of("power", _character().power(pid))
	return not _character().by_unlocks(pid) or Unlocks.has(sheet, owner, "dominio") or Unlocks.passed_trial(sheet, owner)


## Arena que a etapa atual do jogador abre pelo pentagrama, ou "".
func arena_of(pid: String) -> String:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(pid, quest_id)
		if step.has("arena"):
			return step.arena
	return ""


## Põe o pentagrama no canto mais afastado dos arredores enquanto alguém do
## grupo precisa dele.
func _hide_pentagram() -> void:
	var map: VillageMap = _world().map
	if not GameSession.is_authority() or not map is WildMap \
			or not _world().player_ids().any(func(pid: String) -> bool: return arena_of(pid) != "") \
			or map.features.values().any(func(f: Dictionary) -> bool: return f.kind == "pentagrama"):
		return
	var known: Array = map.exits.values() + map.resources.keys() + [map.spawn]
	var best := Vector2i(-1, -1)
	var best_distance := 0.0
	for cell: Vector2i in map.reachable_from(map.spawn):
		if map.features.has(cell) or not PENTAGRAM_ROOM.all(func(step: Vector2i) -> bool: return map.is_free(cell + step)):
			continue
		var distance := INF
		for other: Vector2i in known:
			distance = minf(distance, cell.distance_to(other))
		if distance > best_distance:
			best_distance = distance
			best = cell
	if best.x >= 0:
		map.features[best] = {"kind": "pentagrama", "used": false}


## Pisar no pentagrama leva o grupo inteiro para a arena.
func _on_portal(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid) or _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if _world().player_ids().any(func(other: String) -> bool: return _world().actor(other).frozen):
		return Intent.fail("ally_down")
	if _world().near_feature(pid).get("kind", "") != "pentagrama":
		return Intent.fail("too_far")
	for other: String in [pid] + Array(_world().player_ids()):
		if arena_of(other) != "":
			var arena := arena_of(other)
			_world().start_expedition(arena)
			return Intent.ok({"arena": arena})
	return Intent.fail("quest_required")


## O jogador usou o poder dele. Etapas "usar_poder" só contam numa sala em combate.
func power_used(player_id: String) -> void:
	var dungeon := _world().map as DungeonMap
	if dungeon == null:
		return
	var cell := VillageMap.cell_of(_world().actor(player_id).position)
	if not dungeon.rooms.any(func(r: Dictionary) -> bool: return r.closed and r.rect.has_point(cell)):
		return
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "usar_poder" and step.power == _character().power(player_id):
			_add_count(player_id, quest_id, step)


## Quem está preso numa masmorra, em npcs.json: `captive: {expedition, floor}` e
## `person`, o personagem dele. Fica na sala de descanso, a que vem antes do chefe,
## enquanto alguém do grupo ainda não o encontrou.
func _hide_captive() -> void:
	var map := _world().map as DungeonMap
	if not GameSession.is_authority() or map == null or map.features.values().any(func(f: Dictionary) -> bool: return f.kind == "cativo"):
		return
	for npc in DataRegistry.list_defs("npcs"):
		var cage: Dictionary = npc.get("captive", {})
		if cage.get("expedition", "") != map.expedition or cage.is_empty() or int(cage.floor) != map.floor_number:
			continue
		if not _world().player_ids().any(func(pid: String) -> bool: return _stranger(pid, npc)):
			continue
		# A Trilha calma põe outra sala de descanso no andar: vale só a vizinha do chefe.
		var rests := map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "descanso")
		var near_boss := rests.filter(func(r: Dictionary) -> bool: return r.links.any(func(i: int) -> bool: return map.rooms[i].kind == "chefe"))
		for room: Dictionary in (rests if near_boss.is_empty() else near_boss).slice(0, 1):
			var cell := _quiet_corner(map, room)
			if cell.x >= 0:
				map.features[cell] = {"kind": "cativo", "npc": npc.id, "used": false}


## Este jogador ainda não encontrou esta pessoa. Ninguém resgata a si mesmo.
func _stranger(pid: String, npc: Dictionary) -> bool:
	var sheet: Dictionary = _character().sheet(pid)
	var own: bool = not sheet.get("identity", {}).get("custom", false) and _character().lineage(pid).get("id", "") == npc.get("person", "")
	return npc.has("person") and not own and not Unlocks.met(sheet, npc.person)


## Célula livre longe das portas, da fonte e do altar.
func _quiet_corner(map: DungeonMap, room: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := 0.0
	var known: Array = map.features.keys() + room.doors
	var inner: Rect2i = room.rect.grow(-1)
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var cell := Vector2i(x, y)
			if not map.is_free(cell) or map.features.has(cell):
				continue
			var distance := INF
			for other: Vector2i in known:
				distance = minf(distance, cell.distance_to(other))
			if distance > best_distance:
				best_distance = distance
				best = cell
	return best


## Abrir a grade. Vale para o grupo inteiro: é o encontro, sem recompensa.
func _on_rescue(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid) or _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	var cage: Dictionary = _world().near_feature(pid)
	if cage.get("kind", "") != "cativo":
		return Intent.fail("too_far")
	cage.used = true
	for other: String in _world().player_ids():
		_character().meet(other, DataRegistry.get_def("npcs", cage.npc).person)
	return Intent.ok({"npc": cage.npc})


## Os toques do minigame: a espada precisa sair torta. Pode tentar quantas vezes quiser.
func _on_curve(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var quest_id := _quest_at(pid, "curva")
	if quest_id == "":
		return Intent.fail("quest_required")
	if not _world().is_near_npc(pid, current_step(pid, quest_id).at):
		return Intent.fail("too_far")
	var score := CurveTask.score(pid, intent.payload.get("trace"))
	if score < 0.0:
		return Intent.fail("bad_trace")
	if score >= CurveTask.GOOD:
		_advance(pid, quest_id)
	return Intent.ok({"player_id": pid, "score": roundi(score), "bent": score >= CurveTask.GOOD})


## Criatura de missão que espera num lugar do mapa: etapa com `lair`. Aparece para
## quem está nela, ao chegar ou assim que a etapa começa.
func wake_foes() -> void:
	var map: VillageMap = _world().map
	if not GameSession.is_authority() or map == null or map.marks.is_empty():
		return
	var combat := ModuleRegistry.get_module("combat")
	for pid: String in _world().player_ids():
		for quest_id: String in _quests_of(pid):
			var step := current_step(pid, quest_id)
			if map.marks.has(step.get("lair", "")) and not combat.enemies.values().any(func(e: Dictionary) -> bool: return e.type == step.target and e.hp > 0):
				combat.spawn_enemy(step.target, VillageMap.center_of(map.marks[step.lair]))


## Missão em andamento cuja etapa atual é deste tipo, ou "".
func _quest_at(pid: String, kind: String) -> String:
	for quest_id in DataRegistry.list_ids("quests"):
		if current_step(pid, quest_id).get("kind", "") == kind:
			return quest_id
	return ""


## A luta da missão de quem está falando. Retorna "" ou um código de erro.
func _open_stage(pid: String, npc_id: String) -> String:
	var quest := _quest_with(pid, npc_id)
	var step := {} if quest.is_empty() else current_step(pid, quest.id)
	if step.get("kind", "") != "palco":
		return "no_quest"
	_talks.clear()
	return ModuleRegistry.get_module("combat").training.stage.open(pid, step.stage)


## Saiu da casa da Tia Branca pela primeira vez: a missão das gosmas começa sozinha,
## já na luta. Quem não passou pela abertura fala com Seu Toin.
func _on_alarm(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid) or _world().actor(pid).is_empty() or _world().map.area != "vila":
		return Intent.fail("not_in_world")
	var quest := DataRegistry.get_def("quests", ALARM)
	if has_started(pid, ALARM) or ModuleRegistry.get_module("prologue").state(pid).is_empty():
		return Intent.fail("not_new")
	_quests_of(pid)[ALARM] = {"step": 0, "done": false}  # antes do palco, que guarda uma cópia da ficha
	var err: String = ModuleRegistry.get_module("combat").training.stage.open(pid, quest.steps[0].stage)
	if err != "":
		_quests_of(pid).erase(ALARM)
		return Intent.fail(err)
	return Intent.ok()


## O palco terminou: anda para cada um do grupo que estava nesta etapa.
func stage_done(pid: String, stage_id: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(pid, quest_id)
		if step.get("kind", "") == "palco" and step.stage == stage_id:
			_advance(pid, quest_id)


## Missão em que o jogador precisa bater o ponto agora, ou "".
func badge_quest(player_id: String) -> String:
	for quest_id in DataRegistry.list_ids("quests"):
		if current_step(player_id, quest_id).get("kind", "") == "bater_ponto":
			return quest_id
	return ""


## Sala vencida: o leitor de crachá aparece ao lado da porta se alguém precisa dele.
## Vale em qualquer sala, para quem perdeu o primeiro não ficar preso na etapa.
func room_won(dungeon: DungeonMap, room: Dictionary) -> void:
	if not _world().player_ids().any(func(pid: String) -> bool: return badge_quest(pid) != ""):
		return
	var cell := _beside_door(dungeon, room)
	if cell.x >= 0:
		dungeon.features[cell] = {"kind": "leitor", "used": false, "taken": []}


## Célula livre da sala mais perto de uma porta, sem ficar na passagem.
func _beside_door(dungeon: DungeonMap, room: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := INF
	for y in range(room.rect.position.y, room.rect.end.y):
		for x in range(room.rect.position.x, room.rect.end.x):
			var cell := Vector2i(x, y)
			if not dungeon.is_free(cell) or dungeon.features.has(cell) or dungeon.crates.has(cell) or cell in dungeon.exits.values() \
					or room.doors.any(func(d: Vector2i) -> bool: return (cell.x == d.x or cell.y == d.y) and cell.distance_to(d) < 3.0):
				continue  # a passagem fica livre
			for door: Vector2i in room.doors:
				var distance := cell.distance_to(door)
				if distance < best_distance:
					best_distance = distance
					best = cell
	return best


## Passar o crachá no leitor. Cada um bate o seu ponto.
func _on_badge(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid) or _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	var quest_id := badge_quest(pid)
	if quest_id == "":
		return Intent.fail("quest_required")
	var reader: Dictionary = _world().near_feature(pid)
	if reader.get("kind", "") != "leitor":
		return Intent.fail("too_far")
	reader.taken.append(pid)
	_advance(pid, quest_id)
	return Intent.ok({"quest": quest_id})


## O que fazer agora nesta missão, com a contagem da etapa.
func step_text(player_id: String, quest: Dictionary) -> String:
	var step := current_step(player_id, quest.id)
	if step.is_empty():
		return "Converse com %s." % DataRegistry.get_def("npcs", quest.giver).name
	var progress: Dictionary = _quests_of(player_id)[quest.id]
	var made := 0
	var total := int(step.get("amount", 1))
	match step.kind:
		"entregar":
			made = mini(_alchemy().count(player_id, step.item), total)
		"visitar", "conversar":
			made = progress.get("seen", []).size()
			total = step.targets.size()
		"apurar":
			total = step.targets.size()
			made = step.targets.filter(func(c: String) -> bool: return c in clues(player_id, quest.id)).size()
		"derrotar", "pescar", "forjar", "treinar", "beber", "achar", "brindar", "vencer_com_poder":
			made = int(progress.get("count", 0))
		"viajar":
			if _transport().missing(player_id, step.stop).is_empty():
				return step.ready
	return str(step.text) + (" (%d/%d)" % [made, total] if total > 1 else "")


## Frase curta com o que fazer agora.
func objective(player_id: String) -> String:
	var open := open_quests(player_id)
	return "" if open.is_empty() else step_text(player_id, open[0])


## Missões em aberto do jogador, na ordem de objective(): {quest, state, step, seen, main, now}.
## now: a missão atual, a de objective().
## state: "disponivel", "ativa" ou "pronta" (só falta falar com quem pediu).
func tracked(player_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for quest: Dictionary in open_quests(player_id):
		var step := current_step(player_id, quest.id)
		var state := "ativa"
		if step.is_empty():
			state = "disponivel"
		elif step.kind == "falar" or (step.kind == "entregar" and _alchemy().count(player_id, step.item) >= int(step.amount)):
			state = "pronta"
		out.append({"quest": quest.id, "state": state, "step": step,
			"seen": _quests_of(player_id).get(quest.id, {}).get("seen", []) + clues(player_id, quest.id), "main": out.is_empty() and quest.type != "secundaria",
			"now": out.is_empty()})
	return out


## Espécie que o jogador pode vincular agora, ou "".
func species_to_bond(player_id: String) -> String:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "vincular":
			return step.species
	return ""


## Chamado pelo módulo de Primordiais depois de criar o vínculo.
func bond_done(player_id: String, species: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "vincular" and step.species == species:
			_advance(player_id, quest_id)


func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = ModuleRegistry.get_module("combat").enemies.get(target_id, {})
	if enemy.is_empty():
		return
	for pid: String in _world().player_ids():
		if _alchemy().is_drunk(pid):
			tally(pid, "brindar")
		for quest_id in DataRegistry.list_ids("quests"):
			var step := current_step(pid, quest_id)
			if step.has("where") and (_world().map.area != step.where or _world().map is IslandMap):
				continue
			if step.get("kind", "") == "derrotar" and step.target == enemy.type:
				_add_count(pid, quest_id, step)


func _on_fish_caught(player_id: String, fish_id: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "pescar" and step.get("fish", fish_id) == fish_id:
			_add_count(player_id, quest_id, step)


## `rarity`, opcional, pede uma arma fundida dessa raridade ou melhor.
func _on_weapon_forged(player_id: String, weapon: Dictionary) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "forjar" and _rarity_order(weapon.get("rarity", "")) >= _rarity_order(step.get("rarity", "")):
			_add_count(player_id, quest_id, step)


func _rarity_order(rarity: String) -> int:
	return int(DataRegistry.get_def("forge_rarities", rarity).get("order", -1))


func _on_expedition_ranked(player_id: String, _expedition_id: String, rank: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "ranque" and step.rank == rank:
			_add_count(player_id, quest_id, step)


## Etapas que contam um gesto: "beber" uma bebida, "achar" uma nos barris e "brindar",
## que é vencer uma criatura com a bebida fazendo efeito. Só o host chama.
func tally(player_id: String, kind: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == kind:
			_add_count(player_id, quest_id, step)


func _add_count(player_id: String, quest_id: String, step: Dictionary) -> void:
	var progress: Dictionary = _quests_of(player_id)[quest_id]
	progress["count"] = int(progress.get("count", 0)) + 1
	if progress.count >= int(step.get("amount", 1)):
		_advance(player_id, quest_id)


func _on_region_entered(player_id: String, _region_id: String) -> void:
	_aside.erase(player_id)
	_hide_pentagram()
	_hide_captive()
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") == "chegar" and _world().map != null and step.area == _world().map.area:
			_advance(player_id, quest_id)
		_check_trip(player_id, quest_id)
		_check_won(player_id, quest_id)


## A etapa com `won` vale também para quem já venceu aquela masmorra.
func _check_won(player_id: String, quest_id: String) -> void:
	var step := current_step(player_id, quest_id)
	if step.has("won") and expeditions_done(player_id, step.won) > 0:
		_advance(player_id, quest_id)


## A etapa "viajar" vale também para quem já conhecia o lugar.
func _check_trip(player_id: String, quest_id: String) -> void:
	var step := current_step(player_id, quest_id)
	if step.get("kind", "") == "viajar" and _transport().visited(player_id, step.stop):
		_advance(player_id, quest_id)


## Etapas "sino" leem as descobertas da igreja. O que já foi achado passa direto,
## uma etapa atrás da outra.
func settle(player_id: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		while step.get("kind", "") == "sino" and _bell().has(player_id, step.target):
			_advance(player_id, quest_id)
			step = current_step(player_id, quest_id)


## Marca um alvo de "visitar" ou "conversar". A ordem não importa.
func _mark(player_id: String, kind: String, target: String) -> void:
	for quest_id in DataRegistry.list_ids("quests"):
		var step := current_step(player_id, quest_id)
		if step.get("kind", "") != kind or target not in step.targets:
			continue
		var progress: Dictionary = _quests_of(player_id)[quest_id]
		var seen: Array = progress.get_or_add("seen", [])
		if target not in seen:
			seen.append(target)
			if seen.size() >= step.targets.size():
				_advance(player_id, quest_id)


func _advance(player_id: String, quest_id: String) -> void:
	var progress: Dictionary = _quests_of(player_id)[quest_id]
	var received := _give(player_id, current_step(player_id, quest_id).get("gives", {}), {})
	progress.step = int(progress.step) + 1
	progress.erase("seen")
	progress.erase("count")
	var quest := DataRegistry.get_def("quests", quest_id)
	if progress.step >= quest.steps.size():
		progress.done = true
		_reward(player_id, quest, received)
	else:
		_show_gift(player_id, quest_id, received)
	EventBus.quest_updated.emit(quest_id, "done" if progress.done else str(progress.step))
	if current_step(player_id, quest_id).has("lair"):
		wake_foes()
	_check_won(player_id, quest_id)


func _give(player_id: String, items: Dictionary, received: Dictionary) -> Dictionary:
	for item: String in items:
		var amount: int = _alchemy().receive(player_id, item, int(items[item]))
		if amount > 0:
			received[item] = int(received.get(item, 0)) + amount
	return received


func _show_gift(player_id: String, quest_id: String, received: Dictionary) -> void:
	if not received.is_empty():
		EventBus.quest_rewarded.emit(player_id, {"quest": quest_id, "items": received})


func _reward(player_id: String, quest: Dictionary, received: Dictionary) -> void:
	_give(player_id, quest.rewards.items, received)
	_add_reputation(player_id, int(quest.rewards.reputation))
	_forge().reward(player_id, quest.rewards)
	if quest.rewards.has("pet"):
		_pets().adopt(player_id, quest.rewards.pet)
	_pets().gain_affinity(player_id, _pets().walking(player_id), int(_pets().rules().affinity.quest))
	var memory := {"id": quest.id, "text": quest.get("memories", {}).get(ending(player_id, quest.id), quest.memory)}
	_character().sheet(player_id).journal.memories.append(memory)
	EventBus.memory_recorded.emit(quest.id)
	_character().grant_xp(player_id, int(quest.rewards.xp))
	var unlocked := _unlock(player_id, quest)
	Trophies.award(player_id, Trophies.of_quest(quest.id))
	EventBus.quest_rewarded.emit(player_id, {"quest": quest.id, "done": true, "items": received, "unlocks": unlocked})


## Recompensa da missão pessoal. A ficha recusa a que já foi dada, então nenhuma
## sai duas vezes.
func _unlock(player_id: String, quest: Dictionary) -> Array:
	var lineage := str(quest.get("unlock", {}).get("character", ""))
	var step := str(quest.get("unlock", {}).get("step", ""))
	if step == "" and quest.has("domain"):
		lineage = Unlocks.owner_of("power", quest.required_power)
		step = "dominio"
		if not _character().by_unlocks(player_id):
			return [[lineage, step]] if lineage != "" else []
	if lineage == "":
		return []
	var sheet: Dictionary = _character().sheet(player_id)
	var before := Unlocks.count(sheet, lineage)
	_character().grant_unlock(player_id, lineage, step)
	return Unlocks.STEPS.slice(before, Unlocks.count(sheet, lineage)).map(
		func(unlocked: String) -> Array: return [lineage, unlocked])


## Conversa de missão do morador, ou "" quando ele não tem nada a tratar.
func _quest_node(player_id: String, npc_id: String) -> String:
	var quest := _quest_with(player_id, npc_id)
	if quest.is_empty():
		return ""
	var step := current_step(player_id, quest.id)
	if step.is_empty():
		return _invite_node(quest)
	var ready: bool = step.kind == "entregar" and _alchemy().count(player_id, step.item) >= int(step.amount)
	return _by_ending(player_id, quest.id, npc_id, "missao_%s%s" % [step.id, "_pronto" if ready else ""])


## Já faz algo para esta pessoa, mesmo sem nunca ter falado com ela.
func _helping(player_id: String, npc_id: String) -> bool:
	var quest := _quest_with(player_id, npc_id)
	return not quest.is_empty() and not current_step(player_id, quest.id).is_empty()


## A missão que esta pessoa trata agora: a primeira em aberto. Uma missão de melhoria
## ainda na contagem, ou deixada para depois, não segura as outras.
func _quest_with(player_id: String, npc_id: String) -> Dictionary:
	var waiting := {}
	for quest in DataRegistry.list_defs("quests"):
		if quest.giver != npc_id or not is_open(player_id, quest):
			continue
		if current_step(player_id, quest.id).get("kind", "") != "vencer_com_poder" and quest.id not in _aside.get(player_id, []):
			return quest
		if waiting.is_empty():
			waiting = quest
	return waiting


## A fala própria do final escolhido, se houver uma.
func _by_ending(player_id: String, quest_id: String, npc_id: String, node: String) -> String:
	var own := "%s_%s" % [node, ending(player_id, quest_id)]
	return own if DataRegistry.get_def("npcs", npc_id).nodes.has(own) else node


## O que alguém tem a dizer sobre a missão de outra pessoa, ou "". Com `after`,
## só depois de resolver o próprio problema. Com `step`, enquanto durar essa etapa.
func _witness_node(player_id: String, npc: Dictionary) -> String:
	for w: Dictionary in npc.get("witness", []):
		if w.has("step"):
			if _quests_of(player_id).keys().any(func(id: String) -> bool: return current_step(player_id, id).get("id", "") == w.step):
				return w.node
			continue
		var waits: bool = DataRegistry.has_def("quests", w.get("after", "")) and not is_done(player_id, w.after)
		if not waits and wants(player_id, w.clue) != "":
			return w.node
	return ""


## Como a pessoa recebe quem volta: `after` muda a fala depois de uma missão.
func _return_node(player_id: String, npc: Dictionary) -> String:
	for quest_id: String in npc.get("after", {}):
		if is_done(player_id, quest_id):
			return _by_ending(player_id, quest_id, npc.id, npc.after[quest_id])
	return npc["return"]


## Respostas que o jogador pode dar. `needs` esconde a que depende de uma pista;
## when e until, a que está fora da hora em O Sino sem Corda.
func _options(player_id: String) -> Array:
	var talk: Dictionary = _talks[player_id]
	return DataRegistry.get_def("npcs", talk.npc).nodes[talk.node].options.filter(func(o: Dictionary) -> bool:
		if not _bell().shows(player_id, o):
			return false
		return not o.has("needs") or _quests_of(player_id).values().any(func(q: Dictionary) -> bool: return o.needs in q.get("clues", [])))


func _invite_node(quest: Dictionary) -> String:
	var own := "missao_nova_" + str(quest.id)
	return own if DataRegistry.get_def("npcs", quest.giver).get("nodes", {}).has(own) else "missao_nova"


## Executa a ação de missão de uma opção. Retorna "" ou um código de erro.
func _quest_action(player_id: String, npc_id: String, action: String) -> String:
	var current := _quest_with(player_id, npc_id)
	for quest in DataRegistry.list_defs("quests"):
		if quest != current:
			continue
		var step := current_step(player_id, quest.id)
		match action:
			"adiar":
				if quest.has("improves") and quest.id not in _aside.get_or_add(player_id, []):
					_aside[player_id].append(quest.id)
				return ""
			"aceitar":
				if not step.is_empty():
					return "already_started"
				_quests_of(player_id)[quest.id] = {"step": 0, "done": false}
				_show_gift(player_id, quest.id, _give(player_id, quest.get("gift", {}), {}))
				EventBus.quest_updated.emit(quest.id, "0")
				_check_trip(player_id, quest.id)
				settle(player_id)
				return ""
			"entregar":
				if step.get("kind", "") != "entregar" or not _alchemy().spend(player_id, step.item, int(step.amount)):
					return "not_enough_items"
				_advance(player_id, quest.id)
				return ""
			"concluir":
				if step.get("kind", "") != "falar":
					return "wrong_step"
				_advance(player_id, quest.id)
				return ""
	return "no_quest"


# --- Conversas


func is_talking(player_id: String) -> bool:
	return _talks.has(player_id)


## Como este morador reage ao que está dizendo a um jogador, ou "" se ninguém
## ao lado está falando com ele.
func mood_with(npc_id: String) -> String:
	for pid: String in _talks:
		if _talks[pid].npc == npc_id and _world().is_near_npc(pid, npc_id):
			return DataRegistry.get_def("npcs", npc_id).nodes[_talks[pid].node].get("mood", "conversando")
	return ""


func _on_talk(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var npc := DataRegistry.get_def("npcs", str(intent.payload.get("npc", "")))
	if npc.is_empty():
		return Intent.fail("unknown_npc")
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _world().is_near_npc(pid, npc.id):
		return Intent.fail("too_far")
	var known := false
	for d: Dictionary in _character().sheet(pid).journal.decisions:
		known = known or str(d.id).begins_with(npc.id + "/")
	# Parente do morador: só a linhagem conta, nunca uma passiva emprestada.
	var kin: Dictionary = npc.get("kin", {})
	if kin.get("lineage", "") != _character().lineage(pid).get("id", ""):
		kin = {}
	_talks[pid] = {"npc": npc.id, "node": kin.get("start", npc.start)}
	if npc.id == "mestre_expansoes" and _learned_domain(pid):
		var own := "aprendeu_" + domain_of(pid)
		_talks[pid].node = own if npc.nodes.has(own) else "aprendeu"
	elif _witness_node(pid, npc) != "":
		_talks[pid].node = _witness_node(pid, npc)
	elif not _stranger(pid, npc) and (known or npc.has("person") or npc.id in TEACHERS or _helping(pid, npc.id)):
		var quest_node := _quest_node(pid, npc.id)
		_talks[pid].node = quest_node if quest_node != "" else kin.get("return", _return_node(pid, npc))
		for own: Dictionary in npc.get("openings", []):  # assunto do momento
			if _bell().shows(pid, own):
				_talks[pid].node = own.node
				break
	_mark(pid, "conversar", npc.id)
	_rumors().check(pid, "conversa", npc.id)
	return Intent.ok(_view(pid))


## O jogador chegou à porta de um estabelecimento.
func _on_visit(intent: Dictionary) -> Dictionary:
	var place := str(intent.payload.get("place", ""))
	if not _character().has_character(intent.player_id):
		return Intent.fail("no_character")
	if place == "" or _world().near_place(intent.player_id) != place:
		return Intent.fail("too_far")
	_mark(intent.player_id, "visitar", place)
	_rumors().check(intent.player_id, "lugar", place)
	return Intent.ok({"place": place})


func _on_choose(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _talks.has(pid):
		return Intent.fail("not_talking")
	var talk: Dictionary = _talks[pid]
	if not _world().is_near_npc(pid, talk.npc):
		_talks.erase(pid)
		return Intent.fail("too_far")
	var node: Dictionary = DataRegistry.get_def("npcs", talk.npc).nodes[talk.node]
	var options := _options(pid)
	var raw: Variant = intent.payload.get("option")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or int(raw) < 0 or int(raw) >= options.size():
		return Intent.fail("bad_option")
	var option: Dictionary = options[int(raw)]
	if option.has("ending"):
		_end_with(pid, talk.npc, option)
	if option.has("quest"):
		var err := _quest_action(pid, talk.npc, option.quest)
		if err != "":
			return Intent.fail(err)
	if option.has("meet") and _stranger(pid, DataRegistry.get_def("npcs", talk.npc)):
		_character().meet(pid, option.meet)
	if option.has("bell"):
		_bell().discover(pid, option.bell)
	if option.has("clue"):
		learn(pid, option.clue)
	_record(pid, "%s/%s" % [talk.npc, talk.node], node.options.find(option), int(option.get("reputation", 0)))
	if option.get("stage", false):
		var closed := _open_stage(pid, talk.npc)
		return Intent.ok({"player_id": pid, "ended": true}) if closed == "" else Intent.fail(closed)
	if option.get("rumor", false):
		talk["rumor"] = _rumors().tell(pid, talk.npc)
		talk.node = option.goto if talk.rumor != "" else option["else"]
		return Intent.ok(_view(pid))
	if option.goto == "":
		_talks.erase(pid)
		return Intent.ok({"player_id": pid, "ended": true, "open": option.get("open", "")})
	talk.node = option.goto
	return Intent.ok(_view(pid))


## Guarda o final na missão que procura a pista da resposta ou na de quem fala.
func _end_with(pid: String, npc_id: String, option: Dictionary) -> void:
	var quest_id := wants(pid, option.get("clue", ""))
	if quest_id == "":
		for quest in DataRegistry.list_defs("quests"):
			if quest.giver == npc_id and not current_step(pid, quest.id).is_empty():
				quest_id = quest.id
	if quest_id != "":
		_quests_of(pid)[quest_id]["ending"] = option.ending


## Cada ponto da conversa conta uma vez só, para não acumular reputação repetindo.
func _record(player_id: String, decision_id: String, option: int, amount: int) -> void:
	var journal: Dictionary = _character().sheet(player_id).journal
	for d: Dictionary in journal.decisions:
		if d.id == decision_id:
			return
	journal.decisions.append({"id": decision_id, "option": option})
	_add_reputation(player_id, amount)


func _add_reputation(player_id: String, amount: int) -> void:
	if amount == 0:
		return
	var journal: Dictionary = _character().sheet(player_id).journal
	var region: String = _world().map.region_id
	var value := clampi(reputation(player_id, region) + amount, -MAX_REPUTATION, MAX_REPUTATION)
	if not journal.has("reputation"):
		journal["reputation"] = {}
	journal.reputation[region] = value


func _view(player_id: String) -> Dictionary:
	var talk: Dictionary = _talks[player_id]
	var npc := DataRegistry.get_def("npcs", talk.npc)
	var node: Dictionary = npc.nodes[talk.node]
	var d: Dictionary = _character().sheet(player_id).identity
	var text: String = str(node.text).format({
		"nome": d.name,
		"familia": DataRegistry.get_def("families", d.family).name,
		"regiao": DataRegistry.get_def("regions", _world().map.region_id).name,
		"afinidade": DataRegistry.get_def("elements", d.affinity).name,
		"sinal": ["um círculo", "um traço"][_bell().sequence()[0]],
		"sinais": _bell().sequence().size(),
		"rumor": talk.get("rumor", ""),
	})
	return {"player_id": player_id, "ended": false, "npc": node.get("who", npc.id), "text": text,
		"options": _options(player_id).map(func(o: Dictionary) -> String: return o.text)}


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _pets() -> GameModule:
	return ModuleRegistry.get_module("pets")


func _transport() -> GameModule:
	return ModuleRegistry.get_module("transport")


func _bell() -> GameModule:
	return ModuleRegistry.get_module("bell")


func _rumors() -> GameModule:
	return ModuleRegistry.get_module("rumors")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


## Alguém tem uma resposta que dá esta pista?
func _is_told(clue: String) -> bool:
	return DataRegistry.list_defs("npcs").any(func(npc: Dictionary) -> bool:
		return npc.nodes.values().any(func(node: Dictionary) -> bool:
			return node.options.any(func(o: Dictionary) -> bool: return o.get("clue", "") == clue)))


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for npc in DataRegistry.list_defs("npcs"):
		for first: String in [npc.start, npc["return"], npc.get("kin", {}).get("start", npc.start), npc.get("kin", {}).get("return", npc.start)]:
			if not npc.nodes.has(first):
				errs.append("%s: conversa inexistente %s" % [npc.id, first])
		for own: Dictionary in npc.get("openings", []):
			if not npc.nodes.has(own.node):
				errs.append("%s: assunto inexistente %s" % [npc.id, own.node])
		for node_id: String in npc.nodes:
			if npc.nodes[node_id].options.all(func(o: Dictionary) -> bool: return o.has("when") or o.has("until")):
				errs.append("%s/%s sem saída" % [npc.id, node_id])
			for o: Dictionary in npc.nodes[node_id].options:
				if o.goto != "" and not npc.nodes.has(o.goto):
					errs.append("%s/%s leva a %s, que não existe" % [npc.id, node_id, o.goto])
				if o.has("rumor") and not npc.nodes.has(o.get("else", "")):
					errs.append("%s/%s sem fala para quando os rumores acabam" % [npc.id, node_id])
		for node_id: String in npc.get("witness", []).map(func(w: Dictionary) -> String: return w.node) + npc.get("after", {}).values():
			if not npc.nodes.has(node_id):
				errs.append("%s: conversa inexistente %s" % [npc.id, node_id])
	for quest in DataRegistry.list_defs("quests"):
		var nodes: Dictionary = DataRegistry.get_def("npcs", quest.giver).get("nodes", {})
		if quest.has("unlock") and (not DataRegistry.has_def("lineages", quest.unlock.get("character", "")) or quest.unlock.get("step", "") not in Unlocks.STEPS):
			errs.append("missão %s libera algo que não existe" % quest.id)
		if quest.has("requires") and not DataRegistry.has_def("quests", quest.requires):
			errs.append("missão %s depende de uma que não existe" % quest.id)
		if quest.has("improves") and DataRegistry.get_def("powers", quest.improves).get("upgrade", {}).get("quest", "") != quest.id:
			errs.append("missão %s melhora um poder que não a conhece" % quest.id)
		for recipe: String in quest.rewards.get("recipes", []):
			if not DataRegistry.has_def("recipes", recipe):
				errs.append("missão %s ensina %s, que não existe" % [quest.id, recipe])
		if not nodes.has(_invite_node(quest)):
			errs.append("missão %s sem conversa inicial" % quest.id)
		for item: String in quest.get("gift", {}):
			if _alchemy().item_def(item).is_empty():
				errs.append("missão %s começa com %s, que não existe" % [quest.id, item])
		for step: Dictionary in quest.steps:
			if not nodes.has("missao_" + step.id):
				errs.append("missão %s sem conversa para a etapa %s" % [quest.id, step.id])
			if step.kind == "entregar" and not (nodes.has("missao_%s_pronto" % step.id) and not _alchemy().item_def(step.item).is_empty()):
				errs.append("missão %s com entrega inválida" % quest.id)
			for item: String in step.get("gives", {}):
				if _alchemy().item_def(item).is_empty():
					errs.append("missão %s entrega %s, que não existe" % [quest.id, item])
			if step.kind == "apurar":
				for clue: String in step.targets + quest.get("extras", []):
					if not DataRegistry.has_def("spots", clue) and not _is_told(clue):
						errs.append("missão %s com pista que ninguém dá: %s" % [quest.id, clue])
			if step.kind in ["visitar", "conversar"]:
				for target: String in step.targets:
					if not DataRegistry.has_def("places" if step.kind == "visitar" else "npcs", target):
						errs.append("missão %s com alvo inexistente: %s" % [quest.id, target])
			if quest.rewards.has("pet") and not DataRegistry.has_def("pets", quest.rewards.pet):
				errs.append("missão %s com pet inexistente" % quest.id)
			if step.kind == "viajar" and not DataRegistry.has_def("routes", step.stop):
				errs.append("missão %s com parada inexistente" % quest.id)
			if step.kind == "derrotar" and not DataRegistry.has_def("enemies", step.target):
				errs.append("missão %s com alvo inexistente" % quest.id)
			if step.has("rarity") and not DataRegistry.has_def("forge_rarities", step.rarity):
				errs.append("missão %s com raridade inexistente" % quest.id)
			if step.kind in ["usar_poder", "vencer_com_poder"] and not DataRegistry.has_def("powers", step.power):
				errs.append("missão %s com poder inexistente" % quest.id)
			if step.kind == "palco" and not DataRegistry.has_def("stages", step.stage):
				errs.append("missão %s sem palco" % quest.id)
			if step.kind == "vincular" and not DataRegistry.has_def("companions", step.species):
				errs.append("missão %s com Primordial inexistente" % quest.id)
	return errs
