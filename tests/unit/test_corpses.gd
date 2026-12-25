extends TestCase
## Módulo 09: quem foi derrotado fica caído no chão até renascer (CorpseView).

const DEAD := 8
const ALIVE := 0


func _foe(type: String, state := ALIVE) -> Dictionary:
	return {"id": type, "def": DataRegistry.get_def("enemies", type), "pos": Vector2(40, 60), "dir": Vector2.RIGHT, "state": state, "fades": 0.0, "raged": false}


func test_every_enemy_has_a_body() -> void:
	check_eq(ModuleRegistry.get_module("combat").State.DEFEATED, DEAD, "número do estado")
	for def in DataRegistry.list_defs("enemies"):
		if def.behavior == Training.DUMMY:
			continue  # os bonecos de treino não morrem
		for raged: bool in ([false, true] if def.has("rage_sprite") else [false]):
			var path := CorpseView.art({"def": def, "raged": raged})
			check(ResourceLoader.exists(path), "%s sem corpo: %s" % [def.id, path])
			if ResourceLoader.exists(path):
				var used := Hd.image(load(path)).get_used_rect()
				check(used.size.x >= 8 and used.end.y == Hd.image(load(path)).get_height(), "corpo fora do chão: " + path)


func test_body_stays_until_it_rises_again() -> void:
	var view := CorpseView.new()
	var foe := _foe("lobo")
	var all := {"lobo": foe}
	view.refresh(all, DEAD, 1.0, {})
	check_eq(view.count(), 0, "corpo de quem está vivo")
	foe.state = DEAD
	view.refresh(all, DEAD, 2.0, {})
	check_eq(view.count(), 0, "caiu antes do golpe")
	view.refresh(all, DEAD, 3.0, {})
	check_eq(view.count(), 1, "não ficou no chão")
	check_eq((view.get_child(0) as Sprite2D).position, foe.pos)
	view.refresh(all, DEAD, 300.0, {})
	check_eq(view.count(), 1, "sumiu com o tempo")
	foe.state = ALIVE
	view.refresh(all, DEAD, 301.0, {})
	check_eq(view.count(), 0, "o corpo ficou depois de renascer")
	foe.state = DEAD
	view.refresh(all, DEAD, 302.0, {})
	view.refresh(all, DEAD, 304.0, {})
	check_eq(view.count(), 1, "segunda queda")
	view.refresh({}, DEAD, 305.0, {})
	check_eq(view.count(), 0, "ficou depois de sair do lugar")
	view.free()


func test_who_arrives_later_sees_it_at_once() -> void:
	var view := CorpseView.new()
	view.refresh({"lobo": _foe("lobo", DEAD)}, DEAD, 1.0, {})
	check_eq(view.count(), 1)
	view.free()


func test_copies_leave_nothing_and_there_is_a_limit() -> void:
	var view := CorpseView.new()
	var copy := _foe("lobo", DEAD)
	copy.fades = 0.4
	view.refresh({"lobo": copy}, DEAD, 1.0, {})
	check_eq(view.count(), 0, "a cópia deixou corpo")
	var many := {}
	for i in CorpseView.MAX + 15:
		many[str(i)] = _foe("lobo", DEAD)
	view.refresh(many, DEAD, 2.0, {})
	view.refresh(many, DEAD, 3.0, {})
	check_eq(view.count(), CorpseView.MAX, "limite")
	view.free()
