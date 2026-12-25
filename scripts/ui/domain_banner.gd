class_name DomainBanner
extends Control
## Módulo 09 — a faixa que atravessa a tela na entrada do domínio, com o nome do
## personagem e o do domínio.

const HALF := 38.0
const SIZES := [32, 24, 16]

var kind := ""
var title := ""
var part := 0.0   # quanto está aberta


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func refresh(domain_kind: String, text: String, open: float) -> void:
	kind = domain_kind
	title = text.replace("\n", " ")
	part = open
	visible = open > 0.0
	queue_redraw()


## A maior letra em que o nome cabe na tela.
static func letter(text: String, room: float) -> int:
	for size: int in SIZES:
		if PixelBar.wide(text, size) <= room:
			return size
	return SIZES[-1]


func _draw() -> void:
	var tones := DomainScene.colors(kind)
	var half := roundf(HALF * part)
	if half < 2.0:
		return
	draw_rect(Rect2(0, -half, size.x, half * 2.0), Color(tones.dark, 0.93))
	for y: float in [-half, half - 2.0]:
		draw_rect(Rect2(0, y, size.x, 2), tones.main)
	if part < 0.85:
		return
	var who: String = DataRegistry.get_def("boss_domains", kind).get("who", DataRegistry.get_def("lineages", kind).get("name", ""))
	var big := letter(title, size.x - 24.0)
	PixelBar.write(self, who, Vector2(roundf((size.x - PixelBar.wide(who, 16)) / 2.0), -14), tones.light, 16)
	PixelBar.write(self, title, Vector2(roundf((size.x - PixelBar.wide(title, big)) / 2.0), 22), tones.main, big)
