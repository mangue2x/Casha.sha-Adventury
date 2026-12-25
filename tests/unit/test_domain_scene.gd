extends TestCase
## Cena de entrada e de saída dos domínios.

const Domain := preload("res://scripts/combat/scrap_domain.gd")


class FakeDomain extends RefCounted:
	const INTRO := 2.0
	var owner := "eu"
	var intro := 2.0
	var room := Rect2i(10, 10, 12, 9)
	func kind(_pid: String) -> String:
		return "taroba"
	func spot_of(_pid: String, _last: Vector2) -> Vector2:
		return Vector2(250, 220)


class FakeWorld extends GameModule:
	func actor(_pid: String) -> Dictionary:
		return {"position": Vector2(250, 220)}


class FakeView extends Node2D:
	var scene: DomainScene
	var floor_layer := Node2D.new()
	var left := 0.0
	func closing() -> float:
		return left


class FakeCombat extends GameModule:
	var domain := FakeDomain.new()


func _scene(combat: FakeCombat, view: FakeView) -> DomainScene:
	var scene := DomainScene.new()
	view.add_child(view.floor_layer)
	scene.install(combat, [view])
	return scene


func test_circle_opens_over_the_whole_room_and_closes() -> void:
	var combat := FakeCombat.new()
	var world := FakeWorld.new()
	var view := FakeView.new()
	var scene := _scene(combat, view)
	var domain := combat.domain
	var corners := [Vector2(160, 160), Vector2(351, 303)]
	scene.refresh(0.05, world)
	check(scene.opening() and not corners.any(scene.reached), "a sala antiga aparece primeiro")
	domain.intro = 0.4
	scene.refresh(0.05, world)
	var half := scene.radius
	check(half > 0.0 and scene.reached(scene.origin), "abre a partir do dono")
	domain.intro = 0.01
	scene.refresh(0.05, world)
	check(scene.radius > half and corners.all(scene.reached), "no fim cobre a sala")
	domain.intro = 0.0
	scene.refresh(0.05, world)
	check(not scene.opening() and not scene.visible, "acabou a entrada")
	domain.owner = ""
	view.left = DomainScene.CLOSE / 2.0
	scene.refresh(0.05, world)
	check(scene.visible and not corners.any(scene.reached) and scene.reached(scene.origin), "fecha em volta do dono")
	view.left = 0.0
	scene.refresh(0.05, world)
	check(not scene.visible, "volta ao normal")
	for node: Node in [scene, view]:
		node.free()


func test_friend_never_sees_it_go_back() -> void:
	var combat := FakeCombat.new()
	var world := FakeWorld.new()
	var view := FakeView.new()
	var scene := _scene(combat, view)
	var last := 9.0
	for told: float in [2.0, 1.95, 1.9]:
		combat.domain.intro = told
		for i in 4:
			scene.refresh(0.016, world)
			check(scene._left <= last and scene._left >= told - DomainScene.FOLLOW - 0.001, "voltou ou correu demais")
			last = scene._left
	for node: Node in [scene, view]:
		node.free()


func test_every_domain_has_a_band() -> void:
	for kind: String in Domain.NAMES:
		var title: String = Domain.NAMES[kind].replace("\n", " ")
		check(not DataRegistry.get_def("lineages", kind).is_empty() or not DataRegistry.get_def("boss_domains", kind).is_empty(), "sem dono: " + kind)
		check(PixelBar.wide(title, DomainBanner.letter(title, 616.0)) <= 616.0, "não cabe: " + title)
	check(DomainScene.band(2.0) == 0.0 and DomainScene.band(1.0) == 1.0 and DomainScene.band(0.0) == 0.0, "a faixa entra e sai")
