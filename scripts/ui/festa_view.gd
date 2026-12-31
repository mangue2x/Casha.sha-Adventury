class_name FestaView
extends Node2D
## Módulo 09 — a festa do Entrosa: pista acesa, globo, bandeirinhas, mesas, a banda e o
## povo dançando em volta. Antes dela, a sala comum que escurece para a revanche do Olorff. Também mostra na tela o pedido de amizade, a faixa com a regra
## do golpe e o flash da foto. Só lê estado; quem luta fica por cima.

const GROUND := preload("res://assets/masmorras/festa_entrosa/festa.png")
const ROOM := preload("res://assets/masmorras/festa_entrosa/sala.png")
const DARK := preload("res://assets/masmorras/festa_entrosa/sala_negra.png")
const SLAB := preload("res://assets/masmorras/festa_entrosa/laje.png")   # comum e vermelha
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
const CANDLES := [-250, -140, -85, -55, 55, 85, 140, 195]

var _dancers: Array[Sprite2D] = []
var _band: Array[Sprite2D] = []
var _sky := Node2D.new()
var _card := Control.new()
var _boss := {}
var _hazards: Array = []
var _tables: Array[Sprite2D] = []
var _sad := Sprite2D.new()   # o Olorff, que ficou sem a revanche dele
var _knight := {}
var _look := "sala"          # "sala", "negra" ou "festa"
var _next := ""              # o cenário que está tomando o lugar
var _radius := 0.0
var _players: Array = []
var _now := 0.0


static func middle() -> Vector2:
	return Vector2(DungeonMap.PARTY.position) * 16.0 + DungeonMap.PARTY_MIDDLE


func _ready() -> void:
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	var layer := CanvasLayer.new()
	layer.layer = 2  # o nome do chefe passa na frente dos botões da luta
	add_child(layer)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	layer.add_child(_card)


func dress(objects: Node2D) -> void:
	_dancers.clear()
	_band.clear()
	_tables.clear()
	for spot: Vector2 in DungeonMap.PARTY_TABLES:
		var s := Sprite2D.new()
		s.texture = TABLE
		s.scale = Vector2.ONE * 0.5
		s.offset = Vector2(0, -16)
		s.position = middle() + spot + Vector2(0, 8)
		objects.add_child(s)
		_tables.append(s)
	_sad = Sprite2D.new()
	_sad.texture = OlorffArt.DUO
	_sad.region_enabled = true
	_sad.region_rect = Rect2(Vector2(OlorffArt.SAD, 0) * OlorffArt.CELL, OlorffArt.CELL)
	_sad.scale = Vector2.ONE * 0.5
	_sad.offset = Vector2(0, -85)
	_sad.flip_h = true
	_sad.position = middle() + Entrosa.SULK
	objects.add_child(_sad)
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


## Que cenário vale agora sai do que o Olorff está fazendo.
func _stage() -> void:
	_next = ""
	_radius = 0.0
	if _knight.is_empty():
		if not _boss.is_empty():
			_look = "festa"
		return
	if _knight.pose == "vazio":
		_look = "sala"
	elif _knight.pose == "escurece":
		_look = "sala"
		_next = "negra"
	elif _knight.pose == "festa":
		_look = "negra"
		_next = "festa"
	else:
		_look = "festa" if _knight.pose in ["minha", "sai"] else "negra"
	if _next != "":
		var k := clampf((_knight.span - _knight.timer) / minf(1.5, _knight.span), 0.0, 1.0)
		_radius = 430.0 * smoothstep(0.0, 1.0, k)
		if k >= 1.0:
			_look = _next
			_next = ""


## A festa já chegou neste ponto?
func _is_party(at: Vector2) -> bool:
	return _look == "festa" or (_next == "festa" and at.distance_to(middle()) < _radius)


func refresh(delta: float, combat: GameModule, world: GameModule) -> void:
	_now += delta
	_boss = {}
	_knight = {}
	for e: Dictionary in combat.enemies.values():
		if Entrosa.is_one(e) and e.state != combat.State.DEFEATED:
			_boss = e
		elif Olorff.is_one(e) and e.state != combat.State.DEFEATED:
			_knight = e
	_players = world.player_ids().map(func(pid: String) -> Vector2: return world.actor(pid).get("position", Vector2.INF))
	_stage()
	_hazards = combat.brain.combat.hazards
	var away: bool = combat.domain.owner != "" and combat.domain.intro <= 0.4
	var photo := _hazards.any(func(h: Dictionary) -> bool: return h.kind == "roda" and h.delay > 0.0)
	var knight: bool = not _boss.is_empty() and _boss.attack == "time" and _boss.pose in ["chama", "aliado"]
	for i in _tables.size():
		var party := _is_party(_tables[i].position)
		_tables[i].texture = TABLE if party else SLAB
		_tables[i].region_enabled = not party
		_tables[i].offset.y = -16 if party else -12
		_tables[i].region_rect = Rect2(74 if _look == "negra" or (_next == "negra" and _tables[i].position.distance_to(middle()) < _radius) else 0, 0, 74, 48)
		_tables[i].visible = not away
	_sad.visible = _look == "festa" and _knight.is_empty() and not away and not knight
	_sad.modulate.a = 0.5 if _players.any(func(me: Vector2) -> bool: return Rect2(_sad.position + Vector2(-22, -58), Vector2(44, 56)).has_point(me)) else 1.0
	for i in _dancers.size():
		var s := _dancers[i]
		var left: bool = DANCERS[i].x < 0.0
		var turn := 0 if int(_now * 1.55 + i * 0.37) % 4 == 0 else (1 if left else 2)
		s.frame = i * 12 + turn * 4 + int(_now * 6.0 + i) % 4
		s.offset.y = -14.0 - roundf(absf(sin(_now * 6.2 + i)) * 5.0)
		# na foto, quem dança perto está na roda; e ninguém fica debaixo do cavaleiro
		s.visible = _is_party(s.position) and not away and not (photo and absf(DANCERS[i].x) < 100.0) and not ((knight or _sad.visible or not _knight.is_empty()) and DANCERS[i].x > 80.0 and DANCERS[i].x < 160.0)
	for i in _band.size():
		_band[i].frame = i * 2 + int(_now * 5.0 + i) % 2
		_band[i].visible = _is_party(_band[i].position) and not away
	queue_redraw()
	_sky.queue_redraw()
	_card.queue_redraw()


func _draw() -> void:
	var area := Rect2(middle() - IN_ART, GROUND.get_size() / 2.0)
	var looks := {"sala": ROOM, "negra": DARK, "festa": GROUND}
	draw_rect(Rect2(Vector2.ZERO, Vector2(DungeonMap.PARTY.end + Vector2i(4, 4)) * 16.0), {"sala": Color("1f2a44"), "negra": Color("050409"), "festa": Color("1f6b3f")}[_look])
	draw_texture_rect(looks[_look], area, false)
	if _look == "negra":
		_draw_dark()
	if _next != "" and _radius > 4.0:
		SalaoView.spread(self, looks[_next], area, middle(), _radius, _now, ["8f1a18", "ff7a5c", "ffd0b0"] if _next == "negra" else ["ff9a3c", "ffd23f", "fff3a8"])
	if _look != "festa" and not (_next == "festa" and _radius > 215.0):
		_draw_door()
	if not _is_party(middle() + Vector2(70, 0)):
		return
	var f := int(_now * 4.0) % 6
	draw_texture_rect_region(FLOOR, Rect2(middle() - Vector2(67, 40), Vector2(134, 80)), Rect2(f % 3 * 268, floorf(f / 3.0) * 160, 268, 160))


## Velas na parede, o sonho sendo puxado para a lua e uma luz em volta de cada jogador.
func _draw_dark() -> void:
	for i in CANDLES.size():
		var at := middle() + Vector2(CANDLES[i], -60)
		var f := int(_now * 8.0 + i) % 3
		draw_circle(at + Vector2(0, -5), 13.0, Color(Color("b0302f"), 0.16))
		draw_circle(at + Vector2(0, -5), 7.0, Color(Color("ff5a46"), 0.2))
		draw_rect(Rect2(at + Vector2(-1.5, -1), Vector2(3, 6)), Color("8b8598"))
		draw_rect(Rect2(at + Vector2(-3, 4), Vector2(6, 2)), Color("241d38"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -1), at + Vector2(-1.0 + f * 0.5, -7.0 - f * 0.5), at + Vector2(2, -1)]), Color("e8483a"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-1, -1), at + Vector2(0, -4.0 - f * 0.5), at + Vector2(1, -1)]), Color("ffe0c8"))
	for spot: Vector2 in DungeonMap.PARTY_TABLES:
		for k in 16:
			var u := fposmod(k / 16.0 + _now * 0.25, 1.0)
			var at := middle() + Vector2(lerpf(spot.x, 0.0, pow(u, 1.5)) + sin(u * 9.0 + _now * 2.0) * 3.0 * (1.0 - u), lerpf(spot.y - 4.0, -86.0, u))
			draw_rect(Rect2(at.round(), Vector2.ONE), Color("ff8a6a") if k % 3 else Color("ffe9e0"))
	for me: Vector2 in _players:
		for ring: Array in [[23.0, 0.1], [16.0, 0.16], [10.0, 0.2]]:
			draw_set_transform(me + Vector2(0, -2), 0.0, Vector2(1, 0.7))
			draw_circle(Vector2.ZERO, ring[0], Color(Color("ffd98a"), ring[1]))
			draw_set_transform(Vector2.ZERO)


## A porta que ele abre: a luz de fora entra na sala.
func _draw_door() -> void:
	if _knight.is_empty() or Olorff.theft(_knight) == "":
		return
	var at := Vector2(float(DungeonMap.PARTY.position.x) * 16.0, middle().y + Entrosa.DOOR.y - 22.0)
	var open: bool = _knight.pose != "toc"
	draw_rect(Rect2(at + Vector2(-9, -2), Vector2(11, 30)), Color("07060d"))
	draw_rect(Rect2(at + Vector2(-8, 0), Vector2(8, 26)), Color("ffe9a8") if open else Color("6b4a2c"))
	if open:
		var wide := 72.0 * (smoothstep(0.0, 0.5, Olorff.part(_knight)) if _knight.pose == "porta" else 1.0)
		for i in 6:
			var a := wide * i / 6.0
			var b := wide * (i + 1) / 6.0
			draw_colored_polygon(PackedVector2Array([at + Vector2(a, -a * 0.19), at + Vector2(a, 26.0 + a * 0.34), at + Vector2(b, 26.0 + b * 0.34), at + Vector2(b, -b * 0.19)]), Color(Color("ffd98a"), 0.38 - i * 0.055))
	else:
		draw_rect(Rect2(at + Vector2(-3, 12), Vector2(2, 2)), Color("ffd23f"))


func _draw_sky() -> void:
	if not _knight.is_empty() and _knight.pose == "toc":
		for i in 3:  # cada batida deixa a sua palavra
			var since: float = Olorff.part(_knight) - float([0.12, 0.34, 0.56][i])
			if since > 0.0:
				EntrosaArt._word(_sky, middle() + Vector2(-190.0 + i * 20.0, -36.0 - i * 9.0 - (1.5 if since < 0.06 else 0.0)), "TOC!", Color("ffd23f"))
	if not _is_party(middle() + Vector2(0, -150)):
		return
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
	if not _knight.is_empty() and _knight.pose == "titulo":
		_title("COMANDANTE OLORFF", "O DESTRUIDOR DE SONHOS", Color.WHITE, Color("ff5a46"))
	elif not _knight.is_empty() and _knight.pose == "sai" and Olorff.part(_knight) > 0.15:
		_title("ENTROSA", "NINGUÉM CHAMOU, MAS ELE VEIO", Color("fff3a8"), Color("ff9a3c"))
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


func _title(who: String, what: String, face: Color, tone: Color) -> void:
	var y := _card.size.y - 74.0
	var x := _card.size.x / 2.0
	var half := x * minf(1.0, (_knight.span - _knight.timer) * 3.0)
	_card.draw_rect(Rect2(0, y, _card.size.x, 72), Color(0.016, 0.008, 0.04, 0.78))
	for line: float in [-2.0, 72.0]:
		_card.draw_rect(Rect2(x - half, y + line, half * 2.0, 2), tone)
	_text(who, Vector2(x, y + 38), 32, face)
	_text(what, Vector2(x, y + 60), 16, tone)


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
