class_name PetView
extends Sprite2D
## Módulo 09 — desenha um pet: folha da forma, acessório na cabeça e os efeitos
## do especial. Só lê estado. Também serve parado nos painéis e no ônibus.

const COLUMNS := 8
const CELL := 24
const WORLD_SCALE := 0.5
const ROWS := {"parado": 0, "seguindo": 1, "explorando": 1, "procurando": 4, "recuando": 1, "recuperando": 5,
	"dormindo": 5, "interagindo": 6, "atacando": 1, "protegendo": 0, "alertando": 6}
const ATTACK_ROW := 3
const HURT_ROW := 7
const FPS := 8.0
const ATTACK_TIME := 0.5
const GHOSTS := 4

static var _heads: Dictionary = {}
static var _frajola_heads: Array = []

var species := ""
var _wear := Sprite2D.new()
var _alert := false  # o dono caiu: chama o aliado
var _ghosts: Array[Sprite2D] = []


static func create(pet: String, entry: Dictionary, parent: Node) -> PetView:
	var v := PetView.new()
	v.species = pet
	v.hframes = COLUMNS
	v.vframes = COLUMNS
	v.offset = Vector2(0, -7)
	v.scale = Vector2.ONE * WORLD_SCALE
	v.add_child(v._wear)
	v.dress(entry)
	if parent != null:
		parent.add_child(v)
	return v


func dress(entry: Dictionary) -> void:
	texture = ModuleRegistry.get_module("pets").texture(species, ModuleRegistry.get_module("pets").form(entry))
	var item: String = entry.get("wear", "")
	_wear.visible = item != ""
	if item != "":
		_wear.texture = load("res://assets/pets/acessorio_%s.png" % item)


## Pose fora do jogo: linha da folha e tempo.
func pose(row: int, time: float) -> void:
	frame = row * COLUMNS + int(time * FPS) % COLUMNS
	_place_wear()


func refresh(f: Dictionary, entry: Dictionary, time: float) -> void:
	dress(entry)
	position = f.pos
	flip_h = f.left
	var row: int = ROWS.get(f.state, 0)
	if f.since_attack < ATTACK_TIME:
		pose(ATTACK_ROW, f.since_attack / ATTACK_TIME)
	elif f.state == "recuperando" and f.tired > 0.0 and int(time * 2.0) % 4 == 0:
		pose(HURT_ROW, time)
	else:
		pose(row, time)
	_alert = f.state == "alertando"
	if _alert:
		position.y -= absf(sin(time * 9.0)) * 5.0
	modulate.a = 0.75 if f.tired > 0.0 else 1.0
	_draw_ghosts(f, time)
	queue_redraw()


func _place_wear() -> void:
	if not _wear.visible:
		return
	if _heads.is_empty():
		_heads = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/cabecas.json"))
	var spot: Array
	if species == "frajola":
		if _frajola_heads.is_empty():
			_frajola_heads = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/frajola_previa_cabeca.json"))
		spot = _frajola_heads[frame]
	else:
		spot = _heads[species][frame]
	var x := float(spot[0]) - CELL / 2.0
	_wear.position = offset + Vector2(-x if flip_h else x, float(spot[1]) - CELL / 2.0 + 2.0 - _wear.texture.get_height() / 2.0)
	_wear.flip_h = flip_h


## Ecos do especial de enxame, girando em volta do pet.
func _draw_ghosts(f: Dictionary, time: float) -> void:
	var on: bool = f.fx == "enxame" and f.fx_left > 0.0
	if on and _ghosts.is_empty():
		for i in GHOSTS:
			var g := Sprite2D.new()
			g.hframes = COLUMNS
			g.vframes = COLUMNS
			g.scale = Vector2(0.7, 0.7)
			g.modulate = Color(0.75, 0.9, 1.0, 0.6)
			add_child(g)
			_ghosts.append(g)
	for i in _ghosts.size():
		var g := _ghosts[i]
		g.visible = on
		g.texture = texture
		g.frame = COLUMNS + int(time * 12.0 + i * 2) % COLUMNS
		g.position = Vector2.from_angle(time * 3.0 + TAU * i / GHOSTS) * Vector2(34, 20) + offset
	set_meta("ring", {"protecao": "ffcb54", "velocidade": "8fd8f0", "cura": "8fd66a", "atordoar": "f2c230"}.get(f.fx, "") if f.fx_left > 0.0 else "")


## Anel do especial e barra de vida, que só aparece quando falta vida.
func _draw() -> void:
	var ring: String = get_meta("ring", "")
	if ring != "":
		draw_arc(Vector2(0, -2), 17.0, 0.0, TAU, 24, Color(ring, 0.8), 1.0)
	if _alert:
		for part: Rect2 in [Rect2(-1, -31, 3, 6), Rect2(-1, -23, 3, 3)]:
			draw_rect(part.grow(1), Color("1b1424"))
			draw_rect(part, Color("ff4d4d"))
	var bar: float = get_meta("life", 1.0)
	if bar < 1.0:
		draw_rect(Rect2(-9, -24, 18, 3), Color("1b1424"))
		draw_rect(Rect2(-8, -23, 16.0 * bar, 1), Color("8fd66a") if bar > 0.35 else Color("ff6b5a"))
