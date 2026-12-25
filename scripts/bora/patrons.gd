class_name Patrons
extends RefCounted
## Módulo 05 — desenho dos frequentadores do salão: a ordem das linhas da folha
## (tools/sprites/modelo02/gerar.py) e os quadros de cada animação.

const ART := "res://assets/bora_bora/salao/"
const SIDE := 32  # o boneco tem o tamanho do jogador; o resto é espaço para os braços
const OFFSET := Vector2(0, -14)  # os pés ficam na linha 29
## Animação: [quadros, quadros por segundo, repete].
const ANIMS := {
	"parado": [6, 3.0, true],
	"sentado": [6, 3.0, true],
	"conversando": [8, 8.0, true],
	"chorando": [8, 7.0, true],
	"limpando": [8, 7.0, true],
	"foto": [8, 4.0, true],
	"suspirando": [10, 5.0, true],
	"mesa": [8, 4.0, true],
	"balancando": [8, 6.0, true],
	"cantando": [8, 6.0, true],
	"rindo": [8, 10.0, true],
	"apontando": [8, 8.0, true],
	"domino": [10, 6.0, true],
	"levantando": [6, 8.0, false],
	"caminhando": [8, 10.0, true],
	"cumprimentando": [8, 8.0, true],
}
## Só o host usa: sentar é levantar de trás para a frente.
const SIT := "sentando"
const THOUGHTS := ["coracao_partido", "lagrimas", "interrogacao", "raiva", "saudade", "musica", "fotografia", "coracao_reconstruido"]

static var _frames := {}


static func frames(npc: String) -> SpriteFrames:
	if _frames.has(npc):
		return _frames[npc]
	var sheet := Hd.sheet(ART + npc + ".png")
	var out := SpriteFrames.new()
	out.remove_animation(&"default")
	var row := 0
	for anim: String in ANIMS:
		out.add_animation(anim)
		out.set_animation_speed(anim, ANIMS[anim][1])
		out.set_animation_loop(anim, ANIMS[anim][2])
		for i in int(ANIMS[anim][0]):
			out.add_frame(anim, _cell(sheet, Rect2(i * SIDE, row * SIDE, SIDE, SIDE)))
		row += 1
	_frames[npc] = out
	return out


## Rosto para a caixa de conversa.
static func portrait(npc: String) -> Texture2D:
	return _cell(Hd.sheet(ART + npc + ".png"), Rect2(8, 14, 16, 16))


static func _cell(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	return atlas
