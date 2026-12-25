extends DomainView
## Módulo 09 — desenho de Juízo Final: templo de mármore nas nuvens, a rosácea que
## acende uma pétala por trombeta, serafins, anéis de olhos e os sete castigos. Só lê
## o estado do domínio.
const Judgment := preload("res://scripts/combat/judgment.gd")
const CUE := 1.0             # a trombeta desce antes de tocar
const RING_HIGH := 26.0
const STRIKES := {"granizo": ["granizo", 7, 0.7], "fogo": ["fogo_do_ceu", 8, 0.9], "trovao": ["trovao", 7, 0.6], "juizo": ["juizo", 10, 1.0]}
const LIGHT := Color("fff4d8")

var _played := 0
var _strikes: Array = []     # {id, pos, left, time}: seguem depois que o inimigo cai
var _spots: Array = []       # onde os inimigos estavam no último quadro
var _swings := {}            # serafim -> segundos do corte
var _flash := 0.0
var _last := 0.0


func _init() -> void:
	root = "res://assets/dominios/mariapolus/"
	kind = "mariapolus"
	crate = "caixa_coluna"
	tone = Color(0.8, 0.8, 0.86)
	sizes = {"rosacea": Vector2(112, 80), "anel_de_olhos": Vector2(64, 64), "serafim": Vector2(40, 40), "trombeta": Vector2(48, 64),
		"granizo": Vector2(16, 48), "fogo_do_ceu": Vector2(32, 96), "agua_amarga": Vector2(48, 24), "escuridao": Vector2(24, 16),
		"gafanhotos": Vector2(48, 32), "trovao": Vector2(48, 112), "juizo": Vector2(48, 144), "escudo_de_fe": Vector2(32, 32),
		"caixa_coluna": Vector2(32, 40)}


func _make_bodies(actors: Node2D) -> void:
	for i in Judgment.SERAPHS:
		_body(actors, "serafim", 3.0)


func _opened() -> void:
	_played = 0
	_last = 0.0
	_strikes.clear()
	_spots.clear()
	_flash = 0.0


## O Juízo pode esvaziar a sala e acabar com o domínio no mesmo quadro.
func _ended() -> void:
	var next := _played + 1
	if next <= Judgment.TRUMPETS.size() and _last >= next * Judgment.PERIOD - 0.15:
		_strike(next)


func _live(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt)
	for strike: Dictionary in _strikes:
		strike.left -= dt
	_strikes = _strikes.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	var foes: Array = _domain.targets(_room) if fighting() else []
	_glide(_domain.judgment.seraphs.spots, dt, func(i: int, moving: bool) -> int:
		var cut := fposmod(clock + i * 0.4, 1.2)
		return 4 + int(cut / 0.1) if not moving and cut < 0.3 and not foes.is_empty() else (int(clock * 7.0) + i) % 4)
	if not fighting():
		return
	_last = _domain.clock()
	var count := Judgment.played(_last)
	if count > _played:
		if foes.size() >= _spots.size():
			_spots = foes.map(func(f: Dictionary) -> Vector2: return f.pos)
		_strike(count)
	_played = count
	_spots = foes.map(func(f: Dictionary) -> Vector2: return f.pos)


func _strike(count: int) -> void:
	var id: String = Judgment.TRUMPETS[count - 1]
	_sounds.hear({"type": id if id in ["trovao", "juizo"] else "trombeta"})
	_flash = 0.25 if id in ["trovao", "juizo"] else 0.0
	if not STRIKES.has(id):
		return
	var art: Array = STRIKES[id]
	for spot: Vector2 in _spots:
		_strikes.append({"id": art[0], "frames": art[1], "pos": spot, "left": art[2], "time": art[2]})


func _paint_floor() -> void:
	var lit := Judgment.played(_last)
	_stamp(floor_layer, "rosacea", _center(), lit)
	if not fighting():
		return
	if Judgment.plague(_last) == "agua":
		var rise := mini(7, int((_last - 24.0) * 10.0))
		for foe: Dictionary in _domain.targets(_room):
			_stamp(floor_layer, "agua_amarga", foe.pos + Vector2(0, 1), rise)


func _draw() -> void:
	for strike: Dictionary in _strikes:
		var part := clampf(1.0 - strike.left / strike.time, 0.0, 0.999)
		_plant(self, strike.id, strike.pos + Vector2(0, 5), int(part * strike.frames))
	var area := Rect2(_room.position * VillageMap.TILE, _room.size * VillageMap.TILE)
	if fighting():
		_draw_fight(area)
	if _flash > 0.0:
		draw_rect(area, Color(LIGHT, _flash / 0.25 * 0.55))


func _draw_fight(area: Rect2) -> void:
	var frame := int(clock * 8.0) % 8
	var plague := Judgment.plague(_last)
	if plague == "escuridao":
		draw_rect(area, Color(0.08, 0.05, 0.19, 0.35))
	for foe: Dictionary in _domain.targets(_room):
		match plague:
			"granizo":
				_stamp(self, "selo", foe.pos + Vector2(0, -_tall(foe) - 8), 0)
			"fogo":
				_plant(self, "fogo_do_ceu", foe.pos + Vector2(0, 4), 7 if frame % 2 == 0 else 6, Color(1, 1, 1, 0.55))
			"escuridao":
				_stamp(self, "escuridao", foe.pos + Vector2(0, -_tall(foe) + 4), frame)
			"gafanhotos":
				_stamp(self, "gafanhotos", foe.pos + Vector2(0, -_tall(foe) / 2.0), frame)
	for pid: String in _domain.judgment.faith:
		var actor: Dictionary = ModuleRegistry.get_module("world").actor(pid)
		if not actor.is_empty() and float(_domain.judgment.faith[pid]) >= 1.0:
			_stamp(self, "escudo_de_fe", actor.position + Vector2(0, -6), frame)
	for i in 2:
		var at := Vector2(area.position.x + area.size.x * (0.2 + 0.6 * i), area.position.y + RING_HIGH + roundf(2.0 * sin(clock * 2.0 + i * 3)))
		_stamp(self, "anel_de_olhos", at - Vector2(0, 30), (int(clock * 5.0) + i * 3) % 8)
	for i in 6:
		var at := area.position + Vector2(fposmod(i * 53.0 + clock * 7.0, area.size.x), fposmod(i * 37.0 + clock * 16.0, area.size.y))
		_stamp(self, "pena", at, (frame + i) % 8, Color(1, 1, 1, 0.8))
	_draw_trumpet(area)


## A trombeta desce no alto da sala um segundo antes, toca e some.
func _draw_trumpet(area: Rect2) -> void:
	var next := roundi(_last / Judgment.PERIOD)
	var away := _last - next * Judgment.PERIOD
	if next < 1 or next > Judgment.TRUMPETS.size() or away < -CUE or away > 1.0:
		return
	var drop := clampf((away + CUE) / 0.3, 0.0, 1.0)
	var at := Vector2(area.get_center().x, area.position.y + 14.0 - 40.0 * (1.0 - drop))
	var seen := minf(drop, clampf((1.0 - away) / 0.3, 0.0, 1.0))
	_stamp(self, "trombeta", at, 3 + int(clock * 10.0) % 5 if away > -0.2 else int(clock * 8.0) % 3, Color(1, 1, 1, seen))
	_stamp(self, "selo", at + Vector2(24, -18), next - 1, Color(1, 1, 1, seen))
