class_name DomainScene
extends Node2D
## Módulo 09 — a cena de entrada e de saída, igual em todos os domínios: a sala
## escurece, a faixa passa com os nomes, o dono cresce e o cenário novo abre em
## círculo a partir dele. No fim, o círculo fecha. Só lê o estado do domínio.

const DARK_TIME := 0.3     # a sala escurece
const OPEN := 0.9          # segundos que faltam de entrada quando o círculo começa a abrir
const CLOSE := 0.6         # e quanto ele leva para fechar no fim
const FLAT := 0.8          # o círculo é um pouco achatado, como o chão
const VEIL := 0.72
const GROW := 2.0
const GROW_POWER := 1.3    # as formas dos poderes já são grandes
const EVERYTHING := 100000.0
const FOLLOW := 0.1        # quanto o amigo continua sem estado novo do anfitrião
const TONES := {"peludinho": Color("f04a42")}  # onde a cor da barra não combina com o cenário
const DEPTH := 60          # por cima dos corpos e dos avisos da sala

var mask := ShaderMaterial.new()  # vai no piso de cada domínio
var origin := Vector2.ZERO
var radius := EVERYTHING
var _left := 0.0
var _told := 0.0
var _reach := 0.0
var _kind := ""
var _art := {}             # pose de entrada própria: {tex, frame}
var _domain
var _combat: GameModule
var _views: Array = []
var _veil := Node2D.new()
var _ring := Node2D.new()
var _front := Node2D.new()


func install(combat: GameModule, views: Array) -> void:
	_combat = combat
	_domain = combat.domain
	_views = views
	mask.shader = load("res://assets/shaders/dominio_circulo.gdshader")
	mask.set_shader_parameter("flatness", FLAT)
	for view: Node2D in views:
		view.scene = self
		view.floor_layer.material = mask
	var cloth := ShaderMaterial.new()
	cloth.shader = load("res://assets/shaders/dominio_veu.gdshader")
	cloth.set_shader_parameter("flatness", FLAT)
	_veil.material = cloth
	var depth := DEPTH
	for layer: Node2D in [_veil, _ring, _front]:
		layer.z_index = depth
		depth += 2
		add_child(layer)
	_veil.draw.connect(_draw_veil)
	_ring.draw.connect(_draw_ring)
	_front.draw.connect(_draw_front)


static func colors(kind: String) -> Dictionary:
	var own: Array = DataRegistry.get_def("boss_domains", kind).get("colors", [])
	if not own.is_empty():
		return {"dark": Color(own[0]), "main": Color(own[1]), "light": Color(own[2])}
	var main: Color = TONES.get(kind, DomainMeter.COLORS.get(kind, PixelBar.GOLD))
	return {"dark": Color.from_hsv(main.h, minf(main.s, 0.75), 0.2), "main": main, "light": main.lerp(Color("fff4d8"), 0.6)}


## Quanto a faixa está aberta, de 0 a 1, com `left` segundos de entrada pela frente.
static func band(left: float) -> float:
	if left <= 0.0:
		return 0.0
	return minf(clampf((1.75 - left) / 0.2, 0.0, 1.0), clampf((left - 0.1) / 0.2, 0.0, 1.0))


## Tamanho do círculo na entrada, de 0 a 1. Sai devagar e acelera.
static func opened(left: float) -> float:
	return pow(clampf(1.0 - left / OPEN, 0.0, 1.0), 1.6)


## Quanto o dono está crescido, de 0 a 1. Volta ao normal enquanto o círculo abre.
static func grown(left: float) -> float:
	var up := clampf((1.75 - left) / 0.25, 0.0, 1.0)
	return minf(up, clampf((left - 0.45) / 0.3, 0.0, 1.0))


func opening() -> bool:
	return _left > 0.0


## O círculo já passou por este ponto do mapa.
func reached(point: Vector2) -> bool:
	var away := point - origin
	return Vector2(away.x, away.y / FLAT).length() <= radius


func refresh(dt: float, world: GameModule) -> void:
	_follow(dt)
	radius = EVERYTHING
	var closing := 0.0
	if _domain.owner != "":
		_kind = _domain.kind(_domain.owner)
		origin = _domain.spot_of(_domain.owner, origin)
		if opening():
			_reach = _far(_domain.room)
			radius = _reach * opened(_left)
	else:
		for view: Node2D in _views:
			closing = maxf(closing, view.closing())
		if closing > 0.0 and closing < CLOSE:
			radius = maxf(1.0, _reach * closing / CLOSE)
	mask.set_shader_parameter("center", origin)
	mask.set_shader_parameter("radius", radius if radius > 0.0 else -1.0)
	var showing := opening() or closing > 0.0
	visible = showing
	if not showing:
		return
	var tones := colors(_kind)
	var cloth: ShaderMaterial = _veil.material
	cloth.set_shader_parameter("center", origin)
	cloth.set_shader_parameter("radius", radius)
	cloth.set_shader_parameter("strength", VEIL * clampf((_domain.INTRO - _left) / DARK_TIME, 0.0, 1.0) if opening() else 0.0)
	cloth.set_shader_parameter("dark", tones.dark)
	cloth.set_shader_parameter("rim", tones.main)
	cloth.set_shader_parameter("glow", tones.light)
	_veil.queue_redraw()
	_ring.queue_redraw()


## O dono cresce por cima da sala escura. Quem tem folha de entrada usa a dela.
func pose(player: PlayerView, friends: Dictionary) -> void:
	_art = {}
	for view: PlayerView in [player] + friends.values():
		view.z_index = 0
	var owner_view: PlayerView = player if player.pid == _domain.owner else friends.get(_domain.owner)
	if opening() and owner_view == null:  # um chefe: a folha dele cresce por cima da sala
		for view: Node2D in _views:
			if view is RealmView and _art.is_empty():
				_art = view.entrance()
	if opening() and owner_view != null:
		for view: Node2D in _views:
			if view.has_method("entrance") and _art.is_empty():
				_art = view.entrance()
		owner_view.z_index = _front.z_index
		var most := GROW if _combat.player(_domain.owner).get("power", "") == "" else GROW_POWER
		owner_view.scale *= lerpf(1.0, most, grown(_left))
	_front.queue_redraw()


## A entrada anda no relógio do domínio. No amigo, que recebe 20 estados por
## segundo, ela continua por no máximo FOLLOW entre eles, sem voltar.
func _follow(dt: float) -> void:
	var now: float = _domain.intro
	if now <= 0.0 or now > _told:
		_left = now
	elif now != _told:
		_left = minf(_left, now)
	else:
		_left = maxf(_left - dt, maxf(0.001, now - FOLLOW))
	_told = now


## Do dono até o canto mais longe da sala, com a parede em volta.
func _far(room: Rect2i) -> float:
	var area := Rect2(room.grow(2))
	area = Rect2(area.position * VillageMap.TILE, area.size * VillageMap.TILE)
	var most := 0.0
	for corner: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
		var away := corner - origin
		most = maxf(most, Vector2(away.x, away.y / FLAT).length())
	return most


func _draw_veil() -> void:
	_veil.draw_rect(Rect2(origin - Vector2(900, 700), Vector2(1800, 1400)), Color.WHITE)


## Um anel no chão cresce embaixo do dono enquanto ele chama o domínio.
func _draw_ring() -> void:
	if not opening() or radius > 34.0 or _left > 1.7:
		return
	var part := clampf((1.7 - _left) / (1.7 - OPEN), 0.0, 1.0)
	_ring.draw_set_transform(origin + Vector2(0, 5), 0.0, Vector2(1.0, 0.4))
	_ring.draw_arc(Vector2.ZERO, lerpf(8.0, 34.0, part), 0, TAU, 40, colors(_kind).main, 2.0)


func _draw_front() -> void:
	if _art.is_empty() or not opening():
		return
	var side := 32.0 * lerpf(1.0, GROW, grown(_left))
	# Os pés da folha ficam 6 pixels abaixo da posição do dono.
	var place := Rect2((origin + Vector2(-side / 2.0, 6.0 - side)).round(), Vector2.ONE * roundf(side))
	_front.draw_texture_rect_region(_art.tex, place, Rect2(_art.frame * 32, 0, 32, 32))


## Quadro da folha de entrada: oito, do começo até o círculo abrir.
static func pose_frame(left: float) -> int:
	return clampi(int((2.0 - left) / 1.2 * 8.0), 0, 7)
