extends Node
## Fotos da barra e do botão de domínio em cada estado, dentro do jogo.
##   godot --path . --rendering-driver opengl3 res://tests/captura_barra_dominio.tscn -- --pasta=/caminho [--linhagem=taroba]

const QUESTS := {"mendigo": "feijao_farinha", "clt": "fechar_turno", "taroba": "inferno_baiano", "crianca": "vou_contar"}
const STATES := [["vazia", {"charge": 0.0}], ["carregando", {"charge": 46.0}], ["quase", {"charge": 91.0}],
	["pronta", {"charge": 100.0}], ["recarga", {"charge": 30.0, "cool": 74.0}], ["fadiga", {"charge": 0.0, "cool": 118.0, "fatigue": 14.0}]]

var _folder := "user://barra_dominio"
var _lineage := "mendigo"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
		elif arg.begins_with("--linhagem="):
			_lineage = arg.trim_prefix("--linhagem=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": _lineage}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var pid := GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(pid).progression.merge({"level": 10, "xp": 1900}, true)
	ModuleRegistry.get_module("quests")._quests_of(pid)[QUESTS[_lineage]] = {"step": 2, "done": true}
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	world.start_expedition("ruinas_fumaca", 5)
	combat.tick(0.0)
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center() + Vector2i(-2, 1))
	await _wait(3.0)
	var ficha: Dictionary = combat.domain.players[pid]
	for state: Array in STATES:
		ficha.merge({"charge": 0.0, "cool": 0.0, "fatigue": 0.0}, true)
		ficha.merge(state[1], true)
		await _wait(0.6)
		await _shot(state[0])
	ficha.merge({"charge": 100.0, "cool": 0.0, "fatigue": 0.0}, true)
	for e: Dictionary in combat.domain.targets(room.rect):
		e.merge({"hp": 9000, "max_hp": 9000}, true)
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: print("DOMÍNIO ", r))
	await _wait(6.0)
	await _shot("ativo")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		var combat := ModuleRegistry.get_module("combat")
		combat.player(GameSession.local_player_id).grace = 9.0
		await get_tree().process_frame


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
