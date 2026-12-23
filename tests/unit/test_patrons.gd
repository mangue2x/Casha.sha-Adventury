extends TestCase
## O salão do Bora Bora: a porta, os sete frequentadores, as conversas
## espontâneas e o que os outros jogadores recebem.

const HALL := "salao_bora"
const WILD := "salao_mata"
const STEP := 0.1

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem na porta do bar da vila.
func _customer() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_00000000000000b1", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": "crianca"})
	if _mod("world").map == null:
		_mod("world").enter_village(pid, "ardor", 99)
	else:
		_mod("world").add_actor(pid)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[BarSite.PLACE])
	_mod("patrons").clear()
	_mod("patrons").rng.seed = 5
	return pid


func _room(pid: String, room: String, at := Vector2(36, 124)) -> Dictionary:
	return _send(pid, "scenery.room", {"room": room, "x": at.x, "y": at.y, "facing": "up"})


func _enter(pid: String, at := Vector2(36, 124)) -> void:
	check(_room(pid, BarSite.PLACE).ok, "não entrou no bar")
	check(_room(pid, HALL, at).ok, "não entrou no salão")


func _finish() -> void:
	_mod("world").leave()
	_mod("scenery").clear()
	_mod("patrons").clear()
	_mod("quests")._talks.clear()
	_mod("character").unload_all()


func test_the_hall_opens_only_from_the_counter_of_the_home_village() -> void:
	var pid := _customer()
	check_eq(_room(pid, HALL).get("error", ""), "closed_door", "entrou sem passar pelo balcão")
	_enter(pid)
	check_eq(_mod("bora").refusal(pid, "ronaldo"), "too_far", "comprou de dentro do salão")
	check(_room(pid, BarSite.PLACE).ok, "não voltou ao balcão")
	check_eq(_mod("bora").refusal(pid, "ronaldo") in ["", "too_far"], true)
	var world := _mod("world")
	for stop: Array in [["ardor", "arredores"], ["igarasselva", "vila"]]:
		world.map = world._generate(stop[0], stop[1], 5)
		check(not _mod("scenery").linked(BarSite.PLACE, HALL), "salão aberto em %s, %s" % stop)
	_finish()


## Dá para chegar a pé perto de tudo que se usa no salão, e a porta não prende.
func test_everything_in_the_hall_can_be_reached() -> void:
	var scenery := _mod("scenery")
	var start: Vector2 = scenery.clamp_to_floor(HALL, Vector2(36, 124))
	check_eq(start, Vector2(36, 124), "a entrada cai em cima de um móvel")
	var seen := {Vector2i(start): true}
	var queue: Array[Vector2i] = [Vector2i(start)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
			var next := cell + step
			if not seen.has(next) and scenery.clamp_to_floor(HALL, Vector2(next)) == Vector2(next):
				seen[next] = true
				queue.append(next)
	for item: Dictionary in DataRegistry.get_def("rooms", HALL).items:
		var at: Vector2 = scenery.clamp_to_floor(HALL, Vector2(item.at[0], item.at[1]))
		var best := {}
		for cell: Vector2i in seen:
			if at.distance_to(Vector2(cell)) <= RoomPanel.REACH - 4.0:
				best = {"ok": true}
				break
		check(not best.is_empty(), "sem caminho até %s" % item.label)


## Dez minutos de salão: uma fala por vez, todo mundo volta para a cadeira,
## ninguém atravessa mesa e todas as animações aparecem.
func test_the_hall_lives_for_ten_minutes() -> void:
	var pid := _customer()
	_enter(pid, Vector2(200, 130))
	var patrons := _mod("patrons")
	var tables: Array = (DataRegistry.get_def("rooms", HALL).decor + DataRegistry.get_def("rooms", HALL).items).filter(func(d: Dictionary) -> bool:
		return d.has("solid") and not str(d.art).ends_with("cadeira.png")).map(func(d: Dictionary) -> Rect2:
		return Rect2(d.at[0] - d.solid[0] / 2.0, d.at[1] - d.solid[1], d.solid[0], d.solid[1]))
	var used := {}
	var spoke := {}
	var walkers := {}
	var bumped := {}
	for i in 6000:
		patrons.tick(STEP)
		var up := 0
		for npc: String in patrons.who:
			var w: Dictionary = patrons.who[npc]
			used[w.anim] = true
			up += int(not patrons.is_seated(npc))
			if w.anim == "caminhando":
				walkers[npc] = true
				if tables.any(func(t: Rect2) -> bool: return t.has_point(w.at)):
					bumped[npc] = w.at
		check(up <= 1, "dois passeando ao mesmo tempo")
		if not patrons.line.is_empty():
			spoke[patrons.line.npc] = true
	for anim: String in Patrons.ANIMS:
		check(used.has(anim), "animação que nunca aparece: " + anim)
	check_eq(spoke.size(), 7, "tem freguês mudo ou de outro salão")
	check(walkers.size() >= 5, "quase ninguém passeia: %s" % [walkers.keys()])
	check(bumped.is_empty(), "andou por cima da mesa: %s" % bumped)
	_finish()


func test_chats_all_play_before_one_repeats() -> void:
	var pid := _customer()
	_enter(pid)
	var patrons := _mod("patrons")
	patrons._bag = []
	patrons._last = ""
	var total: int = patrons.chats().size()
	check(total >= 11, "poucas conversas: %d" % total)
	var last := ""
	for round_number in 4:
		var seen := {}
		for i in total:
			var chat: Dictionary = patrons._next_chat()
			check(chat.id != last, "repetiu na sequência: " + last)
			last = chat.id
			seen[chat.id] = true
		check_eq(seen.size(), total, "repetiu antes da hora")
	_finish()


## A conversa do exemplo sai na ordem, com silêncio entre as falas.
func test_lines_come_one_at_a_time_with_pauses() -> void:
	var pid := _customer()
	_enter(pid)
	var patrons := _mod("patrons")
	patrons._begin(DataRegistry.get_def("patron_chats", "o_unico").lines)
	var heard: Array = []
	var quiet := 0
	for i in 400:
		patrons._chat_wait = 99.0
		patrons.tick(STEP)
		if patrons.line.is_empty():
			quiet += 1
		elif heard.is_empty() or heard[-1] != patrons.line.text:
			check(heard.is_empty() or quiet >= 5, "sem pausa antes de: " + patrons.line.text)
			heard.append(patrons.line.text)
			quiet = 0
	check_eq(heard, ["Ela disse que eu era o único...", "E tu acreditou?", "Acreditei, pô.", "Eita, menino besta da peste."])
	_finish()


func test_talking_to_a_patron() -> void:
	var pid := _customer()
	_enter(pid, Vector2(280, 130))
	var patrons := _mod("patrons")
	check_eq(_send(pid, "quests.talk", {"npc": "seu_ednaldo"}).get("error", ""), "too_far")
	_room(pid, HALL, Vector2(140, 124))
	patrons._begin(DataRegistry.get_def("patron_chats", "o_unico").lines)
	patrons.tick(STEP)
	var view := _send(pid, "quests.talk", {"npc": "seu_ednaldo"})
	check(view.ok and str(view.changes.text).begins_with("Minha muié me deixou, meu garçom..."), "não abriu a conversa")
	patrons.tick(STEP)
	check_eq(patrons.who.seu_ednaldo.anim, "chorando", "não reagiu à própria fala")
	check(patrons.line.is_empty(), "continuou falando com os outros")
	view = _send(pid, "quests.choose", {"option": 0})
	check(str(view.changes.text).contains("ela me deu foi gaia"), "resposta errada")
	check(_send(pid, "quests.leave").ok, "não saiu da conversa")
	check_eq(_mod("quests").mood_with("seu_ednaldo"), "", "ficou preso na conversa")
	view = _send(pid, "quests.talk", {"npc": "seu_ednaldo"})
	check(str(view.changes.text).contains("Eu perdi a fotografia"), "não pediu ajuda a quem já conhece")
	_finish()


## Toda conversa tem saída, todo nó é alcançado e cabe na caixa.
func test_every_dialogue_is_reachable() -> void:
	for def in DataRegistry.list_defs("patrons"):
		var npc := DataRegistry.get_def("npcs", def.id)
		var seen := {}
		var queue: Array = [npc.start, npc["return"]] + npc.get("after", {}).values()
		queue.append_array(npc.nodes.keys().filter(func(n: String) -> bool: return n.begins_with("missao_")))
		for quest: String in npc.get("after", {}):
			queue.append_array(DataRegistry.get_def("quests", quest).get("memories", {}).keys() \
				.map(func(e: String) -> String: return "%s_%s" % [npc.after[quest], e]).filter(func(n: String) -> bool: return npc.nodes.has(n)))
		var ends := false
		while not queue.is_empty():
			var node_id: String = queue.pop_back()
			if seen.has(node_id):
				continue
			seen[node_id] = true
			check(npc.nodes[node_id].options.size() <= 4, "%s/%s com respostas demais" % [npc.id, node_id])
			check(str(npc.nodes[node_id].text).length() <= 170, "%s/%s comprido demais" % [npc.id, node_id])
			for o: Dictionary in npc.nodes[node_id].options:
				ends = ends or o.goto == ""
				if o.goto != "":
					queue.append(o.goto)
				if o.has("else"):
					queue.append(o["else"])
		check(ends, "%s sem despedida" % npc.id)
		check_eq(seen.size(), npc.nodes.size(), "%s tem fala que ninguém ouve" % npc.id)


## Cada animação tem de 6 a 16 quadros desenhados, e eles se mexem.
func test_every_animation_is_drawn() -> void:
	for def in DataRegistry.list_defs("patrons"):
		var sheet := (load(Patrons.ART + def.id + ".png") as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		var row := 0
		for anim: String in Patrons.ANIMS:
			var count: int = Patrons.ANIMS[anim][0]
			check(count >= 6 and count <= 16, "%s com %d quadros" % [anim, count])
			var different := {}
			for i in count:
				var frame := sheet.get_region(Rect2i(i * 32, row * 32, 32, 32))
				check(not frame.is_invisible(), "%s/%s sem o quadro %d" % [def.id, anim, i])
				different[hash(frame.get_data())] = true
			check(different.size() >= 2, "%s/%s parado" % [def.id, anim])
			row += 1


## Dois no salão: o amigo recebe a mesma cena. Vazio, o salão descansa.
func test_friends_see_the_same_scene() -> void:
	var pid := _customer()
	var patrons := _mod("patrons")
	check_eq(patrons.net_state(), {}, "mandou o salão vazio")
	patrons.tick(30.0)
	check(patrons.line.is_empty(), "falou sem ninguém para ouvir")
	_enter(pid, Vector2(66, 114))
	patrons.tick(STEP)
	patrons.tick(STEP)
	check(patrons.line.get("npc", "") != "", "ninguém cumprimentou quem chegou")
	var sent: Dictionary = bytes_to_var(var_to_bytes(patrons.net_state()))
	patrons.clear()
	patrons.net_apply(sent)
	check_eq(patrons.net_state(), sent)
	_finish()


## Põe o personagem na porta do bar da trilha de Igarasselva.
func _wild_customer() -> String:
	var pid := _customer()
	var world := _mod("world")
	world.map = world._generate("igarasselva", "arredores", 5)
	world.actor(pid).position = VillageMap.center_of(world.map.places[BarSite.PLACE])
	return pid


## O salão da mata só abre lá, tem a turma dele e tudo ao alcance.
func test_the_jungle_hall_has_its_own_crowd() -> void:
	var pid := _wild_customer()
	var scenery := _mod("scenery")
	var patrons := _mod("patrons")
	check(not scenery.linked(BarSite.PLACE, HALL), "o salão das vilas abriu na mata")
	check(_room(pid, BarSite.PLACE).ok and _room(pid, WILD, Vector2(200, 130)).ok, "não entrou no salão da mata")
	var spoke := {}
	var tables: Array = scenery.solids(WILD)
	var chairs: Array = DataRegistry.get_def("rooms", WILD).decor.filter(func(d: Dictionary) -> bool: return str(d.art).ends_with("cadeira.png"))
	tables = tables.filter(func(t: Rect2) -> bool: return not chairs.any(func(c: Dictionary) -> bool: return t.has_point(Vector2(c.at[0], c.at[1] - 1))))
	for i in 6000:
		patrons.tick(STEP)
		if not patrons.line.is_empty():
			spoke[patrons.line.npc] = true
		for npc: String in patrons.crowd(WILD):
			if patrons.who[npc].anim == "caminhando":
				check(not tables.any(func(t: Rect2) -> bool: return t.has_point(patrons.who[npc].at)), "%s andou por cima da mesa" % npc)
	var names := spoke.keys()
	names.sort()
	check_eq(names, ["biu_canoeiro", "dona_iraci", "wellington"])
	check_eq(patrons.net_state().who.size(), 3, "mandou a turma do outro salão")
	for item: Dictionary in scenery.pieces(WILD):
		if item.kind == "fregues":
			_room(pid, WILD, patrons.place_of(item.npc) + Vector2(0, 12))
			check(_send(pid, "quests.talk", {"npc": item.npc}).ok, "não conversou com " + item.npc)
			_send(pid, "quests.leave")
	for item: Dictionary in scenery.pieces(WILD):
		var at := Vector2(item.at[0], item.at[1])
		check(at.distance_to(scenery.clamp_to_floor(WILD, at)) <= RoomPanel.REACH - 4.0, "longe demais: " + item.label)
	_finish()


## Cada vila natal vê a sua janela e conta a sua história; a mata, nenhuma delas.
func test_each_home_village_has_its_own_view() -> void:
	_customer()
	var world := _mod("world")
	var seen := {}
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		world.map = world._generate(region, "vila", 5)
		var art: Array = _mod("scenery").decor(HALL).filter(func(d: Dictionary) -> bool: return d.has("region"))
		check_eq(art.size(), 3, region)
		check(art.all(func(d: Dictionary) -> bool: return str(d.art).contains(region)), "enfeite trocado em " + region)
		var windows: Array = _mod("scenery").pieces(HALL).filter(func(i: Dictionary) -> bool: return i.label == "Janela")
		check_eq(windows.size(), 1, "janelas em " + region)
		seen[windows[0].lines[1]] = true
		var local: Array = _mod("patrons").chats().filter(func(c: String) -> bool: return DataRegistry.get_def("patron_chats", c).has("region"))
		check_eq(local.size(), 1, "conversas de " + region)
	check_eq(seen.size(), 3)
	_finish()


## Põe o relógio nesta hora do primeiro dia que faz este clima na região atual.
func _set_sky(hour: float, weather := "sol") -> void:
	var sky := _mod("sky")
	var world_seed := int(_mod("save").campaign.get("seed", 0))
	for day in range(1, 400):
		var minutes := day * 1440.0 + hour * 60.0
		if sky.weather_at(world_seed, _mod("world").map.region_id, int(minutes / float(sky.rules().block))) == weather:
			sky._book()["minutes"] = minutes
			break
	check_eq(sky.weather(), weather)


func _reset_sky() -> void:
	_mod("sky")._book().erase("minutes")


func _live(seconds: float) -> void:
	for i in int(seconds / STEP):
		_mod("patrons").tick(STEP)


## De madrugada, os dois salões ficam só com quem não tem para quem voltar.
func test_few_stay_after_eleven() -> void:
	var pid := _customer()
	var patrons := _mod("patrons")
	_set_sky(2.0)
	_enter(pid, Vector2(200, 126))
	patrons.tick(STEP)
	var left: Array = patrons.present(HALL)
	left.sort()
	check_eq(left, ["betinho", "seu_ednaldo", "valdir"])
	check_eq(patrons.net_state().who.size(), 3, "mandou quem já foi para casa")
	check(not _mod("scenery").beside(pid, "gilvan"), "dá para falar com quem não está")
	for chat_id: String in patrons.chats():
		for said: Array in DataRegistry.get_def("patron_chats", chat_id).lines:
			check(said[0] in left, "%s chama quem foi embora" % chat_id)
	check("hora_da_verdade" in patrons.chats(), "sem conversa de madrugada")
	var songs := BarMusic.songs()
	check(songs.size() == 3 and "coracao_parcelado" not in songs, "música animada de madrugada")
	_live(120.0)
	check_eq(patrons.present(HALL).size(), 3, "alguém voltou antes da hora")
	_reset_sky()
	_finish()
	check_eq(BarMusic.songs().size(), 5)


## Com gente no salão, cada um se despede, sai pela porta e volta de manhã.
func test_they_say_goodbye_and_come_back() -> void:
	var pid := _customer()
	var patrons := _mod("patrons")
	_set_sky(22.0)
	_enter(pid, Vector2(200, 126))
	_live(5.0)
	check_eq(patrons.present(HALL).size(), 7)
	_set_sky(23.5)
	var byes := {}
	var up := 0
	for i in 2400:
		patrons.tick(STEP)
		if not patrons.line.is_empty():
			byes[patrons.line.text] = true
		up = maxi(up, patrons.present(HALL).filter(func(npc: String) -> bool: return not patrons.is_seated(npc)).size())
	check_eq(patrons.present(HALL).size(), 3, "ainda tem gente demais")
	check_eq(up, 1, "saíram todos de uma vez")
	for npc: String in ["jailson", "robson", "dona_creuza", "gilvan"]:
		check(byes.has(DataRegistry.get_def("patrons", npc).bye), npc + " saiu sem se despedir")
	_set_sky(6.0)
	_live(120.0)
	check_eq(patrons.present(HALL).size(), 7, "não voltaram de manhã")
	for npc: String in patrons.who:
		check(patrons.is_seated(npc) or patrons.who[npc].at.distance_to(patrons.seat_of(npc)) > 1.0, npc + " parado fora da cadeira")
	_reset_sky()
	_finish()


## Quem espera notícia de uma missão não vai dormir.
func test_a_giver_waits_for_news() -> void:
	var pid := _customer()
	var patrons := _mod("patrons")
	_mod("quests")._quests_of(pid)["gaia_interdimensional"] = {"step": 0, "count": {}, "done": false}
	_set_sky(2.0)
	_enter(pid)
	patrons.tick(STEP)
	check("jailson" in patrons.present(HALL), "Jailson foi dormir com a missão em aberto")
	check("gilvan" not in patrons.present(HALL), "Gilvan ficou sem ter motivo")
	_reset_sky()
	_finish()


## Quem já foi para casa some também na tela do amigo.
func test_friends_see_who_left() -> void:
	var pid := _customer()
	var patrons := _mod("patrons")
	_set_sky(2.0)
	_enter(pid)
	patrons.tick(STEP)
	var sent: Dictionary = bytes_to_var(var_to_bytes(patrons.net_state()))
	patrons.clear()
	check_eq(patrons.present(HALL).size(), 7)
	patrons.net_apply(sent)
	check_eq(patrons.present(HALL).size(), 3)
	_reset_sky()
	_finish()


func test_rain_gives_them_a_subject() -> void:
	var pid := _wild_customer()
	var patrons := _mod("patrons")
	_set_sky(13.0)
	_room(pid, BarSite.PLACE)
	_room(pid, WILD, Vector2(200, 126))
	patrons.tick(STEP)
	check("rio_subindo" not in patrons.chats(), "falou de chuva com sol")
	_set_sky(13.0, "chuva")
	patrons.tick(STEP)
	check("rio_subindo" in patrons.chats(), "ninguém comentou a chuva")
	check("sereno_do_rio" not in patrons.chats(), "conversa de madrugada à tarde")
	_reset_sky()
	_finish()
