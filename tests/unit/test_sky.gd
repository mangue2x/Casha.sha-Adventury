extends TestCase
## Módulo 04: o relógio do mundo, o clima de cada região e o que a rede leva.

const Clock := preload("res://scripts/scenery/sky_module.gd")
const Ambient := preload("res://scripts/audio/ambient_manager.gd")


func _sky(at := 450.0) -> GameModule:
	var sky: GameModule = Clock.new()
	sky._loose = {"minutes": at}
	return sky


func test_a_day_lasts_24_real_minutes() -> void:
	var sky := _sky()
	check_eq(sky.clock(), "07h30")
	check_eq(sky.day(), 1)
	if not ModuleRegistry.get_module("save").campaign.is_empty():
		return
	for i in 24 * 60:
		sky.tick(1.0)
	check_eq(sky.clock(), "07h30")
	check_eq(sky.day(), 2)


func test_hours_and_the_night() -> void:
	for pair: Array in [[0.0, true], [359.0, true], [361.0, false], [720.0, false], [1109.0, false], [1111.0, true]]:
		check_eq(_sky(pair[0]).is_night(), pair[1], "minuto %d" % pair[0])
	check(_sky(23 * 60.0).between(22, 4) and _sky(60.0).between(22, 4), "a faixa atravessa a meia-noite")
	check(not _sky(12 * 60.0).between(22, 4), "meio-dia")


func test_old_and_broken_saves_start_in_the_morning() -> void:
	for saved: Dictionary in [{}, {"minutes": null}, {"minutes": "dez"}]:
		var sky: GameModule = Clock.new()
		sky._loose = saved
		check_eq(sky.clock(), "07h30", str(saved))


func test_weather_is_the_same_after_reopening() -> void:
	var kinds := {}
	for turn in 400:
		var id: String = Clock.weather_at(77, "igarasselva", turn)
		check_eq(id, Clock.weather_at(77, "igarasselva", turn))
		kinds[id] = int(kinds.get(id, 0)) + 1
	check_eq(kinds.size(), DataRegistry.list_defs("weathers").size(), "todo clima aparece: %s" % kinds)
	check_eq(Clock.weather_at(77, "igarasselva", 0), "sol", "a campanha começa com sol")


func test_every_region_has_its_climate() -> void:
	for region: Dictionary in DataRegistry.list_defs("regions"):
		check(not Clock.climate(region.id).is_empty(), region.id)
	check(Clock.climate("ardor") != Clock.climate("piratobas"), "o vulcão não chove como a praia")


func test_the_light_never_hides_the_ground() -> void:
	var least := Color(str(Clock.rules().darkest))
	for def: Dictionary in DataRegistry.list_defs("weathers"):
		for step in 97:
			var c: Color = Clock.light(step / 4.0, Color(str(def.tint)))
			check(c.r >= least.r and c.g >= least.g and c.b >= least.b and c.a == 1.0, "%s às %.2f" % [def.id, step / 4.0])
	check_eq(Clock.light(12.0, Color.WHITE), Color.WHITE, "meio-dia com sol")
	check(Clock.light(0.0, Color.WHITE).is_equal_approx(Clock.light(24.0, Color.WHITE)), "meia-noite sem salto")


func test_the_friend_gets_the_hour_and_refuses_garbage() -> void:
	var sky: GameModule = Clock.new()
	sky.net_apply({"minutes": 900.5, "weather": "chuva"})
	check_eq(sky._seen, {"minutes": 900.5, "weather": "chuva"})
	for bad: Variant in [null, [], {}, {"minutes": "x", "weather": "sol"}, {"minutes": NAN, "weather": "sol"}, {"minutes": 5, "weather": "neve"}]:
		sky.net_apply(bad)
	check_eq(sky._seen.minutes, 900.5, "pacote ruim não muda nada")
	var a := _sky(900.0)
	var b := _sky(914.0)
	var c := _sky(915.0)
	check_eq(a.net_key(), b.net_key(), "não envia a cada minuto")
	check(a.net_key() != c.net_key(), "envia a cada quinze")


func test_night_and_rain_change_the_sounds() -> void:
	var mix := {"passaros": 0.8, "vento": 0.3}
	check_eq(Ambient.under_the_sky(mix, 0.0, 0.0), mix, "de dia, com sol, nada muda")
	var night: Dictionary = Ambient.under_the_sky(mix, 1.0, 0.0)
	check(night.passaros == 0.0 and night.grilos > 0.0, "noite")
	var storm: Dictionary = Ambient.under_the_sky(mix, 0.0, 1.0)
	check(storm.passaros < 0.3 and storm.chuva == 1.0, "tempestade")
	check(not Ambient.under_the_sky({"brasa": 0.7}, 1.0, 0.0).has("grilos"), "sem bicho no vulcão")
