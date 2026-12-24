class_name SkyView
extends Control
## Módulo 09 — o céu na tela: a luz da hora, a chuva, a neblina e os raios. Fica
## embaixo da HUD e só aparece a céu aberto. Não decide nada: lê o módulo sky.

const CHANGE := 6.0  # segundos até um clima virar o outro
const DROPS := 150
const SPLASHES := 26
const FALL := Vector2(-150, 520)
const FOG_SCALE := 5.0
const THUNDER := "res://assets/audio/ambiente/trovao.ogg"

## O clarão do último raio, para as janelas de quem está dentro de casa.
static var bolt := 0.0

## Quanto chove na tela agora, de 0 a 1.
var rain := 0.0

var _sky: GameModule = ModuleRegistry.get_module("sky")
var _light := CanvasModulate.new()
var _tint := Color.WHITE
var _fog := 0.0
var _flash := 0.0
var _next_bolt := 6.0
var _time := 0.0
var _from := Vector2.ZERO  # ponto do mundo no meio da tela
var _glow := -1.0
var _snap := true          # o próximo quadro já nasce com o céu certo
var _drop: Texture2D
var _splash: Texture2D
var _mist: Texture2D
var _boom := AudioStreamPlayer.new()


static func create(scene: Node) -> SkyView:
	var view := SkyView.new()
	scene.add_child(view._light)
	return view


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_drop = _art(["....a", "....b", "...a.", "...b.", "..a..", "..b..", ".a...", ".b...", "b...."],
		{"a": Color(0.78, 0.88, 1.0, 0.75), "b": Color(0.62, 0.76, 0.95, 0.45)})
	_splash = _art(["a...a...a", ".b.....b.", "..bbbbb.."], {"a": Color(0.8, 0.9, 1.0, 0.7), "b": Color(0.7, 0.82, 1.0, 0.45)})
	_boom.bus = "Ambiente"
	add_child(_boom)


static func _art(rows: Array, colors: Dictionary) -> Texture2D:
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if colors.has(rows[y][x]):
				image.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(image)


## Neblina em quatro degraus, para combinar com o pixel art.
static func _draw_mist() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.035
	var image := noise.get_seamless_image(128, 96)
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var thick := floorf(clampf((image.get_pixel(x, y).r - 0.3) * 1.8, 0.0, 0.99) * 4.0) / 4.0
			image.set_pixel(x, y, Color(0.88, 0.92, 0.95, thick * 0.42))
	return ImageTexture.create_from_image(image)


static func outdoors(map: VillageMap) -> bool:
	return map != null and map is not DungeonMap


## O grupo mudou de lugar: o céu novo aparece pronto, e as luzes novas ainda não
## sabem que horas são.
func arrive() -> void:
	_glow = -1.0
	_snap = true


func refresh(delta: float, map: VillageMap, camera: Vector2) -> void:
	var out := outdoors(map)
	var def: Dictionary = _sky.weather_def()
	var step := 1.0 if _snap else delta / CHANGE
	_snap = false
	var goal := Color(str(def.tint))
	_tint = Color(move_toward(_tint.r, goal.r, step), move_toward(_tint.g, goal.g, step), move_toward(_tint.b, goal.b, step))
	rain = move_toward(rain, float(def.rain) if out else 0.0, step)
	_fog = move_toward(_fog, float(def.fog) if out else 0.0, step)
	_flash = move_toward(_flash, 0.0, delta * 1.5)
	bolt = _flash
	_time += delta
	_from = camera
	var hour: float = _sky.hour()
	var lit: bool = out and Settings.value("lights")
	_light.color = _sky.light(hour, _tint) if lit else Color.WHITE
	_brighten(_sky.darkness(hour) if lit else 0.0)
	if out and float(def.thunder) > 0.0 and rain > 0.7:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(0.5, 1.5) * 60.0 / float(def.thunder)
			_strike()
	visible = out and (rain > 0.0 or _fog > 0.0 or _flash > 0.0)
	if visible:
		queue_redraw()


## À noite, lanternas e fogueiras brilham mais, para furar o escuro.
func _brighten(dark: float) -> void:
	dark = snappedf(dark, 0.05)
	if dark != _glow and is_inside_tree():
		_glow = dark
		var power := 1.0 + dark * 2.0
		get_tree().call_group(Glow.GROUP, "set_self_modulate", Color(power, power, power))


func _strike() -> void:
	if Settings.value("flashes"):
		_flash = 0.5
	_boom.stream = load(THUNDER)
	_boom.volume_db = randf_range(-12.0, -5.0)
	_boom.pitch_scale = randf_range(0.8, 1.05)
	create_tween().tween_callback(_boom.play).set_delay(randf_range(0.4, 1.8))


func _draw() -> void:
	if _fog > 0.0:
		if _mist == null:
			_mist = _draw_mist()
		var tile := _mist.get_size() * FOG_SCALE
		for layer in 2:
			var drift := (_from * (2.0 + layer) + Vector2(_time * (9 + layer * 7), layer * 130)).posmodv(tile).floor()
			draw_set_transform(-drift, 0.0, Vector2.ONE * FOG_SCALE)
			draw_texture_rect(_mist, Rect2(Vector2.ZERO, ((size + tile) / FOG_SCALE).ceil()), true, Color(1, 1, 1, _fog))
		draw_set_transform(Vector2.ZERO)
	if rain > 0.0 and Settings.value("particles"):
		_draw_rain()
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.92, 1.0, _flash * 0.6))


## Cada gota tem um caminho fixo no mundo, então andar não arrasta a chuva junto.
func _draw_rain() -> void:
	var span := size + Vector2(40, 40)
	for i in int(DROPS * rain):
		var start := Vector2(hash(i * 7 + 1) % 4096, hash(i * 13 + 5) % 4096)
		var speed := 0.85 + (i % 5) * 0.08
		var at := (start + FALL * _time * speed - _from * 2.0).posmodv(span) - Vector2(20, 20)
		draw_texture_rect(_drop, Rect2(at.floor(), _drop.get_size() * 2.0), false)
	for i in int(SPLASHES * rain):
		var beat := _time * 2.2 + i * 0.37
		var at := (Vector2(hash([i, int(beat)]) % 4096, hash([int(beat), i, 3]) % 4096) - _from * 2.0).posmodv(span) - Vector2(20, 20)
		var life := fposmod(beat, 1.0)
		if life < 0.35:
			var wide := _splash.get_size() * (1.0 if life < 0.15 else 2.0)
			draw_texture_rect(_splash, Rect2((at - wide / 2.0).floor(), wide), false)
