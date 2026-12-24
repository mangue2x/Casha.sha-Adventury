extends Node
## Fotos do Ritual da Casha: chances, as cinco etapas, as quatro raridades, a
## ficha e o PNG dela. Também mede o tempo de cada quadro da cerimônia. Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_ritual.tscn -- --pasta=/caminho

var _folder := "user://capturas_ritual"


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	while not (opening.framed and not Transitions.busy):
		await get_tree().process_frame
	await _shot("escolha")
	opening.show_odds(opening.show_ritual)
	await _shot("chances")
	opening.panel.close()
	var born := {}
	for i in 4000:
		var found: Dictionary = Ritual.perform("Zefinha", i, ["clt", "taroba", "peludinho", "crianca"][i % 4])
		if not born.has(found.identity.rarity):
			born[found.identity.rarity] = found
		if born.size() == 4:
			break
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefinha", "lineage": "clt", "ceremony": true})
	var sheet: Dictionary = opening._sheet()
	for rarity: String in ["comum", "rara", "epica", "lendaria"]:
		sheet.identity = born[rarity].identity
		sheet.progression.attributes = born[rarity].attributes
		sheet.journal.biography = born[rarity].biography
		opening.show_ceremony()
		var show: RitualCeremony = opening.ceremony
		var moments := {"4_cor": 4.4, "4_manifestacao": 4.95, "5_resultado": 6.0}
		if rarity == "comum":
			moments = {"0_entrada": 0.3, "1_despertar": 0.75, "2_energia": 1.6, "3_familias": 3.4}.merged(moments)
		for name: String in moments:
			show.clock = moments[name] - 0.05
			await _shot("%s_%s" % [rarity, name], 0.05)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # mede o quadro, não o monitor
	opening.show_ceremony()
	await _shot("aquecendo")
	# O relógio inclui a espera do monitor e de outros programas; este, só o jogo.
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var times := [[], []]
	while opening.ceremony.clock < RitualCeremony.END:
		await get_tree().process_frame
		times[0].append(RenderingServer.viewport_get_measured_render_time_cpu(view))
		times[1].append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	for i in 2:
		times[i].sort()
		var count: int = times[i].size()
		print("DESEMPENHO %s: %d quadros, metade até %.2f ms, 99%% até %.2f ms, pior %.2f ms" % [["desenho", "vídeo"][i],
			count, times[i][count / 2], times[i][int(count * 0.99)], times[i][-1]])
	opening.show_origin(true)
	await _shot("ficha_entrando", 1.2)
	opening.record.card.show_all()
	await _shot("ficha")
	(await RecordCard.to_image(self, sheet)).save_png(_folder.path_join("compartilhar.png"))
	opening.record.show_details()
	await _shot("detalhes")
	opening.enter_lobby()
	opening.player_pos = opening.STATIONS[0].pos + Vector2(0, 24)
	opening.interact()
	await _shot("ficha_salao")
	opening.free()
	var settings := SettingsPanel.new()
	settings.tab = "Gráficos"
	add_child(settings)
	await _shot("opcoes")
	get_tree().quit()


func _shot(name: String, wait := 0.35) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(name + ".png"))
	print("FOTO ", name)
