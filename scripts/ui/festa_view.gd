class_name FestaView
extends Node2D
## Módulo 09 — a festa do Entrosa: pista acesa, globo, bandeirinhas, mesas, a banda e o
## povo dançando em volta. Também mostra na tela o pedido de amizade, a faixa com a regra
## do golpe e o flash da foto. Só lê estado; quem luta fica por cima.

const GROUND := preload("res://assets/masmorras/festa_entrosa/festa.png")
const FLOOR := preload("res://assets/masmorras/festa_entrosa/pista.png")
const GLOBE := preload("res://assets/masmorras/festa_entrosa/globo.png")
const TABLE := preload("res://assets/masmorras/festa_entrosa/mesa.png")
const PEOPLE := preload("res://assets/masmorras/festa_entrosa/povo.png")
const BAND := preload("res://assets/masmorras/festa_entrosa/banda.png")
const FACE := preload("res://assets/masmorras/festa_entrosa/retrato.png")
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const IN_ART := Vector2(284, 128)         # o mesmo ponto no desenho do chão
const LIGHTS := [Color("ff5a5a"), Color("ffd23f"), Color("4fc3ff"), Color("6fe04b"), Color("ff8ad6"), Color("ff9a3c")]
const INK := Color("1a1024")
## Quem dança e onde, a partir do meio da pista; a linha é a da folha do povo.
const DANCERS := [Vector2(-62, -23), Vector2(-49, -32), Vector2(49, -32), Vector2(63, -23), Vector2(-71, -5), Vector2(71, -5),
	Vector2(-66, 13), Vector2(66, 13), Vector2(-160, -11), Vector2(158, -11), Vector2(-89, 32), Vector2(90, 32), Vector2(-168, 35), Vector2(170, 35)]
const PLAYERS := [Vector2(-44, -54), Vector2(-24, -54), Vector2(26, -54)]
const RULES := {
	"pedido": ["SOLICITAÇÃO DE AMIZADE", "Aceitar cura, mas ele gruda. Recusar, ele chora."],
	"time": ["SOU DO SEU TIME!", "Só o golpe do Olorff acerta ele. Faça ele errar!"],
	"toca": ["TOCA AQUI!", "Ataque na hora certa ou vira panqueca."],
	"junto": ["TAMO JUNTO + SEGURA QUE VEM", "Presos pela pulseira: puxe ele para a poça!"],
	"empresta": ["ME EMPRESTA AÍ?", "Ele pega sua arma. Tome de volta no soco."],
	"rodinha": ["SELFIE DA RODINHA", "Saia pela brecha antes do flash."]}
const RULE_S := 3.0

var _dancers: Array[Sprite2D] = []
var _band: Array[Sprite2D] = []
var _sky := Node2D.new()
var _card := Control.new()
var _boss := {}
var _hazards: Array = []
var _now := 0.0


static func middle() -> Vector2:
	return Vector2(DungeonMap.PARTY.position) * 16.0 + DungeonMap.PARTY_MIDDLE


func _ready() -> void:
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	var layer := CanvasLayer.new()
	add_child(layer)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	layer.add_child(_card)


func dress(objects: Node2D) -> void:
	_dancers.clear()
	_band.clear()
	for spot: Vector2 in DungeonMap.PARTY_TABLES:
		var s := Sprite2D.new()
		s.texture = TABLE
		s.scale = Vector2.ONE * 0.5
		s.offset = Vector2(0, -16)
		s.position = middle() + spot + Vector2(0, 8)
		objects.add_child(s)
	for i in DANCERS.size():
		var s := _person(PEOPLE, 12, DANCERS.size(), DANCERS[i])
		objects.add_child(s)
		_dancers.append(s)
	for i in PLAYERS.size():
		var s := _person(BAND, 2, 3, PLAYERS[i])
		objects.add_child(s)
		_band.append(s)


func _person(sheet: Texture2D, columns: int, rows: int, spot: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = sheet
	s.hframes = columns
	s.vframes = rows
	s.scale = Vector2.ONE * 0.5
	s.offset = Vector2(0, -14)
	s.position = middle() + spot
	return s


func refresh(delta: float, combat: GameModule, _world: GameModule) -> void:
	_now += delta
	_boss = {}
	for e: Dictionary in combat.enemies.values():
		if Entrosa.is_one(e) and e.state != combat.State.DEFEATED:
			_boss = e
	_hazards = combat.brain.combat.hazards
	var away: bool = combat.domain.owner != "" and combat.domain.intro <= 0.4
	var photo := _hazards.any(func(h: Dictionary) -> bool: return h.kind == "roda" and h.delay > 0.0)
	var knight: bool = not _boss.is_empty() and _boss.attack == "time" and _boss.pose in ["chama", "aliado"]
	for i in _dancers.size():
		var s := _dancers[i]
		var left: bool = DANCERS[i].x < 0.0
		var turn := 0 if int(_now * 1.55 + i * 0.37) % 4 == 0 else (1 if left else 2)
		s.frame = i * 12 + turn * 4 + int(_now * 6.0 + i) % 4
		s.offset.y = -14.0 - roundf(absf(sin(_now * 6.2 + i)) * 5.0)
		# na foto, quem dança perto está na roda; e ninguém fica debaixo do cavaleiro
		s.visible = not away and not (photo and absf(DANCERS[i].x) < 100.0) and not (knight and DANCERS[i].x > 80.0 and DANCERS[i].x < 160.0)
	for i in _band.size():
		_band[i].frame = i * 2 + int(_now * 5.0 + i) % 2
		_band[i].visible = not away
	queue_redraw()
	_sky.queue_redraw()
	_card.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(DungeonMap.PARTY.end + Vector2i(4, 4)) * 16.0), Color("1f6b3f"))
	draw_texture_rect(GROUND, Rect2(middle() - IN_ART, GROUND.get_size() / 2.0), false)
	var f := int(_now * 4.0) % 6
	draw_texture_rect_region(FLOOR, Rect2(middle() - Vector2(67, 40), Vector2(134, 80)), Rect2(f % 3 * 268, floorf(f / 3.0) * 160, 268, 160))


func _draw_sky() -> void:
	var from := middle() + Vector2(0, -86)
	for i in 6:  # os fachos do globo passeiam pela festa
		var a := _now * 0.8 + i * PI / 3.0
		_sky.draw_colored_polygon(PackedVector2Array([from, from + Vector2(cos(a) * 210.0, absf(sin(a)) * 165.0), from + Vector2(cos(a + 0.16) * 210.0, absf(sin(a + 0.16)) * 165.0 + 0.5)]), Color(LIGHTS[i], 0.16))
	for wire: Array in [[Vector2(-160, -101), Vector2(-35, -70), 7.0], [Vector2(35, -70), Vector2(160, -101), 7.0], [Vector2(-284, -76), Vector2(-160, -101), 7.0], [Vector2(160, -101), Vector2(284, -76), 7.0]]:
		var last: Vector2 = middle() + wire[0]
		for i in range(1, 15):
			var part := i / 14.0
			var at: Vector2 = middle() + (wire[0] as Vector2).lerp(wire[1], part) + Vector2(0, sin(part * PI) * float(wire[2]) * 1.8)
			_sky.draw_line(last, at, Color("2b1a3a"), 1.0)
			var s := sin(_now * 4.0 + i)
			for ink: Array in [[0.7, Color("2b1a3a")], [0.0, LIGHTS[i % 6]]]:
				var g: float = ink[0]
				_sky.draw_colored_polygon(PackedVector2Array([at + Vector2(-3 - g, 0), at + Vector2(3 + g, 0), at + Vector2(3 + g + s, 7 + g * 2), at + Vector2(s, 4.5 + g), at + Vector2(-3 - g + s, 7 + g * 2)]), ink[1])
			last = at
	_sky.draw_line(from + Vector2(0, -50), from + Vector2(0, -17), Color("2b1a3a"), 1.5)
	_sky.draw_texture_rect_region(GLOBE, Rect2(from - Vector2(18.5, 18.5), Vector2(37, 37)), Rect2(int(_now * 6.0) % 7 * 74, 0, 74, 74))


# --- na tela


func _draw_card() -> void:
	if _boss.is_empty():
		return
	var act: String = _boss.attack
	var age := EntrosaArt.act_age(_boss)
	if RULES.has(act) and age < RULE_S and _boss.pose != "":
		_rule(RULES[act], minf(age / 0.3, (RULE_S - age) / 0.3))
	for h: Dictionary in _hazards:
		if h.kind == "aceitar" and h.delay > 0.0:
			_request(clampf(h.delay / h.warn, 0.0, 1.0), h.warn - h.delay)
		elif h.kind == "flash" and h.delay <= 0.0 and Settings.value("flashes"):
			_card.draw_rect(Rect2(Vector2.ZERO, _card.size), Color(1, 1, 1, clampf(h.left / h.span, 0.0, 1.0)))


func _rule(words: Array, shown: float) -> void:
	var y := _card.size.y - 56.0 * smoothstep(0.0, 1.0, clampf(shown, 0.0, 1.0))
	var x := _card.size.x / 2.0
	_card.draw_rect(Rect2(0, y, _card.size.x, 60), Color(0.063, 0.031, 0.102, 0.88))
	_card.draw_rect(Rect2(0, y, _card.size.x, 2), Color("ff9a3c"))
	_text(words[0], Vector2(x, y + 25), 24, Color("fff3a8"))
	_text(words[1], Vector2(x, y + 45), 16, Color.WHITE)


## A janela do pedido desce do alto, com o rosto dele e o tempo correndo.
func _request(left: float, age: float) -> void:
	var y := roundf(lerpf(-80.0, 48.0, smoothstep(0.0, 0.4, age)))
	var x := roundf(_card.size.x / 2.0) - 142.0
	_card.draw_rect(Rect2(x, y, 284, 68), INK)
	_card.draw_rect(Rect2(x + 2, y + 2, 280, 64), Color("fffaf0"))
	_card.draw_rect(Rect2(x + 2, y + 2, 280, 16), Color("3f7fe0"))
	_card.draw_string(FONT, Vector2(x + 10, y + 14), "Solicitação de amizade", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	_card.draw_texture(FACE, Vector2(x + 10, y + 24))
	_card.draw_string(FONT, Vector2(x + 54, y + 38), "Entrosa quer", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2b1a3a"))
	_card.draw_string(FONT, Vector2(x + 54, y + 54), "ser seu amigo!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2b1a3a"))
	_card.draw_rect(Rect2(x + 2, y + 61, 280.0 * left, 4), Color("ff9a3c"))


func _text(text: String, at: Vector2, size_: int, color: Color) -> void:
	var from := (at - Vector2(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x / 2.0, 0)).round()
	for side: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
		_card.draw_string(FONT, from + side, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, INK)
	_card.draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)
