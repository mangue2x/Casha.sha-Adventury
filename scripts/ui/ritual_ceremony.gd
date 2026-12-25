class_name RitualCeremony
extends Control
## Módulo 09 — a cerimônia do Ritual da Casha: seis segundos em cinco etapas, do
## despertar ao nome da família. É só apresentação: a identidade já foi sorteada
## e gravada antes de esta tela existir, e nada aqui a altera.
##
## Tudo é função do relógio `clock`, então pular é só adiantar o relógio, e um
## desenho que falhe não impede a tela de terminar.

signal finished

enum { FULL, REDUCED, INSTANT }  # valores da preferência ritual_anim

const WAKE := 0.0
const ENERGY := 0.8
const NAMES := 1.8
const REVEAL := 4.2
const RESULT := 5.2
const END := 6.0
const WALK := 0.65  # o personagem entra andando e para no centro
const CREST_WAIT := 0.35  # a energia muda de cor antes de o brasão aparecer
const SCREEN := Vector2(640, 360)
const FEET := Vector2(320, 214)  # onde o personagem pisa, no centro da plataforma
const RING := Vector2(138, 39)  # raios da plataforma de cima
const HERO_SCALE := 4
const CREST_AT := Vector2(320, 100)
const IDLE_COLOR := Color("b9a5ff")  # antes da revelação, a mesma cor para todos
const PILLARS := [Vector2(176, 196), Vector2(464, 196), Vector2(96, 262), Vector2(544, 262)]
const CRYSTALS := [Vector2(214, 128), Vector2(426, 128), Vector2(150, 92), Vector2(490, 92), Vector2(246, 62), Vector2(394, 62)]
## A espera entre dois nomes cresce até parar. Nunca abaixo de 0,1 s, para a
## troca de cores não piscar.
const FIRST_WAIT := 0.1
const LAST_WAIT := 0.34
const NAME_COUNT := 11
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const ART := "res://assets/ritual/"
const SOUNDS := "res://assets/audio/ritual/"

var clock := 0.0
var mode := FULL
var names: Array[String] = []

var _family: Dictionary
var _origin: String
var _rarity: Dictionary
var _hero: Texture2D
var _back := Control.new()
var _glow := Control.new()
var _front := Control.new()
var _bed := AudioStreamPlayer.new()
var _sound := AudioStreamPlayer.new()
var _skip: Button
var _next: Button
var _shown := -1  # último nome da sequência que fez som
var _revealed := false
var _done := false
var _art := {}


static func create(identity: Dictionary, wanted := -1) -> RitualCeremony:
	var c := RitualCeremony.new()
	c.mode = int(Settings.value("ritual_anim")) if wanted < 0 else wanted
	c._family = DataRegistry.get_def("families", identity.family)
	c._rarity = DataRegistry.get_def("family_rarities", identity.rarity)
	c._origin = origin_text(identity)
	c._hero = CharacterComposer.base_sheet(identity)
	# Gerador só desta tela: não toca no sorteio, nem sabe o resultado.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	c.names = visual_names(rng)
	return c


## Nomes que passam na etapa 3: famílias diferentes, todas com a mesma chance.
## Não recebe o resultado de propósito, para nunca insinuar um "quase".
static func visual_names(rng: RandomNumberGenerator) -> Array[String]:
	var all := Array(DataRegistry.list_ids("families"))
	var out: Array[String] = []
	while out.size() < NAME_COUNT and not all.is_empty():
		out.append(all.pop_at(rng.randi_range(0, all.size() - 1)))
	return out


## Segundo em que o nome `i` entra, contado do início da etapa 3.
static func name_start(i: int) -> float:
	var total := 0.0
	var at := 0.0
	for k in NAME_COUNT:
		var wait := lerpf(FIRST_WAIT, LAST_WAIT, pow(k / float(NAME_COUNT - 1), 1.4))
		if k < i:
			at += wait
		total += wait
	return at * (REVEAL - NAMES) / total


func _ready() -> void:
	size = SCREEN
	mouse_filter = MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	for layer: Array in [[_back, _draw_back], [_glow, _draw_glow], [_front, _draw_front]]:
		layer[0].size = SCREEN
		layer[0].mouse_filter = MOUSE_FILTER_IGNORE
		layer[0].texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer[0].draw.connect(layer[1])
		add_child(layer[0])
	for player: AudioStreamPlayer in [_bed, _sound]:
		player.bus = &"Efeitos"
		add_child(player)
	for id: String in names + [str(_family.id)]:
		_crest(id)
	for id: String in ["fundo", "plataforma", "pilar", "chama", "cristal", "runas", "luz", "nevoa", "estrela"]:
		_tex(id)
	_skip = MenuKit.button("Pular", Rect2(536, 8, 96, 36), skip, self)
	_next = MenuKit.button("Continuar", Rect2(230, 321, 180, 36), _finish, self)
	_next.hide()
	if mode == INSTANT:
		skip()
	else:
		_play(_bed, "despertar")
		MenuKit.focus_later(_skip)


func _process(delta: float) -> void:
	# Depois de uma parada longa, como o jogo minimizado, segue de onde estava.
	clock += minf(delta, 0.1) * (2.0 if mode == REDUCED and clock < RESULT else 1.0)
	if clock >= NAMES and clock < REVEAL and mode == FULL:
		var i := name_index()
		if i != _shown:
			_shown = i
			_play(_sound, "nome")
	if clock >= REVEAL and not _revealed:
		_reveal()
	if clock >= RESULT and not _next.visible:
		_skip.hide()
		_next.show()
		MenuKit.focus_later(_next)
	for layer: Control in [_back, _glow, _front]:
		layer.queue_redraw()


## Direto para o resultado, que já estava decidido.
func skip() -> void:
	if clock < RESULT:
		clock = END
		if not _revealed:
			_reveal()


func at_result() -> bool:
	return clock >= RESULT


func name_index() -> int:
	var at := 0
	for i in NAME_COUNT:
		if clock - NAMES >= name_start(i):
			at = i
	return at


func _reveal() -> void:
	_revealed = true
	_bed.stop()
	_play(_sound, str(_rarity.id))


func _finish() -> void:
	if not _done:  # um segundo toque não termina de novo
		_done = true
		finished.emit()


func _play(player: AudioStreamPlayer, id: String) -> void:
	if ResourceLoader.exists(SOUNDS + id + ".wav"):
		player.stream = load(SOUNDS + id + ".wav")
		player.play()


# --- Desenho


func _tint() -> Color:
	return IDLE_COLOR.lerp(Color(_rarity.color), clampf((clock - REVEAL) / 0.3, 0.0, 1.0))


func _tint2() -> Color:
	return Color("6f5fd0").lerp(Color(_rarity.color2), clampf((clock - REVEAL) / 0.3, 0.0, 1.0))


## 0 antes de `from`, 1 depois de `seconds`, suave.
func _ease(from: float, seconds: float) -> float:
	return smoothstep(0.0, 1.0, (clock - from) / seconds)


func _is(rarity: String) -> bool:
	return clock >= REVEAL and _rarity.id == rarity


## Guardadas aqui: sem isto, cada uso leria o arquivo de novo, a cada quadro.
func _tex(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load(ART + name + ".png") if ResourceLoader.exists(ART + name + ".png") else PlaceholderTexture2D.new()
	return _art[name]


func _crest(family: String) -> Texture2D:
	if not _art.has("brasao_" + family):
		var art := Crest.of(family, 64)
		_art["brasao_" + family] = art if art != null else PlaceholderTexture2D.new()
	return _art["brasao_" + family]


## Os círculos param na manifestação.
func _spin() -> float:
	var t := clampf(clock, ENERGY, REVEAL + 0.25) - ENERGY
	return t * t * 0.16 + t * 0.25


func _lift() -> float:
	var up := 6.0 * _ease(WALK, 0.5) + 8.0 * _ease(ENERGY, 2.0) + sin(clock * 3.0) * 2.0 * _ease(WALK, 0.5)
	if _is("lendaria"):
		up += 14.0 * sin(PI * clampf((clock - REVEAL) / 1.4, 0.0, 1.0))
	return up * (1.0 - 0.7 * _ease(RESULT, 0.6))


func _shake() -> Vector2:
	var left := 1.0 - (clock - REVEAL) / 0.45
	if mode != FULL or not _is("epica") or left <= 0.0 or not Settings.value("screen_shake"):
		return Vector2.ZERO
	return (Vector2(sin(clock * 71.0), sin(clock * 53.0)) * 2.4 * left).round()


func _on_ring(turn: float, part: float) -> Vector2:
	return FEET + Vector2(cos(turn) * RING.x, sin(turn) * RING.y) * part


func _draw_back() -> void:
	var c := _back
	c.position = _shake()
	c.draw_rect(Rect2(Vector2(-400, -200), Vector2(1440, 760)), Color("0d0818"))
	c.draw_texture(_tex("fundo"), Vector2.ZERO)
	for x: float in [-SCREEN.x, SCREEN.x]:  # telas mais largas: o salão continua, espelhado
		c.draw_texture_rect(_tex("fundo"), Rect2(x, 0, -SCREEN.x, SCREEN.y), false)
	c.draw_rect(Rect2(Vector2(-400, -200), Vector2(1440, 760)), Color(0.03, 0.01, 0.08, 0.38 * _ease(WAKE, 0.8)))
	for i in 2:
		_pillar(c, PILLARS[i])
	c.draw_texture(_tex("plataforma"), FEET - Vector2(150, 44))
	for i in range(2, 4):
		_pillar(c, PILLARS[i])
	_mist(c, 262.0, 0.1)


func _pillar(c: Control, foot: Vector2) -> void:
	c.draw_texture(_tex("pilar"), foot - Vector2(18, 112))
	var lit := _ease(WAKE + 0.1, 0.5)
	if lit > 0.0:
		var frame := int(clock * 9.0 + foot.x) % 4
		var big := Vector2(16, 24) * (2.0 if _is("lendaria") or _is("rara") else 1.0)
		var at := Rect2(foot - Vector2(big.x / 2.0, 110 + big.y), big)
		c.draw_texture_rect_region(_tex("chama"), at, Rect2(frame * 16, 0, 16, 24), Color(_tint(), lit))
		c.draw_texture_rect_region(_tex("chama"), at, Rect2(frame * 16, 24, 16, 24), Color(_tint2().lightened(0.55), lit))


func _mist(c: Control, y: float, alpha: float) -> void:
	for layer in 2:
		var x := -fposmod(clock * (9.0 + 7.0 * layer) + layer * 130.0, 320.0) - 320.0
		while x < SCREEN.x + 320.0:
			c.draw_texture_rect(_tex("nevoa"), Rect2(roundf(x), y + layer * 26, 320, 40), false, Color(_tint().lerp(Color.WHITE, 0.3), alpha))
			x += 320.0


func _draw_glow() -> void:
	var c := _glow
	c.position = _shake()
	var on := _ease(WAKE, 0.8)
	var tint := _tint()
	if Settings.value("lights"):
		for i in PILLARS.size():
			_light(c, PILLARS[i] - Vector2(0, 120), 120.0 + 6.0 * sin(clock * 7.0 + i * 2.0), Color(tint, 0.3 * on))
		_light(c, FEET + Vector2(0, -20), 200.0 + 130.0 * _ease(ENERGY, 3.0), Color(tint, 0.2 * on + 0.22 * _ease(ENERGY, 3.0)))
	_circle(c, 0.83, 16, _spin(), Color(tint, on))
	_circle(c, 0.61, 10, -_spin() * 1.5, Color(_tint2().lightened(0.2), on))
	if clock >= REVEAL and mode == FULL:
		_reveal_glow(c)


func _light(c: Control, at: Vector2, wide: float, tint: Color) -> void:
	var side := Vector2.ONE * roundf(wide)
	c.draw_texture_rect(_tex("luz"), Rect2((at - side / 2.0).round(), side), false, tint)


## Runas que andam pelo sulco da plataforma, em perspectiva.
func _circle(c: Control, part: float, count: int, turn: float, tint: Color) -> void:
	for i in count:
		var at := _on_ring(turn + TAU * i / count, part)
		var near := 0.65 + 0.35 * (at.y - FEET.y) / RING.y
		c.draw_texture_rect_region(_tex("runas"), Rect2((at - Vector2(3, 4)).round(), Vector2(8, 8)), Rect2(i % 8 * 8, 0, 8, 8), Color(tint, tint.a * near))
	var line := PackedVector2Array()
	for i in 49:
		line.append(_on_ring(TAU * i / 48.0, part + 0.11))
	c.draw_polyline(line, Color(tint, tint.a * 0.55), 1.0)


## Ondas, feixe, raios e aura, conforme a raridade.
func _reveal_glow(c: Control) -> void:
	var t := clock - REVEAL
	var tint := _tint()
	var soft: float = 1.0 if Settings.value("flashes") else 0.45
	var waves := {"comum": 1, "rara": 3, "epica": 2, "lendaria": 3}[_rarity.id] as int
	for i in waves:
		var p := (t - i * 0.22) / 0.9
		if p > 0.0 and p < 1.0:
			var line := PackedVector2Array()
			for k in 49:
				line.append(_on_ring(TAU * k / 48.0, 0.2 + p * (1.0 if _rarity.id == "comum" else 2.2)))
			c.draw_polyline(line, Color(tint, (1.0 - p) * 0.8 * soft), 2.0)
	_light(c, FEET - Vector2(0, 34), 150.0, Color(tint, 0.5 * soft * _ease(REVEAL, 0.4) * (1.0 - 0.5 * _ease(RESULT, 0.5))))
	if _is("epica"):
		_circle(c, 1.02, 20, 0.0, Color(_tint2(), _ease(REVEAL, 0.3)))
		if t < 1.1:
			_bolts(c, int(t * 7.0), Color(_tint2(), 0.75 * soft * (1.0 - t / 1.1)))
	if _is("lendaria"):
		var wide := 74.0 * _ease(REVEAL, 0.35) * (1.0 - 0.45 * _ease(RESULT, 0.8))
		for i in 4:
			var w := roundf(wide * (1.0 - i * 0.22) / 2.0) * 2.0
			c.draw_rect(Rect2(FEET.x - w / 2.0, -20, w, FEET.y + 24), Color(tint, 0.11 * soft))
		_circle(c, 1.02, 24, clock * 0.4, Color(_tint2(), _ease(REVEAL, 0.3)))


## Raios parados por uns sete quadros por segundo: riscos, não clarões.
func _bolts(c: Control, step: int, tint: Color) -> void:
	for i in 5:
		var turn := TAU * i / 5.0 + step * 1.7
		var from := FEET - Vector2(0, 34)
		var points := PackedVector2Array([from])
		for k in range(1, 7):
			var side := sin((step * 13 + i * 7 + k * 5) * 2.399) * 9.0
			points.append((from + Vector2(cos(turn), sin(turn) * 0.7) * k * 19.0 + Vector2(-sin(turn), cos(turn)) * side).round())
		c.draw_polyline(points, tint, 2.0)


func _draw_front() -> void:
	var c := _front
	c.position = _shake()
	_crystals(c)
	if clock >= REVEAL:
		_final_crest(c)
	_hero_body(c)
	if Settings.value("particles"):
		_particles(c)
	_words(c)


func _crystals(c: Control) -> void:
	var up := _ease(ENERGY, 0.7)
	if up <= 0.0:
		return
	for i in CRYSTALS.size():
		var at: Vector2 = CRYSTALS[i] + Vector2(0, (1.0 - up) * 60.0 + sin(clock * 2.0 + i * 1.3) * 5.0)
		var tint := _tint().lerp(_tint2(), 0.35 * (i % 3))
		c.draw_texture(_tex("cristal"), (at - Vector2(6, 11)).round(), Color(tint.lightened(0.25 if _is("rara") else 0.0), up))


func _hero_body(c: Control) -> void:
	var up := _lift()
	var left := 1.0 - clampf(clock / WALK, 0.0, 1.0)
	var feet := FEET + Vector2(-116, 10) * left
	c.draw_set_transform(feet, 0.0, Vector2(1.0, 0.3))
	c.draw_circle(Vector2.ZERO, 22.0 - up * 0.3, Color(0.03, 0.01, 0.08, 0.45))
	c.draw_set_transform(Vector2.ZERO)
	var row := 0
	var column := int(clock * 2.0) % 2
	if left > 0.0:
		row = 2
		column = 2 + int(clock * 9.0) % 4
	# Só na lendária: o personagem sobe girando e para de frente.
	if mode == FULL and _is("lendaria") and clock < REVEAL + 1.1:
		row = [0, 3, 1, 2][int((clock - REVEAL) * 11.0) % 4]
	var side := Vector2.ONE * 16.0 * HERO_SCALE
	var at := (feet - Vector2(side.x / 2.0, side.y + up)).round()
	var area := Rect2(column * 16, row * 16, 16, 16)
	if _is("epica") or _is("lendaria"):
		for step: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			c.draw_texture_rect_region(_hero, Rect2(at + step * 4.0, side), area, Color(_tint(), 0.22 + 0.08 * sin(clock * 5.0)))
	c.draw_texture_rect_region(_hero, Rect2(at, side), area)


## Todas são função do relógio: nada para criar nem apagar no celular.
func _particles(c: Control) -> void:
	var middle := FEET - Vector2(0, 34 + _lift())
	var few := mode != FULL
	if clock > ENERGY and clock < REVEAL + 0.2:
		var on := _ease(ENERGY, 0.6) * (1.0 - _ease(REVEAL - 0.1, 0.3))
		for i in (8 if few else 36):
			var p := fposmod(clock * 0.55 + i * 0.618, 1.0)
			var turn := i * 2.399 + p * 1.6
			var at := middle + Vector2(cos(turn), sin(turn) * 0.62) * lerpf(190.0, 12.0, p)
			_dot(c, at, 2 + i % 3, Color(_tint() if i % 2 == 0 else _tint2().lightened(0.4), on * minf(1.0, p * 4.0)))
	if clock < REVEAL:
		return
	var t := clock - REVEAL
	var star := _is("lendaria")
	var count := {"comum": 16, "rara": 28, "epica": 32, "lendaria": 34}[_rarity.id] as int
	for i in (6 if few else count):
		var life := 1.1 + 0.5 * fposmod(i * 0.37, 1.0)
		var p := t / life
		if p < 1.0:
			var turn := i * 2.399
			var at := middle + Vector2(cos(turn), sin(turn) * 0.7) * (150.0 * (1.0 - pow(1.0 - p, 2.5))) + Vector2(0, 40.0 * p * p)
			_bit(c, at, i, star, 1.0 - p)
		elif not few:  # depois do estouro, sobem devagar enquanto o resultado está na tela
			var q := fposmod((t - life) * 0.22 + i * 0.618, 1.0)
			_bit(c, Vector2(320 + cos(i * 2.399) * (60.0 + i * 5.0), 250 - q * 210.0), i, star and i % 2 == 0, sin(PI * q) * 0.8)


func _bit(c: Control, at: Vector2, i: int, star: bool, alpha: float) -> void:
	var tint := Color(_tint() if i % 2 == 0 else _tint2(), alpha)
	if star:
		c.draw_texture(_tex("estrela"), (at - Vector2(3, 3)).round(), tint)
	else:
		_dot(c, at, 2 + i % 3, tint)


func _dot(c: Control, at: Vector2, side: int, tint: Color) -> void:
	c.draw_rect(Rect2(at.round(), Vector2(side, side)), tint)


func _words(c: Control) -> void:
	if clock < ENERGY + 0.6:
		_line(c, "O destino começa a despertar...", 44, 16, Color(MenuKit.CREAM, _ease(0.05, 0.3) * (1.0 - _ease(ENERGY + 0.2, 0.4))))
	if clock >= NAMES and clock < REVEAL:
		_roulette(c)
	if clock >= RESULT - 0.2:
		_result(c)


## O brasão definitivo. O ancestral, das lendárias, aparece em dobro atrás do
## personagem e volta ao tamanho dos outros quando o nome chega.
func _final_crest(c: Control) -> void:
	var big := _is("lendaria") and clock < RESULT
	var side := Vector2.ONE * (128.0 if big else 64.0)
	if mode == FULL and clock < REVEAL + CREST_WAIT + 0.12:
		side *= 1.5
	var at := Vector2(320, 72) if big else CREST_AT - Vector2(0, 14)
	c.draw_texture_rect(_crest(_family.id), Rect2((at - side / 2.0).round(), side), false, Color(1, 1, 1, _ease(REVEAL + CREST_WAIT, 0.2)))


func _roulette(c: Control) -> void:
	var i := name_index()
	if mode == REDUCED:  # poucos nomes, sem correria
		i = int((clock - NAMES) / (REVEAL - NAMES) * 4.0)
	var f := DataRegistry.get_def("families", names[clampi(i, 0, names.size() - 1)])
	var tint := Color(DataRegistry.get_def("family_rarities", f.rarity).color)
	var since := clock - NAMES - (name_start(i) if mode == FULL else i * (REVEAL - NAMES) / 4.0)
	var enter := smoothstep(0.0, 1.0, since / 0.09)
	var drop := roundf((1.0 - enter) * -8.0)
	c.draw_texture_rect(_crest(f.id), Rect2(CREST_AT + Vector2(-32, -46 + drop), Vector2(64, 64)), false, Color(1, 1, 1, 0.35 + 0.65 * enter))
	_plate(c, Rect2(200, 282, 240, 34), tint)
	_line(c, f.name, 291 + drop, 16, Color(tint, 0.35 + 0.65 * enter))


func _result(c: Control) -> void:
	var on := _ease(RESULT - 0.2, 0.35)
	var tint := Color(_rarity.color)
	c.modulate.a = 1.0
	_plate(c, Rect2(84, 243, 472, 75), Color(tint, on), 0.88 * on)
	_line(c, "Família " + str(_family.name), 247, 24 if str(_family.name).length() < 12 else 16, Color(tint, on))
	_line(c, _origin, 278, 8, Color(Color(_rarity.color2), on))
	_line(c, _family.text, 291, 8, Color(MenuKit.CREAM, on))
	_line(c, bonus_text(_rarity), 304, 8, Color(MenuKit.SOFT, on))


## A raridade e de onde a família veio: do nome escolhido ou da sorte.
static func origin_text(identity: Dictionary) -> String:
	var family := DataRegistry.get_def("families", identity.family)
	var rarity: String = DataRegistry.get_def("family_rarities", identity.rarity).name
	if Ritual.named_family(str(identity.name), str(identity.get("ritual_table", Ritual.FIRST_TABLE))) == family.id:
		return "%s, veio do seu nome" % rarity
	return "%s, %s de chance" % [rarity, chance_text(int(family.chance_bp))]


static func chance_text(bp: int) -> String:
	return ("%.2f" % (bp / 100.0)).rstrip("0").trim_suffix(".").replace(".", ",") + "%"


static func bonus_text(rarity: Dictionary) -> String:
	if int(rarity.learning_pct) == 0:
		return "Sem bônus de origem: tudo o que vier é mérito seu."
	return "Resistência +%d%%   Aprendizado +%d%%   Afinidade +%d%%" % [int(rarity.resistance_pct), int(rarity.learning_pct), int(rarity.affinity_pct)]


func _plate(c: Control, area: Rect2, edge: Color, alpha := 0.8) -> void:
	c.draw_rect(area, Color(0.07, 0.04, 0.13, alpha))
	c.draw_rect(area.grow(-1.0), Color(edge, edge.a * 0.8), false, 2.0)


func _line(c: Control, text: String, y: float, font_size: int, tint: Color) -> void:
	var at := Vector2(0, y + FONT.get_ascent(font_size))
	for step: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		c.draw_string(FONT, at + step, text, HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x, font_size, Color(0.06, 0.03, 0.12, tint.a))
	c.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x, font_size, tint)
