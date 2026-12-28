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
	"walk": {"columns": [2, 3, 4, 5], "fps": 9.0, "loop": true},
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


## Perto da diagonal, conserva o eixo até que o outro vença com folga.
static func walk_direction(v: Vector2, previous: String) -> String:
	var horizontal := previous in ["left", "right"]
	var a := absf(v.x)
	var b := absf(v.y)
	if absf(a - b) <= maxf(a, b) * 0.16:
		if horizontal and a > 0.0:
			return "right" if v.x > 0.0 else "left"
		if b > 0.0:
			return "down" if v.y > 0.0 else "up"
	return direction_from_vector(v, previous)


## Avança pelo chão percorrido. Virar, trocar de velocidade ou esbarrar não
## reinicia o ciclo no mesmo pé. A fase é compartilhável por qualquer folha.
static func stride(phase: float, distance: float, running: bool) -> float:
	return fposmod(phase + distance / (34.0 if running else 26.0), 1.0)


static func plant_step(body: AnimatedSprite2D, phase: float) -> void:
	var count := body.sprite_frames.get_frame_count(body.animation)
	if count == 0:
		return
	var cycle := phase * count
	var step := mini(int(cycle), count - 1)
	body.pause()
	body.set_frame_and_progress(step, cycle - step)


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


## Acrescenta a forma de um poder: folha de 9 colunas x 4 linhas (parado, andar
## e atacar), a montagem e, com leave_s, a volta: a montagem ao contrário, sem o
## primeiro e os últimos quadros. As animações levam o nome do poder.
static func add_form(frames: SpriteFrames, power: String, form: Dictionary) -> void:
	var sheet: Texture2D = load(form.sheet)
	var side := sheet.get_height() / DIRECTIONS.size()
	# No ataque, o segundo quadro é o do golpe e fica mais tempo na tela.
	var specs := {"idle": [[0, 1], 2.0, [1, 1]], "walk": [[2, 3, 4, 5], 8.0, [1, 1, 1, 1]], "atacar": [[6, 7, 8], 20.0, [1, 3, 2]]}
	for row in DIRECTIONS.size():
		for action: String in specs:
			var spec: Array = specs[action]
			var name := StringName("%s_%s_%s" % [power, action, DIRECTIONS[row]])
			frames.add_animation(name)
			frames.set_animation_speed(name, spec[1])
			frames.set_animation_loop(name, action != "atacar")
			for i in spec[0].size():
				frames.add_frame(name, _cell(sheet, int(spec[0][i]), row, side), spec[2][i])
	if not form.has("assembly"):
		return
	var total := 0.0
	for ms: float in form.frames_ms:
		total += ms
	_add_strip(frames, power + "_montagem", form, range(form.frames_ms.size()), total / 1000.0 / float(form.assembly_s), side)
	if form.has("leave_s"):
		var back := range(form.frames_ms.size() - 3, 0, -1)
		total = 0.0
		for i: int in back:
			total += float(form.frames_ms[i])
		_add_strip(frames, power + "_volta", form, back, total / 1000.0 / float(form.leave_s), side)


static func _add_strip(frames: SpriteFrames, name: String, form: Dictionary, columns: Array, speed: float, side: int) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, speed)
	frames.set_animation_loop(name, false)
	for column: int in columns:
		frames.add_frame(name, _cell(load(form.assembly), column, 0, side), float(form.frames_ms[column]) / 1000.0)


## Acrescenta outra folha do mesmo personagem, com as 13 colunas de sempre e
## quadros de qualquer tamanho. Uma folha de 2 colunas só troca o corpo parado,
## andando e atacando. As animações levam o prefixo.
static func add_skin(frames: SpriteFrames, prefix: String, sheet: Texture2D) -> void:
	var side := sheet.get_height() / DIRECTIONS.size()
	var specs := {"idle": [[0, 1], 2.0], "walk": [[2, 3, 4, 5], 8.0], "atacar": [[6, 7, 8], 10.0],
		"esquiva": [[9, 10], 5.0], "dano": [[11], 10.0], "queda": [[12], 6.0]}
	if sheet.get_width() == side * 2:
		specs = {"idle": [[0, 1], 3.125], "walk": [[0, 1], 3.125], "atacar": [[0, 1], 3.125]}
	for row in DIRECTIONS.size():
		for action: String in specs:
			var name := StringName("%s%s_%s" % [prefix, action, DIRECTIONS[row]])
			frames.add_animation(name)
			frames.set_animation_speed(name, specs[action][1])
			frames.set_animation_loop(name, action in ["idle", "walk", "esquiva"])
			for column: int in specs[action][0]:
				frames.add_frame(name, _cell(sheet, column, row, side))


## Corrida de quatro: 6 colunas x 4 linhas de 24x16, parado e andando.
static func add_run(frames: SpriteFrames, power: String, sheet: Texture2D) -> void:
	for row in DIRECTIONS.size():
		for action: String in ANIMATIONS:
			var name := StringName("%s_corre_%s_%s" % [power, action, DIRECTIONS[row]])
			frames.add_animation(name)
			frames.set_animation_speed(name, 12.0 if action == "walk" else 2.0)
			for column: int in ANIMATIONS[action].columns:
				frames.add_frame(name, _cell(sheet, column, row, 16, 24))


static func _cell(sheet: Texture2D, column: int, row: int, side: int, width := 0) -> AtlasTexture:
	if width == 0:
		width = side
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(column * width, row * side, width, side)
	return atlas


## Copia as animações de `extra` para `frames`.
static func merge(frames: SpriteFrames, extra: SpriteFrames) -> void:
	for anim in extra.get_animation_names():
		frames.add_animation(anim)
		frames.set_animation_speed(anim, extra.get_animation_speed(anim))
		frames.set_animation_loop(anim, extra.get_animation_loop(anim))
		for i in extra.get_frame_count(anim):
			frames.add_frame(anim, extra.get_frame_texture(anim, i))
