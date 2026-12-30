extends TestCase
## Módulo 07: a abertura de Nova aventura. Aqui, as regras do que fica guardado; o
## caminho inteiro, com as cenas, está em tests/prologo.tscn.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _story() -> GameModule:
	return _mod("prologue")


func _send(type: String, payload := {}) -> Dictionary:
	return GameSession.submit_intent(type, payload)


## Uma ficha nova, com o ritual feito e a abertura começada.
func _begin() -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send("character.perform_ritual", {"name": "Zefa", "look": LOOK, "ceremony": true}).ok, "ritual")
	check(_send("prologue.begin").ok, "a abertura não começou")
	return pid


func _end() -> void:
	_mod("world").leave()
	_mod("combat").tick(0.0)
	_mod("character").unload_all()


func test_sheet_without_the_key_skips_the_opening() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check_eq(_story().step(pid), "done", "save antigo não pode cair na abertura")
	check(not _story().active(pid) and not _story().before_village(pid), "ainda na abertura")
	_mod("character").sheet(pid).journal["prologue"] = {"step": "passo_que_nao_existe"}
	check_eq(_story().step(pid), "done", "passo desconhecido vale como terminado")
	_end()


func test_begins_once_and_only_alone() -> void:
	var pid := _begin()
	check_eq(_story().step(pid), "quarto")
	check_eq(_send("prologue.begin").error, "not_new")
	_mod("character").sheet(pid).journal.erase("prologue")
	GameSession.set_mode(GameSession.Mode.HOST)
	check_eq(_send("prologue.begin").error, "solo_only")
	GameSession.set_mode(GameSession.Mode.SOLO)
	_end()


func test_three_replies_lead_to_the_same_step() -> void:
	for option in 3:
		var pid := _begin()
		check_eq(_send("prologue.advance", {"to": "rua"}).error, "no_reply")
		check(_send("prologue.reply", {"option": option}).ok, "resposta %d" % option)
		check_eq(_send("prologue.reply", {"option": (option + 1) % 3}).error, "already_replied")
		check_eq(int(_story().state(pid).reply), option)
		check(_send("prologue.advance", {"to": "rua"}).ok, "rua")
		_end()
	_begin()
	for wrong: Variant in [-1, 3, "0", null]:
		check_eq(_send("prologue.reply", {"option": wrong}).get("error"), "bad_option", str(wrong))
	_end()


func test_steps_go_one_at_a_time() -> void:
	var pid := _begin()
	_send("prologue.reply", {"option": 0})
	for wrong: String in ["quarto", "roda", "bar", "casa", "done", ""]:
		check_eq(_send("prologue.advance", {"to": wrong}).get("error"), "bad_step", wrong)
	for to: String in ["rua", "roda", "bar"]:
		check(_send("prologue.advance", {"to": to}).ok, to)
	check_eq(_send("prologue.advance", {"to": "casa"}).get("error"), "bad_step")
	check_eq(_story().step(pid), "bar")
	_end()


func test_four_blackouts_count_once_and_ask_for_two_people() -> void:
	for round in 20:
		var pid := _begin()
		check_eq(_send("prologue.blackout", {"n": 1}).error, "bad_step")
		_story().state(pid).step = "bar"
		check_eq(_send("prologue.blackout", {"n": 1}).changes.friend, PrologueModule.POOL_FRIEND)
		check_eq(_send("prologue.blackout", {"n": 1}).error, "already_counted")
		for wrong: Variant in [null, "heitor", [], ["heitor"], ["heitor", "heitor"], ["heitor", "ninguem"], ["heitor", 3], ["heitor", "ze", "diego"]]:
			check_eq(_send("prologue.blackout", {"n": 2, "met": wrong}).get("error"), "bad_friend", str(wrong))
		var met := [PrologueModule.POOL_FRIEND, "heitor"]
		for n: int in [2, 3]:
			var r := _send("prologue.blackout", {"n": n, "met": met})
			check(r.ok and r.changes.friend not in met, "repetiu %s" % [met])
			met = [r.changes.friend, met[0]]
			check_eq(_story().step(pid), "bar")
		check(_send("prologue.blackout", {"n": 4, "met": met}).ok, "quarto apagão")
		check_eq(_story().step(pid), "casa")
		check_eq(_send("prologue.blackout", {"n": 5, "met": met}).error, "bad_step")
		_end()


func test_class_is_required_to_finish() -> void:
	var pid := _begin()
	check_eq(_send("prologue.finish").error, "bad_step")
	check(_send("prologue.skip").ok, "pular")
	check_eq(_story().step(pid), "casa")
	check_eq(_send("prologue.skip").error, "bad_step")
	check(_send("prologue.wake").ok and _story().state(pid).woke, "acordou")
	_mod("world").enter_village(pid, "ludegreens", 7)
	_mod("combat").tick(0.0)
	check_eq(_send("prologue.finish").error, "no_class")
	check_eq(_send("combat.set_class", {"id": ""}).get("error"), "class_required", "a abertura não aceita ficar sem classe")
	check(_send("combat.set_class", {"id": "mago"}).ok, "mago")
	check(_send("prologue.finish").ok, "terminar")
	check(not _story().active(pid), "continua na abertura")
	check_eq(_mod("combat").classes.current(pid), "mago")
	_end()


## A casa onde se acorda existe na vila de toda origem.
func test_every_origin_has_the_house() -> void:
	for region in DataRegistry.list_defs("regions"):
		if region.is_origin:
			_begin()
			_mod("world").enter_village(GameSession.local_player_id, region.id, 11)
			check(_mod("world").map.places.has("casa_zefinha"), "sem a casa em " + str(region.id))
			_end()


func test_places_have_room_for_everyone() -> void:
	for id: String in ["quarto", "sala", "rua", "estacionamento", "bar"]:
		var area := PrologueModule.def("lugar_" + id)
		check(ResourceLoader.exists(area.art), area.art)
		var floor_rect := Rect2(area.floor[0], area.floor[1], area.floor[2], area.floor[3])
		check(floor_rect.has_point(Vector2(area.start[0], area.start[1])), "começo fora do chão em " + id)
		for item: Dictionary in area.pieces:
			check(item.art == "" or ResourceLoader.exists(item.art), str(item.art))
			if item.has("picture"):
				check(ResourceLoader.exists(item.picture), str(item.picture))
	var talks := PrologueModule.def("amigos")
	check_eq(talks.wake_lines.size(), PrologueModule.LAST_BLACKOUT - 2, "uma fala por despertar intermediário")
	for f: Array in PrologueModule.def("lugar_bar").friends:
		check(talks.lines.get(f[0], []).size() >= 2, "faltam falas antes do apagão: " + str(f[0]))
		check(not talks.after_blackout.get(f[0], []).is_empty(), "sem fala após o apagão: " + str(f[0]))
	check(_story().self_test().is_empty(), str(_story().self_test()))


## Quem sai de casa não fica em cima da porta: a cabeça passa abaixo da soleira.
func test_nobody_stands_on_the_front_door() -> void:
	var sala := PrologueModule.def("lugar_sala")
	check(sala.floor[1] + sala.floor[3] <= 123, "na sala, os pés passam do alto da porta")
	var rua := PrologueModule.def("lugar_rua")
	check(rua.floor[1] - 14 >= 88, "na rua, a cabeça cobre a porta")
	check(rua.start[1] - 14 >= 88, "começa em cima da porta")


func test_brawl_is_closed_and_worth_nothing_outside() -> void:
	var pid := _begin()
	_story().state(pid).step = "roda"
	var world := _mod("world")
	var combat := _mod("combat")
	world.enter_village(pid, "ludegreens", 7)
	combat.tick(0.0)
	var before: Dictionary = _mod("character").sheet(pid).duplicate(true)
	check_eq(combat.training.open_story(pid, PrologueModule.RIVAL, Rect2i(13, 11, 7, 4)), "")
	combat.tick(0.0)
	check_eq(combat.enemies.size(), 1, "um oponente só")
	check_eq(combat.enemies.values()[0].def.element, "", "a afinidade mudaria a duração da briga")
	var corner := BrawlView.CORNER
	var area := Rect2(Vector2(13, 11) * VillageMap.TILE, Vector2(7, 4) * VillageMap.TILE)
	var roda := PrologueModule.def("roda")
	var ring: Array = roda.crowd.map(func(f: Array) -> Vector2: return corner + Vector2(f[1], f[2])) \
		+ roda.strangers.map(func(f: Array) -> Vector2: return corner + Vector2(f[0], f[1]))
	for spot: Vector2 in ring:
		check(not area.has_point(spot), "gente no meio da briga em %s" % spot)
		check(area.grow(28).has_point(spot), "longe da roda em %s" % spot)
	var foe: Dictionary = combat.enemies.values()[0]
	for i in 400:
		if combat.training.beaten:
			break
		world.actor(pid).position = foe.pos + Vector2(-12, 0)
		world.actor(pid).facing = "right"
		_send("combat.attack", {"hold": true})
		combat.tick(0.1)
	check(combat.training.beaten, "o mendigo não cai")
	combat.tick(3.0)
	check(combat.enemies.is_empty() or combat.training.beaten, "o oponente voltou")
	world.travel_to("vila")
	combat.tick(0.0)
	check_eq(_mod("character").sheet(pid).progression, before.progression, "a briga valeu fora")
	check(not combat.training.story, "a briga continua aberta")
	_end()
