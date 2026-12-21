extends TestCase

func test_action_sheets() -> void:
	for race in ["humano", "sylvan", "terrano", "umbrano", "feral", "aquaris"]:
		var path: String = "res://assets/characters/modular/exemplos/%s_acoes.png" % race
		var texture: Texture2D = load(path)
		check(texture != null, "folha ausente: " + path)
		if texture == null:
			continue
		var frames := CharacterSpriteBuilder.build_actions(texture)
		check(frames != null, "folha inválida: " + path)
		if frames == null:
			continue
		for direction in CharacterSpriteBuilder.DIRECTIONS:
			for action in {"atacar": 3, "dano": 1, "queda": 2, "pocao": 2, "item": 2}:
				var animation: String = action + "_" + direction
				check_eq(frames.get_frame_count(animation), {"atacar": 3, "dano": 1,
					"queda": 2, "pocao": 2, "item": 2}[action], animation)
				check(not frames.get_animation_loop(animation), animation)
