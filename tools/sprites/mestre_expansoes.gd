extends SceneTree
## Godot --headless --script tools/sprites/mestre_expansoes.gd
## Quimono de cobre, barba de prata e bastão com núcleo de jade.
const INK := {"x":"211731","p":"413057","r":"aa4936","o":"f19c42","g":"ffdf82",
	"t":"15978b","j":"76ffcd","w":"fff6d9","b":"9793bd","s":"a05b49","a":"efac76"}
const FRONT := [
	"......xxx.......",
	".....xogox...x..",
	"....xrgggrx.xjx.",
	"...xppprpppxjtjx",
	"..xgggggggggxjx.",
	"...xasaaaax.xox.",
	"...xwxaxaWx.xrx.",
	"...xbawawbx.xox.",
	"..xrtbwwbtrx.sx.",
	".xortpwwptroxax.",
	".xatpxbbxptxxrx.",
	"..xxggjtggx.xox.",
	"...xptrrtpx.xrx.",
	"..xptxooxptxxox.",
	"..xxxppppxxxxrx.",
	"...xrrxxrrx..x.."
]

func _init() -> void:
	var sheet := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	for row in 4:
		for frame in 6:
			for y in 16:
				for x in 16:
					var key := str(FRONT[y][x]).to_lower()
					if key == ".":
						continue
					if row == 1 and y in [5,6,7,8,9,10] and x >= 4 and x <= 9:
						key = "b" if y < 8 else ("g" if x == 7 else "p")
					if row >= 2 and y == 6:
						key = "x" if x == 9 else ("a" if x in [7,8] else key)
					if key == "j" and frame % 2 == 1:
						key = "w"
					var dx := 15 - x if row == 3 else x
					var dy := y + (1 if frame % 2 == 1 and y < 10 and x < 12 else 0)
					if y == 15 and ((frame == 2 and x < 7) or (frame == 4 and x > 7 and x < 12)):
						continue
					sheet.set_pixel(frame * 16 + dx, row * 16 + dy, Color(INK[key]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/characters/npcs"))
	quit(sheet.save_png("res://assets/characters/npcs/mestre_expansoes.png"))
