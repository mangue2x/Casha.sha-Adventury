extends TestCase
## Avisos em pixel de WarnMarks: mesma área do golpe, somem com ele.


func _foe(type: String, attack := "") -> Dictionary:
	return {"id": type, "type": type, "def": DataRegistry.get_def("enemies", type), "pos": Vector2(40, 40), "dir": Vector2.RIGHT, "spot": Vector2.ZERO,
		"attack": attack, "raged": false, "hen": 0.0, "timer": 0.05, "span": 0.8}


func test_area_is_the_same_of_the_hit() -> void:
	var bite: Vector2 = WarnMarks.areas(_foe("slime"))[0][4]
	check_eq(bite.x, 16.0 + EnemyCombat.BITE_ROOM)
	check(is_equal_approx(bite.y * 2.0, deg_to_rad(EnemyCombat.BITE_ARC)), "ângulo da mordida")
	check(is_equal_approx(WarnMarks.areas(_foe("lobo"))[0][4].x, 210.0 * 0.35), "comprimento do bote")
	check_eq(WarnMarks.areas(_foe("despertaldo", BossHeralds.CAST))[0][4].x, 66.0)
	check_eq(WarnMarks.areas(_foe("renato", "pancada"))[0][4].x, 46.0)
	check_eq(WarnMarks.areas(_foe("quebra_lajes", "tremor"))[0][4].x, 72.0)


## Toda criatura que ataca de perto avisa, e com matéria que existe.
func test_every_enemy_has_a_look() -> void:
	for id: String in DataRegistry.list_ids("enemies"):
		var def: Dictionary = DataRegistry.get_def("enemies", id)
		var moves: Array = def.get("moves", []).map(func(m: Dictionary) -> String: return m.id)
		for attack: String in moves if not moves.is_empty() else ["pancada" if def.behavior == "chefe" else ""]:
			var e := _foe(id, attack)
			var look := WarnMarks.look_of(e)
			check(WarnMarks.TONES.has(look) and WarnMarks.DRAWN.get(look, look) in WarnMarks.STUFF, id + " sem matéria: " + look)
			if def.behavior in ["perseguidor", "investida", "atirador"]:
				check(not WarnMarks.areas(e).is_empty(), id + " sem aviso")
	for kind: String in WarnMarks.BY_HAZARD:
		check(WarnMarks.TONES.has(WarnMarks.look_of_hazard({"kind": kind, "element": ""}, "")), kind)


func test_mark_fades_after_the_hit_and_vanishes_if_it_fails() -> void:
	var marks := WarnMarks.new()
	var e := _foe("slime")
	marks.begin()
	marks.ask_all(e, WarnMarks.areas(e))
	marks.end(0.1)
	check_eq(marks._marks.size(), 1)
	marks.begin()
	marks.end(0.1)
	check_eq(marks._marks.size(), 1, "se desfaz aos poucos")
	marks.begin()
	marks.end(WarnMarks.AFTER)
	check_eq(marks._marks.size(), 0)
	marks.ask_all(e, WarnMarks.areas(e))
	marks.begin()
	marks.end(0.0, [e.id])
	check_eq(marks._marks.size(), 0, "tonta, o golpe não sai")
	marks.free()


func _shot(type: String) -> Dictionary:
	return {"owner": "", "weapon": {"id": type}, "vel": Vector2.RIGHT * 90.0, "pos": Vector2.ZERO}


## Todo tiro de criatura é um objeto da folha; avião, bolha, choro e tiro de jogador têm desenho próprio.
func test_every_shot_is_an_object() -> void:
	check_eq(EnemyShots.SHEET.get_width(), EnemyShots.ART.size() * 16, "uma coluna por objeto")
	for id: String in DataRegistry.list_ids("enemies"):
		check(EnemyShots.kind(_shot(id)) in EnemyShots.ART, id + " atira o quê?")
	check_eq(EnemyShots.kind(_shot("renato")), "bituca")
	check_eq(EnemyShots.kind(_shot("malucaca")), "banana")
	check_eq(EnemyShots.kind(_shot(ReiJokenpo.PLANE)), "")
	check_eq(EnemyShots.kind(_shot("mago").merged({"syn_owner": "x"})), "")
	check_eq(EnemyShots.kind(_shot("mago").merged({"owner": "p1"}, true)), "")
	check_eq(EnemyShots.kind({"owner": "", "weapon": {}, "vel": Vector2.RIGHT}), "")


func test_the_shot_says_who_threw_it() -> void:
	var combat := ModuleRegistry.get_module("combat")
	var before: Array = combat.shots
	combat.shots = []
	combat._enemy_shot(_foe("fumacito").merged({"level": 1, "weak": 0.0}), Vector2.RIGHT)
	check_eq(EnemyShots.kind(combat.shots[0]), "fumaca")
	check_eq(combat._shot_weapon("", "fumacito"), {"id": "fumacito"}, "o convidado recebe o mesmo")
	combat.shots = before
