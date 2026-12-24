extends SceneTree
## Desenha os símbolos dos objetivos de grupo (data/room_goals.json), em 24x24.
##   godot --headless --path . -s tools/sprites/simbolos_grupo.gd

const COLORS := {"o": "1b1424", "c": "6fe3ff", "w": "e8fbff", "r": "ff6b5a", "d": "a23a44", "y": "ffcb54", "g": "b9b3cf", "p": "8f7fb8", "s": "6d5a86"}
const ART := {
	"selos": [
		"............", "...oo..oo...", "..occoocco..", ".ocwco.cwco.", ".occcoocccoo", "..occoocco..",
		"...oo..oo...", "...oppppo...", "..opp..ppo..", "..opp..ppo..", "...oppppo...", "....oooo....",
	],
	"travessia": [
		".....oo.....", "....owwo....", "...owccwo...", "..owccccwo..", "...occcco...", "....occo....",
		".....oo.....", "..oooooooo..", "..osssssso..", "...oppppo...", "..oppppppo..", "..oooooooo..",
	],
	"espelhos": [
		"...oooooo...", "..oyyyyyyo..", ".oyowwccoyo.", ".oyowcccoyo.", ".oyocooo.yo.", ".oyccoocc.yo",
		".oyccoccoyo.", ".oyoccccoyo.", ".oyyooooyyo.", "..oyyyyyyo..", "...ooyyoo...", "...oyyyyo...",
	],
	"correntes": [
		".ooo........", "ogggo.......", "og.goo......", "ogggggo.....", ".ooog.go....", "...oggggo...",
		"....og.ooo..", "....oggggo..", ".....ooog.o.", ".......og.go", ".......ogggo", "........ooo.",
	],
	"pacto": [
		".....oo.....", "....oyyo....", "...oyrryo...", "...orrrro...", "...odrrdo...", "....oddo....",
		"..oooooooo..", ".osssssssso.", "..opprrppo..", "..opprrppo..", ".oppppppppo.", ".oooooooooo.",
	],
}


func _init() -> void:
	for id: String in ART:
		var image := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var mark: String = ART[id][y / 2][x / 2]
				if COLORS.has(mark):
					image.set_pixel(x, y, Color(COLORS[mark]))
		image.save_png("res://assets/masmorras/objetivos/simbolo_%s.png" % id)
	quit()
