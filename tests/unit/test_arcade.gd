extends TestCase
## Módulo 08: arcade. Um robô joga cada minijogo para provar que o ouro é possível.

const DT := 1.0 / 60.0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter() -> String:
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"})
	_mod("transport").trip = {}
	_mod("world").enter_village(pid, "ardor", 99)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.arcade)
	return pid


func _coins(pid: String) -> int:
	return int(_mod("character").sheet(pid).progression.get("coins", 0))


## Joga e entrega, como se o tempo da partida tivesse passado.
func _finish(pid: String, game: String, score: Variant) -> Dictionary:
	GameSession.submit_intent("arcade.start", {"game": game})
	_mod("arcade").runs[pid].at -= 100000
	return GameSession.submit_intent("arcade.finish", {"score": score})


func _tap_key(g: ArcadeGame, key: String) -> void:
	g.press(key)
	g.release(key)


func _bot(g: ArcadeGame, frame: int) -> void:
	match str(g.def.id):
		"pescaria":
			if g.depth <= 0.0:
				for f in g.fishes:
					var down: float = (f.y - g.TOP) / 190.0
					if absf(f.x + f.speed * down - g.boat) < 6.0:
						g.press("action")
						break
		"aratus":
			if frame % 6 == 0:
				_tap_key(g, "left" if g.last != "left" else "right")
		"memoria":
			if frame % 40 == 0 and g._hide <= 0.0:
				for i in g.cards.size():
					if not g.open.has(i) and (g.turned.is_empty() or g.cards[i] == g.cards[g.turned[0]]):
						g.flip(i)
						break
		"alvo":
			if frame % 24 == 0:
				for t in g.targets:
					if t.kind != "amigo":
						g.tap(t.at + Vector2(12, 0))
						break
		"labirinto":
			if frame % 12 == 0:
				_maze_step(g)
		"reflexos":
			if g.lit != "" and g._since > 0.35:
				_tap_key(g, g.lit)
		"ritmo":
			for n in g.notes:
				if n.hit == "" and g.time >= n.at:
					_tap_key(g, g.LANES[n.lane])
		"obstaculos":
			for t in g.things:
				if t.state == "" and t.x - g.ME > 0.0 and t.x - g.ME < 45.0:
					if t.high:
						g.press("down")
						g.release("down")
					elif g.height <= 0.0:
						_tap_key(g, "up")


## Um passo do caminho mais curto até a fruta que falta, ou até a saída.
func _maze_step(g: ArcadeGame) -> void:
	var goal: Vector2i = g.fruits.keys()[0] if not g.fruits.is_empty() else g.exit
	var from := {goal: goal}
	var queue: Array[Vector2i] = [goal]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		for d: Vector2i in ArcadeGame.DIRS.values():
			if g.open.has(at + d) and not from.has(at + d):
				from[at + d] = at
				queue.append(at + d)
	_tap_key(g, ArcadeGame.DIRS.find_key(from[g.me] - g.me))


func _play(id: String, seed_value: int, bot: bool) -> ArcadeGame:
	var g := ArcadeGame.create(id, seed_value)
	var frame := 0
	while not g.done and frame < 60 * 120:
		if bot:
			_bot(g, frame)
		g.advance(DT)
		frame += 1
	return g


func test_every_game_can_reach_gold() -> void:
	check(_mod("arcade").self_test().is_empty(), str(_mod("arcade").self_test()))
	for def in DataRegistry.list_defs("arcade_games"):
		for s in [1, 2, 3]:
			var g := _play(def.id, s, true)
			print("      %s semente %d: %d pontos em %.0f s (ouro %d)" % [def.id, s, g.score, g.time, def.medals[2]])
			check(g.done, "não acabou: %s" % def.id)
			check(g.score >= int(def.medals[2]), "ouro fora de alcance em %s: %d" % [def.id, g.score])
			check(g.score <= int(def.max) and g.time >= float(def.min_s), "o host recusaria %s" % def.id)


func test_standing_still_earns_nothing() -> void:
	for def in DataRegistry.list_defs("arcade_games"):
		var g := _play(def.id, 5, false)
		check(g.done, "não acabou: %s" % def.id)
		check_eq(_mod("arcade").medal_for(def.id, g.score), 0, def.id)


func test_medals_pay_once_and_nothing_is_ever_lost() -> void:
	var pid := _enter()
	var start := _coins(pid)
	var r := _finish(pid, "alvo", 0)
	check(r.ok, str(r))
	check_eq(_coins(pid), start)
	r = _finish(pid, "alvo", 250)
	check_eq(r.changes.medal, 2)
	check_eq(r.changes.coins, 30)
	check_eq(_coins(pid), start + 30)
	r = _finish(pid, "alvo", 250)
	check_eq(r.changes.coins, 0)
	r = _finish(pid, "alvo", 400)
	check_eq(r.changes.coins, 40)
	r = _finish(pid, "alvo", 3)
	check(not r.changes.record, "ponto menor virou recorde")
	check_eq(_mod("arcade").record(pid, "alvo"), 400)
	check_eq(_mod("arcade").medal(pid, "alvo"), 3)
	check_eq(_coins(pid), start + 70)


func test_host_refuses_impossible_results() -> void:
	var pid := _enter()
	check(not GameSession.submit_intent("arcade.finish", {"score": 10}).ok, "sem partida")
	GameSession.submit_intent("arcade.start", {"game": "alvo"})
	check(not GameSession.submit_intent("arcade.finish", {"score": 400}).ok, "rápido demais")
	for bad: Variant in [-1, 99999, "400", null, NAN, INF]:
		check(not _finish(pid, "alvo", bad).ok, "aceitou %s" % str(bad))
	check(not GameSession.submit_intent("arcade.start", {"game": "roleta"}).ok, "jogo que não existe")
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.casa_sul)
	check(not GameSession.submit_intent("arcade.start", {"game": "alvo"}).ok, "longe do arcade")


func test_prizes_titles_and_decor() -> void:
	var pid := _enter()
	var arcade := _mod("arcade")
	var defs := DataRegistry.list_defs("arcade_prizes")
	var title: String = defs.filter(func(p: Dictionary) -> bool: return p.kind == "titulo")[0].id
	check(not GameSession.submit_intent("arcade.title", {"id": title}).ok, "título sem conquista")
	check(not GameSession.submit_intent("arcade.title", {"id": 7}).ok, "título que não é texto")
	for def in DataRegistry.list_defs("arcade_games"):
		check(_finish(pid, def.id, int(def.medals[2])).ok, def.id)
	_mod("character").sheet(pid)["secrets"] = DataRegistry.list_defs("spots").filter(func(s: Dictionary) -> bool: return s.kind == "segredo").map(func(s: Dictionary) -> String: return s.id)
	for quest: String in defs.filter(func(p: Dictionary) -> bool: return p.need.has("quest")).map(func(p: Dictionary) -> String: return p.need.quest):
		_mod("quests")._quests_of(pid)[quest] = {"step": 9, "done": true}
	for p in defs:
		check(arcade.has_prize(pid, p.id), "conquista impossível: %s" % p.id)
	check(GameSession.submit_intent("arcade.title", {"id": title}).ok, "título")
	check_eq(arcade.title_of(pid), DataRegistry.get_def("arcade_prizes", title).name)
	check(GameSession.submit_intent("arcade.title", {"id": ""}).ok, "tirar título")
	check_eq(arcade.title_of(pid), "")
	var shown: int = arcade.decor(pid).size()
	check(shown > 0, "sem decoração")
	GameSession.submit_intent("arcade.decor", {"id": arcade.decor(pid)[0].id})
	check_eq(arcade.decor(pid).size(), shown - 1)


func test_old_sheet_without_arcade_still_works() -> void:
	var pid := _enter()
	_mod("character").sheet(pid).erase("arcade")
	_mod("character").sheet(pid).erase("secrets")
	check_eq(_mod("arcade").title_of(pid), "")
	check_eq(_mod("arcade").prizes(pid).size(), 0)
	check(_finish(pid, "memoria", 130).ok, "ficha antiga")
