class_name LobbyWing
extends RefCounted
## Módulo 09 — as alas do Salão da Casha (data/lobby_wings.json): o pátio de treino
## e a ala da memória. Quem anda e abre telas é a abertura; aqui ficam as peças, o
## boneco de treino, os pets soltos e o que a ficha já conquistou. Nada disto muda
## a ficha nem passa pela rede.

const START := Vector2(320, 270)
const EXIT := Vector2(320, 306)
const DOOR := "res://assets/interiores/porta_interna.png"
const MAT := "res://assets/interiores/tapete_sol.png"
const DOOR_REACH := 24.0
const BODY := 7.0        # meia largura de quem anda
const SCALE := 2.0
const COMBO_S := 2.5     # sem bater por este tempo, a conta recomeça
const HIT_S := 0.3
const FLOAT_S := 0.8
const PET_ROOM := Rect2(404, 176, 176, 84)
const PET_SPEED := 26.0
const MAX_PETS := 6
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const DARK := Color(0.12, 0.09, 0.18, 0.9)

var id := ""
var def := {}
var seat := {}           # o banco em que o jogador está
var hits := 0
var total := 0.0         # dano somado na sequência, em meios corações
var numbers: Array = []  # [posição, texto, segundos, crítico]
var pets: Array = []     # {species, entry, at, goal, rest, left}

var _pid: String = GameSession.local_player_id
var _time := 0.0
var _first := 0.0        # quando a sequência começou
var _last := -10.0
var _ready_at := 0.0
var _struck := {}        # boneco -> quando levou o golpe
var _shown := {}         # peça -> o que está à mostra


## Os desenhos já abertos: textura solta no meio do _draw sai em branco.
static var _art := {}


static func art_of(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = load(path)
	return _art[path]


static func open(wing: String) -> LobbyWing:
	var w := LobbyWing.new()
	w.id = wing
	w.def = DataRegistry.get_def("lobby_wings", wing)
	w._gather()
	return w


## Ala cuja porta está ao alcance no salão, ou {}.
static func door_near(at: Vector2) -> Dictionary:
	for d in DataRegistry.list_defs("lobby_wings"):
		if at.distance_to(door_of(d) + Vector2(0, 14)) < DOOR_REACH:
			return d
	return {}


static func door_of(d: Dictionary) -> Vector2:
	return Vector2(d.door[0], d.door[1])


static func at(piece: Dictionary) -> Vector2:
	return Vector2(piece.at[0], piece.at[1])


static func solid(piece: Dictionary) -> Rect2:
	var size := Vector2(piece.solid[0], piece.solid[1])
	return Rect2(at(piece) - Vector2(size.x / 2.0, size.y), size)


func blocked(point: Vector2) -> bool:
	return def.pieces.any(func(p: Dictionary) -> bool: return p.has("solid") and solid(p).grow(BODY).has_point(point))


## A peça ao alcance: {id: tipo, name, piece}, a saída, ou {}.
func nearby(point: Vector2) -> Dictionary:
	if not seat.is_empty():
		return {"id": "banco", "name": "Levantar", "piece": seat}
	if point.distance_to(EXIT) < DOOR_REACH:
		return {"id": "saida", "name": "Voltar ao salão"}
	var best := {}
	var reach := 30.0
	for p: Dictionary in def.pieces:
		if not p.has("kind"):
			continue
		var gap := point.distance_to(point.clamp(solid(p).position, solid(p).end))
		if gap < reach:
			reach = gap
			best = {"id": p.kind, "name": p.name, "piece": p}
	return best


# --- Boneco de treino


## Um golpe com a arma da mão, no ritmo dela. Retorna o dano, ou 0 se ainda não dá.
func strike(piece: Dictionary, roll := randf()) -> float:
	if _time < _ready_at:
		return 0.0
	var combat := ModuleRegistry.get_module("combat")
	var now: Dictionary = combat.practice(_pid)
	var crit := roll * 100.0 < float(now.crit_pct)
	var damage: float = now.damage * (now.crit_mult if crit else 1.0)
	if _time - _last > COMBO_S:
		hits = 0
		total = 0.0
		_first = _time
	hits += 1
	total += damage
	_last = _time
	_ready_at = _time + float(now.interval)
	_struck[piece.at] = _time
	numbers.append([at(piece) + Vector2(randf_range(-8, 8), -62), ForgePanel.damage_text(damage) + ("!" if crit else ""), 0.0, crit])
	return damage


## Dano por segundo da sequência. O primeiro golpe conta o próprio intervalo.
func per_second() -> float:
	return total / maxf(_ready_at - _first, 0.1) if hits > 0 else 0.0


func training_text() -> String:
	if hits == 0:
		return ""
	return "Golpes: %d   Dano: %s   Por segundo: %s" % [hits, ForgePanel.damage_text(total), ForgePanel.damage_text(per_second())]


# --- O que está à mostra


func _gather() -> void:
	for p: Dictionary in def.pieces:
		match p.get("kind", ""):
			"armas":
				_shown.armas = LobbyExhibit.legends(_pid).slice(0, 5).map(func(w: Dictionary) -> Texture2D: return WeaponArt.texture("mao", w))
			"trofeus":
				_shown.trofeus = Trophies.all(_pid).size()
	if id != "patio":
		return
	var module := ModuleRegistry.get_module("pets")
	for species: String in module.owned(_pid).keys().slice(0, MAX_PETS):
		var spot := _pet_spot()
		var entry: Dictionary = module.entry(_pid, species)
		pets.append({"species": species, "art": module.texture(species, module.form(entry)), "at": spot, "goal": spot, "rest": randf() * 3.0, "left": false})


func _pet_spot() -> Vector2:
	return PET_ROOM.position + Vector2(randf(), randf()) * PET_ROOM.size


func tick(delta: float) -> void:
	_time += delta
	for n: Array in numbers:
		n[2] += delta
	numbers = numbers.filter(func(n: Array) -> bool: return n[2] < FLOAT_S)
	for p: Dictionary in pets:
		if p.rest > 0.0:
			p.rest -= delta
		elif p.at.distance_to(p.goal) < 2.0:
			p.rest = randf_range(1.5, 5.0)
			p.goal = _pet_spot()
		else:
			p.left = p.goal.x < p.at.x
			p.at = p.at.move_toward(p.goal, PET_SPEED * delta)


# --- Desenho


static func draw_doors(on: CanvasItem) -> void:
	var art := art_of(DOOR)
	for d in DataRegistry.list_defs("lobby_wings"):
		on.draw_texture(art, door_of(d) - Vector2(art.get_width() / 2.0, art.get_height()))


## Peças atrás do jogador (`front` falso) ou na frente dele.
func draw(on: CanvasItem, player_y: float, front: bool) -> void:
	if not front:
		var mat := art_of(MAT)
		on.draw_texture(mat, EXIT - mat.get_size() / 2.0)
	var all: Array = def.pieces.map(func(p: Dictionary) -> Array: return [float(p.at[1]), _draw_piece.bind(on, p)])
	for p: Dictionary in pets:
		all.append([p.at.y, _draw_pet.bind(on, p)])
	all = all.filter(func(a: Array) -> bool: return (a[0] > player_y) == front)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for a: Array in all:
		a[1].call()
	if front:
		for n: Array in numbers:
			on.draw_string(FONT, n[0] - Vector2(12, n[2] * 24.0), n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16 if n[3] else 8,
				Color("ffcb54") if n[3] else Color("f4e7c9"))


func _draw_piece(on: CanvasItem, p: Dictionary) -> void:
	var art := art_of(p.art)
	var frames := int(p.get("frames", 1))
	var size := Vector2(art.get_width() / float(frames), art.get_height())
	var frame := 0
	if p.get("kind", "") == "boneco" and _time - float(_struck.get(p.at, -10.0)) < HIT_S:
		frame = 1
	var tint := Color.WHITE
	if p.get("kind", "") == "trofeus" and int(_shown.get("trofeus", 0)) == 0:
		tint = Color(0.6, 0.56, 0.7)
	on.draw_texture_rect_region(art, Rect2(at(p) - Vector2(size.x, size.y * SCALE), size * SCALE), Rect2(Vector2(frame * size.x, 0), size), tint)
	match p.get("kind", ""):
		"armas":
			var arms: Array = _shown.get("armas", [])
			for i in arms.size():
				var side: float = arms[i].get_height()
				on.draw_texture_rect_region(arms[i], Rect2(at(p) + Vector2((i - (arms.size() - 1) / 2.0) * 50.0 - 16.0, -52), Vector2(32, 32)), Rect2(0, 0, side, side))
		"primordial":
			var bonded: bool = not ModuleRegistry.get_module("companions").bonded(_pid, p.species).is_empty()
			var step := int(_time * 6.0) % 4 if bonded else 0
			on.draw_texture_rect_region(art_of("res://assets/primordiais/%s.png" % p.species),
				Rect2(at(p) + Vector2(-16, -62 + (sin(_time * 2.0 + p.at[0]) * 2.0 if bonded else 0.0)), Vector2(32, 32)),
				Rect2(step * 16, 0, 16, 16), Color.WHITE if bonded else DARK)


func _draw_pet(on: CanvasItem, p: Dictionary) -> void:
	var row: int = PetView.ROWS.parado if p.rest > 0.0 else PetView.ROWS.seguindo
	var column := int(_time * PetView.FPS) % PetView.COLUMNS
	var cell := float(PetView.CELL)
	var extent := cell * PetView.WORLD_SCALE
	# Largura negativa espelha o desenho.
	on.draw_texture_rect_region(p.art, Rect2(p.at - Vector2(extent, extent * 1.6), Vector2(extent * (-2.0 if p.left else 2.0), extent * 2.0)),
		Rect2(column * cell, row * cell, cell, cell))


static func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for d in DataRegistry.list_defs("lobby_wings"):
		for p: Dictionary in d.pieces:
			if not ResourceLoader.exists(p.art):
				errs.append("ala %s com desenho que não existe: %s" % [d.id, p.art])
			if p.has("species") and not DataRegistry.has_def("companions", p.species):
				errs.append("pedestal sem Primordial: %s" % p.species)
			if p.has("kind") and (not p.has("name") or not p.has("solid")):
				errs.append("peça sem nome ou sem corpo na ala " + d.id)
	return errs
