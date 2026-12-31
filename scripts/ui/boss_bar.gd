class_name BossBar
extends Control
## Módulo 09 — nome e vida do chefe ou subchefe da sala. Enquanto ele luta, a
## barra ocupa o alto da tela no lugar do nome do jogador e do lugar: uma caveira
## de chifres, o nome em letra grande e a vida em blocos, tudo no mesmo tamanho de
## pixel do resto do jogo. A cor acompanha a vida que resta: amarela, laranja e
## vermelha. No último terço, os olhos da caveira acendem.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const PX := 2.0           # um pixel do desenho, como na letra grande
const WIDTH := 250.0
const HEIGHT := 38.0      # nome e barra, acima dos corações
const LIFE := Rect2(20, 20, 0, 16)
const TEXT_LEFT := 32.0
const BLOCKS := 12        # a vida é dividida em blocos
const BACK := Color("1a1024")
const EMPTY := Color("3a1f3d")
const LOST := Color("fff3d6")
const BONE := Color("f4e7c9")
const IRON := Color("8d7f9e")
const IRON_DARK := Color("4b3f5c")
const GOLD := Color("ffcb54")
const GOLD_DARK := Color("a8541f")
const YELLOW := Color("ffd23f")
const ORANGE := Color("ff8a24")
const RED := Color("e8283c")
## Onde o nome se separa do título: "Renato — The Father", "Rita the Black".
const CUTS := [" — ", ", ", " the ", " das "]
## #: contorno, o: osso, s: sombra do osso, h: chifre, e: olho.
const SKULL := [
	"##.........##",
	"#h#.......#h#",
	"#hh#######hh#",
	".#hhoooooh#h#",
	"..#ooooooo##.",
	".#ooooooooo#.",
	".#oeeoooeeo#.",
	".#oeeoooeeo#.",
	".#sooo#ooos#.",
	"..#sooooos#..",
	"...#o#o#o#...",
	"...#s#s#s#...",
	"....#####....",
]

const SCRIBBLE := preload("res://assets/masmorras/festa_entrosa/nome.png")  # ele risca o próprio nome

var _friend := false
var _scratch := 0.0  # o risco por cima do nome de quem foi roubado
var _scribble := 1.0  # quanto do nome novo já foi escrito
var title := ""
var epithet := ""
var _shown := 0.0   # a vida perdida escorre atrás da barra
var _part := 0.0
var _enemy := ""
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## O chefe vivo mais perto deste ponto, ou {}. Cópias do chefe não contam.
static func pick(combat: GameModule, from: Vector2) -> Dictionary:
	var best := {}
	for e: Dictionary in combat.enemies.values():
		if e.has("syn") and e.attack in ["explosao", "renascer", "fim"]:
			continue
		if Olorff.theft(e) != "" and e.state != combat.State.DEFEATED:
			return e  # a barra dele é que está sendo roubada
		if e.def.behavior != "chefe" or e.state == combat.State.DEFEATED or float(e.get("fades", 0.0)) > 0.0:
			continue
		if best.is_empty() or from.distance_to(e.pos) < from.distance_to(best.pos):
			best = e
	return best


## Um terço da vida para cada cor.
static func tone(part: float) -> Color:
	return YELLOW if part > 2.0 / 3.0 else (ORANGE if part > 1.0 / 3.0 else RED)


## A partir do canto do jogador, sem passar da ilha das bebidas (`right`).
func place(corner: Vector2, right: float) -> void:
	position = corner
	size = Vector2(clampf(right - corner.x, 0.0, WIDTH), HEIGHT).floor()
	queue_redraw()


func refresh(e: Dictionary, delta: float) -> void:
	visible = not e.is_empty() and not (e.get("pose", "") in Olorff.COMEBACK and e.pose not in ["titulo", "promessa"])
	if not visible:
		_enemy = ""
		return
	_time += delta
	_friend = Entrosa.is_one(e)
	_part = clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
	var act := Olorff.theft(e)
	_scratch = Olorff.part(e) if act == "risca" else 1.0 if act == "nome" else 0.0
	_scribble = 1.0
	if act in ["nome", "festa", "minha", "sai"]:  # o nome e a vida agora são do Entrosa
		_friend = true
		_scribble = Olorff.part(e) if act == "nome" else 1.0
		_part = lerpf(_part, 1.0, _scribble)
		_shown = _part
	elif e.get("pose", "") == "titulo":
		_part = minf(1.0, Olorff.part(e) * 2.5)
		_shown = _part
	if e.has("syn") and e.attack == "barra":
		_part = clampf(1.0 - e.timer, 0.0, 1.0)
	var who: String = e.id + ("+" if Olorff.liquid(e) else "")
	if _enemy != who:
		_enemy = who
		_shown = _part
		_split("SYN Ice — A Coisa Que Veio da Ressaca" if e.has("syn") and e.raged else ("Orlof, o Verdadeiro" if Olorff.liquid(e) else ("Comandante Olorff" if e.def.id == Olorff.TYPE else e.def.name)))
	_shown = maxf(_part, _shown - delta * 0.4)
	queue_redraw()


func _split(full: String) -> void:
	title = full
	epithet = ""
	for cut: String in CUTS:
		if full.contains(cut):
			title = full.get_slice(cut, 0)
			epithet = (cut.strip_edges() + " " if cut in [" the ", " das "] else "") + full.get_slice(cut, 1)
			break
	title = title.to_upper()


## Quanto o nome e o título ocupam, com o contorno.
func text_width() -> float:
	return TEXT_LEFT + _wide(title, 16) + (0.0 if epithet == "" else PX * 3.0 + _wide(epithet, 8)) + PX


func _wide(text: String, font_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _draw() -> void:
	_draw_life()
	_draw_skull()
	if _friend and _scribble >= 1.0:
		draw_texture_rect(SCRIBBLE, Rect2(TEXT_LEFT - 4.0, -9.0, 201, 32), false)
		return
	# Nome dourado em relevo; o título vem pequeno, na mesma linha.
	_write(title, Vector2(TEXT_LEFT, 15), 16, PX, Color("fff0b8"), GOLD_DARK)
	if epithet != "":
		_write(epithet, Vector2(TEXT_LEFT + _wide(title, 16) + PX * 3.0, 15), 8, 1.0, Color("ff9d8a"), BACK)
	if _scratch > 0.0:
		_draw_theft()


## Primeiro o risco vermelho, depois o nome novo por cima, com a caneta na ponta.
func _draw_theft() -> void:
	var line := PackedVector2Array()
	for i in int(2 + 36 * _scratch):
		line.append(Vector2(TEXT_LEFT - 4.0 + i * 5.5, 9.0 + (5.0 if i % 2 else -4.0) + i % 3))
	draw_polyline(line, RED, 3.0)
	if _friend:
		var art := SCRIBBLE.get_size()
		draw_texture_rect_region(SCRIBBLE, Rect2(TEXT_LEFT - 4.0, -9.0, 201.0 * _scribble, 32), Rect2(0, 0, art.x * _scribble, art.y))
	var tip := Vector2(TEXT_LEFT + 195.0 * (_scribble if _friend else _scratch), 10.0 + sin(_time * 40.0) * 5.0)
	draw_line(tip, tip + Vector2(16, 20), Color("2b1a3a"), 8.0)
	draw_line(tip + Vector2(2, 2), tip + Vector2(15, 19), RED, 5.0)
	draw_line(tip, tip + Vector2(2, 3), Color.WHITE, 3.0)


func _write(text: String, at: Vector2, font_size: int, step: float, face: Color, edge: Color) -> void:
	for x in [-step, 0.0, step]:
		for y in [-step, 0.0, step, step * 2.0]:
			draw_string(FONT, at + Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, BACK)
	draw_string(FONT, at + Vector2(0, step), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, edge)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, face)


func _draw_life() -> void:
	var frame := Rect2(LIFE.position, Vector2(size.x - LIFE.position.x - PX * 3.0, LIFE.size.y))
	# Moldura de ferro com a ponta em lança.
	_cut_rect(frame, BACK)
	_cut_rect(frame.grow(-PX), IRON_DARK)
	_box(frame.position + Vector2(PX, PX), Vector2(frame.size.x - PX * 2.0, PX), IRON)
	for i in 3:
		_box(Vector2(frame.end.x + PX * i, frame.position.y + PX * (i + 1)), Vector2(PX, frame.size.y - PX * 2.0 * (i + 1)), BACK if i == 2 else GOLD)
	var inside := frame.grow(-PX * 2.0)
	_box(inside.position, inside.size, EMPTY)
	_box(inside.position, Vector2(_steps(inside.size.x * _shown), inside.size.y), LOST)
	# O último pixel de vida continua à vista até o chefe cair.
	var life := maxf(PX, _steps(inside.size.x * _part))
	var color := Color("6fe04b") if _friend and _part > 1.0 / 3.0 else tone(_part)
	if _part <= 1.0 / 3.0 and fmod(_time, 0.6) < 0.3:
		color = color.lightened(0.18)
	_box(inside.position, Vector2(life, inside.size.y), color)
	_box(inside.position, Vector2(life, PX), color.lightened(0.5))
	_box(inside.position + Vector2(0, inside.size.y - PX), Vector2(life, PX), color.darkened(0.35))
	for i in range(1, BLOCKS):
		var x := _steps(inside.size.x * i / BLOCKS)
		_box(inside.position + Vector2(x, 0), Vector2(PX, inside.size.y), Color(BACK, 0.45))
	for third in [1, 2]:  # um rebite onde a cor muda
		var x := inside.position.x + _steps(inside.size.x * third / 3.0)
		_box(Vector2(x, frame.position.y), Vector2(PX, PX * 2.0), GOLD)
		_box(Vector2(x, frame.end.y - PX * 2.0), Vector2(PX, PX * 2.0), GOLD)


func _draw_skull() -> void:
	var hot := _part <= 1.0 / 3.0
	var inks := {"#": BACK, "o": BONE, "s": Color("b89a86"), "h": GOLD if hot else IRON,
		"e": (RED if fmod(_time, 0.6) < 0.3 else ORANGE) if hot else BACK}
	for y in SKULL.size():
		for x in SKULL[y].length():
			var ink: String = SKULL[y][x]
			if ink != ".":
				_box(Vector2(x, y) * PX + Vector2(0, 8), Vector2(PX, PX), inks[ink])


## Retângulo sem os quatro cantos.
func _cut_rect(r: Rect2, color: Color) -> void:
	_box(r.position + Vector2(PX, 0), r.size - Vector2(PX * 2.0, 0), color)
	_box(r.position + Vector2(0, PX), r.size - Vector2(0, PX * 2.0), color)


func _box(at: Vector2, extent: Vector2, color: Color) -> void:
	draw_rect(Rect2(at, extent), color)


static func _steps(value: float) -> float:
	return roundf(value / PX) * PX
