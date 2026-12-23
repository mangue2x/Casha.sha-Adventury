extends TestCase
## Módulo 04: a Igreja dos Mariapolus, os sacerdotes, a lagoa e a cripta.

const CHURCH := "igreja_mariapolus"
const CRYPT := "cripta_igreja"
const FRIEND := "plr_00000000000000ab"


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _enter(lineage := "taroba") -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := GameSession.local_player_id
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("transport").trip = {}
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	_mod("scenery").clear()
	_mod("world").enter_village(pid, "igarasselva", 7)
	_mod("world")._loading.clear()
	_to_door(pid)
	return pid


func _to_door(pid: String) -> void:
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places[CHURCH])


func _room(id: String, at := Vector2.INF) -> Dictionary:
	var start: Array = DataRegistry.get_def("rooms", id).get("start", [0, 0])
	var spot := Vector2(start[0], start[1]) if at == Vector2.INF else at
	return GameSession.submit_intent("scenery.room", {"room": id, "x": spot.x, "y": spot.y, "facing": "down"})


func _talk(npc: String) -> Dictionary:
	return GameSession.submit_intent("quests.talk", {"npc": npc})


func _to_lagoon(pid: String) -> void:
	_mod("world").actor(pid).position = _mod("scenery").base_of(DataRegistry.get_def("spots", "flor_da_lagoa"))


func test_door_opens_in_front_of_the_church() -> void:
	var pid := _enter()
	var map: VillageMap = _mod("world").map
	check(map.reachable_from(map.spawn).has(map.places[CHURCH]), "porta fora de alcance")
	check_eq(_mod("world").near_place(pid), CHURCH)
	# Atrás da fachada não se anda: ninguém fica escondido por ela.
	var front: Dictionary = (map as IslandMap).pieces.filter(func(p: Dictionary) -> bool: return p.art == "igreja")[0]
	var size := (load("res://assets/tilesets/igarasselva/igreja.png") as Texture2D).get_size()
	for cell: Vector2i in map.reachable_from(map.spawn):
		var foot := VillageMap.center_of(cell)
		check(not Rect2(front.position + Vector2(44, 20), size - Vector2(88, 36)).has_point(foot), "alguém cabe atrás da fachada em %s" % cell)


func test_four_rooms_and_the_way_back() -> void:
	var pid := _enter()
	check(_room(CHURCH).ok, "nave")
	for id: String in ["arquivo_igreja", "enfermaria_igreja"]:
		check(_room(id).ok and _room(CHURCH).ok, id)
	check_eq(_room(CRYPT).error, "locked_door")
	check_eq(_mod("scenery").inside[pid].room, CHURCH)
	_mod("bell").discover(pid, "pulsos")
	check(_room(CRYPT).ok and _room(CHURCH).ok, "cripta depois da lagoa")
	check(_room("").ok and not _mod("scenery").inside.has(pid), "sair")


func test_lagoon_counts_once_and_only_up_close() -> void:
	var pid := _enter()
	check_eq(GameSession.submit_intent("bell.watch").error, "too_far")
	check(not _mod("bell").found(pid, "pulsos"), "contou de longe")
	_to_lagoon(pid)
	check(GameSession.submit_intent("bell.watch").changes.fresh, "primeira vez")
	check(not GameSession.submit_intent("bell.watch").changes.fresh, "rever não conta de novo")
	check_eq(_mod("character").sheet(pid).bell.found, ["pulsos"])


func test_a_friend_opens_the_crypt_for_both() -> void:
	var pid := _enter()
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", FRIEND))
	_mod("character").sheet(FRIEND)["bell"] = {"found": ["pulsos"]}
	check(not _mod("bell").is_open(pid, CRYPT), "abriu sem ninguém")
	_mod("scenery").inside[FRIEND] = {"room": CHURCH, "at": Vector2(150, 120), "facing": "down", "lying": false, "game": ""}
	check(_mod("bell").is_open(pid, CRYPT), "o amigo já viu a lagoa")
	_room(CHURCH)
	check(_room(CRYPT).ok, "entrar junto")
	_mod("scenery").inside.erase(FRIEND)  # o amigo caiu: quem está lá embaixo continua podendo andar e sair
	check(_room(CRYPT, Vector2(100, 110)).ok and _room(CHURCH).ok, "ficou preso na cripta")


func test_priests_only_answer_in_their_room() -> void:
	var pid := _enter()
	check_eq(_talk("padre_amaro").error, "too_far")
	_room(CHURCH, Vector2(184, 104))
	check(_talk("padre_amaro").changes.text.begins_with("O sino tocou duas vezes de madrugada."), "fala do padre")
	check_eq(_talk("irma_luzia").error, "too_far")
	_room("enfermaria_igreja", Vector2(182, 106))
	check(_talk("irma_luzia").changes.text.ends_with("dizendo que a água tava escrevendo."), "fala da irmã")
	_room(CHURCH)
	_room("arquivo_igreja", Vector2(198, 104))
	check_eq(_talk("irmao_bento").changes.text, "Olhe de novo. No papel é um zero. Na água, vira um olho.")
	# Cada um mora num lugar só.
	var homes := {}
	for room in DataRegistry.list_defs("rooms"):
		for item: Dictionary in room.items:
			if item.has("talk"):
				if item.npc == "davi":
					continue  # muda de lugar na missão: ver test_sino.gd
				check(not homes.has(item.npc) and not _mod("world").map.npcs.has(item.npc), "%s em dois lugares" % item.npc)
				homes[item.npc] = room.id


func test_family_is_the_lineage_not_a_borrowed_passive() -> void:
	var pid := _enter("mariapolus")
	_room(CHURCH, Vector2(184, 104))
	check(_talk("padre_amaro").changes.text.contains("sangue dos Mariapolus"), "saudação da família")
	# Personalizável que herdou a linhagem no Ritual: poder e passiva de outro, mesma família.
	_mod("character").sheet(pid).identity["passive"] = DataRegistry.get_def("lineages", "taroba").passive
	check(_talk("padre_amaro").changes.text.contains("sangue dos Mariapolus"), "linhagem herdada")
	pid = _enter("taroba")
	_mod("character").sheet(pid).identity["passive"] = DataRegistry.get_def("lineages", "mariapolus").passive
	_room(CHURCH, Vector2(184, 104))
	check(not _talk("padre_amaro").changes.text.contains("sangue dos Mariapolus"), "passiva emprestada não é família")


## Quem é da família e adia a conversa ainda recebe a missão na volta.
func test_family_can_put_the_quest_off() -> void:
	var pid := _enter("mariapolus")
	_room(CHURCH)
	_room("enfermaria_igreja")
	for p: Dictionary in _mod("scenery").pieces("enfermaria_igreja", pid):
		if p.get("npc", "") == "irma_luzia":
			_room("enfermaria_igreja", Vector2(p.at[0], p.at[1] + 6))
	var first: Dictionary = _talk("irma_luzia").changes
	check(first.text.begins_with("Uma pessoa Mariapolus"), "saudação da família")
	check(GameSession.submit_intent("quests.choose", {"option": first.options.find("Já volto.")}).ok, "adiar")
	check(_talk("irma_luzia").changes.options.has("Deixe comigo."), "a missão sumiu para a família")


func test_plates_need_the_crypt() -> void:
	var pid := _enter()
	check_eq(GameSession.submit_intent("bell.touch", {"plate": 0}).error, "too_far")
	_mod("bell").discover(pid, "pulsos")
	_room(CHURCH)
	_room(CRYPT, Vector2(104, 116))
	var before: int = _mod("bell").plate.n
	check(GameSession.submit_intent("bell.touch", {"plate": 0}).ok, "placa do círculo")
	check_eq(_mod("bell").plate.n, before + 1)
	check_eq(GameSession.submit_intent("bell.touch", {"plate": 2}).error, "too_far")
	for bad: Variant in [7, -1, "0", null]:
		check_eq(GameSession.submit_intent("bell.touch", {"plate": bad}).error, "bad_plate")
	var state: Dictionary = _mod("scenery").net_state()
	_mod("bell").plate = {"n": 0, "plate": -1, "by": "", "step": 0, "result": ""}
	_mod("scenery").net_apply(state)
	check_eq(_mod("bell").plate.plate, 0)


func test_saved_in_the_crypt_or_locked_out() -> void:
	var pid := _enter()
	_mod("character").sheet(pid)["home"] = {"room": CRYPT}
	check_eq(_mod("homes").room_to_resume(pid), "")
	_mod("bell").discover(pid, "pulsos")
	check_eq(_mod("homes").room_to_resume(pid), CRYPT)
	_mod("character").sheet(pid)["home"] = {"room": "torre_do_sino"}
	check_eq(_mod("homes").room_to_resume(pid), "")


## Entrar na igreja não é viagem: recarga e autorressurreição seguem iguais.
func test_church_does_not_refill_anything() -> void:
	var pid := _enter("mariapolus")
	var actor: Dictionary = _mod("world").actor(pid)
	var before := actor.duplicate(true)
	_room(CHURCH)
	_room("arquivo_igreja")
	_room(CHURCH)
	_room("")
	check_eq(_mod("world").actor(pid), before)


## Sem teclado: tocar numa placa ou numa porta anda até ela e usa.
func test_touch_walks_and_uses() -> void:
	var pid := _enter()
	ModuleRegistry.get_module("bell").discover(pid, "pulsos")
	var panel := RoomPanel.create("igreja_mariapolus")
	ModuleRegistry.add_child(panel)
	for to: String in ["enfermaria_igreja", "igreja_mariapolus", "arquivo_igreja", "igreja_mariapolus", "cripta_igreja"]:
		var door: Dictionary = panel._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("to", "") == to)[0].item
		_tap(panel, door)
		check_eq(panel.place_id, to, "o toque não atravessou a porta")
	var before: int = ModuleRegistry.get_module("bell").plate.n
	_tap(panel, panel._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("plate", -1) == 1)[0].item)
	check(int(ModuleRegistry.get_module("bell").plate.n) > before, "o toque não acendeu a placa")
	panel.free()
	ModuleRegistry.get_module("world").leave()


func _tap(panel: RoomPanel, item: Dictionary) -> void:
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = panel._page.position + RoomPanel.CORNER + Vector2(item.at[0], item.at[1] - 6) * RoomPanel.ZOOM
	var from := panel.place_id
	panel._gui_input(tap)
	for i in 300:
		panel._process(0.05)
		if panel.place_id != from or panel._goal == Vector2.INF:
			break
