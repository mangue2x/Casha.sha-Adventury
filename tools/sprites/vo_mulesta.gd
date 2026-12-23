extends SceneTree
## Godot --headless --script tools/sprites/vo_mulesta.gd
## Vó Mulesta: coque branco, óculos, vestido de chita e a mão do tapa, enorme.
const INK := {"x": "211731", "w": "f4efe2", "v": "c9c2d6", "a": "b9764a", "d": "8d5237", "g": "bfe9ff",
	"r": "d8433f", "f": "ffd45e", "p": "f6e3c5", "h": "e58f5e", "l": "ffc08a", "n": "5a3a2a"}
const FRONT := [
	".....xxx........",
	"....xwwvx.......",
	"...xxxwxxxx.....",
	"..xwwwwwwvvx....",
	".xwwwaaaawvvx...",
	".xwaaaaaaaavx...",
	".xaxgxaxgxaax...",
	".xaaaaaaaadx.xx.",
	"..xaawwwadxxxlhx",
	"..xrrppprrxlxlhx",
	".xrfrpppfrxlllhx",
	".xarrrfrrraxhhhx",
	".xxrfrrrfrxaxxx.",
	"..xrrrfrrrrx....",
	"..xxrrrrrrxx....",
	"...xnnxxnnx....."
]


func _init() -> void:
	var sheet := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	for row in 4:
		for frame in 6:
			for y in 16:
				assert(str(FRONT[y]).length() == 16, "linha torta: %d" % y)
				for x in 16:
					var key: String = FRONT[y][x]
					if key == ".":
						continue
					if row == 1 and x > 1 and x < 11 and y in [4, 5, 6, 7, 8]:  # de costas, só cabelo
						key = "v" if x > 8 else "w"
					elif row >= 2 and y == 6 and x in [3, 4]:  # de lado, uma lente só
						key = "a"
					if y == 15 and ((frame == 2 and x < 7) or (frame == 4 and x > 6)):
						continue
					var down := 1 if frame % 2 == 1 and y < 9 and x < 12 else 0
					sheet.set_pixel(frame * 16 + (15 - x if row == 3 else x), row * 16 + y + down, Color(INK[key]))
	quit(sheet.save_png("res://assets/characters/npcs/vo_mulesta.png"))
