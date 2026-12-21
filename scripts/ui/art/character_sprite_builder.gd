## CharacterSpriteBuilder — Casha.sha Adventury (Manguex Development)
## Módulo 09 (Arte). Converte uma folha de sprites de personagem (padrão v0.1)
## em SpriteFrames para AnimatedSprite2D.
##
## Padrão da folha (ver STYLE.md):
##   quadro 16x16; linhas = down, up, right, left; colunas = idle_0, idle_1, walk_0..walk_3
## Animações geradas: idle_down, idle_up, idle_right, idle_left, walk_down, ... (8 no total)
class_name CharacterSpriteBuilder
extends RefCounted

const FRAME_SIZE := Vector2i(16, 16)
const DIRECTIONS: Array[String] = ["down", "up", "right", "left"]
const ANIMATIONS := {
	"idle": {"columns": [0, 1], "fps": 2.0, "loop": true},
	"walk": {"columns": [2, 3, 4, 5], "fps": 8.0, "loop": true},
}

## Monta SpriteFrames a partir da textura da folha. Retorna null se o tamanho for inválido.
static func build(sheet: Texture2D) -> SpriteFrames:
	if sheet == null:
		push_error("CharacterSpriteBuilder: folha nula")
		return null
	var expected := Vector2i(FRAME_SIZE.x * 6, FRAME_SIZE.y * DIRECTIONS.size())
	if Vector2i(sheet.get_size()) != expected:
		push_error("CharacterSpriteBuilder: tamanho %s, esperado %s" % [sheet.get_size(), expected])
		return null
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in DIRECTIONS.size():
		var dir: String = DIRECTIONS[row]
		for anim_name in ANIMATIONS:
			var spec: Dictionary = ANIMATIONS[anim_name]
			var anim := StringName("%s_%s" % [anim_name, dir])
			frames.add_animation(anim)
			frames.set_animation_speed(anim, spec.fps)
			frames.set_animation_loop(anim, spec.loop)
			for col in spec.columns:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(col * FRAME_SIZE.x, row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)
				frames.add_frame(anim, atlas)
	return frames

## Nome da direção (down/up/right/left) a partir de um vetor de movimento.
static func direction_from_vector(v: Vector2, fallback: String = "down") -> String:
	if v.length_squared() < 0.0001:
		return fallback
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


## Folha de ações de 160×64. As animações não repetem.
static func build_actions(sheet: Texture2D) -> SpriteFrames:
	if sheet == null or Vector2i(sheet.get_size()) != Vector2i(160, 64):
		push_error("CharacterSpriteBuilder: folha de ações inválida")
		return null
	var specs := {
		"atacar": [0, 3, 10.0], "dano": [3, 1, 10.0],
		"queda": [4, 2, 6.0], "pocao": [6, 2, 6.0], "item": [8, 2, 6.0],
	}
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in DIRECTIONS.size():
		for action in specs:
			var spec: Array = specs[action]
			var name := StringName("%s_%s" % [action, DIRECTIONS[row]])
			frames.add_animation(name)
			frames.set_animation_speed(name, spec[2])
			frames.set_animation_loop(name, false)
			for offset in int(spec[1]):
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2((int(spec[0]) + offset) * 16, row * 16, 16, 16)
				frames.add_frame(name, atlas)
	return frames


## Acrescenta a esquiva de uma folha própria (2 colunas x 4 linhas).
static func add_dodge(frames: SpriteFrames, sheet: Texture2D) -> void:
	for row in DIRECTIONS.size():
		var name := StringName("esquiva_" + DIRECTIONS[row])
		frames.add_animation(name)
		frames.set_animation_speed(name, 5.0)
		for column in 2:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(column * 16, row * 16, 16, 16)
			frames.add_frame(name, atlas)


## Copia as animações de `extra` para `frames`.
static func merge(frames: SpriteFrames, extra: SpriteFrames) -> void:
	for anim in extra.get_animation_names():
		frames.add_animation(anim)
		frames.set_animation_speed(anim, extra.get_animation_speed(anim))
		frames.set_animation_loop(anim, extra.get_animation_loop(anim))
		for i in extra.get_frame_count(anim):
			frames.add_frame(anim, extra.get_frame_texture(anim, i))
