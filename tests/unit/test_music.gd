extends TestCase
## Módulo 09: gerenciador de música, situações, intensidade e a escolha da base.

const Manager := preload("res://scripts/audio/music_manager.gd")

var _seq := 0


## O que BarMusic lê da cena da vila.
class BarScene extends Node:
	var inventory: Node = null


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_child(-1)


## Um gerenciador só do teste: o do jogo segue o que os outros testes fazem.
func _manager() -> Node:
	var m: Node = Manager.new()
	_root().add_child(m)
	m.set_process(false)
	Settings.put("base_music", 0)
	return m


func _go(m: Node, state: String, seconds := 2.0) -> void:
	m.state = state
	m._choose()
	for i in ceili(seconds / 0.05):
		m.advance(0.05)


func _playing(m: Node) -> Array:
	return m._voices.keys().filter(func(id: String) -> bool: return not m._voices[id].player.stream_paused)


func _enter(pid: String) -> DungeonMap:
	GameSession.set_mode(GameSession.Mode.SOLO)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_mod("world").enter_village(pid, "ludegreens", 12)
	var dungeon := DungeonMap.generate("ludegreens", 12)
	_mod("world").map = dungeon
	return dungeon


func test_every_state_points_to_a_real_track() -> void:
	for def: Dictionary in DataRegistry.list_defs("music_states"):
		check(def.track in ["", "base"] or not DataRegistry.get_def("music_tracks", def.track).is_empty(), "faixa de " + def.id)
	for def: Dictionary in DataRegistry.list_defs("music_tracks"):
		check(load(def.file) is AudioStreamOggVorbis, "arquivo de " + def.id)
	check_eq(Manager.bases().size(), Settings.OPTIONS.base_music[1].size(), "uma opção por música de base")


func test_only_one_track_is_left_after_every_change() -> void:
	var m := _manager()
	_go(m, "vila")
	check_eq(_playing(m), ["coracao"])
	for i in 40:  # trocas mais rápidas que a passagem
		_go(m, ["vila", "masmorra", "chefe", "masmorra"][i % 4], 0.1)
	_go(m, "chefe")
	check_eq(_playing(m), ["baque"], "uma só depois de trocar depressa")
	_go(m, "resultado")
	check_eq(_playing(m), [], "silêncio no resultado")
	_go(m, "vila")
	check_eq(_playing(m), ["coracao"])
	check_eq(m._voices.size(), 1, "as faixas da masmorra saem da memória")
	m.free()


func test_the_base_returns_where_it_stopped() -> void:
	var m := _manager()
	_go(m, "vila")
	var player: AudioStreamPlayer = m._voices.coracao.player
	_go(m, "salao")
	_go(m, "exploracao")
	check(m._voices.coracao.player == player, "andar pelo mundo não recomeça a base")
	_go(m, "masmorra")
	check(player.stream_paused, "a base espera pausada")
	_go(m, "vila")
	check(m._voices.coracao.player == player and not player.stream_paused, "e volta de onde parou")
	m.free()


func test_a_place_with_its_own_music_borrows_the_sound() -> void:
	var m := _manager()
	_go(m, "vila")
	var bar := Node.new()
	_root().add_child(bar)
	m.claim(bar)
	_go(m, "vila")
	check_eq(_playing(m), [], "o lugar toca sozinho")
	m.claim(bar, "brega")
	_go(m, "vila")
	check_eq(_playing(m), ["brega"])
	bar.free()
	_go(m, "vila")
	check_eq(_playing(m), ["coracao"], "sair do lugar devolve a música")
	m.free()


func test_the_choice_changes_the_base_and_survives_a_bad_file() -> void:
	var m := _manager()
	_go(m, "vila")
	Settings.put("base_music", 2)
	_go(m, "vila")
	check_eq(_playing(m), ["brega"])
	_go(m, "masmorra")
	Settings.put("base_music", 1)
	_go(m, "masmorra")
	check_eq(_playing(m), ["rock"], "na masmorra, a escolha espera")
	_go(m, "vila")
	check_eq(_playing(m), ["xote"])
	check_eq(Settings.accept("base_music", 9), 0)
	check_eq(Settings.accept("base_music", "xote"), 0)
	Settings.put("base_music", 0)
	m.free()


func test_the_dungeon_tells_what_to_play() -> void:
	var pid := GameSession.local_player_id
	var dungeon := _enter(pid)
	var now := func() -> String: return MusicDirector.pick(MusicDirector.happening(null, _mod("world"), _mod("scenery")))
	check_eq(now.call(), "masmorra")
	var boss: Dictionary = dungeon.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	dungeon.close_room(boss)
	check_eq(now.call(), "chefe", "a sala do chefe fechou")
	dungeon.open_room(boss)
	check_eq(now.call(), "chefe_vencido")
	_mod("world").enter_village(pid, "ludegreens", 12)
	check_eq(now.call(), "vila")
	_mod("world").leave()
	check_eq(now.call(), "titulo")


func test_intensity_rises_with_the_fight_and_waits_to_fall() -> void:
	var pid := GameSession.local_player_id
	_enter(pid)
	var combat := _mod("combat")
	combat.tick(0.0)
	combat.enemies.clear()
	var at: Vector2 = _mod("world").actor(pid).position
	var heat := func() -> float: return MusicDirector.intensity(_mod("world"), combat, pid)
	check_eq(heat.call(), 0.0, "sala vazia")
	var foe := {"id": "x", "def": {"behavior": "perseguidor"}, "state": combat.State.CHASE, "pos": at + Vector2(100, 0), "raged": false, "rank": ""}
	combat.enemies["x"] = foe
	var one: float = heat.call()
	check(one > 0.0, "uma criatura")
	combat.enemies["y"] = foe.merged({"id": "y", "def": {"behavior": "chefe"}, "raged": true}, true)
	check(heat.call() > one + 50.0, "chefe na segunda fase")
	combat.enemies.clear()
	_mod("world").leave()
	var m := _manager()
	m._wanted = 60.0
	_go(m, "masmorra", 2.0)
	check_eq(m.intensity, 60.0)
	m._wanted = 0.0
	_go(m, "masmorra", 3.0)
	check_eq(m.intensity, 60.0, "a criatura caiu, e a música espera")
	_go(m, "masmorra", 8.0)
	check_eq(m.intensity, 0.0)
	m.free()


func test_the_music_page_marks_the_choice() -> void:
	Settings.put("base_music", 0)
	var page := MusicPage.new()
	_root().add_child(page)
	page.choose(2)
	check_eq(page._tags.map(func(l: Label) -> String: return l.text), ["", "", "Em uso"])
	check_eq(Settings.value("base_music"), 2)
	Settings.put("base_music", 0)
	page.free()


## O bar abafa a própria faixa sem recomeçar, e a troca não passa pela base.
func test_the_bar_is_heard_through_the_wall() -> void:
	var m := _manager()
	_go(m, "vila")
	var bar := Node.new()
	_root().add_child(bar)
	m.claim(bar, "ela_foi_embora", 0.2)
	_go(m, "vila")
	check_eq(_playing(m), ["ela_foi_embora"])
	var player: AudioStreamPlayer = m._voices.ela_foi_embora.player
	var muffled: float = m._filter.cutoff_hz
	var low := player.volume_db
	m.claim(bar, "ela_foi_embora")
	_go(m, "vila")
	check(m._voices.ela_foi_embora.player == player, "entrar no bar recomeçou a música")
	check(m._filter.cutoff_hz > muffled * 4.0 and player.volume_db > low + 2.0, "a porta não abriu o som")
	var heard: Array[String] = []
	m.track_changed.connect(func(id: String) -> void: heard.append(id))
	m.claim(bar, "gaia_interdimensional")
	_go(m, "vila")
	check_eq(heard, ["gaia_interdimensional"], "passou pela base na troca")
	bar.free()
	_go(m, "vila")
	check_eq(_playing(m), ["coracao"])
	m.free()


## A vila começa ao lado do bar: a música do lugar vem primeiro, e a do bar só
## quando a pessoa anda até a porta.
func test_the_bar_waits_for_who_just_arrived() -> void:
	var pid := GameSession.local_player_id
	_enter(pid)
	var world := _mod("world")
	world.enter_village(pid, "ludegreens", 12)
	var scene := BarScene.new()
	var bar := BarMusic.create(scene)
	var door := VillageMap.center_of(world.map.places[BarSite.PLACE])
	world.actor(pid).position = door + Vector2(0, 80)
	check_eq(bar.openness(), -1.0, "tocou na chegada")
	world.actor(pid).position = door + Vector2(0, 70)
	check_eq(bar.openness(), -1.0, "tocou com um passo")
	world.actor(pid).position = door + Vector2(0, 40)
	check(bar.openness() > 0.0, "não tocou perto da porta")
	world.actor(pid).position = door + Vector2(0, 80)
	check(bar.openness() > 0.0, "parou sem a pessoa se afastar")
	world.enter_village(pid, "ludegreens", 13)
	door = VillageMap.center_of(world.map.places[BarSite.PLACE])
	world.actor(pid).position = door + Vector2(0, 80)
	check_eq(bar.openness(), -1.0, "tocou ao chegar em outro mapa")
	world.actor(pid).position = door + Vector2(0, 200)
	bar.openness()
	world.actor(pid).position = door + Vector2(0, 80)
	check(bar.openness() > 0.0, "não tocou para quem se afastou e voltou")
	bar.free()
	scene.free()
	world.leave()


## As cinco do Bora Bora têm de 2 a 4 minutos, andamento lento, e giram todas.
## Em algumas sementes a chegada aos arredores é bem em cima da porta: distância 0.
func test_the_bar_waits_even_at_its_door() -> void:
	var pid := GameSession.local_player_id
	_enter(pid)
	var world := _mod("world")
	world.enter_village(pid, "ludegreens", 12)
	var scene := BarScene.new()
	var bar := BarMusic.create(scene)
	var door := VillageMap.center_of(world.map.places[BarSite.PLACE])
	world.actor(pid).position = door
	for i in 3:
		check_eq(bar.openness(), -1.0, "tocou na chegada, em cima da porta")
	world.actor(pid).position = door + Vector2(0, 60)
	check_eq(bar.openness(), -1.0, "tocou ao se afastar")
	world.actor(pid).position = door + Vector2(0, 10)
	check(bar.openness() > 0.0, "não tocou na volta")
	bar.free()
	scene.free()
	world.leave()


func test_the_bar_songs() -> void:
	var all := BarMusic.songs()
	check_eq(all.size(), 5)
	for id: String in all:
		var def := DataRegistry.get_def("music_tracks", id)
		var long := (load(def.file) as AudioStream).get_length()
		check(long >= 120.0 and long <= 240.0, "%s dura %d s" % [id, long])
		check(def.bpm >= 70 and def.bpm <= 95 and not def.base, id)
	var heard := {}
	for i in all.size():
		BarMusic.skip()
		heard[BarMusic.song] = true
		check(BarMusic.left > 60.0, "sem tempo para tocar")
	check_eq(heard.size(), 5, "alguma não toca")
	check(BarMusic.from_door(10.0) > BarMusic.from_door(100.0) and BarMusic.from_door(100.0) > 0.0, "não abafa com a distância")
	check_eq(BarMusic.from_door(150.0), -1.0)
	check(BarMusic.from_door(150.0, true) >= 0.0, "troca na beirada")
