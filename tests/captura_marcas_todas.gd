extends Node2D
## Folha com o aviso de cada criatura, já no fim, e as matérias dos perigos do chão.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_marcas_todas.tscn -- --pasta=/caminho

const PER := 24
const CELL := Vector2(212, 180)


func _ready() -> void:
	var folder := "user://marcas"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().content_scale_size = Vector2i(1280, 720)
	var list: Array = []
	for id: String in DataRegistry.list_ids("enemies"):
		var def: Dictionary = DataRegistry.get_def("enemies", id)
		if def.behavior == Training.DUMMY or id in ["olorff", "entrosa", "estatua_olorff"]:
			continue
		var attacks: Array = def.get("moves", []).map(func(m: Dictionary) -> String: return m.id)
		if def.has("herald"):
			attacks = [BossHeralds.CAST, ""]
		elif attacks.is_empty():
			attacks = ["pancada"] if def.behavior == "chefe" else [""]
		for attack: String in attacks:
			var e := {"id": id + attack, "type": id, "def": def, "attack": attack, "dir": Vector2.RIGHT, "raged": false, "timer": 0.3, "span": 1.0, "pos": Vector2.ZERO, "spot": Vector2(30, 0)}
			var found := WarnMarks.areas(e)
			if not found.is_empty() and (list.is_empty() or attack != "" or not def.has("herald")):
				list.append([id + " " + attack, found])
	for kind: String in WarnMarks.BY_HAZARD:
		list.append([kind, [[WarnMarks.Shape.DISC, WarnMarks.look_of_hazard({"kind": kind, "element": "fogo"}, ""), Vector2.ZERO, Vector2.RIGHT, Vector2(24, 0), 0.7]]])
	for page in ceili(float(list.size()) / PER):
		var root := Node2D.new()
		add_child(root)
		var back := ColorRect.new()
		back.color = Color("4a4754") if page % 2 == 0 else Color("6f8a52")
		back.size = Vector2(1280, 720)
		root.add_child(back)
		for i in mini(PER, list.size() - page * PER):
			var item: Array = list[page * PER + i]
			var at := Vector2(i % 6, floori(i / 6.0)) * CELL
			var marks := WarnMarks.new()
			marks.scale = Vector2(1.3, 1.3)
			root.add_child(marks)
			var wide: bool = item[1][0][0] != WarnMarks.Shape.DISC
			marks.position = at + Vector2(24 if wide else 106, 95)
			for k in item[1].size():
				marks.callv("ask", [str(k)] + item[1][k])
			var name_ := Label.new()
			name_.text = item[0]
			name_.position = at + Vector2(4, 2)
			name_.add_theme_font_size_override("font_size", 13)
			root.add_child(name_)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [folder, page])
		root.free()
	get_tree().quit()
