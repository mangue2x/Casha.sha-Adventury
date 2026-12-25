class_name DownedFrames
extends RefCounted
## Módulo 09 — queda, rastejo, reanimação e volta de cada personagem. Os quadros
## saem da folha do próprio jogador (ver CharacterComposer.base_sheet), então o
## rosto, a roupa, a cor e os acessórios são sempre os dele.
##
## Quadros de 24x24 no mundo (48x48 pixels, ver Hd), com o chão na última linha. O caído fica com a cabeça para a
## esquerda; quem rasteja e quem reanima olha para a direita. A cena espelha.

const SIDE := 24
const PX := SIDE * Hd.SCALE  # lado do quadro em pixels
const BODY := 16 * Hd.SCALE  # lado do quadro do personagem
const OFFSET := Vector2(0, -10)  # os pés caem no mesmo ponto dos quadros de 16
const PREFIX := "corpo_"
## Animação -> [quadros, quadros por segundo, repete].
const ANIMATIONS := {
	"queda": [10, 14.0, false], "respira": [8, 5.0, true], "rasteja": [8, 8.0, true], "ajuda": [6, 8.0, true],
	"ajoelha": [6, 15.0, false], "reanima": [12, 12.0, true], "levanta": [8, 14.0, false],
}
const FALL := [[0, 0], [8, 0], [-10, 0], [-28, 1], [-52, 1], [-74, 1], [-90, 3], [-90, 0], [-90, 1], [-90, 0]]  # [graus, altura]
const RISE := [[-90, 0], [-70, 0], [-46, 0]]  # e o resto se levanta do joelho
const KNEEL := [1, 2, 3, 4, 5, 4]
const PRESS := [0, 0, 1, 1, 2, 2, 2, 1, 1, 0, 0, 0]
const CRAWL := [[0, 0], [1, 0], [2, 0], [3, 1], [3, 2], [2, 3], [1, 2], [0, 1]]  # avanço da frente e das pernas
const BREATH := [[0, 0], [1, 0], [1, 1], [1, 1], [1, 1], [0, 1], [0, 0], [0, 0]]  # peito e cabeça
const WAVE := [-1, 0, 1, 2, 1, 0]


static func seconds(anim: String) -> float:
	return ANIMATIONS[anim][0] / float(ANIMATIONS[anim][1])


## Acrescenta as sete animações às do personagem.
static func add(frames: SpriteFrames, sheet: Texture2D) -> void:
	var img := Hd.image(sheet)
	var front := _grounded(img.get_region(Rect2i(0, 0, BODY, BODY)))
	var side := _grounded(img.get_region(Rect2i(0, BODY * 2, BODY, BODY)))
	var strips := {"queda": [], "respira": [], "rasteja": [], "ajuda": [], "ajoelha": [], "reanima": [], "levanta": []}
	for pose: Array in FALL:
		strips.queda.append(_turned(front, pose[0], pose[1]))
	var lying := _turned(front, -90, 0)
	for breath: Array in BREATH:
		strips.respira.append(_breathing(lying, breath[0], breath[1]))
	var prone := _turned(side, 90, 0)
	for reach: Array in CRAWL:
		strips.rasteja.append(_crawling(prone, reach[0], reach[1]))
	var skin := _skin(front)
	for sway: int in WAVE:
		strips.ajuda.append(_calling(_turned(front, -62, 0), skin, sway))
	for drop: int in KNEEL:
		strips.ajoelha.append(_kneeling(side, drop))
	for press: int in PRESS:
		strips.reanima.append(_pressing(_kneeling(side, 4 + int(press > 0)), skin, press))
	for pose: Array in RISE:
		strips.levanta.append(_turned(front, pose[0], pose[1]))
	for drop: int in [5, 4, 3, 1, 0]:
		strips.levanta.append(_kneeling(front, drop))
	for anim: String in strips:
		_add(frames, anim, strips[anim])


## O corpo encostado na última linha do quadro.
static func _grounded(body: Image) -> Image:
	var used := body.get_used_rect()
	var out := Image.create(BODY, BODY, false, Image.FORMAT_RGBA8)
	out.blit_rect(body, used, Vector2i(used.position.x, BODY - used.size.y))
	return out


static func _add(frames: SpriteFrames, anim: String, images: Array) -> void:
	var strip := Image.create(PX * images.size(), PX, false, Image.FORMAT_RGBA8)
	for i in images.size():
		strip.blit_rect(images[i], Rect2i(0, 0, PX, PX), Vector2i(i * PX, 0))
	var texture := Hd.half(strip)
	var name := PREFIX + anim
	frames.add_animation(name)
	frames.set_animation_speed(name, ANIMATIONS[anim][1])
	frames.set_animation_loop(name, ANIMATIONS[anim][2])
	for i in images.size():
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * SIDE, 0, SIDE, SIDE)
		frames.add_frame(name, atlas)


static func _blank() -> Image:
	return Image.create(PX, PX, false, Image.FORMAT_RGBA8)


## Gira o corpo, centraliza e apoia no chão, com `lift` pixels de altura.
static func _turned(body: Image, degrees: int, lift: int) -> Image:
	var turned := _blank()
	var turn := deg_to_rad(-degrees)
	for y in PX:
		for x in PX:
			var from := (Vector2(x, y) - Vector2.ONE * (PX - 1) / 2.0).rotated(turn) + Vector2.ONE * (BODY - 1) / 2.0
			var at := Vector2i(from.round())
			if at.x >= 0 and at.y >= 0 and at.x < BODY and at.y < BODY:
				turned.set_pixel(x, y, body.get_pixelv(at))
	var used := turned.get_used_rect()
	var out := _blank()
	out.blit_rect(turned, used, Vector2i((PX - used.size.x) / 2, PX - used.size.y - lift * Hd.SCALE))
	return out


## O peito sobe um pixel, e a cabeça acompanha logo depois.
static func _breathing(lying: Image, chest: int, head: int) -> Image:
	var used := lying.get_used_rect()
	var out := lying.duplicate() as Image
	var middle := used.position.y + used.size.y / 2
	var neck := used.position.x + int(used.size.x * 0.55)
	for part: Array in [[used.position.x, neck, head], [neck, used.end.x - 6, chest]]:
		if part[2] > 0:
			out.blit_rect(lying, Rect2i(part[0], used.position.y, part[1] - part[0], middle - used.position.y), Vector2i(part[0], used.position.y - Hd.SCALE))
	return out


## De bruços: a frente se estica, e as pernas vêm atrás.
static func _crawling(prone: Image, front: int, back: int) -> Image:
	var out := _blank()
	front *= Hd.SCALE
	back *= Hd.SCALE
	var half := PX / 2
	out.blend_rect(prone, Rect2i(0, 0, half, PX), Vector2i(back - 4, 0))
	for gap in range(back, front):  # o corpo esticado não abre buraco
		out.blend_rect(prone, Rect2i(half - 1, 0, 1, PX), Vector2i(half - 4 + gap, 0))
	out.blend_rect(prone, Rect2i(half, 0, half, PX), Vector2i(half + front - 4, 0 if front == back else -Hd.SCALE))
	return out


## Meio sentado, com um braço para o alto.
static func _calling(body: Image, skin: Color, sway: int) -> Image:
	var used := Rect2(Rect2(body.get_used_rect()).position / Hd.SCALE, Rect2(body.get_used_rect()).size / Hd.SCALE)
	var shoulder := Vector2i(int(used.position.x + used.size.x * 0.62), int(used.position.y + used.size.y * 0.45))
	var hand := shoulder + Vector2i(1 + sway, -6)
	for i in 6:
		var at := Vector2i(Vector2(shoulder).lerp(Vector2(hand), i / 5.0).round())
		for x in range(-1, 2):
			_dot(body, at + Vector2i(x, 0), skin if x == 0 else MapArt.OUTLINE)
	for y in range(-3, 1):  # a mão aberta
		for x in range(-1, 3):
			var edge: bool = y == -3 or x in [-1, 2]
			if not (y == -3 and x in [-1, 2]):
				_dot(body, hand + Vector2i(x, y), MapArt.OUTLINE if edge else skin.lightened(0.1))
	return body


## O tronco desce sobre as pernas, e o pé de trás aparece.
static func _kneeling(body: Image, drop: int) -> Image:
	var out := _blank()
	if drop > 0:
		var foot := body.get_region(Rect2i(0, BODY - 4, BODY, 4))
		out.blend_rect(foot, Rect2i(0, 0, BODY, 4), Vector2i(8 - mini(drop, 3) * 2, PX - 4))
	out.blend_rect(body, Rect2i(0, 0, BODY, BODY - drop * 2), Vector2i(8, PX - BODY + drop * 2))
	return out


## As duas mãos à frente, apertando.
static func _pressing(body: Image, skin: Color, press: int) -> Image:
	var at := Vector2i(17, SIDE - 5 + press)
	for y in range(-1, 2):
		for x in range(-1, 3):
			if y == 0 and x < 2:
				_dot(body, at + Vector2i(x, y), skin)
			elif x < 2 or y == 0:
				_dot(body, at + Vector2i(x, y), MapArt.OUTLINE)
	return body


## A cor mais comum do rosto, sem contar o contorno: pele, pelo ou elmo.
static func _skin(front: Image) -> Color:
	var count := {}
	var best := Color("e0a878")
	for y in range(12, 20):
		for x in range(10, 22):
			var c := front.get_pixel(x, y)
			if c.a > 0.9 and c.get_luminance() > 0.25:
				count[c] = int(count.get(c, 0)) + 1
				if count[c] > int(count.get(best, 0)):
					best = c
	return best


## Um ponto do mundo: um quadradinho de pixels.
static func _dot(img: Image, at: Vector2i, color: Color) -> void:
	img.fill_rect(Rect2i(at * Hd.SCALE, Vector2i.ONE * Hd.SCALE), color)
