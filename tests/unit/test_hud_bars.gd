extends TestCase
## Barra de XP e botão de domínio.

const Hud := preload("res://scripts/ui/scrap_hud.gd")


class FakeDomain extends RefCounted:
	var clash := 0.0
	var intro := 0.0
	var left := 0.0
	var owner := ""


func _info(over := {}) -> Dictionary:
	return {"kind": "taroba", "charge": 40.0, "cool": 0.0, "fatigue": 0.0}.merged(over, true)


func test_domain_states() -> void:
	var hud := Hud.new()
	hud._pid = "eu"
	var d := FakeDomain.new()
	var s: Dictionary = hud.state(d, _info())
	check(s.note == "40%" and not s.ready and s.part == 0.4, "carregando")
	s = hud.state(d, _info({"charge": 99.9}))
	check(s.note == "99%" and not s.ready, "não arredonda para cheia")
	check(hud.state(d, _info({"charge": 100.0})).ready, "pronta")
	s = hud.state(d, _info({"charge": 100.0, "cool": 12.2}))
	check(s.seconds == 13 and s.dim and not s.ready and s.part == 1.0, "na recarga, a carga continua à vista")
	check_eq(hud.state(d, _info({"cool": 90.0, "fatigue": 5.0})).title, "Fadiga")
	d.owner = "outro"
	check_eq(hud.state(d, _info({"charge": 100.0})).title, "Disputar!")
	d.owner = "eu"
	d.left = 30.0
	s = hud.state(d, _info({"charge": 0.0}))
	check(s.hot and s.part == 0.5 and s.note == "30 s", "ativo")
	d.clash = 2.5
	check_eq(hud.state(d, _info()).title, "Toque!")


func test_every_domain_has_color_and_icon() -> void:
	for kind: String in preload("res://scripts/combat/scrap_domain.gd").NAMES:
		check(DomainMeter.COLORS.has(kind), "sem cor: " + kind)
		if DataRegistry.get_def("boss_domains", kind).is_empty():  # o chefe não tem botão
			check(ResourceLoader.exists("res://assets/ui/poder_%s.png" % kind), "sem desenho: " + kind)


func test_xp_bar_follows_and_flashes() -> void:
	var bar := XpBar.new()
	bar.refresh(50, 100, 3, 0.1)
	check_eq(bar._shown, 0.5)  # ao abrir o jogo, a barra já aparece no lugar
	bar.refresh(90, 100, 3, 0.1)
	check(bar._shown > 0.5 and bar._shown < 0.9, "o ganho assenta aos poucos")
	check_eq(bar._flash, 0.0)
	bar.refresh(5, 200, 4, 0.1)
	check(bar._flash > 0.0, "subir de nível acende")
	for i in 40:
		bar.refresh(5, 200, 4, 0.1)
	check(bar._flash == 0.0 and is_equal_approx(bar._shown, 0.025), "e assenta")
	check(PixelBar.wide("35355/35355") <= XpBar.FRAME.size.x - 4.0, "o maior número não cabe")
	bar.free()
