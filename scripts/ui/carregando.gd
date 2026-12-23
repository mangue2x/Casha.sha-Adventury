class_name OpeningScreen
extends CanvasLayer
## Módulo 09 — primeira tela do jogo: carrega os módulos e o título em segundo
## plano, com o letreiro ondulando e o caranguejo da logo pulando. Começa igual à
## imagem parada do Godot (assets/logo/carregamento.png, feita por
## tools/sprites/gen_carregamento.gd), para a passagem não aparecer.
## Não cite aqui classes de outros módulos: elas atrasam o primeiro quadro.
## No fim, uma onda cobre a tela, o título entra por baixo e a onda desce.

const TITLE := "res://scenes/menus/abertura.tscn"
const TITLE_WEIGHT := 6.0  # parte do título na barra; cada módulo vale 1
const FONT_PATH := "res://assets/ui/fonte_pixel.fnt"
const CRAB_PATH := "res://assets/logo/titulo.png"
const LOGO_PATH := "res://assets/inicio/logo.png"
const BAR_PATH := "res://assets/ui/carregamento/barra.png"
const FILL_PATH := "res://assets/ui/carregamento/preenchimento.png"
const DROPS_PATH := "res://assets/ui/carregamento/particulas.png"

## Tempo mínimo na tela. Tocar ou apertar uma tecla passa assim que tudo carregou.
const MIN_TIME := 3.0
const JUMP_AT := 0.15  # o caranguejo se abaixa e pula
const LAND_AT := 0.8  # cai na água
const HIT_AT := 0.42  # no alto do pulo, bate no letreiro
const COVER_TIME := 0.4  # a onda sobe
const LEAVE_TIME := 0.55  # e desce

const BOOT_IMAGE := Vector2(1280, 720)  # tamanho de assets/logo/carregamento.png
const BOOT_FEET := 136.0  # pés do caranguejo naquela imagem, abaixo do centro da tela
const CRAB_SIZE := 480.0
const CRAB_SCALE := 0.34
const LOGO_SIZE := Vector2(332, 102)
const LOGO_TOP := 27.0  # mesma altura do título

## O caranguejo é uma imagem só. Estes recortes, em pixels dela, deixam a garra
## grande e a lata girarem na junta. Juntos cobrem o desenho inteiro.
const CLAW: PackedVector2Array = [Vector2(0, 0), Vector2(325, 0), Vector2(325, 100), Vector2(305, 130), Vector2(305, 190),
	Vector2(270, 214), Vector2(232, 214), Vector2(200, 236), Vector2(171, 250), Vector2(150, 262), Vector2(130, 270),
	Vector2(112, 276), Vector2(108, 305), Vector2(95, 316), Vector2(60, 316), Vector2(40, 312), Vector2(20, 300), Vector2(0, 300)]
const CLAW_JOINT := Vector2(80, 314)
const CAN: PackedVector2Array = [Vector2(340, 60), Vector2(480, 60), Vector2(480, 300), Vector2(425, 308), Vector2(400, 320),
	Vector2(385, 320), Vector2(370, 314), Vector2(366, 292), Vector2(352, 284), Vector2(340, 272), Vector2(331, 262),
	Vector2(326, 250), Vector2(326, 215), Vector2(340, 205)]
const CAN_JOINT := Vector2(378, 310)
const BODY: PackedVector2Array = [Vector2(0, 300), Vector2(20, 300), Vector2(40, 312), Vector2(60, 316), Vector2(95, 316),
	Vector2(108, 305), Vector2(112, 276), Vector2(130, 270), Vector2(150, 262), Vector2(171, 250), Vector2(200, 236),
	Vector2(232, 214), Vector2(270, 214), Vector2(326, 250), Vector2(331, 262), Vector2(340, 272), Vector2(352, 284),
	Vector2(366, 292), Vector2(370, 314), Vector2(385, 320), Vector2(400, 320), Vector2(425, 308), Vector2(480, 300),
	Vector2(480, 480), Vector2(0, 480)]
const EYES := [Rect2(157, 297, 66, 64), Rect2(257, 297, 66, 64)]

const BOOT_COLOR := Color(0.20784314, 0.15686275, 0.36078432)
const SKY := [Color("241f4d"), Color("35285c"), Color("52336f"), Color("7d3f78"), Color("b04f74"), Color("e8776a"), Color("ffa868")]
const SUN := Color("ffdf8e")
const SUN_RADIUS := 84
const SEA := [Color("7a4a7c"), Color("3d3f73"), Color("262a5a")]
const CREST := [Color("ffb27a"), Color("8f7fb5"), Color("7fd6d0")]
const TEXT := Color("f4e7c9")
const SHADOW := Color("1b1424")
const COLUMN := 4
const SLICE := 4  # largura das fatias do letreiro que ondula
const FOAM_ROW := 3  # linha da espuma em particulas.png
const LABEL := "Carregando"

var time := 0.0
var progress := 0.0  # a menor entre a parte carregada e a do tempo mínimo

var _loaded := 0.0
var _scene: PackedScene
var _queue: Array[String] = []  # o que falta carregar, um por vez
var _kept: Array[Resource] = []  # segura os scripts até o registro usar
var _until_title := false  # --ate-o-titulo: fecha o jogo quando o título aparece
var _leaving := -1.0  # segundos desde que a onda começou a subir
var _swapped := false
var _skip := false
var _drops: Array[Dictionary] = []
var _landed := false
var _font: Font
var _crab_art: Texture2D
var _logo: Texture2D
var _bar: Texture2D
var _fill: Texture2D
var _drop_art: Texture2D
@onready var _back: Node2D = $Fundo
@onready var _crab: Node2D = $Caranguejo
@onready var _front: Node2D = $Frente


## A cena principal nasce antes do _ready dos autoloads.
func _init() -> void:
	ModuleRegistry.waits = not _is_check()


func _ready() -> void:
	if _is_check():
		get_tree().change_scene_to_file.call_deferred(TITLE)
		set_process(false)
		return
	_until_title = "--ate-o-titulo" in OS.get_cmdline_user_args()
	# load, e não preload: um preload daria erro na primeira importação.
	_font = load(FONT_PATH)
	_crab_art = load(CRAB_PATH)
	_logo = load(LOGO_PATH)
	_bar = load(BAR_PATH)
	_fill = load(FILL_PATH)
	_drop_art = load(DROPS_PATH)
	_back.draw.connect(_draw_back)
	_crab.draw.connect(_draw_crab)
	_front.draw.connect(_draw_front)
	if not ModuleRegistry.started:
		_queue.assign(ModuleRegistry.MANIFEST)
	_queue.append(TITLE)
	ResourceLoader.load_threaded_request(_queue[0])


## O teste de fumaça e a foto da integração não passam por aqui.
func _is_check() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke" or arg.begins_with("--screenshot="):
			return true
	return false


func _input(event: InputEvent) -> void:
	if _swapped:
		return
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton
			or event is InputEventScreenTouch or event is InputEventJoypadButton):
		_skip = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_watch_load()
	advance(minf(delta, 0.05))  # um quadro lento não pula a animação
	if _leaving < 0.0 and can_leave():
		_leaving = 0.0
	if _leaving >= COVER_TIME and not _swapped:
		_swap()
	elif _leaving >= COVER_TIME + LEAVE_TIME:
		if _until_title:
			print("ABERTURA OK em %d ms" % Time.get_ticks_msec())
			get_tree().quit()
		queue_free()


## Anda a animação. Separado do _process para os testes.
func advance(delta: float) -> void:
	time += delta
	if _leaving >= 0.0:
		_leaving += delta
	progress = maxf(progress, minf(_loaded, 1.0 if _skip else time / MIN_TIME))
	if not _landed and time >= LAND_AT:
		_landed = true
		_splash()
	for drop in _drops:
		drop.at += drop.speed * delta
		drop.speed.y += 420.0 * delta
	for canvas: Node2D in [_back, _crab, _front]:
		canvas.queue_redraw()


func can_leave() -> bool:
	return _scene != null and (_skip or time >= MIN_TIME)


func _watch_load() -> void:
	if _scene != null:
		return
	var path := _queue[0]
	var part: Array = []
	var status := ResourceLoader.load_threaded_get_status(path, part)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if path == TITLE:
			_loaded = 1.0 - TITLE_WEIGHT * (1.0 - float(part[0])) / _total()
		return
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		GameLog.error("carregando", "Não carregou em segundo plano: %s" % path)
		if path == TITLE:
			set_process(false)
			get_tree().change_scene_to_file(TITLE)
			return
	elif path == TITLE:
		_scene = ResourceLoader.load_threaded_get(TITLE)
		_loaded = 1.0
		return
	else:
		_kept.append(ResourceLoader.load_threaded_get(path))
	_queue.pop_front()
	_loaded = (_total() - TITLE_WEIGHT - _queue.size() + 1.0) / _total()
	if _queue[0] == TITLE:
		ModuleRegistry.start()  # os scripts já estão na memória
		_kept.clear()
	ResourceLoader.load_threaded_request(_queue[0])


func _total() -> float:
	return ModuleRegistry.MANIFEST.size() + TITLE_WEIGHT


## O título vira a cena atual, e esta tela continua por cima até a onda descer.
func _swap() -> void:
	_swapped = true
	var title := _scene.instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title


# --- Desenho


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


## Parte de um trecho da animação, de 0 a 1, com começo e fim suaves.
func _part(from: float, to: float) -> float:
	return smoothstep(from, to, time)


## Altura da água. A camada 0 é a do fundo; as três sobem no começo, e a da
## frente cobre a tela na saída.
func _water(layer: int, x: float) -> float:
	var bottom := _size().y
	var level := bottom - 96.0 + layer * 24.0
	if layer == 2 and _swapped:
		level = lerpf(-32.0, bottom + 24.0, smoothstep(COVER_TIME, COVER_TIME + LEAVE_TIME, _leaving))
	elif layer == 2 and _leaving >= 0.0:
		level = lerpf(level, -32.0, smoothstep(0.0, COVER_TIME, _leaving))
	else:
		level = lerpf(bottom + 24.0, level, _part(JUMP_AT, LAND_AT))
	var tall := 4.0 + layer * 2.0
	var wave := sin(x * 0.021 + time * (1.1 + layer * 0.5) + layer * 2.0) * tall + sin(x * 0.047 - time * 1.7) * 2.0
	return roundf((level + wave) / 2.0) * 2.0


func _draw_sea(canvas: Node2D, layer: int) -> void:
	var size := _size()
	for i in ceili(size.x / COLUMN):
		var x := i * COLUMN
		var y := _water(layer, x)
		if y < size.y:
			canvas.draw_rect(Rect2(x, y, COLUMN, size.y - y), SEA[layer])
			canvas.draw_rect(Rect2(x, y, COLUMN, 2), CREST[layer])
			if layer == 2 and _leaving >= 0.0:  # espuma dentro da onda que cobre a tela
				for depth in range(28, int(size.y), 44):
					if sin(x * 0.03 + depth * 1.9) > 0.1:
						canvas.draw_rect(Rect2(x, y + depth, COLUMN, 2), Color(CREST[layer], 0.35))


func _draw_back() -> void:
	if _swapped:
		return
	var size := _size()
	var dawn := _part(JUMP_AT, LAND_AT)
	var band := ceilf((size.y - 72.0) / SKY.size())
	_back.draw_rect(Rect2(Vector2.ZERO, size), BOOT_COLOR)
	for i in SKY.size():
		_back.draw_rect(Rect2(0, i * band, size.x, band), BOOT_COLOR.lerp(SKY[i], dawn))
	for i in 40:
		var at := Vector2(fposmod(i * 0.6180, 1.0) * size.x, fposmod(i * 0.3719, 1.0) * size.y * 0.45).floor()
		var glow := 0.5 + 0.5 * sin(time * 3.0 + i * 1.7)
		_back.draw_rect(Rect2(at, Vector2(2, 2) if i % 5 == 0 else Vector2.ONE), Color(1, 0.95, 0.8, glow * dawn))
	# O sol nasce junto com o carregamento.
	var sun := Vector2(size.x / 2.0, lerpf(size.y + 90.0, size.y - 170.0, dawn * (0.5 + 0.5 * progress))).round()
	for i in 12:
		var angle := i * TAU / 12.0 + time * 0.25
		_back.draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(angle) * size.x,
			sun + Vector2.from_angle(angle + 0.2) * size.x]), Color(SUN, 0.12 * dawn))
	for y in range(-SUN_RADIUS, SUN_RADIUS, 4):
		var half := roundf(sqrt(SUN_RADIUS * SUN_RADIUS - (y + 2) * (y + 2)) / 4.0) * 4.0
		_back.draw_rect(Rect2(sun.x - half, sun.y + y, half * 2.0, 4), SUN)
	_draw_sea(_back, 0)
	_draw_sea(_back, 1)


func _draw_crab() -> void:
	if _swapped:
		return
	var size := _size()
	var start := size / 2.0 + Vector2(0, BOOT_FEET)
	var afloat := Vector2(size.x / 2.0 + sin(time * 0.9) * 8.0, _water(1, size.x / 2.0) + 28.0)
	var jump := clampf((time - JUMP_AT) / (LAND_AT - JUMP_AT), 0.0, 1.0)
	var feet := start.lerp(afloat, jump) - Vector2(0, sin(jump * PI) * 44.0)
	# Abaixa antes do pulo, estica no ar e amassa ao cair na água.
	var squash := 0.16 * smoothstep(0.0, JUMP_AT, time) * (1.0 - smoothstep(JUMP_AT, JUMP_AT + 0.08, time))
	squash -= 0.1 * sin(jump * PI)
	if time > LAND_AT:
		squash += 0.2 * exp(-(time - LAND_AT) * 5.0) * cos((time - LAND_AT) * 14.0)
	var alive := _part(JUMP_AT, LAND_AT)
	if _leaving > 0.0:
		feet.y -= sin(minf(_leaving / COVER_TIME, 1.0) * PI / 2.0) * 60.0
	var pose := Transform2D(sin(time * 2.2) * 0.05 * alive, Vector2(1.0 + squash, 1.0 - squash) * CRAB_SCALE,
		0.0, feet) * Transform2D(0.0, Vector2(-CRAB_SIZE / 2.0, -CRAB_SIZE))
	_draw_piece(pose, CLAW, CLAW_JOINT, (sin(time * 5.0) * 0.06 + 0.06) * alive)
	_draw_piece(pose, CAN, CAN_JOINT, (sin(time * 5.0 + 1.2) * 0.08 + 0.03) * alive)
	_draw_piece(pose, BODY, Vector2.ZERO, 0.0)
	if alive >= 1.0 and fposmod(time, 1.3) < 0.12:  # pisca
		for eye: Rect2 in EYES:
			_crab.draw_rect(eye, Color("f50f28"))
			_crab.draw_rect(Rect2(eye.position + Vector2(0, 34), Vector2(eye.size.x, 9)), Color("2b0420"))


func _draw_piece(pose: Transform2D, shape: PackedVector2Array, joint: Vector2, angle: float) -> void:
	_crab.draw_set_transform_matrix(pose * Transform2D(angle, joint) * Transform2D(0.0, -joint))
	var uvs := PackedVector2Array()
	for point in shape:
		uvs.append(point / CRAB_SIZE)
	_crab.draw_colored_polygon(shape, Color.WHITE, uvs, _crab_art)


func _draw_front() -> void:
	var size := _size()
	if not _swapped:
		for drop in _drops:
			_front.draw_texture_rect_region(_drop_art, Rect2((drop.at as Vector2).floor(), Vector2(16, 16)),
				Rect2(drop.frame * 8, FOAM_ROW * 8, 8, 8))
		_draw_logo(size)
	_draw_sea(_front, 2)
	if _leaving < 0.0:
		_draw_bar(size)


## O letreiro já está na imagem parada. Pula com a batida do caranguejo, ondula
## como bandeira e volta ao lugar exato do título antes de a onda cobrir tudo.
func _draw_logo(size: Vector2) -> void:
	var at := Vector2((size.x - LOGO_SIZE.x) / 2.0, LOGO_TOP + (size.y - 360.0) / 2.0).floor()
	if time > HIT_AT:
		at.y -= 18.0 * exp(-(time - HIT_AT) * 4.0) * absf(sin((time - HIT_AT) * 9.0))
	var sway := smoothstep(0.0, JUMP_AT, time) * (1.0 - smoothstep(0.0, COVER_TIME * 0.6, _leaving))
	var zoom := _logo.get_width() / LOGO_SIZE.x
	for x in range(0, int(LOGO_SIZE.x), SLICE):
		var y := roundf((at.y + sin(time * 5.0 - x * 0.03) * 4.0 * sway) * 2.0) / 2.0
		_front.draw_texture_rect_region(_logo, Rect2(at.x + x, y, SLICE, LOGO_SIZE.y),
			Rect2(x * zoom, 0, SLICE * zoom, _logo.get_height()))


func _draw_bar(size: Vector2) -> void:
	var at := Vector2((size.x - _bar.get_width()) / 2.0, size.y - 22.0 + 60.0 * (1.0 - _part(JUMP_AT, LAND_AT))).floor()
	_front.draw_texture(_bar, at)
	var filled := Vector2(floorf(_fill.get_width() * progress), _fill.get_height())
	_front.draw_texture_rect_region(_fill, Rect2(at + Vector2(4, 4), filled), Rect2(Vector2.ZERO, filled))
	_write("%d%%" % floori(progress * 100.0), at + Vector2(_bar.get_width() + 8, 14))
	# As letras sobem e descem em onda.
	var x := at.x + (_bar.get_width() - _font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) / 2.0
	for i in LABEL.length():
		_write(LABEL[i], Vector2(x, at.y - 6.0 + roundf(sin(time * 6.0 - i * 0.6) * 2.0)).floor())
		x += _font.get_string_size(LABEL[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


func _write(text: String, at: Vector2) -> void:
	_front.draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SHADOW)
	_front.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT)


## Respingos na queda.
func _splash() -> void:
	if not Settings.value("particles"):
		return
	var from := Vector2(_size().x / 2.0, _water(1, _size().x / 2.0))
	for i in 28:
		var side := -1.0 if i % 2 == 0 else 1.0
		_drops.append({"at": from + Vector2(side * randf_range(20, 70), 0), "frame": i % 4,
			"speed": Vector2(side * randf_range(30, 170), randf_range(-240, -90))})
