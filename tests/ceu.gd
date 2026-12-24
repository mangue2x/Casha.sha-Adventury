extends "res://tests/transicoes.gd"
## Passeio pelas horas e pelos climas, no jogo de verdade.
##   godot --headless --path . res://tests/ceu.tscn -- --papel=ceu
## Com --fotos=pasta e uma janela, grava uma imagem de cada hora e clima.

const HOURS := {"manha": 8.0, "tarde": 13.0, "entardecer": 18.0, "noite": 22.0}

var _sky: GameModule


func _play_ceu() -> void:
	_sky = ModuleRegistry.get_module("sky")
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Tonho")
	GameSession.request("combat.set_class", {"id": ""}, func(_r: Dictionary) -> void: pass)
	_go_through_portal()
	await _settled("vila")
	_check(_sky.weather() == "sol" and _sky.clock().begins_with("07h"), "a aventura não começou de manhã, com sol: %s" % _sky.clock())
	var before: float = _sky.minutes()
	await _wait(3.0)
	_check(absf(_sky.minutes() - before - 3.0) < 1.0, "o relógio andou %.1f minutos em 3 s" % (_sky.minutes() - before))
	for id: String in HOURS:
		await _look("sol", HOURS[id], id)
	# A aventura começa numa região sorteada. Em Ardor não há pássaros nem mata, então nem grilos.
	var place := AmbientManager.place_of(_world.map)
	_check(AmbientManager.wanted.has("grilos") == (place.has("passaros") or place.has("mata")) and AmbientManager.wanted.get("passaros", 0.0) == 0.0, "sons da noite: %s, %s" % [AmbientManager.wanted, _sky.clock()])
	for id: String in ["nublado", "neblina", "chuva", "tempestade"]:
		await _look(id, 13.0, id)
		_check(AmbientManager.wanted.has("chuva") == (id in ["chuva", "tempestade"]), "som de chuva em %s" % id)
	await _look("tempestade", 22.0, "tempestade_noite")
	await _leave_by("arredores")
	await _wait(0.4)
	await _photo("arredores_noite")
	await _leave_by("masmorra", "ruinas_fumaca")
	await _wait(0.4)
	_check(not _scene()._sky_view.visible and _scene()._sky_view._light.color == Color.WHITE, "chove ou anoitece dentro da masmorra")
	_check(not AmbientManager.wanted.has("chuva"), "som de chuva na masmorra")
	await _photo("masmorra")


## Leva o relógio até um dia em que faz este clima nesta hora.
func _look(weather: String, hour: float, what: String) -> void:
	var region: String = _world.map.region_id
	var world_seed := int(ModuleRegistry.get_module("save").campaign.seed)
	var turns := int(1440.0 / float(_sky.rules().block))
	for day in range(1, 400):
		if _sky.weather_at(world_seed, region, day * turns + int(hour * 60.0 / float(_sky.rules().block))) == weather:
			_sky._book()["minutes"] = day * 1440.0 + hour * 60.0
			break
	_check(_sky.weather() == weather, "não achei %s" % weather)
	_scene()._sky_view.arrive()
	await _wait(0.6)
	var want: Color = _sky.light(_sky.hour(), Color(str(_sky.weather_def().tint)))
	var now: Color = _scene()._sky_view._light.color
	_check(absf(now.r - want.r) + absf(now.g - want.g) + absf(now.b - want.b) < 0.03, "luz de %s: %s, esperada %s" % [what, now, want])
	_check(ModuleRegistry.get_module("scenery").dark.is_empty() == (hour >= 18.0), "lampiões às %s h" % hour)
	_check(_scene().minimap.clock.text == _sky.clock(), "relógio na tela")
	print("OK    céu: %s, %s" % [what, _sky.clock()])
	await _photo(what)
