extends SceneTree
## Desenha o ícone do volume de ambiente (uma folha), no estilo de gen_menu.py.
##   godot --headless --path . -s tools/sprites/icone_ambiente.gd

const COLORS := {"v": "6fb04a", "c": "a8d86a", "t": "8a5a2b", "o": "1a1024"}
const ART := [
	"................", "..........oooo..", "........ooccvo..", "......ooccvcvo..", ".....occvvcvvo..", "....occvvcvvvo..",
	"...occvvcvvvo...", "...ocvvcvvvvo...", "..ocvvcvvvvo....", "..ocvcvvvvo.....", "..ovcvvvvo......", "..ocvvvoo.......",
	"..otoooo........", ".oto............", ".oo.............", "................",
]


func _init() -> void:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var mark: String = ART[y][x]
			if COLORS.has(mark):
				image.set_pixel(x, y, Color(COLORS[mark]))
	image.save_png("res://assets/ui/icone_ambient_volume.png")
	quit()
