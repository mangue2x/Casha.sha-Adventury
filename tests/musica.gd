extends "res://tests/transicoes.gd"
## Percorre o jogo de verdade ouvindo a música: título, vila, fliperama,
## masmorra, chefe, resultado e volta. Uso:
##   godot --headless --path . res://tests/musica.tscn -- --papel=musica
## Com --gravar=C:/pasta/arquivo.wav, grava o que sairia nos alto-falantes.

var _recorder: AudioEffectRecord


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--gravar="):
			_recorder = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, _recorder)
			_recorder.set_recording_active(true)
	super()


func _mark(what: String) -> void:
	print("SOM   %.1fs %s | intensidade %d" % [Time.get_ticks_msec() / 1000.0, what, MusicManager.intensity])


func _play_musica() -> void:
	var combat := ModuleRegistry.get_module("combat")
	await _heard("coracao", "título")
	_mark("título")
	await _around(["ondas"], "título")
	await _wait(3.0)
	_scene().show_settings()
	_scene().panel.show_tab("Áudio")
	await _wait(0.3)
	await _photo("audio")
	_scene().panel._flip_music()
	await _wait(0.3)
	await _photo("base")
	_scene().panel.find_children("*", "MusicPage", true, false)[0].choose(1)
	await _heard("xote", "título, com outra base")
	Settings.put("base_music", 0)
	_scene().show_title()
	await _heard("coracao", "título, com a primeira base")
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	GameSession.request("combat.set_class", {"id": ""}, func(_r: Dictionary) -> void: pass)
	var player: AudioStreamPlayer = MusicManager._voices.coracao.player
	_go_through_portal()
	await _settled("vila")
	await _heard("coracao", "vila")
	await _around(AmbientManager.place_of(_world.map).keys(), "vila")
	_check(MusicManager._voices.coracao.player == player, "a base recomeçou no caminho até a vila")
	_scene().enter_place("arcade")
	await _heard("", "fliperama, que tem música própria")
	_scene().inventory.close()
	await _heard("coracao", "vila, depois do fliperama")
	var at := player.get_playback_position()
	_check(at > 0.0, "a base voltou do começo")
	await _leave_by("arredores")
	await _heard("coracao", "arredores")
	await _leave_by("masmorra", "ruinas_fumaca")
	await _heard("rock", "masmorra")
	_mark("masmorra calma")
	await _around(AmbientManager.place_of(_world.map).keys(), "masmorra")
	await _wait(4.0)
	_scene().open_menu()
	_scene().menu.open("configuracoes")
	await _wait(0.4)
	_check(MusicManager._duck < 0.0, "o menu não abaixou a música")
	await _photo("menu_masmorra")
	_scene().menu.close()
	_world._open_floor("ruinas_fumaca", 3)
	await _settled("terceiro andar")
	_check(MusicManager.track == "rock", "o rock parou entre os andares")
	combat.player(_pid).grace = 60.0  # vida a mais não adianta: a regeneração corta no máximo
	var rooms: Array = (_world.map as DungeonMap).rooms
	var fight: Dictionary = rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	fight.goal = ""  # um objetivo sorteado pediria mais do que vencer, ou começaria sem criaturas
	_world.actor(_pid).position = VillageMap.center_of(fight.rect.get_center())
	await _until(func() -> bool: return MusicManager.intensity >= 20.0, "a intensidade sobe na luta")
	_mark("luta comum")
	await _wait(4.0)
	_win(combat, fight)
	await _until(func() -> bool: return fight.cleared, "sala vencida")
	_check(MusicManager.track == "rock", "o rock recomeçou")
	var boss: Dictionary = rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	_world.actor(_pid).position = VillageMap.center_of(boss.rect.get_center() + Vector2i(2, 1))
	await _heard("baque", "chefe")
	_mark("chefe")
	combat.player(_pid).grace = 60.0  # vida a mais não adianta: a regeneração corta no máximo
	await _wait(5.0)
	_win(combat, boss)
	await _heard("", "resultado")
	_mark("resultado")
	await _until(func() -> bool: return _scene().dialogue is ResultPanel, "tela do resultado")
	await _wait(1.0)
	_scene().dialogue.close()
	await _leave_by("retorno")
	await _heard("coracao", "volta")
	_mark("volta")
	await _wait(3.0)
	_scene().return_to_lobby()
	await _settled("salão")
	await _heard("coracao", "salão")
	_check(MusicManager._voices.size() == 1, "faixas da masmorra ficaram na memória")
	if _recorder != null:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--gravar="):
				_check(_recorder.get_recording().save_to_wav(arg.trim_prefix("--gravar=")) == OK, "gravação")


## Espera estes sons de ambiente, sem sobrar o do lugar anterior.
func _around(sounds: Array, what: String) -> void:
	await _until(func() -> bool:
		var on := AmbientManager._voices.keys().filter(func(id: String) -> bool: return id != "agua")
		return sounds.all(func(id: String) -> bool: return id in on) \
			and on.all(func(id: String) -> bool: return AmbientManager.wanted.has(id)), "ambiente: %s em %s" % [", ".join(sounds), what])


func _win(combat: GameModule, room: Dictionary) -> void:
	combat.waves.stop()
	for id: String in room.enemies:
		combat.enemies[id].state = combat.State.DEFEATED
