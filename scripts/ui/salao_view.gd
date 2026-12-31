class_name SalaoView
extends Node2D
## Módulo 09 — o Salão do Comandante: mármore claro, doze estátuas de cavaleiro nos
## pedestais e, na segunda fase, o mundo invertido, que se espalha a partir da poça.
## Só lê o estado do chefe; fica no chão, embaixo de todo mundo.

const LIGHT := preload("res://assets/masmorras/salao_olorff/salao.png")
const DARK := preload("res://assets/masmorras/salao_olorff/salao_negro.png")
const CORNER := Vector2(11, 69)      # do canto do desenho até o canto da sala
const DIM := Color(0.2, 0.26, 0.44)
const STONE := Rect2(0, 0, 268, 270)
const RED_STONE := Rect2(536, 0, 268, 270)
const PETALS := 46

var _statues: Array[Sprite2D] = []
var _petals := Node2D.new()
var _card := Control.new()
var _boss := {}
var _reveal := 0.0         # raio do mundo preto; muito grande quando já tomou tudo
var _from := Vector2.ZERO
var _now := 0.0
var _players: Array = []
var _away := false


static func home() -> Vector2:
	return Vector2(DungeonMap.HALL.position) * 16.0


## O lugar dele na parede, para onde volta como estátua.
static func niche(_from_pos: Vector2) -> Vector2:
	return home() + Vector2(264, 8)


static func figure(red := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = OlorffArt.STONE
	s.region_enabled = true
	s.region_rect = RED_STONE if red else STONE
	s.scale = Vector2.ONE * 0.5
	s.offset = Vector2(0, -85)
	return s


func dress(objects: Node2D) -> void:
	_statues.clear()
	for i in Olorff.PEDESTALS.size():
		var s := figure()
		s.position = home() + Olorff.PEDESTALS[i]
		s.flip_h = Olorff.PEDESTALS[i].x > 264.0
		objects.add_child(s)
		_statues.append(s)


func _ready() -> void:
	_petals.z_index = 5
	_petals.draw.connect(_draw_petals)
	add_child(_petals)
	var layer := CanvasLayer.new()
	layer.layer = 2  # o nome do chefe passa na frente dos botões da luta
	add_child(layer)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	layer.add_child(_card)


func refresh(delta: float, combat: GameModule, world: GameModule) -> void:
	_now += delta
	_boss = {}
	var empty := {}
	for e: Dictionary in combat.enemies.values():
		if Olorff.is_one(e):
			_boss = e
		elif Olorff.is_statue(e):
			empty[e.hand] = true
	_players = world.player_ids().map(func(pid: String) -> Vector2: return world.actor(pid).get("position", Vector2.INF))
	_reveal = 0.0
	if not _boss.is_empty() and _boss.raged and _boss.state != combat.State.DEFEATED:
		_reveal = 9999.0
		if _boss.pose == "inverte":
			var k := clampf((_boss.span - _boss.timer) / 0.9, 0.0, 1.0)
			_from = _boss.pos + Olorff.SPILL * Vector2(-1.0 if _boss.dir.x < 0.0 else 1.0, 1.0)
			_reveal = 64.0 + 440.0 * pow(k, 1.5) if k < 1.0 else 9999.0
	# dentro do domínio de um jogador, o salão some: nem pedestal nem estátua
	_away = combat.domain.owner != "" and combat.domain.intro <= 0.4
	for i in _statues.size():
		_statues[i].visible = not empty.has(str(i)) and not _away
		_statues[i].modulate = DIM if _statues[i].position.distance_to(_from) < _reveal else Color.WHITE
		var hides := Rect2(_statues[i].position + Vector2(-24, -72), Vector2(48, 70))
		if _players.any(func(me: Vector2) -> bool: return hides.has_point(me)):
			_statues[i].modulate.a = 0.5  # ninguém luta às cegas atrás de uma estátua
	queue_redraw()
	_petals.queue_redraw()
	_card.queue_redraw()


func dark() -> bool:
	return _reveal > 0.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(DungeonMap.HALL.end + Vector2i(4, 4)) * 16.0), Color("030308") if _reveal > 900.0 else Color("120d1c"))
	var at := home() - CORNER
	if _reveal <= 900.0:
		draw_texture(LIGHT, at)
	if _reveal > 900.0:
		draw_texture(DARK, at)
	elif _reveal > 0.0:
		_spread(at)
	for i in Olorff.PEDESTALS.size():
		_pedestal(home() + Olorff.PEDESTALS[i], _reveal > 900.0)
	if _reveal > 0.0 and _boss.pose != "inverte":
		_niche(niche(Vector2.ZERO))
		for me: Vector2 in _players:
			for ring: Array in [[17.0, 0.12], [12.0, 0.2]]:
				draw_set_transform(me + Vector2(0, 2), 0.0, Vector2(1, 0.5))
				draw_circle(Vector2.ZERO, ring[0], Color(Color("96b2dc"), ring[1]))
				draw_set_transform(Vector2.ZERO)


## A poça se espalha, e o que ela toca inverte.
func _spread(at: Vector2) -> void:
	spread(self, DARK, Rect2(at, LIGHT.get_size()), _from, _reveal, _now, ["5f7fb4", "e8f1fb", "ffffff"])


## Um cenário tomando o lugar do outro, em mancha, a partir de um ponto.
static func spread(on: CanvasItem, art: Texture2D, area: Rect2, from: Vector2, radius: float, now: float, tones: Array) -> void:
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for i in 90:
		var a := i * TAU / 90.0
		var p := from + Vector2(cos(a) * (radius + 8.0 * sin(a * 7.0 + now * 9.0) + 5.0 * sin(a * 11.0 - now * 7.0)), sin(a) * (radius + 8.0 * sin(a * 7.0 + now * 9.0)) * 0.72)
		p = p.clamp(area.position, area.end)
		if points.is_empty() or points[-1].distance_to(p) > 0.5:
			points.append(p)
			spots.append((p - area.position) / area.size)
	var order := PackedInt32Array()
	points.append(from)
	spots.append((from - area.position) / area.size)
	var n := points.size() - 1
	for i in n:
		order.append_array([i, (i + 1) % n, n])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), order, points, PackedColorArray([Color.WHITE]), spots, PackedInt32Array(), PackedFloat32Array(), art.get_rid())
	points.resize(n)
	points.append(points[0])
	for i in 3:
		on.draw_polyline(points, Color(tones[i]), [8.0, 5.5, 2.5][i])


func _pedestal(foot: Vector2, night: bool) -> void:
	var tint := DIM if night else Color.WHITE
	draw_rect(Rect2(foot + Vector2(-17, -3), Vector2(34, 9)), Color("5c5468") * tint)
	draw_rect(Rect2(foot + Vector2(-16, -2), Vector2(32, 3)), Color("c9c4d0") * tint)
	draw_rect(Rect2(foot + Vector2(-16, 1.5), Vector2(32, 3.5)), Color("8c8499") * tint)


func _niche(foot: Vector2) -> void:
	draw_rect(Rect2(foot + Vector2(-19, -67), Vector2(38, 70)), Color("2a2636"))
	draw_rect(Rect2(foot + Vector2(-17, -65), Vector2(34, 66)), Color("121018"))
	draw_texture_rect_region(OlorffArt.STONE, Rect2(foot + Vector2(-67, -110), Vector2(134, 135)), STONE, Color(0.75, 0.75, 0.82))
	for i in 9:
		var a := foot + Vector2(sin(i * 4.3) * 19.0, -7.0 * i)
		draw_line(a, a + Vector2(cos(i * 2.7) * 12.0, sin(i * 5.1) * 9.0), Color("4a4458"), 0.5)


func _draw_petals() -> void:
	if _reveal > 0.0:
		return
	var size := LIGHT.get_size()
	for i in PETALS:
		var x := fposmod(sin(i * 12.9) * 43758.5, 1.0)
		var y := fposmod(sin(i * 78.2) * 12543.1, 1.0)
		var speed := 7.0 + 13.0 * fposmod(x * 7.7, 1.0)
		var p := home() - CORNER + Vector2(fposmod(x * size.x + _now * speed * 1.6, size.x), fposmod(y * size.y + _now * speed * 0.7 + sin(_now * 2.0 + i) * 4.0, size.y))
		var s := 1.0 + (i % 3) * 0.5
		_petals.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s * 0.6), p + Vector2(s, 0), p + Vector2(0, s * 0.6)]), Color(["c4233b", "f0485a", "8a172b"][i % 3]))


## O nome dele numa faixa, ao acordar e ao mostrar quem é de verdade.
func _draw_card() -> void:
	if _boss.is_empty() or _boss.state != ModuleRegistry.get_module("combat").State.PREPARE or _boss.pose not in ["quebra", "urro"]:
		return
	var t: float = _boss.span - _boss.timer
	if t < 0.15:
		return
	var white: bool = _boss.raged
	var y := _card.size.y * 0.72 if white else _card.size.y - 24.0  # embaixo da fala dele
	_card.draw_rect(Rect2(0, y - (24 if white else 20), _card.size.x, 52), Color(0.015, 0.02, 0.055, 0.88))
	OlorffArt.word(_card, Vector2(_card.size.x / 2.0, y), "ORLOF, O VERDADEIRO" if white else "COMANDANTE OLORFF", Color.WHITE if white else Color("ffb3aa"), Color("3c5284") if white else Color("8a172b"), 24)
	OlorffArt.word(_card, Vector2(_card.size.x / 2.0, y + 19), "a bebida que usava a armadura" if white else "O DESTRUIDOR DE SONHOS", Color("b9cfea") if white else Color("f0485a"), Color("16233f") if white else Color("1a0c15"), 16)
