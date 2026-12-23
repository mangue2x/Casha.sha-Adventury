extends TestCase
## Módulo 09: sons de ambiente por lugar, água por perto e o volume próprio.

const Manager := preload("res://scripts/audio/ambient_manager.gd")


func _manager() -> Node:
	var m: Node = Manager.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(m)
	m.set_process(false)
	return m


func _pass(m: Node, seconds := 3.0) -> void:
	for i in ceili(seconds / 0.05):
		m.advance(0.05)


func test_every_place_uses_real_sounds() -> void:
	for def: Dictionary in DataRegistry.list_defs("ambient_places"):
		for id: String in def.layers:
			check(DataRegistry.has_def("ambients", id), "%s em %s" % [id, def.id])
			check(def.layers[id] > 0.0 and def.layers[id] <= 1.0, "volume de %s em %s" % [id, def.id])
	for def: Dictionary in DataRegistry.list_defs("ambients"):
		check(load(def.file) is AudioStreamOggVorbis, "arquivo de " + def.id)


func test_the_region_changes_the_sound() -> void:
	check(Manager.place_of(VillageMap.generate("ardor", 3)).has("brasa"), "Ardor é vulcânica")
	check(Manager.place_of(VillageMap.generate("piratobas", 3)).has("ondas"), "Piratobas é praia")
	check(Manager.place_of(VillageMap.generate("ludegreens", 3)).has("mata"), "Ludegreens é verde")
	check(Manager.place_of(DungeonMap.generate("ludegreens", 3)).has("caverna"), "masmorra")
	for region: Dictionary in DataRegistry.list_defs("regions"):
		var map := VillageMap.new()
		map.region_id = region.id
		for area: String in ["vila", "arredores", "masmorra"]:
			map.area = area
			check(not Manager.place_of(map).is_empty(), "silêncio em %s, %s" % [region.id, area])


func test_water_grows_with_the_distance() -> void:
	var map := VillageMap.generate("ludegreens", 3)
	var shore := VillageMap.center_of(VillageMap.FISHING_SPOTS[0][0])
	var close: float = Manager.water_level(map, shore)
	var middle: float = Manager.water_level(map, shore - Vector2(64, 0))
	check(close > middle and middle > 0.0, "%s e %s" % [close, middle])
	check_eq(Manager.water_level(map, VillageMap.center_of(VillageMap.PORTAL_CELL)), 0.0, "longe do lago")


func test_sounds_come_and_leave() -> void:
	var m := _manager()
	m.wanted = {"passaros": 0.6, "vento": 0.4}
	_pass(m)
	check(is_equal_approx(m._voices.passaros.level, 0.6), "pássaros")
	m._inside = true
	_pass(m)
	check(m._voices.passaros.level < 0.3, "dentro de casa chega menos")
	m._inside = false
	_pass(m)
	m.wanted = {"caverna": 1.0}
	_pass(m, 0.5)
	check_eq(m._voices.size(), 3, "a passagem é suave")
	_pass(m)
	check_eq(m._voices.keys(), ["caverna"], "o resto sai da memória")
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Ambiente"), 0, false)
	m.free()


func test_the_volume_has_its_own_channel() -> void:
	Settings.put("ambient_volume", 0.3)
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambiente"))), 0.3), "canal Ambiente")
	Settings.put("ambient_volume", Settings.OPTIONS.ambient_volume[0])
