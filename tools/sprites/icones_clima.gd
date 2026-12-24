extends SceneTree
## Desenha os ícones do relógio: sol, lua e cada clima de data/weathers.json.
##   godot --headless --path . -s tools/sprites/icones_clima.gd

const COLORS := {"o": "1b1424", "y": "ffcb54", "l": "ffeaa0", "m": "c9d4f4", "n": "8f9fd0", "w": "e4e9f0", "g": "aab4c4", "b": "6fb7ee"}
const ART := {
	"sol": [
		".....yy.....", ".yy..yy..yy.", ".yy......yy.", "....oooo....", "...oyyyyo...", "yy.oyllyo.yy",
		"yy.oyllyo.yy", "...oyyyyo...", "....oooo....", ".yy......yy.", ".yy..yy..yy.", ".....yy.....",
	],
	"lua": [
		"....oooo....", "..oommo.....", ".ommmo......", ".ommo.......", "ommmo.......", "ommmo.......",
		"ommmmo......", "ommmmmo..oo.", ".ommmmmoomo.", ".onmmmmmmno.", "..oonnnnoo..", "....oooo....",
	],
	"nublado": [
		"............", "....ooo.....", "...owwwo....", "..owwwwwoo..", ".oowwwwwwwo.", "owwwwwwwwwwo",
		"owwwwwwwwwgo", "oggwwwwwwggo", ".oggggggggo.", "..oooooooo..", "............", "............",
	],
	"neblina": [
		"............", "..oooooooo..", ".owwwwwwwwo.", "..oooooooo..", "............", "oooooooooo..",
		"oggggggggggo", "..oooooooooo", "............", ".oooooooo...", "owwwwwwwwo..", ".oooooooo...",
	],
	"chuva": [
		"....ooo.....", "..oowwwoo...", ".owwwwwwwoo.", "owwwwwwwwwwo", "oggwwwwwwggo", ".oggggggggo.",
		"..oooooooo..", "...b..b..b..", "..b..b..b...", "............", ".b..b..b....", "b..b..b.....",
	],
	"tempestade": [
		"....ooo.....", "..oogggoo...", ".ogggggggoo.", "oggggggggggo", "oggggggggggo", ".oooooooooo.",
		"..b.oyyo.b..", ".b.oyyo.b...", "...oyyyyo...", ".b..ooyo..b.", "b...oyo..b..", "....oo......",
	],
}


func _init() -> void:
	for id: String in ART:
		var image := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var mark: String = ART[id][y][x]
				if COLORS.has(mark):
					image.set_pixel(x, y, Color(COLORS[mark]))
		image.save_png("res://assets/ui/clima_%s.png" % id)
	quit()
