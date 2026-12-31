extends TestCase
## Módulos 04, 06, 07 e 08: masmorra, chefe, missão do cuscuz e Primordial.

const REGIONS := ["ardor", "ludegreens", "piratobas"]

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _sheet(pid: String) -> Dictionary:
	return _mod("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ardor", 5)
	_run(0.05)
	return pid


func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		for id: String in ["world", "alchemy", "combat", "companions"]:
			_mod(id).tick(0.05)


func _leave() -> void:
	_mod("world").leave()
	_run(0.05)


func _put(pid: String, cell: Vector2i) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(cell)


func _room(kind: String) -> Dictionary:
	for room in (_mod("world").map as DungeonMap).rooms:
		if room.kind == kind:
			return room
	return {}


## Vence na hora tudo que está vivo na sala, inclusive quem for chamado depois.
func _clear(pid: String, room: Dictionary) -> void:
	for turn in 3:
		for eid: String in room.enemies.duplicate():
			if _mod("combat").enemies[eid].state != _mod("combat").State.DEFEATED:
				_mod("combat").companion_hit(pid, eid, 1.0e6, "")
		_mod("combat").tick(0.0)
		for i in 150:
			if not room.enemies.any(func(id: String) -> bool:
				var e: Dictionary = _mod("combat").enemies[id]
				return e.state != _mod("combat").State.DEFEATED and e.attack in ["explosao","renascer","barra","fim"]):
				break
			_mod("combat").tick(0.05)


func _talk(pid: String, options: Array) -> Dictionary:
	_put(pid, VillageMap.NPC_CELLS.dona_zefinha + Vector2i.DOWN)
	var r := _send(pid, "quests.talk", {"npc": "dona_zefinha"})
	for option: int in options:
		r = _send(pid, "quests.choose", {"option": option})
		check(r.ok, "conversa recusada: %s" % r)
	return r


func test_dungeons_are_valid() -> void:
	for region: String in REGIONS:
		for s in 80:
			var where := "%s seed %d" % [region, s]
			var m := DungeonMap.generate(region, s) as DungeonMap
			check_eq(m.rooms.map(func(r: Dictionary) -> String: return r.kind), ["combate", "tesouro", "combate", "descanso", "chefe"], where)
			for i in 5:  # em fila: nenhuma porta pula uma sala
				check_eq(m.rooms[i].depth, i, where)
				check_eq(m.rooms[i].links.size(), 1 if i in [0, 4] else 2, where)
			var seen := m.reachable_from(m.spawn)
			for room in m.rooms:
				check(Rect2i(Vector2i.ONE, m.size - Vector2i(2, 2)).encloses(room.rect), where + ": sala fora do mapa")
				check(seen.has(room.rect.get_center()), where + ": sala isolada")
				check(not room.doors.is_empty(), where + ": sala sem passagem")
				for other in m.rooms:
					check(other == room or not other.rect.grow(1).intersects(room.rect), where + ": salas coladas")
			check(m.rooms[0].rect.has_point(m.spawn) and not m.rooms[0].rect.grow(-1).has_point(m.spawn), where + ": a luta começa sozinha")
			for cell: Vector2i in m.features.keys() + m.exits.values():
				check(m.is_free(cell), where + ": objeto na parede")
			check_eq((DungeonMap.generate(region, s) as DungeonMap).plaza, m.plaza, where)


## Com as passagens de uma sala fechadas, ninguém entra nem sai dela.
func test_closed_rooms_are_sealed() -> void:
	for s in 60:
		var m := DungeonMap.generate("ardor", s) as DungeonMap
		for room in m.rooms:
			if room.kind not in DungeonMap.FIGHTS:
				continue
			m.close_room(room)
			for cell: Vector2i in m.reachable_from(room.rect.get_center()):
				if not room.rect.has_point(cell):
					check(false, "seed %d: sala %s com buraco" % [s, room.kind])
					break
			for cell: Vector2i in room.doors:
				m.blocked.erase(cell)


func test_wild_leads_to_ruins_and_back() -> void:
	for region: String in REGIONS:
		for s in 40:
			var m := WildMap.generate(region, s) as WildMap
			var seen := m.reachable_from(m.spawn)
			check(seen.has(m.exits.masmorra), "%s seed %d: ruínas inalcançáveis" % [region, s])
			for distance: float in [2.0, 3.0]:
				var cell := m.beside_ruins(distance)
				var apart := cell.distance_to(m.exits.masmorra)
				check(seen.has(cell) and apart >= distance and apart < distance + 1.5, "%s seed %d: chegada bloqueada" % [region, s])
				check(not m.resources.has(cell), "%s seed %d: planta na chegada" % [region, s])
	var pid := _enter()
	_mod("world").travel_to("arredores")
	_put(pid, _mod("world").map.exits.masmorra)
	check_eq(_send(pid, "world.travel", {"to": "masmorra"}).get("error"), "no_difficulty")
	check(_send(pid, "world.expedition", {"id": "ruinas_antigas", "difficulty": "cerveja"}).ok, "não entrou")
	check(_mod("world").map is DungeonMap, "não é masmorra")
	check_eq(_mod("world").near_exit(pid), "", "nasceu em cima da saída")
	_put(pid, _mod("world").map.exits.arredores)
	check(_send(pid, "world.travel", {"to": "arredores"}).ok, "não saiu")
	check(VillageMap.cell_of(_mod("world").actor(pid).position).distance_to(_mod("world").map.exits.masmorra) < 4.0, "voltou longe das ruínas")
	_leave()


## Quem chega não apanha parado, e a saída ao lado não atende durante a luta.
func test_first_room_waits_and_holds_the_exit() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(1.0)
	var map: DungeonMap = _mod("world").map
	check(not map.rooms[0].closed, "a luta começou com o jogador parado")
	_put(pid, map.exits.arredores)
	check_eq(_mod("world").near_exit(pid), "arredores", "não deixa desistir antes da luta")
	_put(pid, map.spawn + Vector2i.UP)
	_mod("combat").tick(0.0)
	check(map.rooms[0].closed, "a primeira sala não fechou")
	_put(pid, map.exits.arredores)
	check_eq(_send(pid, "world.travel", {"to": "arredores"}).get("error"), "too_far", "saiu no meio da luta")
	_clear(pid, map.rooms[0])
	check_eq(_mod("world").near_exit(pid), "arredores", "a saída não voltou")
	check(not map.features.values().any(func(f: Dictionary) -> bool: return f.get("good", false)), "baú bom antes do chefe")
	_put(pid, _room("tesouro").rect.get_center())
	check_eq(_send(pid, "combat.use").changes.rarity, "comum", "o baú do meio saiu melhor que o do chefe")
	_put(pid, _room("chefe").rect.get_center() + Vector2i(3, 2))
	_mod("combat").tick(0.0)
	_clear(pid, _room("chefe"))
	var good: Array = map.features.keys().filter(func(c: Vector2i) -> bool: return map.features[c].get("good", false))
	check(good.size() == 1 and _room("chefe").rect.has_point(good[0]), "sem o baú do chefe")
	_put(pid, good[0] + Vector2i.DOWN)
	check(_send(pid, "combat.use").changes.rarity != "comum", "o baú do chefe veio comum")
	_leave()


func test_rooms_lock_fight_and_open() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(0.05)
	check(_mod("combat").enemies.is_empty(), "criaturas antes da hora")
	var second := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", second))
	_send(second, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	_mod("world").add_actor(second)
	_run(0.05)
	var room := _room("combate")
	_put(pid, room.rect.get_center())
	_mod("combat").tick(0.0)
	check(room.closed and room.enemies.size() >= 3, "sala não fechou")
	check(room.rect.has_point(VillageMap.cell_of(_mod("world").actor(second).position)), "aliado ficou preso do lado de fora")
	for eid: String in room.enemies:
		check(room.rect.has_point(VillageMap.cell_of(_mod("combat").enemies[eid].pos)), "criatura fora da sala")
	_clear(pid, room)
	check(room.cleared and not room.closed, "sala não abriu")
	check(_mod("world").map.reachable_from(_mod("world").map.spawn).has(room.rect.get_center()), "passagem continua fechada")
	_run(30.0)
	check(room.enemies.all(func(eid: String) -> bool: return _mod("combat").enemies[eid].state == _mod("combat").State.DEFEATED), "criatura renasceu")
	_leave()


func test_chest_and_fountain_work_once() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(0.05)
	check_eq(_send(pid, "combat.use").get("error"), "too_far")
	_put(pid, _room("tesouro").rect.get_center())
	var r := _send(pid, "combat.use")
	check(r.ok, "não abriu")
	_mod("alchemy").potions(pid)  # os dois de cada ingrediente do começo
	var amount := int(DataRegistry.get_def("balance", "bencaos").chest_amount[r.changes.rarity])
	var loot := _floor()
	check_eq(loot.size(), 5, "três ingredientes, uma bebida e uma arma")
	var guns := loot.filter(func(cell: Vector2i) -> bool: return _mod("world").map.features[cell].kind == "arma")
	check_eq(guns.size(), 1, "uma arma por baú")
	check_eq(_found(pid), 0, "a arma foi sozinha para a bolsa")
	for cell: Vector2i in loot:
		var f: Dictionary = _mod("world").map.features[cell]
		var drink: bool = f.kind == "item" and DataRegistry.has_def("seals", f.item)
		if f.kind == "item":
			check_eq(_mod("alchemy").count(pid, f.item), 0 if drink else 2, "foi sozinho para a bolsa")
		_put(pid, cell)
		check(_send(pid, "combat.use").ok, "não pegou " + str(f))
		if f.kind == "item":
			check_eq(_mod("alchemy").count(pid, f.item), 1 if drink else 2 + amount, f.item)
	check_eq(_found(pid), 1, "não pegou a arma")
	check_eq(_send(pid, "combat.use").get("error"), "too_far", "pegou ou abriu duas vezes")
	_mod("world").map.features[VillageMap.cell_of(_mod("world").actor(pid).position)] = {"kind": "fonte", "used": false}
	_mod("combat").player(pid).hp = 1.0
	check(_send(pid, "combat.use").ok, "fonte não funcionou")
	check_eq(int(_mod("combat").player(pid).hp), _mod("combat").player(pid).max_hp)
	_leave()


## Células com itens soltos no chão.
func _floor() -> Array:
	return _mod("world").map.features.keys().filter(func(cell: Vector2i) -> bool:
		return _mod("world").map.features[cell].has("taken") and _mod("world").map.features[cell].kind != DrinkFinds.KIND)


func _found(pid: String) -> int:
	return _mod("forge").weapons(pid).filter(func(w: Dictionary) -> bool: return w.origin == "achada").size()


func test_each_player_picks_their_own_share() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(0.05)
	_put(pid, _room("tesouro").rect.get_center())
	check(_send(pid, "combat.use").ok, "não abriu")
	var f: Dictionary = _mod("world").map.features[_floor()[0]]
	f.taken.append(pid)
	check(not _mod("world").is_available(f, pid), "ofereceu de novo")
	check(_mod("world").is_available(f, "ply_outro"), "tirou a parte do amigo")
	_leave()


func test_floor_loot_vanishes_but_the_bag_stays() -> void:
	for exit: String in ["masmorra", "arredores"]:
		var pid := _enter()
		_mod("world").travel_to("masmorra")
		_run(0.05)
		_put(pid, _room("tesouro").rect.get_center())
		_send(pid, "combat.use")
		_put(pid, _floor()[0])
		check(_send(pid, "combat.use").ok, "não pegou a arma")
		check_eq(_floor().size(), 5)
		_mod("world").travel_to(exit)
		_run(0.05)
		check_eq(_floor().size(), 0, "ficou no chão ao ir para " + exit)
		check_eq(_found(pid), 1, "sumiu da bolsa ao ir para " + exit)
		_leave()


func test_enemies_are_born_apart() -> void:
	var combat: GameModule = _mod("combat")
	for i in 6:
		var pid := _enter()
		_mod("world").travel_to("masmorra")
		_run(0.05)
		for room in (_mod("world").map as DungeonMap).rooms:
			if room.enemies.size() < 2 or room.kind == "chefe":
				continue
			for a: String in room.enemies:
				for b: String in room.enemies:
					if a < b:
						check(combat.enemies[a].pos.distance_to(combat.enemies[b].pos) >= 14.0, "nasceram juntos em " + room.kind)
		_leave()


func test_stacked_enemies_move_apart() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(0.05)
	var combat: GameModule = _mod("combat")
	combat.enemies.clear()
	var room := _room("tesouro")
	_put(pid, room.rect.position + Vector2i(1, 1))
	var at := VillageMap.center_of(room.rect.get_center() + Vector2i(1, 1))
	var a: Dictionary = combat.enemies[combat.spawn_enemy("obelisco", at, 1)]
	var b: Dictionary = combat.enemies[combat.spawn_enemy("obelisco", at, 1)]
	for i in 20:
		combat._spread_enemies(0.05)
	check(a.pos.distance_to(b.pos) > 8.0, "continuam juntos")
	_leave()


## Canto livre da sala mais longe de um ponto.
func _far_corner(room: Dictionary, from: Vector2) -> Vector2i:
	var last: Vector2i = room.rect.size - Vector2i(2, 2)
	var corners: Array = [Vector2i(1, 1), Vector2i(last.x, 1), Vector2i(1, last.y), last].map(func(c: Vector2i) -> Vector2i: return room.rect.position + c)
	corners = corners.filter(func(c: Vector2i) -> bool: return _mod("world").map.is_free(c))
	corners.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return VillageMap.center_of(a).distance_to(from) > VillageMap.center_of(b).distance_to(from))
	return corners[0]


func test_boss_attacks_and_gets_angry() -> void:
	var pid := _enter()
	_mod("world").travel_to("masmorra")
	_run(0.05)
	var room := _room("chefe")
	_put(pid, room.rect.position + Vector2i(1, 1))
	_mod("combat").tick(0.0)
	var boss: Dictionary = _mod("combat").enemies[room.enemies[0]]
	check_eq(boss.type, "obelisco")
	var combat := _mod("combat")
	var attacks := {}
	for i in 300:
		combat.player(pid).grace = 1.0
		combat.tick(0.05)
		attacks[boss.attack] = true
	for move in ["pulinho_gasoso","sacode_e_abre","gelo_e_limao","invocar","estourou"]:
		check(attacks.has(move), move)
	check(not boss.raged, "zangou com a vida cheia")
	combat.companion_hit(pid, boss.id, 1.0e6, "")
	check_eq(boss.attack, "explosao")
	check(BossBar.pick(combat, boss.pos).is_empty(), "barra durante falsa vitória")
	for i in 140:
		combat.player(pid).grace = 1.0
		combat.tick(0.05)
		attacks[boss.attack] = true
		if boss.attack == "renascer":
			combat.companion_hit(pid, boss.id, 1.0e6, "")
	check(not room.cleared and not _mod("world").map.exits.has("atalho"), "abriu na falsa vitória")
	check(boss.raged and attacks.has("renascer") and attacks.has("barra"), "não mudou de fase")
	check_eq(boss.hp, boss.max_hp)
	for i in 500:
		combat.player(pid).grace = 1.0
		combat.tick(0.05)
		attacks[boss.attack] = true
	for move in ["braco_de_chiclete","mao_de_pilao","derreter","ressurgir","abducao","open_bar","ultimo_gole","ressaca_cosmica","vulneravel"]:
		check(attacks.has(move), move)
	_clear(pid, room)
	check(room.cleared, "chefe não abriu a sala")
	check(_mod("world").map.exits.has("atalho"), "sem saída direta")
	_put(pid, _mod("world").map.exits.atalho)
	check(_send(pid, "world.travel", {"to": "atalho"}).ok, "atalho não funciona")
	check_eq(_mod("world").map.area, "arredores")
	_leave()


func test_quest_from_start_to_companion() -> void:
	var pid := _enter()
	var quests := _mod("quests")
	check("Zé Latinha" in quests.objective(pid), "sem objetivo inicial")
	check_eq(_send(pid, "companions.bond").get("error"), "quest_required")
	_talk(pid, [0, 2, 0, 0])  # comida, precisa de ajuda, aceitar, já volto
	check_eq(quests.current_step(pid, "ultimo_cuscuz").get("id"), "raizes")
	check("(2/3)" in quests.objective(pid) or "(0/3)" in quests.objective(pid), quests.objective(pid))
	check("arredores" in _talk(pid, []).changes.text, "deveria pedir as raízes")
	_mod("alchemy").potions(pid)
	_mod("alchemy").add_item(pid, "raiz_carmim", 2)
	_talk(pid, [0, 0])
	check_eq(quests.current_step(pid, "ultimo_cuscuz").get("id"), "chefe")
	check_eq(_mod("alchemy").count(pid, "raiz_carmim"), 1, "raízes não foram entregues")

	_mod("world").travel_to("masmorra")
	_run(0.05)
	var room := _room("chefe")
	_put(pid, room.rect.get_center() + Vector2i(3, 2))
	_mod("combat").tick(0.0)
	_clear(pid, room)
	check_eq(quests.current_step(pid, "ultimo_cuscuz").get("id"), "vinculo")
	_mod("companions").tick(0.05)
	check_eq(_mod("companions").active(pid), "", "vínculo sem conversa")

	# Quem sai antes encontra Brask perto da entrada.
	_mod("world").travel_to("arredores")
	_run(0.05)
	_put(pid, _mod("world").map.exits.vila)  # a chegada das ruínas já é ao lado de Brask
	check_eq(_send(pid, "companions.bond").get("error"), "too_far")
	_put(pid, (_mod("world").map as WildMap).beside_ruins(3.0))
	check(_send(pid, "companions.bond").ok, "não vinculou")
	check_eq(_mod("companions").active(pid), "brask")
	check_eq(_send(pid, "companions.bond").get("error"), "quest_required", "vinculou duas vezes")

	_mod("world").travel_to("vila")
	_run(0.05)
	var before := int(_mod("alchemy").count(pid, "flor_dourada"))
	_talk(pid, [0, 0])
	check(quests.is_done(pid, "ultimo_cuscuz"), "missão não terminou")
	check_eq(_mod("alchemy").count(pid, "flor_dourada"), before + 4)
	check_eq(_sheet(pid).journal.memories.size(), 1)
	check("Zé Latinha" in quests.objective(pid), "a missão terminada continua como objetivo")
	_talk(pid, [0])
	check_eq(_mod("alchemy").count(pid, "flor_dourada"), before + 4, "recompensa repetida")
	# Passa pelo save sem perder nada.
	_mod("character").load_sheet(JSON.parse_string(JSON.stringify(_sheet(pid))))
	check(quests.is_done(pid, "ultimo_cuscuz") and _mod("companions").active(pid) == "brask", "perdeu no save")
	_leave()


func test_boss_only_counts_on_the_right_step() -> void:
	var pid := _enter()
	_mod("world").travel_to("arredores")
	_run(0.05)
	var eid: String = _mod("combat").spawn_enemy("obelisco", _mod("world").actor(pid).position)
	_mod("combat").companion_hit(pid, eid, 1.0e6, "")
	check(_mod("quests").current_step(pid, "ultimo_cuscuz").is_empty(), "avançou sem aceitar")
	_leave()


func test_companion_follows_fights_and_learns() -> void:
	var pid := _enter()
	_mod("world").travel_to("arredores")
	_run(0.05)
	_mod("combat").enemies.clear()
	_sheet(pid).companions = {"active": "brask", "reserve": [], "sanctuary": [], "bonded": {"brask": {"instance_id": "cmn_0000000000000001", "level": 1, "xp": 0}}}
	_run(0.1)
	var start: Vector2 = _mod("world").actor(pid).position
	_mod("world").actor(pid).position = start + Vector2(-60, 0)
	_run(1.0)
	check(_mod("companions").followers[pid].pos.distance_to(_mod("world").actor(pid).position) < 24.0, "não seguiu")
	_mod("combat").player(pid).cooldown = 1000.0
	var eid: String = _mod("combat").spawn_enemy("lobo", _mod("world").actor(pid).position + Vector2(-50, 0))
	_mod("combat").enemies[eid].hp = 5
	_run(2.0)
	check_eq(_mod("combat").enemies[eid].state, _mod("combat").State.DEFEATED, "Brask não atacou")
	check(int(_sheet(pid).companions.bonded.brask.xp) > 0, "Brask não aprendeu")
	_leave()


func test_scene_plays_the_dungeon() -> void:
	var character := _mod("character")
	var save := _mod("save")
	var pid: String = GameSession.local_player_id
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	save.campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	check(scene._objective.text != "", "sem objetivo na tela")
	character.sheet(pid).journal["quests"] = {"ultimo_cuscuz": {"step": 1, "done": false}}
	_mod("world").travel_to("arredores")
	scene._process(0.016)
	_put(pid, _mod("world").map.exits.masmorra)
	scene.interact()
	check(scene.dialogue is ExpeditionPanel, "a entrada não abriu a escolha")
	scene._process(0.016)
	check_eq(_mod("world").map.area, "arredores", "entrou sem escolher")
	scene.dialogue.chosen.emit("ruinas_antigas")
	scene.dialogue.confirm()
	scene._process(0.016)
	check(_mod("world").map is DungeonMap, "não entrou nas ruínas")
	_put(pid, _room("tesouro").rect.get_center())
	scene.interact()
	check("Pegue" in scene._toast.text, "baú sem aviso: " + scene._toast.text)
	scene._process(0.016)
	var cell: Vector2i = _floor()[0]
	check(scene._features[cell].visible, "arma não aparece no chão")
	_put(pid, cell)
	check("Pegar" in scene._target().label, "não oferece a arma")
	scene.interact()
	scene._process(0.016)
	check(not scene._features[cell].visible, "arma pega continua no chão")
	var room := _room("chefe")
	_put(pid, room.rect.position + Vector2i(2, 4))
	scene._process(0.016)
	check(scene._gates[room.doors[0]].visible, "passagem fechada não aparece")
	for i in 80:
		_mod("combat").player(pid).hp = 1.0e6
		scene._process(0.05)
	_clear(pid, room)
	scene._process(0.016)
	scene._process(0.016)
	check(not scene._gates[room.doors[0]].visible, "passagem aberta continua na tela")
	check_eq(scene._portals.size(), 2, "saída nova não apareceu")
	_put(pid, room.rect.get_center())
	scene.interact()
	scene._process(0.016)
	check_eq(_mod("companions").active(pid), "brask", "Brask não veio")
	check(scene._follower_nodes.has(pid), "Brask não aparece")
	scene.free()
	character.unload_all()


## Baú, fonte e portal seguram o jogador, mas o botão alcança todos.
func test_objects_stop_the_player() -> void:
	var pid := _enter()
	var world := _mod("world")
	world.travel_to("arredores")
	world.travel_to("masmorra")
	var map: DungeonMap = world.map
	var spots: Array = map.features.keys().filter(func(c: Vector2i) -> bool: return world.SOLID_FEATURES.has(map.features[c].kind)) + map.exits.values()
	check(spots.size() >= 3, "faltou o que conferir")
	for cell: Vector2i in spots:
		var middle := VillageMap.center_of(cell)
		var a: Dictionary = world.actor(pid)
		a.position = middle + Vector2(0, 26)
		if not world._fits(a.position):
			continue
		for i in 30:
			world._move(a, Vector2(0, -3))
		check(a.position.y > middle.y, "atravessou %s" % cell)
		check(world.near_feature_cell(pid) == cell or world.near_exit(pid) != "", "botão longe de %s" % cell)
	_leave()


## "Estou preso" solta de dentro da parede, mas não tira de sala trancada, não
## serve a quem caiu e tem espera.
func test_unstick_frees_without_shortcuts() -> void:
	var pid := _enter()
	var world := _mod("world")
	check(_send(pid, "world.unstick").ok, "não soltou na vila")
	check(VillageMap.cell_of(world.actor(pid).position).distance_to(world.map.spawn) < 3.0, "na vila, longe da entrada")
	world.travel_to("masmorra")
	_run(0.05)
	world.actor(pid).unstick_at = 0
	var map: DungeonMap = world.map
	var room := _room("combate")
	map.close_room(room)
	var a: Dictionary = world.actor(pid)
	a.position = VillageMap.center_of(room.rect.get_center())
	check(_send(pid, "world.unstick").ok, "não soltou na sala trancada")
	check(room.rect.has_point(VillageMap.cell_of(a.position)) and world._fits(a.position), "saiu da sala trancada: %s" % a.position)
	check_eq(_send(pid, "world.unstick").get("error"), "cooldown")
	a.unstick_at = 0
	map.open_room(room)
	var wall := Vector2.INF
	for y in range(room.rect.position.y, room.rect.end.y):
		var cell := Vector2i(room.rect.position.x - 1, y)
		if not map.is_free(cell) and world._fits(VillageMap.center_of(cell + Vector2i.RIGHT)):  # o mapa é sorteado
			wall = VillageMap.center_of(cell)
	check(wall.is_finite(), "sala sem parede")
	a.position = wall
	check(_send(pid, "world.unstick").ok and world._fits(a.position), "continuou na parede")
	check(a.position.distance_to(wall) < 64.0, "foi longe demais: %s" % a.position.distance_to(wall))
	a.unstick_at = 0
	a.frozen = true
	check_eq(_send(pid, "world.unstick").get("error"), "down")
	a.frozen = false
	_leave()


## Um item do outro lado da parede fica perto em linha reta, mas não dá para pegar.
func test_items_behind_a_wall_are_out_of_reach() -> void:
	var map := VillageMap.new()
	map.size = Vector2i(20, 20)
	for y in 20:
		map.blocked[Vector2i(10, y)] = true
	check(not map.in_reach(Vector2i(9, 10), Vector2i(11, 10)), "pegou através da parede")
	check(map.in_reach(Vector2i(8, 10), Vector2i(9, 11)), "não alcançou o vizinho")
	check(map.in_reach(Vector2i(9, 10), Vector2i(10, 10)), "não alcançou o que está na parede")
	map.blocked.erase(Vector2i(10, 11))
	check(map.in_reach(Vector2i(9, 10), Vector2i(11, 10)), "a porta ao lado não valeu")
