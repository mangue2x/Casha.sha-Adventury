class_name TrainingHud
extends Control
## Módulo 09 — os números do treino, em tempo real (scripts/combat/training.gd). O
## dano aparece em corações, como na tela de armas e nos golpes.

const WIDTH := 204.0
const HEIGHT := 76.0
const LINE := 11
## Coluna da esquerda e da direita: nome na tela.
const COLUMNS := [["Dano/s", "Dano total", "Maior golpe", "Críticos", "Combo"], ["Golpes/s", "Combate", "Elemental", "Cura", "Precisão"]]

var _title: Label
var _values: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, HEIGHT)
	_title = MenuKit.text("", Rect2(6, 4, WIDTH - 12, 10), self, 8, Color("ffcb54"))
	for side in COLUMNS.size():
		for i in COLUMNS[side].size():
			var at := Vector2(6 + side * 100, 18 + i * LINE)
			MenuKit.text(COLUMNS[side][i], Rect2(at, Vector2(56, 10)), self, 8, Color("b9a9cf")).autowrap_mode = TextServer.AUTOWRAP_OFF
			var value := MenuKit.text("", Rect2(at + Vector2(46, 0), Vector2(46, 10)), self, 8, Color.WHITE)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.autowrap_mode = TextServer.AUTOWRAP_OFF
			_values.append(value)
	hide()


func refresh(training: Training, pid: String, busy: bool) -> void:
	visible = training.on() and not busy and training.target != "" and not training.story
	if not visible:
		return
	_title.text = DataRegistry.get_def("enemies", training.target).get("name", "Sessão de teste")
	var texts := lines(Training.report(training.view(pid)))
	for i in texts.size():
		_values[i].text = texts[i]


## Os dez valores, na ordem de COLUMNS.
static func lines(r: Dictionary) -> PackedStringArray:
	return [hearts(r.dps), hearts(r.damage), hearts(r.best_hit), "%d%%" % roundi(r.crit_pct), "%d" % r.best_combo,
		("%.1f" % r.pace).replace(".", ","), MenuKit.clock(r.time), hearts(r.elemental), hearts(r.healed), "%d%%" % roundi(r.aim_pct)]


## Meios corações em corações, com uma casa só quando faz falta.
static func hearts(points: float) -> String:
	return String.num(points / 2.0, 1).trim_suffix(".0").replace(".", ",")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("191326e0"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("6d5a86"), false, 1.0)
