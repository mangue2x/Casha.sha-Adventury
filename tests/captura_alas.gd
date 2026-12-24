extends Node
## Fotos do Salão da Casha e das alas. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_alas.tscn -- --pasta=/caminho

var _folder := "user://capturas_alas"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var pid := GameSession.local_player_id
	var hall: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(hall)
	hall.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	hall.enter_lobby()
	# A visita usa a própria ficha: aqui só importa o desenho.
	hall.set_process(false)
	hall._breathe()
	hall.guests = [{"pid": "visita", "spot": 0, "art": CharacterComposer.base_sheet(sheet.identity), "name": "Zefa", "since": hall.elapsed - 0.35}]
	hall.queue_redraw()
	await _shot("chegada")
	hall.guests[0].since = hall.elapsed - 9.0
	hall.queue_redraw()
	await _shot("salao")
	hall.guests = []
	# Todos fazendo o gesto, com o nome em cima.
	for f: Dictionary in hall.friends.all:
		f.state = "gesto"
		f.time = 0.25
	hall.player_pos = Vector2(320, 316)
	hall.queue_redraw()
	await _shot("amigos")
	hall.set_process(true)
	var pets := ModuleRegistry.get_module("pets")
	for species: String in ["caramelo"] + Array(DataRegistry.list_ids("pets")).slice(3, 6):
		pets.adopt(pid, species)
	hall.go_to_wing("patio")
	hall.player_pos = Vector2(190, 172)
	hall.facing = 1
	for i in 3:
		hall.interact()
		await get_tree().create_timer(0.75).timeout
	hall.interact()
	await get_tree().create_timer(0.1).timeout
	await _shot("patio")
	var bonds: Dictionary = sheet.get_or_add("companions", {}).get_or_add("bonded", {})
	for species: String in ["brask", "mossu", "bluum"]:
		bonds[species] = {"instance_id": species, "level": 2, "xp": 0}
	for w: String in ["chicote_fios_negros", "cetro_rainha_macaca", "orbe_pai_sombras"]:
		ModuleRegistry.get_module("forge").add_weapon(pid, w, "foto")
	hall.go_to_wing("memoria")
	await _shot("memoria")
	for kind: String in ["trofeus", "armas", "biblioteca", "primordial"]:
		for p: Dictionary in hall.wing.def.pieces:
			if p.kind == kind:
				hall.player_pos = LobbyWing.at(p) + Vector2(0, 12)
				break
		hall.interact()
		await _shot("pagina_" + kind)
		hall.close_popup()
	get_tree().quit()


func _shot(title: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
