extends "res://tests/ceu.gd"
## A banda da praça no jogo de verdade: longe, perto, sem fole, com fole, de
## noite e na chuva.
##   godot --headless --path . res://tests/banda.tscn -- --papel=banda


func _play_banda() -> void:
	_sky = ModuleRegistry.get_module("sky")
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	GameSession.request("combat.set_class", {"id": ""}, func(_r: Dictionary) -> void: pass)
	_go_through_portal()
	await _settled("vila")
	await _wait(0.5)
	_check(MusicManager.track == MusicManager.base_track(), "a banda toca na chegada: %s" % MusicManager.track)
	await _stand(Vector2(0, 90))
	_check(MusicManager.track == PlazaBand.HALF, "sem fole, tocou %s" % MusicManager.track)
	var far := MusicManager._open
	await _stand(Vector2(0, 26))
	_check(MusicManager._open > far + 0.2, "a música não cresceu: %.2f e %.2f" % [far, MusicManager._open])
	_check(_step("ze_zabumba") == "gesto_down" and _step(PlazaBand.LEADER) == "idle_down", "quem devia tocar sem o fole")
	await _photo("sem_fole")
	var quests := ModuleRegistry.get_module("quests")
	quests._quests_of(_pid)[PlazaBand.QUEST] = {"step": 0, "done": true, "seen": [], "count": 0}
	await _wait(1.5)
	_check(MusicManager.track == PlazaBand.FULL and _step(PlazaBand.LEADER) == "gesto_down", "com o fole, tocou %s" % MusicManager.track)
	await _photo("com_fole")
	await _look("chuva", 13.0, "banda_chuva")
	await _wait(1.0)
	_check(MusicManager.track == MusicManager.base_track() and _step("chico_triangulo") == "idle_down", "a banda toca na chuva")
	await _look("sol", 23.0, "banda_noite")
	await _wait(1.0)
	_check(MusicManager.track == MusicManager.base_track(), "a banda toca de madrugada")


func _step(id: String) -> String:
	return _scene().people[id].animation


func _stand(from: Vector2) -> void:
	_world.actor(_pid).position = VillageMap.center_of(_world.map.npcs[PlazaBand.LEADER]) + from
	await _wait(1.6)
