extends TestCase
## Painel de teste: comandos, mobs, contador, atalho e gesto. E as três promessas:
## o save fica intacto, só o anfitrião manda, e a versão pública não tem nada disso.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _world := ModuleRegistry.get_module("world")
var _combat := ModuleRegistry.get_module("combat")
var _character := ModuleRegistry.get_module("character")
var _save := ModuleRegistry.get_module("save")


func _pid() -> String:
	return GameSession.local_player_id


func _do(what: String, more := {}) -> Dictionary:
	return GameSession.submit_intent("dev.command", {"do": what}.merged(more))


func _sheet() -> Dictionary:
	return _character.sheet(_pid())


## Uma aventura de verdade, no disco da pasta de teste, com um Personalizável na vila.
func _village() -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var cid: String = _save.new_campaign().campaign.campaign_id
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	_sheet().identity.lineage = "mendigo"
	_world.enter_village(_pid(), "ardor", 5)
	_combat.tick(0.0)
	return cid


func _begin() -> String:
	var cid := _village()
	check_eq(_do("start").get("error", ""), "", "não começou")
	return cid


func _finish(cid: String) -> void:
	_world.leave()
	_combat.tick(0.0)
	_save.close_campaign()
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + file)
		DirAccess.remove_absolute(dir)


func _room() -> Rect2i:
	return _world.map.rooms[0].rect


## Um ponto livre, longe do jogador.
func _spot(shift := Vector2i(3, 2)) -> Vector2:
	return VillageMap.center_of(_room().position + shift)


func _spawn(type := "slime", level := 5, at := Vector2.INF) -> Dictionary:
	at = _spot() if at == Vector2.INF else at
	return _do("spawn", {"type": type, "level": level, "x": at.x, "y": at.y})


func _tick(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_combat.tick(0.05)


func test_session_opens_everything_and_gives_the_sheet_back() -> void:
	var cid := _village()
	check_eq(_do("level", {"level": 30}).get("error"), "not_testing", "mandou fora da sessão")
	_save.checkpoint()
	var before: Dictionary = _sheet().duplicate(true)
	var profile := FileAccess.get_file_as_string(Schema.PROFILE_PATH)
	var disk: Dictionary = SaveManager.read(Schema.player_path(cid, _pid()), Schema.KIND_PLAYER).data
	var campaign: Dictionary = _save.campaign.duplicate(true)
	check(_do("start").ok, "começo")
	check_eq(_combat.enemies.size(), 0, "o campo já tinha mob")
	for l in DataRegistry.list_ids("lineages"):
		check_eq(Unlocks.count(_sheet(), l), 4, l)
	check(_do("level", {"level": 30}).ok, "nível")
	check(_do("passive", {"id": "clt"}).ok and _do("domain", {"id": "taroba"}).ok, "poderes bloqueados")
	check_eq([_character.passive(_pid()).id, _character.power(_pid()), ModuleRegistry.get_module("quests").domain_of(_pid())],
		["vale_refeicao", "hexu", "taroba"])
	check(_do("weapon", {"id": DataRegistry.list_ids("weapons")[-1]}).ok, "arma")
	check(_do("elixir", {"id": "selo_40", "slot": 1}).ok, "elixir")
	check_eq([_combat.held(_pid()).def_id, Seals.of(ModuleRegistry.get_module("alchemy").potions(_pid())[1])],
		[DataRegistry.list_ids("weapons")[-1], "selo_40"])
	check(_spawn().ok, "mob")
	_combat.companion_hit(_pid(), _combat.enemies.keys()[0], 1.0e6, "")
	_tick(0.5)
	_save.checkpoint()  # grava no meio do teste
	var saved: Dictionary = SaveManager.read(Schema.player_path(cid, _pid()), Schema.KIND_PLAYER).data
	disk.erase("location")
	saved.erase("location")
	check_eq(saved, disk, "o teste foi para o disco")
	check(_do("leave").ok, "saída")
	_combat.tick(0.05)
	var after: Dictionary = _sheet().duplicate(true)
	for s: Dictionary in [before, after]:
		s.erase("location")  # a volta é na praça
	check_eq(after, before, "a ficha não voltou como estava")
	check_eq(FileAccess.get_file_as_string(Schema.PROFILE_PATH), profile, "o perfil mudou")
	for key: String in ["quests", "bosses", "world_changes"]:
		check_eq(_save.campaign[key], campaign[key], key)
	check_eq(_do("clear").get("error"), "not_testing", "continuou mandando depois de sair")
	_finish(cid)


func test_restart_returns_to_the_first_state() -> void:
	var cid := _begin()
	var level := int(_sheet().progression.level)
	var identity: Dictionary = _sheet().identity.duplicate(true)
	_do("level", {"level": 40})
	_do("character", {"id": "taroba"})
	_do("recharge", {"seconds": 0.0})
	_spawn()
	check(_do("restart").ok, "reiniciar")
	check_eq([int(_sheet().progression.level), _sheet().identity], [level, identity])
	check_eq([_combat.enemies.size(), _combat.dev.recharge, _combat.training.rows], [0, -1.0, {}])
	check(_combat.dev.active() and _sheet().has("dev"), "a sessão acabou")
	_finish(cid)


func test_level_and_character() -> void:
	var cid := _begin()
	var start: Dictionary = _sheet().progression.attributes.duplicate()
	var level := int(_sheet().progression.level)
	for bad: Variant in [0, 51, "9", 3.5, null]:
		check_eq(_do("level", {"level": bad}).get("error"), "bad_value", str(bad))
	_do("level", {"level": 50})
	check_eq(int(_sheet().progression.level), 50)
	check(int(_sheet().progression.skills.points) > 0, "sem pontos de habilidade")
	_do("level", {"level": level})
	check_eq(_sheet().progression.attributes, start, "descer não desfez")
	for l in DataRegistry.list_defs("lineages"):
		check(_do("character", {"id": l.id}).ok, l.id)
		check_eq([_character.power(_pid()), _character.passive(_pid()).id], [l.power, l.passive])
		check_eq(ModuleRegistry.get_module("quests").domain_of(_pid()), Unlocks.domain_for(l.id))
		check_eq(_do("power", {"id": "clt"}).get("error"), "not_custom")
		check(GameSession.submit_intent("combat.power").ok, "poder de " + l.id)
		_tick(0.2)
	check(_do("character", {"id": "personalizavel"}).ok, "Personalizável")
	check_eq(_sheet().identity.appearance, LOOK, "perdeu a aparência")
	check(_do("domain", {"id": "ratao"}).ok, "todo personagem já tem Expansão")
	_finish(cid)


func test_recharges() -> void:
	var cid := _begin()
	var p: Dictionary = _combat.player(_pid())
	_do("level", {"level": 30})
	_do("power", {"id": "crianca"})
	var use := func() -> float:
		p.power_rest = 0.0
		_combat.tick(0.05)
		check(GameSession.submit_intent("combat.power").ok, "usar")
		for i in 2000:
			_combat.tick(0.05)
			if p.power == "":
				break
		return p.power_rest
	var normal: float = use.call()
	check(normal > 3.0, "recarga normal: %s" % normal)
	_do("recharge", {"seconds": 3.0})
	check(absf(use.call() - 3.0) < 0.11, "recarga de teste")
	_do("recharge", {"seconds": 0.0})
	check_eq(use.call(), 0.0, "zerada")
	for bad: Variant in ["3", -5.0, NAN, INF, null]:
		check_eq(_do("recharge", {"seconds": bad}).get("error"), "bad_value", str(bad))
	# Domínio: barra cheia e sem espera, e abre com um mob por perto.
	_do("domain", {"id": "clt"})
	check_eq(GameSession.submit_intent("combat.domain").get("error"), "domain_not_ready", "sem mob não abre")
	check(_spawn("boneco_comum").ok, "boneco")
	check(GameSession.submit_intent("combat.domain").ok, "domínio")
	_tick(1.0)
	_do("restart")
	check_eq(_combat.domain.owner, "", "o domínio continuou")
	_do("domain", {"id": "clt"})
	_do("recharge", {"seconds": 10.0})
	_combat.domain.players[_pid()].cool = 90.0
	_combat.tick(0.05)
	check(absf(_combat.domain.players[_pid()].cool - 10.0) < 0.11, "recarga de teste do domínio")
	check(_do("rest").ok, "zerar agora")
	check_eq([_combat.domain.players[_pid()].cool, _combat.domain.players[_pid()].charge], [0.0, 100.0])
	_finish(cid)


func test_spawn_only_on_free_ground() -> void:
	var cid := _begin()
	var room := _room()
	for at: Vector2 in [Vector2(-50, -50), Vector2.ZERO, VillageMap.center_of(room.position - Vector2i.ONE),
			VillageMap.center_of(room.end), Vector2(1.0e9, 1.0e9), Vector2(NAN, 5), Vector2(INF, 5)]:
		check_eq(_spawn("slime", 5, at).get("error"), "bad_spot", str(at))
	var edge := Vector2(room.position * VillageMap.TILE) + Vector2(0.5, 40)  # meio corpo dentro da parede
	check_eq(_spawn("slime", 5, edge).get("error"), "bad_spot", "encostado na parede")
	check_eq(_spawn("slime", 5, _world.actor(_pid()).position).get("error"), "on_player")
	check_eq(_spawn("nada").get("error"), "unknown_foe")
	check_eq(_spawn("slime", 0).get("error"), "bad_value")
	check_eq(_do("spawn", {"type": "slime", "level": 5, "x": "a", "y": 1.0}).get("error"), "bad_spot")
	check_eq(_combat.enemies.size(), 0, "nasceu em lugar inválido")
	var r := _spawn("slime", 7)
	var e: Dictionary = _combat.enemies[r.changes.id]
	check_eq([e.type, e.level, e.pos], ["slime", 7, _spot()])
	for i in 30:
		_spawn()
	check_eq(_combat.enemies.size(), 20, "sem limite")
	check(_do("clear").ok, "limpar")
	check_eq([_combat.enemies.size(), _world.map.rooms[0].enemies.size()], [0, 0])
	_tick(3.0)
	check_eq(_combat.enemies.size(), 0, "o alvo do treino voltou")
	_finish(cid)


## Cada mob da lista nasce, luta e some sem erro.
func test_every_foe_can_be_spawned() -> void:
	var cid := _begin()
	for def: Dictionary in _combat.dev.foes():
		check(_spawn(def.id, 10).ok, def.id)
		_tick(1.5)
		_do("restore")
		_do("clear")
	_tick(0.5)
	_finish(cid)


func test_damage_counter_resets_by_button_and_by_time() -> void:
	var cid := _begin()
	_spawn("boneco_comum")
	var foe: Dictionary = _combat.enemies.values()[0]
	var hurt := func() -> void: _combat.training.hit(_pid(), {"raw": 6.0, "crit": false, "element": "", "arm": "espada"}, 6)
	hurt.call()
	hurt.call()
	var row: Dictionary = _combat.training.row(_pid())
	check_eq([row.damage, row.best_hit], [12, 6])
	_tick(4.0)
	check_eq(_combat.training.row(_pid()).damage, 12, "zerou sem pedir")
	check(_do("zero").ok, "zerar")
	check_eq(_combat.training.row(_pid()).damage, 0)
	check(not foe.is_empty() and _combat.enemies.has(foe.id), "zerar o contador tirou o mob")
	check(_do("auto_reset", {"seconds": 3.0}).ok, "intervalo")
	hurt.call()
	_tick(2.0)
	hurt.call()
	_tick(2.0)
	check_eq(_combat.training.row(_pid()).damage, 12, "zerou no meio da luta")
	_tick(1.5)
	check_eq(_combat.training.row(_pid()).damage, 0, "não zerou sozinho")
	_finish(cid)


func test_restore_life_and_alcoholism() -> void:
	var cid := _begin()
	var p: Dictionary = _combat.player(_pid())
	p.merge({"hp": 1.0, "shield": 0.0, "alcoholism": 0.0}, true)
	_tick(0.1)
	check(p.alcoholism < 5.0, "a sessão enche o Alcoolismo sozinha")
	check(_do("restore").ok, "restaurar")
	check_eq([p.hp, p.shield, p.alcoholism], [float(p.max_hp), float(p.max_shield), float(p.max_alcoholism)])
	_finish(cid)


func test_only_the_host_commands() -> void:
	var cid := _begin()
	var guest := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save(cid, guest))
	check(GameSession.receive_remote_intent(Intent.make("character.perform_ritual", guest, 1, {"name": "Tonha"}), guest).ok, "ritual")
	_world.add_actor(guest)
	_combat.tick(0.05)
	var seq := 1
	for what: String in ["start", "leave", "clear", "restart", "spawn", "level"]:
		seq += 1
		check_eq(GameSession.receive_remote_intent(Intent.make("dev.command", guest, seq, {"do": what, "level": 50}), guest).get("error"), "host_only", what)
	check_eq(_combat.training.saved(guest).has("dev"), false, "a ficha guardada do amigo foi marcada")
	_finish(cid)


func _scene() -> Node:
	_save.campaign = {"seed": 12, "participants": []}
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", _pid()))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	_sheet().progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	_save.campaign = {}
	scene._asked_class = true
	scene._process(0.016)
	return scene


func _keys() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_D
	event.ctrl_pressed = true
	event.shift_pressed = true
	event.pressed = true
	return event


func _tap(at: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	return event


func test_shortcut_and_gesture_open_the_panel() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var scene := _scene()
	var overlay: Node = scene.get_node_or_null("PainelDev")
	check(overlay != null, "sem o atalho")
	if overlay != null:
		overlay._input(_keys())
		check(scene.inventory != null and scene.inventory.get_script() == overlay.DEV_PANEL, "o atalho não abriu")
		overlay._input(_keys())
		check(scene.inventory == null, "o atalho não fechou")
		for i in 4:
			overlay._input(_tap(Vector2(40, 40)))
		check(scene.inventory == null, "abriu com quatro toques")
		overlay._input(_tap(Vector2(400, 200)))
		for i in 4:
			overlay._input(_tap(Vector2(40, 40)))
		check(scene.inventory == null, "um toque fora não recomeçou a conta")
		overlay._input(_tap(Vector2(40, 40)))
		check(scene.inventory != null, "o gesto não abriu")
		var panel: PagePanel = scene.inventory
		check(_do("start").ok, "começo")
		for id: String in panel.TABS:
			panel.show_tab(id)
			panel.turn(1)
		check(panel.message == "", panel.message)
		panel.close()
		# Marca: toca, vê, confirma.
		overlay.place("slime", 3)
		check(overlay._confirm.disabled, "dá para confirmar sem marca")
		overlay.mark(Vector2.ZERO)
		check(overlay._confirm.disabled, "dá para confirmar na parede")
		overlay.confirm()
		check_eq(_combat.enemies.size(), 0, "gerou na parede")
		overlay.mark(_spot())
		check(not overlay._confirm.disabled, "não dá para confirmar no chão")
		check_eq(_combat.enemies.size(), 0, "gerou antes de confirmar")
		overlay.confirm()
		check_eq(_combat.enemies.size(), 1, "não gerou")
		overlay.stop_placing()
	scene.free()
	_character.unload_all()


## O mesmo jogo, com a trava da versão pública.
func test_public_build_has_no_panel() -> void:
	DevGate.sealed = true
	check(not DevGate.allowed(), "a trava não vale")
	check(DevGate.session(_combat) == null, "comandos na versão pública")
	var cid := _village()
	check_eq(_do("start").get("error"), "dev_off")
	_finish(cid)
	var scene := _scene()
	check(scene.get_node_or_null("PainelDev") == null, "atalho na versão pública")
	Input.parse_input_event(_keys())
	Input.flush_buffered_events()
	check(scene.inventory == null, "abriu na versão pública")
	scene.free()
	_character.unload_all()
	DevGate.sealed = false
	for file in ConfigFileReader.public_presets():
		check("scripts/dev/*" in file.exclude and "casha_dev" not in file.features, "pacote público com o painel: " + str(file.name))


class ConfigFileReader:
	static func public_presets() -> Array:
		var config := ConfigFile.new()
		config.load("res://export_presets.cfg")
		var out: Array = []
		for section in config.get_sections():
			if config.has_section_key(section, "name") and not str(config.get_value(section, "name")).ends_with("teste"):
				out.append({"name": config.get_value(section, "name"), "exclude": config.get_value(section, "exclude_filter"),
					"features": config.get_value(section, "custom_features")})
		return out
