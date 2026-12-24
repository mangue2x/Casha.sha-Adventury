extends Node
## A igreja de ponta a ponta com o jogo aberto: clareira, nave, conversas com
## retrato, grade fechada, pulsos da lagoa, cripta e volta. Uso:
##   godot --path . res://tests/igreja.tscn -- [--pasta=/caminho] [--linhagem=mariapolus] [--missao]
## Com --missao joga O Sino sem Corda inteira, da chegada até a estola.
## Sem --pasta só confere (serve com --headless). Sai com 0 se tudo deu certo.

const ISLAND := "igarasselva"
const CHURCH := "igreja_mariapolus"

var _folder := ""
var _lineage := "taroba"
var _mission := false
var _errors := 0
var _world: GameModule
var _bell: GameModule
var _pid := ""
var _scene: Node


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
			DirAccess.make_dir_recursive_absolute(_folder)
		elif arg.begins_with("--linhagem="):
			_lineage = arg.trim_prefix("--linhagem=")
		elif arg == "--missao":
			_mission = true
	_world = ModuleRegistry.get_module("world")
	_bell = ModuleRegistry.get_module("bell")
	_pid = GameSession.local_player_id
	get_tree().create_timer(170.0).timeout.connect(get_tree().quit.bind(2))
	_check(ModuleRegistry.get_module("save").new_campaign().ok, "campanha")
	_check(GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": _lineage}).ok, "ritual")
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	sheet.progression["combat_class"] = "lutador"
	sheet.location.region_id = ISLAND
	sheet.journal.get_or_add("stops", []).append(ISLAND)
	ModuleRegistry.get_module("pets").adopt(_pid, "caramelo")
	for id: String in DataRegistry.get_def("routes", ISLAND).needs:
		ModuleRegistry.get_module("quests")._on_expedition_completed(_pid, id)
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	await _frames(20)
	if _mission:
		await _quest()
	else:
		await _tour()
	print("RESULTADO: %d erros" % _errors)
	get_tree().quit(0 if _errors == 0 else 1)


func _tour() -> void:
	await _go(VillageMap.center_of(_world.map.places[CHURCH]) + Vector2(0, 40))
	await _shot("fachada")
	await _go(VillageMap.center_of(_world.map.places[CHURCH]))
	_check(_world.near_place(_pid) == CHURCH, "a porta não responde")
	var room := await _enter()
	await _use(room, "Passagem atrás do altar")
	_check(room.place_id == CHURCH, "a cripta abriu cedo")
	await _shot("grade_fechada")
	await _talk(room, "Padre Amaro")
	await _use(room, "Ir para o arquivo")
	await _talk(room, "Irmão Bento")
	await _use(room, "Inscrição da cripta")
	_check(room._speech.text.contains("sua família") == (_lineage == "mariapolus"), "leitura da linhagem")
	await _shot("inscricao")
	await _use(room, "Voltar para a nave")
	await _use(room, "Ir para a enfermaria")
	await _talk(room, "Irmã Luzia")
	await _use(room, "Voltar para a nave")
	room.leave()
	await _frames(4)
	await _watch_lagoon()
	await _go(VillageMap.center_of(_world.map.places[CHURCH]))
	room = await _enter()
	await _use(room, "Passagem atrás do altar")
	_check(room.place_id == "cripta_igreja", "a cripta não abriu")
	await _use(room, "Pisar na placa do círculo")
	_check(int(_bell.plate.plate) == 0, "a placa não respondeu")
	await _shot("placa_acesa")
	await _use(room, "Subir para a nave")
	_check(room.place_id == CHURCH, "não voltou para a nave")
	room.leave()
	await _frames(4)
	_check(_scene.inventory == null and _world.near_place(_pid) == CHURCH, "não saiu da igreja")


func _quest() -> void:
	var quests := ModuleRegistry.get_module("quests")
	var book := func() -> int: return int(quests._quests_of(_pid).get("o_sino_sem_corda", {}).get("step", -1))
	await _until(func() -> bool: return _bell.found(_pid, "chegada"), "o sino da chegada")
	var from: Vector2 = _world.actor(_pid).position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(_world.actor(_pid).position != from, "o sino prendeu o jogador")
	await get_tree().create_timer(1.6).timeout
	await _shot("m1_chegada")
	var door := VillageMap.center_of(_world.map.places[CHURCH])
	await _go(door)
	var room := await _enter()
	await _use(room, "Ir para a enfermaria")
	_check(not room._pieces.any(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "davi"), "Davi está em dois lugares")
	await _shot("m2_enfermaria_sem_davi")
	# Quem é da família ouve primeiro a saudação própria.
	var kin: Array = ["O que houve por aqui?"] if ModuleRegistry.get_module("character").lineage(_pid).get("id", "") == "mariapolus" else []
	await _say(room, "Irmã Luzia", kin + ["Ele está bem?", "Eu busco o Davi.", "Deixe comigo."], "m2_luzia")
	_check(book.call() == 0, "a missão não começou")
	room.leave()
	await _frames(4)
	var camp: Dictionary = DataRegistry.get_def("spots", "davi_no_acampamento")
	await _go(ModuleRegistry.get_module("scenery").base_of(camp) + Vector2(10, 6))
	_check(_scene._target().get("spot", {}).get("id", "") == camp.id, "Davi não chama: %s" % _scene._target())
	await _shot("m3_acampamento")
	_scene._use_spot(camp)
	await _frames(6)
	await _shot("m3_davi")
	_scene.choose(0)
	await _frames(6)
	_scene.choose(0)
	await _frames(6)
	_check(book.call() == 1 and not _scene._people[camp.id].visible, "Davi não foi embora")
	await _shot("m3_davi_partiu")
	await _go(door)
	room = await _enter()
	await _use(room, "Ir para a enfermaria")
	await _shot("m3_davi_na_cama")
	await _use(room, "Voltar para a nave")
	await _use(room, "Ir para o arquivo")
	await _say(room, "Irmão Bento", ["Trouxe esta folha molhada.", "Que reflexo?", "Vou olhar a água."], "m4_bento")
	_check(book.call() == 2, "Bento não reconheceu a folha")
	room.leave()
	await _frames(4)
	await _watch_lagoon()
	_check(book.call() == 3, "a lagoa não contou")
	await _go(door)
	room = await _enter()
	await _shot("m5_seta_da_cripta")
	await _use(room, "Passagem atrás do altar")
	for i in 3:
		await _use(room, "Pisar na placa do traço")
	_check(room._speech.text.contains("Bento"), "a dica não foi oferecida: " + room._speech.text)
	await _shot("m5_erro")
	await _use(room, "Subir para a nave")
	await _use(room, "Ir para o arquivo")
	await _say(room, "Irmão Bento", ["Agora vai."], "m5_dica")
	await _use(room, "Voltar para a nave")
	await _use(room, "Passagem atrás do altar")
	for label: String in ["Pisar na placa do círculo", "Pisar na placa do traço", "Pisar na placa do círculo"]:
		await _use(room, label)
	await _shot("m5_abriu")
	_check(book.call() == 4, "as placas não abriram")
	await _use(room, "Mural dos três arcos")
	await _use(room, "Subir para a nave")
	await _use(room, "Altar das asas")
	_check(book.call() == 4, "o altar aceitou antes do Mago")
	quests._on_expedition_completed(_pid, "masmorra_mago")
	_check(book.call() == 5, "a vitória sobre o Mago não contou")
	await _frames(10)
	await _shot("m6_altar_espera")
	await _use(room, "Altar das asas")
	_check(quests.is_done(_pid, "o_sino_sem_corda"), "a missão não terminou")
	await _shot("m6_sino_restaurado")
	await _use(room, "Tocar o sino")
	await _use(room, "Ir para o arquivo")
	await _use(room, "Livro de registros")
	await _shot("m6_livro")
	await _use(room, "Voltar para a nave")
	await _use(room, "Ir para a enfermaria")
	await _say(room, "Davi", ["Que bom te ver assim."], "m6_davi_de_pe")
	room.leave()
	await _frames(20)
	await _shot("m6_titulo_e_estola")
	_scene._open_page(WardrobePanel.new())
	await _frames(6)
	await _shot("m6_provador")
	_scene.inventory.wear_stole(false)
	await _frames(4)
	_check(not ModuleRegistry.get_module("character").sheet(_pid).identity.stole, "a estola não sai")
	_scene.inventory.close()
	await _frames(4)
	_scene._open_page(ArcadeBoard.create("Conquistas"))
	await _frames(6)
	await _shot("m6_conquistas")


## Conversa escolhendo as respostas pelo texto. Fotografa a primeira fala.
func _say(room: RoomPanel, who: String, answers: Array, photo: String) -> void:
	await _use(room, who)
	await _shot(photo)
	for answer: String in answers:
		var panel := room.child as TalkPanel
		var at: int = -1 if panel == null else panel._view.options.find(answer)
		_check(at >= 0, "%s não oferece: %s %s" % [who, answer, "" if panel == null else panel._view])
		if at < 0:
			break
		panel._choose(at)
		await _frames(5)
	if room.child != null:
		room.close()
	await _frames(12)


func _enter() -> RoomPanel:
	_scene.enter_place(CHURCH)
	await _frames(20)
	return _scene.inventory as RoomPanel


func _watch_lagoon() -> void:
	await _go(ModuleRegistry.get_module("scenery").base_of(DataRegistry.get_def("spots", "flor_da_lagoa")) + Vector2(0, 6))
	_check(str(_scene._target().get("spot", {}).get("id", "")) == "flor_da_lagoa", "a água não chama: %s" % _scene._target())
	_scene._use_spot(DataRegistry.get_def("spots", "flor_da_lagoa"))
	await _frames(3)
	var pool := _scene.inventory as PulsePanel
	_check(pool != null, "os pulsos não abriram")
	if pool == null:
		return
	await _until(func() -> bool: return pool._step == 1 and fposmod(pool._clock - PulsePanel.LEAD_S, 1.0) > 0.35, "segundo pulso")
	await _shot("lagoa_pulso")
	await _until(func() -> bool: return _bell.found(_pid, "pulsos"), "a descoberta não ficou")
	await _shot("lagoa_ordem")
	pool.replay()
	_check(pool._step == -1, "não dá para rever")
	pool.close()
	await _frames(4)


## Chega perto da peça e usa.
func _use(room: RoomPanel, label: String) -> void:
	for p in room._pieces:
		if p.item.get("label", "") == label:
			room.me = room._inside(Vector2(p.item.at[0], p.item.at[1] + 8))
			await _frames(12)
			_check(room.near_piece().get("item", {}).get("label", "") == label, "%s não é a peça mais perto" % label)
			room.use(p)
			await _frames(14)
			return
	_check(false, "peça sumiu: " + label)


func _talk(room: RoomPanel, who: String) -> void:
	await _use(room, who)
	_check(room.child is TalkPanel, "não respondeu: " + who)
	await _shot("conversa_" + who.to_snake_case().replace(" ", "_"))
	var panel := room.child as TalkPanel
	if panel != null:
		panel._choose(panel._view.options.size() - 1)
		await _frames(6)
	if room.child != null:
		room.close()
		await _frames(4)
	_check(room.child == null, "a conversa não fechou")


func _go(at: Vector2) -> void:
	_world.actor(_pid).position = at
	await _frames(8)


func _until(done: Callable, what: String) -> void:
	var limit := Time.get_ticks_msec() + 15000
	while not done.call():
		if Time.get_ticks_msec() > limit:
			_check(false, "demorou demais: " + what)
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if _folder == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(name + ".png"))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
		print("FALHA: " + what)
