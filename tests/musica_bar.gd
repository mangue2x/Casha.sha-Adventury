extends Node
## A música do Bora Bora no jogo de verdade: rua, porta, balcão, salão, conversa,
## máquina de música e a volta. Uso:
##   godot --headless --path . res://tests/musica_bar.tscn

var _pid := ""
var _scene: Node
var _world: GameModule
var _failed := false


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	var opening: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(opening)
	opening.create_campaign()
	GameSession.submit_intent("character.perform_ritual", {"name": "Tonho", "lineage": "clt"})
	opening.free()
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_scene)
	await _scene.ready
	get_tree().current_scene = _scene
	await _wait(0.5)
	if is_instance_valid(_scene.inventory):
		_scene.inventory.close()
	var door := VillageMap.center_of(_world.map.places[BarSite.PLACE])
	var away := VillageMap.center_of(_world.map.npcs.silvestre) + Vector2(0, 16)  # longe do bar e da banda da praça
	_stand(away)
	await _wait(1.5)
	_check(MusicManager.track == MusicManager.base_track(), "a base toca longe do bar")
	_stand(door + Vector2(0, 90))
	await _wait(1.5)
	var song := MusicManager.track
	_check(song in BarMusic.songs(), "a música do bar chega à rua")
	var street := _filter()
	_check(street < 4000.0, "abafada na rua")
	_stand(door)
	_scene.enter_place(BarSite.PLACE)
	await _wait(1.0)
	var room: RoomPanel = _scene.inventory
	var counter := _filter()
	_check(counter > street and MusicManager._duck > -1.0, "mais clara no balcão, sem abaixar pela tela")
	room.go("salao_bora", [140, 124])
	await _wait(1.0)
	_check(MusicManager.track == song and MusicManager._open == 1.0, "inteira no salão, sem recomeçar")
	room._talk(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.get("npc", "") == "seu_ednaldo")[0])
	await _wait(1.0)
	_check(room.child is TalkPanel and MusicManager._duck < -4.0, "abaixa na conversa")
	room.child.close()
	await _wait(1.0)
	_check(MusicManager._duck > -1.0, "sobe depois da conversa")
	room.use(room._pieces.filter(func(p: Dictionary) -> bool: return p.item.kind == "musica")[0])
	await _wait(1.5)
	_check(MusicManager.track != song and MusicManager.track in BarMusic.songs(), "a máquina troca a música")
	BarMusic.left = 0.0
	song = MusicManager.track
	await _wait(1.5)
	_check(MusicManager.track != song and MusicManager._voices[MusicManager.track].level >= 1.0, "a próxima entra sozinha")
	room.leave()
	_stand(away)
	await _wait(2.0)
	_check(MusicManager.track == MusicManager.base_track() and MusicManager._voices.size() == 1, "a base volta e o bar sai da memória")
	print("BAR %s" % ("FALHOU" if _failed else "OK"))
	get_tree().quit(1 if _failed else 0)


func _filter() -> float:
	return MusicManager._filter.cutoff_hz


func _stand(at: Vector2) -> void:
	_world.actor(_pid).position = at


func _check(ok: bool, what: String) -> void:
	_failed = _failed or not ok
	print("%s %s (%s, filtro %d, abaixa %.1f)" % ["PASS" if ok else "FAIL", what, MusicManager.track, _filter(), MusicManager._duck])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
